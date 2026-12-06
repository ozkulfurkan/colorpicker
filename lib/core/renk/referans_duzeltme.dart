// Referans kartı (beyaz + gri) ile renk düzeltmesi (TASARIM 10.5).
//
// Saf Dart; Flutter içe aktarmaz.
//
// Model: doğrusal RGB'de kanal başına doğrusal eşleme
//   düzeltilmiş = kazanç × ölçülen + kayma,
// ölçülen gri → hedef gri ve ölçülen beyaz → hedef beyaz olacak şekilde.
// Kazanç ışık şiddetini ve renk sıcaklığını (beyaz dengesi), kayma ise
// parlama/siyah seviyesini düzeltir. Sonuç 0–1'e kırpılır.
// Hedefler nötr (a* = b* = 0); gerçek kart değerleri belli olunca
// [ReferansHedefleri] güncellenir.

import 'renk_uzayi.dart';

/// Referans kartının bilinen değerleri. ŞİMDİLİK VARSAYIM: beyaz L* 95,
/// gri L* 50, ikisi de nötr. Gerçek kartın ölçülmüş değerleriyle değişecek.
abstract final class ReferansHedefleri {
  static const Lab beyaz = Lab(95, 0, 0);
  static const Lab gri = Lab(50, 0, 0);
}

/// Referans noktası doğrulama eşikleri (KARARLAR K3).
abstract final class ReferansEsikleri {
  /// Beyaz noktanın L*'ı bundan küçükse uyumsuz.
  static const double beyazLEnAz = 60;

  /// Beyazın bir kanalı (8 bit) buna eşit ya da büyükse "çok parlak".
  static const int doymusKanal = 250;

  /// Beyaz örneğinde doymuş piksel oranı bundan büyükse "çok parlak".
  static const double doymusOranEnCok = 0.05;

  /// Her kanalda beyaz ile gri arasındaki doğrusal fark en az bu kadar
  /// olmalı; yoksa kazanç patlar (uyumsuz sayılır).
  static const double kanalFarkiEnAz = 0.02;
}

/// Referans kartı hatası (arayüz metinleri: `beyazCokParlak`,
/// `referansUyumsuz`).
enum ReferansHatasi { beyazCokParlak, referansUyumsuz }

/// Düzeltme kurma sonucu: [ReferansGecerli] ya da [ReferansHatali].
sealed class ReferansSonucu {
  const ReferansSonucu();
}

final class ReferansGecerli extends ReferansSonucu {
  const ReferansGecerli(this.duzeltme);
  final ReferansDuzeltmesi duzeltme;
}

final class ReferansHatali extends ReferansSonucu {
  const ReferansHatali(this.hata);
  final ReferansHatasi hata;
}

/// Kanal başına doğrusal düzeltme. [yok] birim dönüşümdür ("Referans kartı
/// yok" yolu, `{"v":1,"yontem":"yok"}`).
final class ReferansDuzeltmesi {
  const ReferansDuzeltmesi._(this.kazanc, this.kayma);

  /// Düzeltmesiz (birim) dönüşüm.
  static const ReferansDuzeltmesi yok =
      ReferansDuzeltmesi._(DogrusalRgb(1, 1, 1), DogrusalRgb(0, 0, 0));

  /// Kanal başına kazanç (r, g, b).
  final DogrusalRgb kazanc;

  /// Kanal başına kayma (r, g, b).
  final DogrusalRgb kayma;

  bool get birimMi =>
      identical(this, yok) || (kazanc == yok.kazanc && kayma == yok.kayma);

  /// Ölçülen beyaz ve gri ortalamalarından düzeltmeyi kurar ve doğrular.
  /// [beyazDoymusOran]: beyaz örnek alanındaki doymuş piksel oranı
  /// (bölge analizinden), bilinmiyorsa 0.
  ///
  /// Sıra: önce beyaz çok parlak mı, sonra noktalar karta benziyor mu
  /// (beyaz L* ≥ 60, gri beyazdan koyu, her kanalda yeterli fark).
  static ReferansSonucu kur({
    required Srgb beyaz,
    required Srgb gri,
    double beyazDoymusOran = 0,
    Lab hedefBeyaz = ReferansHedefleri.beyaz,
    Lab hedefGri = ReferansHedefleri.gri,
  }) {
    const esik = ReferansEsikleri.doymusKanal / 255;
    if (beyaz.r >= esik ||
        beyaz.g >= esik ||
        beyaz.b >= esik ||
        beyazDoymusOran > ReferansEsikleri.doymusOranEnCok) {
      return const ReferansHatali(ReferansHatasi.beyazCokParlak);
    }
    final beyazLab = beyaz.lab;
    final griLab = gri.lab;
    if (beyazLab.l < ReferansEsikleri.beyazLEnAz || griLab.l >= beyazLab.l) {
      return const ReferansHatali(ReferansHatasi.referansUyumsuz);
    }
    final mb = beyaz.dogrusal;
    final mg = gri.dogrusal;
    const fark = ReferansEsikleri.kanalFarkiEnAz;
    if (mb.r - mg.r < fark || mb.g - mg.g < fark || mb.b - mg.b < fark) {
      return const ReferansHatali(ReferansHatasi.referansUyumsuz);
    }
    final hb = hedefBeyaz.xyz.dogrusal;
    final hg = hedefGri.xyz.dogrusal;
    final kr = (hb.r - hg.r) / (mb.r - mg.r);
    final kg = (hb.g - hg.g) / (mb.g - mg.g);
    final kb = (hb.b - hg.b) / (mb.b - mg.b);
    return ReferansGecerli(ReferansDuzeltmesi._(
      DogrusalRgb(kr, kg, kb),
      DogrusalRgb(hg.r - kr * mg.r, hg.g - kg * mg.g, hg.b - kb * mg.b),
    ));
  }

  /// [olculen] rengi düzeltir; sonuç doğrusal ışıkta 0–1'e kırpılır.
  Srgb uygula(Srgb olculen) {
    final m = olculen.dogrusal;
    return DogrusalRgb(
      kazanc.r * m.r + kayma.r,
      kazanc.g * m.g + kayma.g,
      kazanc.b * m.b + kayma.b,
    ).kirpilmis.srgb;
  }
}

/// Saklanacak Foto L*a*b*: [ortalama] düzeltilir, L*a*b*'ye çevrilir ve B12
/// aralığına kırpılır. Cihaz ölçümüyle (cihaz alanları) karıştırılmaz.
Lab fotoLab(Srgb ortalama,
        {ReferansDuzeltmesi duzeltme = ReferansDuzeltmesi.yok}) =>
    duzeltme.uygula(ortalama).lab.sinirli;
