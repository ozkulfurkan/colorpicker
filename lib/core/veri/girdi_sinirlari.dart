import 'package:renk_recetesi/core/l10n/metinler.dart';

/// Girdi sınırları (KARARLAR; G-201, G-202, G-203, G-204, B-201, B-202,
/// B-213). Asıl denetim depo katmanındadır (`normallestir`); formlar aynı
/// işlevleri kullanarak hatayı alanın altında gösterir.
///
/// Uzunluklar Unicode kod noktası sayısıdır (Supabase `char_length` ile aynı).
abstract final class GirdiSinirlari {
  static const int kodEnCok = 20;
  static const int adEnCok = 80;
  static const int tedarikciEnCok = 80;
  static const int notlarEnCok = 2000;

  /// TL/kg.
  static const double kgFiyatiEnCok = 1000000;

  /// Formda kg fiyatının en çok ondalık basamak sayısı.
  static const int kgFiyatiOndalikEnCok = 2;

  /// °C, tam sayı.
  static const int isiEnAz = 0;
  static const int isiEnCok = 500;
}

/// Normalleştirilmiş kodda izinli karakterler: `A-Z 0-9 - _ .`
final RegExp _kodDeseni = RegExp(r'^[A-Z0-9._-]+$');

/// Normalleştirilmiş kodu (`kodNormallestir` sonrası) denetler; hata
/// mesajı ya da `null`.
String? kodDenetle(String normalKod) {
  if (normalKod.isEmpty) return Metinler.kodBos;
  if (normalKod.runes.length > GirdiSinirlari.kodEnCok) {
    return Metinler.enCokKarakter(Metinler.kod, GirdiSinirlari.kodEnCok);
  }
  if (!_kodDeseni.hasMatch(normalKod)) return Metinler.kodGecersiz;
  return null;
}

/// Kırpılmış adı denetler: boş olamaz, en çok [GirdiSinirlari.adEnCok].
String? adDenetle(String kirpilmisAd) {
  if (kirpilmisAd.isEmpty) return Metinler.adBos;
  return uzunlukDenetle(kirpilmisAd, Metinler.ad, GirdiSinirlari.adEnCok);
}

/// [metin] [sinir] kod noktasından uzunsa "<alan> en çok n karakter
/// olabilir." döner; `null` metin geçerlidir.
String? uzunlukDenetle(String? metin, String alan, int sinir) {
  if (metin == null || metin.runes.length <= sinir) return null;
  return Metinler.enCokKarakter(alan, sinir);
}

/// Kg fiyatı (TL/kg): sonlu, 0 ≤ fiyat ≤ 1.000.000. `null` geçerlidir.
String? kgFiyatiDenetle(double? fiyat) {
  if (fiyat == null) return null;
  if (fiyat < 0) return Metinler.kgFiyatiGecersiz;
  if (!fiyat.isFinite || fiyat > GirdiSinirlari.kgFiyatiEnCok) {
    // NaN da buraya düşer (NaN < 0 yanlıştır).
    return Metinler.kgFiyatiSinirDisi;
  }
  return null;
}

/// Isı dayanımı (°C): 0–500. `null` geçerlidir.
String? isiDayanimiDenetle(int? isi) {
  if (isi == null) return null;
  if (isi < GirdiSinirlari.isiEnAz || isi > GirdiSinirlari.isiEnCok) {
    return Metinler.isiDayanimiSinirDisi;
  }
  return null;
}
