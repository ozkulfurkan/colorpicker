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

  /// Reçete (K2).
  static const int renkAdiEnCok = 80;
  static const int musteriEnCok = 80;

  /// mm; 0'dan büyük olmalı.
  static const double numuneKalinligiEnCok = 50;

  /// phr; 0'dan büyük olmalı.
  static const double oranPhrEnCok = 1000;

  /// Formda oranın (phr) en çok ondalık basamak sayısı.
  static const int oranPhrOndalikEnCok = 3;

  /// Partili reçetede CSV `oran_phr`'nin en çok ondalığı (TASARIM 14.6;
  /// dışa aktarma da bununla yazar).
  static const int oranPhrOndalikEnCokPartili = 6;

  /// Formda numune kalınlığının (mm) en çok ondalık basamak sayısı.
  static const int numuneKalinligiOndalikEnCok = 2;

  /// Reçete detayındaki baz malzeme miktarı (g); 0'dan büyük olmalı.
  /// Kaydedilmez (TASARIM 9, karar 5).
  static const double bazMiktariEnCok = 1000000;

  /// Reçetenin parti miktarı (baz malzeme, kg; K6, şema v5): 0'dan büyük,
  /// en çok bu kadar. Veritabanı CHECK'i aynı değeri kullanır (testle
  /// korunur).
  static const double partiMiktariEnCokKg = 10000;

  /// Parti miktarının (kg) ve kullanıcının yazdığı pigment miktarının en çok
  /// ondalık basamak sayısı (1 g çözünürlük, TASARIM 14.1).
  static const int miktarOndalikEnCok = 3;

  /// Reçete tarihinin en erken yılı (G-303; formdaki tarih seçiciyle aynı).
  static const int receteTarihiIlkYil = 2000;

  /// Reçete tarihi en geç bu yıldan bu kadar yıl sonrası olabilir (G-303).
  static const int receteTarihiIleriYil = 5;
}

/// Serbest metinden görünmez ve yön değiştiren karakterleri siler (G-301):
/// C0/C1 denetim karakterleri, DEL, sıfır genişlikli karakterler
/// (U+200B–U+200D, U+2060, U+FEFF), yön işaretleri (U+061C, U+200E, U+200F)
/// ve yön gömme/yalıtma karakterleri (U+202A–U+202E, U+2066–U+2069).
///
/// [satirSonuKalsin] `true` ise (notlar) `\n` ve `\t` kalır. Kırpma
/// (`trim`) ve boşluk denetimi bu işlevden **sonra** yapılır.
String metinTemizle(String metin, {bool satirSonuKalsin = false}) =>
    metin.replaceAll(
      satirSonuKalsin ? _gorunmezKarakterlerSatirli : _gorunmezKarakterler,
      '',
    );

final RegExp _gorunmezKarakterler = RegExp(
  r'[\u0000-\u001F\u007F-\u009F\u061C\u200B-\u200F'
  r'\u202A-\u202E\u2060\u2066-\u2069\uFEFF]',
);

final RegExp _gorunmezKarakterlerSatirli = RegExp(
  r'[\u0000-\u0008\u000B-\u001F\u007F-\u009F\u061C'
  r'\u200B-\u200F\u202A-\u202E\u2060\u2066-\u2069\uFEFF]',
);

/// [metin]'i temizler ([metinTemizle]) ve kırpar; sonuç boşsa `null`.
String? bosIseNull(String? metin, {bool satirSonuKalsin = false}) {
  if (metin == null) return null;
  final temiz = metinTemizle(metin, satirSonuKalsin: satirSonuKalsin).trim();
  return temiz.isEmpty ? null : temiz;
}

/// Reçete tarihi (G-303): yıl 2000 ile bu yıl + 5 arasında olmalı. `null`
/// geçerlidir. [simdi] testler içindir.
String? receteTarihiDenetle(DateTime? tarih, {DateTime? simdi}) {
  if (tarih == null) return null;
  final ilk = GirdiSinirlari.receteTarihiIlkYil;
  final son =
      (simdi ?? DateTime.now()).year + GirdiSinirlari.receteTarihiIleriYil;
  if (tarih.year < ilk || tarih.year > son) {
    return Metinler.tarihSinirDisi(ilk, son);
  }
  return null;
}

/// Normalleştirilmiş kodda izinli karakterler: `A-Z 0-9 - _ .`
final RegExp kodDeseni = RegExp(r'^[A-Z0-9._-]+$');

/// Normalleştirilmiş kodu (`kodNormallestir` sonrası) denetler; hata
/// mesajı ya da `null`.
String? kodDenetle(String normalKod) {
  if (normalKod.isEmpty) return Metinler.kodBos;
  if (normalKod.runes.length > GirdiSinirlari.kodEnCok) {
    return Metinler.enCokKarakter(Metinler.kod, GirdiSinirlari.kodEnCok);
  }
  if (!kodDeseni.hasMatch(normalKod)) return Metinler.kodGecersiz;
  return null;
}

/// Kırpılmış adı denetler: boş olamaz, en çok [GirdiSinirlari.adEnCok].
String? adDenetle(String kirpilmisAd) {
  if (kirpilmisAd.isEmpty) return Metinler.adBos;
  return uzunlukDenetle(kirpilmisAd, Metinler.ad, GirdiSinirlari.adEnCok);
}

/// [metin] [sinir] kod noktasından uzunsa "`alan` en çok n karakter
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

/// Numune kalınlığı (mm): sonlu, 0 < kalınlık ≤ 50. `null` geçerlidir.
String? numuneKalinligiDenetle(double? mm) {
  if (mm == null) return null;
  // NaN karşılaştırmaları yanlıştır; `!(mm > 0)` NaN'ı da yakalar.
  if (!(mm > 0) || !mm.isFinite || mm > GirdiSinirlari.numuneKalinligiEnCok) {
    return Metinler.numuneKalinligiSinirDisi;
  }
  return null;
}

/// Pigment oranı (phr): sonlu, 0 < oran ≤ 1000.
String? oranPhrDenetle(double oran) {
  if (!(oran > 0) || !oran.isFinite || oran > GirdiSinirlari.oranPhrEnCok) {
    return Metinler.oranPhrSinirDisi;
  }
  return null;
}
