/// Uygulamanın yolları (go_router).
abstract final class Yollar {
  static const String kok = '/';

  /// Giriş ekranı (kök gezginde, alt menüsüz; TASARIM 15.1).
  static const String giris = '/giris';
  static const String receteler = '/receteler';
  static const String pigmentler = '/pigmentler';
  static const String renkBul = '/renk-bul';

  /// Renk bul: elle L*a*b* girişi (sekme dalında; TASARIM 11.2).
  static const String renkBulLab = '/renk-bul/lab';

  /// Renk bul: fotoğraftan ölçüm sihirbazı (kök gezginde; TASARIM 11.3).
  static const String renkBulFotograf = '/renk-bul/fotograf';

  /// Renk bul: sonuçlar (sekme dalında; TASARIM 11.4).
  static const String renkBulSonuc = '/renk-bul/sonuc';

  /// Sonuçlardan açılan reçete detayı (Renk bul sekmesinde; geri sonuçlara).
  static String renkBulReceteDetay(String id) => ReceteKonumu.renkBul.detay(id);

  /// Renk bul: reçete önerisi (sekme dalında, Sonuçlar'ın altında; TASARIM
  /// 12.3). Hedef ve baz yalnız bellektedir. Sonuçlar'ın altında olduğu
  /// için geri ve "Sonuçlara dön" her durumda Sonuçlar'a gider (UI-2).
  static const String renkBulOneri = '/renk-bul/sonuc/oneri';

  /// Öneriden "Reçete olarak kaydet": önerili yeni reçete formu (kök
  /// gezginde; TASARIM 12.4).
  static const String renkBulOneriKaydet = '/renk-bul/sonuc/oneri/kaydet';

  /// Önerinin kaynak reçetesinin detayı (Renk bul sekmesinde; geri öneriye).
  static String renkBulOneriReceteDetay(String id) =>
      ReceteKonumu.oneri.detay(id);

  /// Renk formüle et (sekme dalında; TASARIM 18): giriş ve sonuç. Girdi
  /// yalnız bellektedir.
  static const String formul = '/renk-bul/formul';
  static const String formulSonuc = '/renk-bul/formul/sonuc';

  /// "Deneme olarak kaydet": önerilen gramlarla yeni reçete formu.
  static const String formulKaydet = '/renk-bul/formul/sonuc/kaydet';

  static const String modelDurumu = '/renk-bul/model-durumu';
  static String modelDurumuBaz(String bazId) =>
      '$modelDurumu?baz=${Uri.encodeQueryComponent(bazId)}';

  /// Bir hedefin sonraki denemesi: düzeltilmiş gramlarla reçete formu.
  static const String yeniDeneme = '/receteler/yeni-deneme';

  /// Arşivlenen reçeteler (Reçeteler sekmesinin dalında).
  static const String receteArsiv = '/receteler/arsiv';

  /// Yeni reçete formu (kök gezginde, alt menüsüz).
  static const String receteYeni = '/receteler/yeni';

  /// Hızlı giriş (TASARIM 17.5): aynı baz ve partiyle yeni reçete.
  static String receteYeniAyniBazla(String id) =>
      '$receteYeni?ayni=${Uri.encodeQueryComponent(id)}';

  /// Bütün bilgileri (kod, ölçüm, fotoğraf hariç) kopyalanan yeni reçete.
  static String receteYeniKopya(String id) =>
      '$receteYeni?kopya=${Uri.encodeQueryComponent(id)}';

  /// Eksikler listesi (TASARIM 17.6).
  static const String receteEksikler = '/receteler/eksikler';

  /// Reçete detayı (Reçeteler sekmesinin dalında).
  static String receteDetay(String id) => ReceteKonumu.receteler.detay(id);

  /// Reçete düzenleme formu (kök gezginde, alt menüsüz).
  static String receteDuzenle(String id) => ReceteKonumu.receteler.duzenle(id);

  /// Fotoğraf ekle sihirbazı (kök gezginde, alt menüsüz; TASARIM 10.3).
  static String fotografEkle(String receteId) =>
      ReceteKonumu.receteler.fotografEkle(receteId);

  /// Fotoğraf detayı (Reçeteler sekmesinin dalında; TASARIM 10.7).
  static String fotografDetay(String receteId, String fotografId) =>
      ReceteKonumu.receteler.fotografDetay(receteId, fotografId);

  /// Arşivlenen pigmentler (Pigmentler sekmesinin dalında).
  static const String pigmentArsiv = '/pigmentler/arsiv';

  /// Yeni pigment formu (kök gezginde, alt menüsüz).
  static const String pigmentYeni = '/pigmentler/yeni';

  /// Pigment düzenleme formu (kök gezginde, alt menüsüz).
  static String pigmentDuzenle(String id) =>
      '/pigmentler/${Uri.encodeComponent(id)}';

  /// Ayarlar (kök gezginde, alt menüsüz; TASARIM 8).
  static const String ayarlar = '/ayarlar';

  static const String bazMalzemeler = '/ayarlar/baz-malzemeler';
  static const String bazMalzemeArsiv = '/ayarlar/baz-malzemeler/arsiv';
  static const String bazMalzemeYeni = '/ayarlar/baz-malzemeler/yeni';

  /// İçe / dışa aktarma (kök gezginde, alt menüsüz; TASARIM 13).
  static const String iceAktar = '/ayarlar/ice-aktar';
  static const String disaAktar = '/ayarlar/disa-aktar';

  /// Yeni ölçümlerin varsayılan koşulları (TASARIM 17.4).
  static const String olcumKosullari = '/ayarlar/olcum-kosullari';

  /// Toplu fotoğraf (TASARIM 17.8).
  static const String topluFotograf = '/ayarlar/toplu-fotograf';

  /// Yerelden buluta taşıma (kök gezginde, yalnız yönetici; TASARIM 15.6).
  static const String bulutaTasi = '/ayarlar/buluta-tasi';

  static String bazMalzemeDuzenle(String id) =>
      '/ayarlar/baz-malzemeler/${Uri.encodeComponent(id)}';
}

/// Reçete detayının ve alt sayfalarının hangi sekmede açıldığı. Detay
/// Reçeteler sekmesinde (`/receteler/:id`) ya da Renk bul sonuçlarından
/// (`/renk-bul/sonuc/recete/:id`, TASARIM 11) ya da reçete önerisinden
/// (`/renk-bul/sonuc/oneri/recete/:id`, TASARIM 12) açılır; alt sayfalar
/// (düzenle, fotoğraf ekle, fotoğraf detayı) aynı sekmenin yolunda kalır,
/// böylece alt menüde doğru sekme seçili kalır ve geri doğru yere döner.
final class ReceteKonumu {
  const ReceteKonumu._(this.kok, this.ust);

  /// Reçeteler sekmesi.
  static const ReceteKonumu receteler =
      ReceteKonumu._('/receteler', Yollar.receteler);

  /// Renk bul sonuçları.
  static const ReceteKonumu renkBul =
      ReceteKonumu._('/renk-bul/sonuc/recete', Yollar.renkBulSonuc);

  /// Reçete önerisinin kaynak reçeteleri (TASARIM 12.3).
  static const ReceteKonumu oneri =
      ReceteKonumu._('/renk-bul/sonuc/oneri/recete', Yollar.renkBulOneri);

  /// Formülasyon sonucunun dayandığı reçeteler (TASARIM 18).
  static const ReceteKonumu formul =
      ReceteKonumu._('/renk-bul/formul/sonuc/recete', Yollar.formulSonuc);

  /// Detay yolunun öneki (`<kok>/:id`).
  final String kok;

  /// Detaydan geri (yığın boşsa) ve arşivlenince gidilen yol.
  final String ust;

  String detay(String id) => '$kok/${Uri.encodeComponent(id)}';

  String duzenle(String id) => '${detay(id)}/duzenle';

  /// Ölçüm ekle ya da ([olcumId] ile) düzenle (TASARIM 17.3).
  String olcum(String receteId, [String? olcumId]) => '${detay(receteId)}/olcum'
      '${olcumId == null ? '' : '/${Uri.encodeComponent(olcumId)}'}';

  /// Tutmayan denemeyi düzelt (TASARIM 19.2).
  String duzeltme(String receteId) => '${detay(receteId)}/duzeltme';

  String gecmis(String receteId) => '${detay(receteId)}/gecmis';

  String fotografEkle(String receteId) => '${detay(receteId)}/fotograf-ekle';

  String fotografDetay(String receteId, String fotografId) =>
      '${detay(receteId)}/fotograflar/${Uri.encodeComponent(fotografId)}';
}
