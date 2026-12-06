import 'package:renk_recetesi/core/veri/sabit_listeler.dart';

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
      'Fotoğraf ya da L*a*b* değeriyle en yakın reçeteleri '
      'bulabileceksiniz.';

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

  // Veri hataları
  static String kodZatenVar(String kod) =>
      '"$kod" kodu zaten kullanılıyor. Lütfen başka bir kod girin.';
  static const String kayitBulunamadi = 'Kayıt bulunamadı.';
  static const String kodBos = 'Kod boş olamaz.';
  static const String adBos = 'Ad boş olamaz.';
  static const String kgFiyatiGecersiz = 'Kg fiyatı sıfırdan küçük olamaz.';

  // Sabit listelerin görünen adları
  static String renkAilesiAdi(RenkAilesi aile) => switch (aile) {
        RenkAilesi.beyaz => 'Beyaz',
        RenkAilesi.siyah => 'Siyah',
        RenkAilesi.gri => 'Gri',
        RenkAilesi.kirmizi => 'Kırmızı',
        RenkAilesi.turuncu => 'Turuncu',
        RenkAilesi.sari => 'Sarı',
        RenkAilesi.yesil => 'Yeşil',
        RenkAilesi.mavi => 'Mavi',
        RenkAilesi.mor => 'Mor',
        RenkAilesi.pembe => 'Pembe',
        RenkAilesi.kahverengi => 'Kahverengi',
        RenkAilesi.bej => 'Bej',
        RenkAilesi.seffaf => 'Şeffaf',
        RenkAilesi.diger => 'Diğer',
      };

  static String pigmentTipiAdi(PigmentTipi tip) => switch (tip) {
        PigmentTipi.toz => 'Toz',
        PigmentTipi.masterbatch => 'Masterbatch',
        PigmentTipi.pasta => 'Pasta',
        PigmentTipi.boya => 'Boya',
      };

  static String bazMalzemeTipiAdi(BazMalzemeTipi tip) => switch (tip) {
        BazMalzemeTipi.tpr => 'TPR',
        BazMalzemeTipi.pvc_mikrolayt => 'PVC Mikrolayt',
        BazMalzemeTipi.pvc_airblow => 'PVC Airblow',
        BazMalzemeTipi.tpu => 'TPU',
        BazMalzemeTipi.diger => 'Diğer',
      };
}
