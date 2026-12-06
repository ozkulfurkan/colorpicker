// Numune bölgesinin ortalama rengi ve uyarıları (TASARIM 10.4).
//
// Saf Dart; Flutter içe aktarmaz.
//
// Ortalama doğrusal ışıkta alınır: kanallar gamma çözülüp (sRGB → doğrusal)
// ortalanır, sonra sRGB'ye dönülür. Kameranın gördüğü ışık doğrusal olarak
// toplandığı için bulanıklaştırılmış/uzaktan bakılmış yüzeyin rengi budur;
// gamma'lı ortalama dokulu yüzeylerde rengi koyulaştırır.

import 'dart:math' as math;
import 'dart:typed_data';

import 'delta_e.dart';
import 'renk_uzayi.dart';

/// Bölge eşikleri (KARARLAR K3 başlangıç değerleri).
abstract final class BolgeEsikleri {
  /// Bir kanal bu değere (8 bit) eşit ya da büyükse piksel doymuş sayılır.
  static const int doymusKanal = 250;

  /// Doymuş piksellerin oranı bundan büyükse "çok parlak" uyarısı.
  static const double doymusOranEnCok = 0.05;

  /// Piksellerin ortalama renge ΔE2000 sapması (karekök ortalama) bundan
  /// büyükse "karışık bölge" uyarısı.
  static const double karisikSapmaEnCok = 3;

  /// Karışıklık hesabında en çok bu kadar piksel (eşit aralıklı örnek)
  /// kullanılır; canlı önizleme hızlı kalsın. Ortalama ve doygunluk tüm
  /// piksellerle hesaplanır.
  static const int karisiklikOrnekEnCok = 4096;
}

/// Bölgede gösterilecek uyarı (en çok biri, öncelik sırasıyla).
enum BolgeUyarisi { cokParlak, karisik }

/// Bölge analizi sonucu.
final class BolgeSonucu {
  const BolgeSonucu({
    required this.ortalama,
    required this.pikselSayisi,
    required this.doymusOran,
    required this.deltaESapma,
  });

  /// Doğrusal ışıkta ortalanmış renk (sRGB, 0–1).
  final Srgb ortalama;

  final int pikselSayisi;

  /// Doymuş (herhangi bir kanal ≥ 250) piksellerin oranı, 0–1.
  final double doymusOran;

  /// Piksellerin ortalama renge ΔE2000 uzaklıklarının karekök ortalaması.
  final double deltaESapma;

  Lab get lab => ortalama.lab;

  bool get cokParlak => doymusOran > BolgeEsikleri.doymusOranEnCok;

  bool get karisik => deltaESapma > BolgeEsikleri.karisikSapmaEnCok;

  /// Gösterilecek tek uyarı: önce "çok parlak", sonra "karışık"; yoksa null.
  BolgeUyarisi? get uyari => cokParlak
      ? BolgeUyarisi.cokParlak
      : (karisik ? BolgeUyarisi.karisik : null);
}

/// [bayt] içindeki pikselleri analiz eder. [kanalSayisi] 4 ise RGBA
/// (alfa yok sayılır), 3 ise RGB. Boş bölgede [ArgumentError].
BolgeSonucu bolgeyiAnalizEt(Uint8List bayt, {int kanalSayisi = 4}) {
  if (kanalSayisi != 3 && kanalSayisi != 4) {
    throw ArgumentError.value(kanalSayisi, 'kanalSayisi', '3 ya da 4 olmalı');
  }
  if (bayt.length % kanalSayisi != 0) {
    throw ArgumentError.value(
        bayt.length, 'bayt', 'kanal sayısının katı olmalı');
  }
  final n = bayt.length ~/ kanalSayisi;
  if (n == 0) throw ArgumentError.value(n, 'bayt', 'bölgede piksel yok');

  final tablo = sekizBitDogrusal;
  const esik = BolgeEsikleri.doymusKanal;
  var r = 0.0, g = 0.0, b = 0.0;
  var doymus = 0;
  for (var i = 0; i < bayt.length; i += kanalSayisi) {
    final pr = bayt[i], pg = bayt[i + 1], pb = bayt[i + 2];
    r += tablo[pr];
    g += tablo[pg];
    b += tablo[pb];
    if (pr >= esik || pg >= esik || pb >= esik) doymus++;
  }
  final ortalama = DogrusalRgb(r / n, g / n, b / n).srgb;
  final ortalamaLab = ortalama.lab;

  // Karışıklık: eşit aralıklı örnek, ΔE2000'in karekök ortalaması.
  final adim = math.max(1, (n / BolgeEsikleri.karisiklikOrnekEnCok).ceil());
  var kareToplam = 0.0;
  var ornek = 0;
  final labOnbellek = <int, Lab>{};
  for (var p = 0; p < n; p += adim) {
    final i = p * kanalSayisi;
    final anahtar = (bayt[i] << 16) | (bayt[i + 1] << 8) | bayt[i + 2];
    final lab = labOnbellek.putIfAbsent(
      anahtar,
      () => DogrusalRgb(tablo[bayt[i]], tablo[bayt[i + 1]], tablo[bayt[i + 2]])
          .xyz
          .lab,
    );
    final d = deltaE2000(lab, ortalamaLab);
    kareToplam += d * d;
    ornek++;
  }

  return BolgeSonucu(
    ortalama: ortalama,
    pikselSayisi: n,
    doymusOran: doymus / n,
    deltaESapma: math.sqrt(kareToplam / ornek),
  );
}
