/// Uygulamadaki bütün arayüz metinleri (Türkçe, "siz" dili).
///
/// Ekranlarda metin doğrudan yazılmaz; buradan alınır.
abstract final class Metinler {
  // Uygulama
  static const String uygulamaAdi = 'Renk Reçetesi';

  // Alt menü ve ekran başlıkları
  static const String receteler = 'Reçeteler';
  static const String pigmentler = 'Pigmentler';
  static const String renkBul = 'Renk bul';

  // Boş durumlar (iskelet sürümü)
  static const String recetelerBosBaslik = 'Henüz reçete yok';
  static const String recetelerBosAciklama =
      'Eklediğiniz reçeteler burada listelenecek.';
  static const String pigmentlerBosBaslik = 'Henüz pigment yok';
  static const String pigmentlerBosAciklama =
      'Eklediğiniz pigmentler burada listelenecek.';
  static const String renkBulBosBaslik = 'Renk bul';
  static const String renkBulBosAciklama =
      'Bir fotoğraf ya da L*a*b* değeri girerek arşivdeki en yakın '
      'reçeteleri bulabileceksiniz.';

  // Hata durumu
  static const String hataBaslik = 'Bir sorun oluştu';
  static const String hataAciklama =
      'Bilgiler yüklenemedi. Lütfen tekrar deneyin.';
  static const String tekrarDene = 'Tekrar dene';

  // Yükleniyor
  static const String yukleniyor = 'Yükleniyor…';

  // Arama
  static const String receteAra = 'Reçete ara';
  static const String temizle = 'Temizle';
  static const String sonucYok = 'Sonuç yok';
}
