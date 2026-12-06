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
      'İlk pigmentinizi eklemek için “Yeni pigment”e dokunun.';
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
      '“$kod” kodu zaten kullanılıyor. Lütfen başka bir kod girin.';
  static const String kayitBulunamadi = 'Kayıt bulunamadı.';
  static const String kodBos = 'Kod boş olamaz.';
  static const String adBos = 'Ad boş olamaz.';
  static const String kgFiyatiGecersiz = 'Kg fiyatı sıfırdan küçük olamaz.';

  // Pigment listesi ve arşiv (docs/TASARIM.md 7.1–7.3)
  static const String yeniPigment = 'Yeni pigment';
  static const String pigmentiDuzenle = 'Pigmenti düzenle';
  static const String stokta = 'Stokta';
  static const String stokYok = 'Yok';
  static const String stokVar = 'Stokta var';
  static const String stokKaydedilemedi =
      'Stok durumu kaydedilemedi. Lütfen tekrar deneyin.';
  static String arsivlenenPigmentler(int n) => 'Arşivlenen pigmentler ($n)';
  static const String arsivlenenPigmentlerBaslik = 'Arşivlenen pigmentler';
  static String arsivBaglantiEtiketi(int n) =>
      'Arşivlenen pigmentler, $n pigment';
  static const String listedePigmentYokBaslik = 'Listede pigment yok';
  static const String listedePigmentYokAciklama =
      'Tüm pigmentleriniz arşivde. Yeni pigment ekleyebilir ya da arşivi '
      'açabilirsiniz.';
  static const String arsivBosBaslik = 'Arşiv boş';
  static const String arsivBosAciklama =
      'Arşivlediğiniz pigmentler burada listelenir.';
  static const String duzenle = 'Düzenle';
  static const String arsivde = 'arşivde';

  /// Pigment satırı gövdesinin ekran okuyucu etiketi (TASARIM 7.2, 7.7).
  static String pigmentSatiriEtiketi(
    String kod,
    String ad,
    String altYazi, {
    bool arsivde = false,
  }) =>
      [kod, ad, if (altYazi.isNotEmpty) altYazi, if (arsivde) Metinler.arsivde]
          .join(', ');

  /// Stok bölgesinin ekran okuyucu etiketi (TASARIM 7.2).
  static String stokEtiketi(String kod, String ad) => '$kod $ad stokta';

  // Pigment formu (docs/TASARIM.md 7.4–7.6)
  static const String kod = 'Kod';
  static const String ad = 'Ad';
  static const String renkAilesi = 'Renk ailesi';
  static const String tip = 'Tip';
  static const String tedarikciIstegeBagli = 'Tedarikçi (isteğe bağlı)';
  static const String kgFiyatiIstegeBagli = 'Kg fiyatı (isteğe bağlı)';
  static const String isiDayanimiIstegeBagli = 'Isı dayanımı (isteğe bağlı)';
  static const String notlarIstegeBagli = 'Notlar (isteğe bağlı)';
  static const String kodOrnek = 'Örn. P001';
  static const String adOrnek = 'Örn. Ultramarin Mavi';
  static const String secin = 'Seçin';
  static const String tlKg = 'TL/kg';
  static const String santigrat = '°C';
  static const String renkAilesiSecin = 'Lütfen renk ailesi seçin.';
  static const String tipSecin = 'Lütfen tip seçin.';
  static const String fiyatGecersiz = 'Geçerli bir fiyat girin. Örn. 245,50';
  static const String sicaklikGecersiz =
      'Geçerli bir sıcaklık girin. Örn. 220';
  static const String kaydet = 'Kaydet';
  static const String kaydediliyor = 'Kaydediliyor';
  static String eklendi(String kod) => '$kod eklendi.';
  static String kaydedildi(String kod) => '$kod kaydedildi.';
  static const String pigmentKaydedilemedi =
      'Pigment kaydedilemedi. Lütfen tekrar deneyin.';
  static const String kaydetmedenCikBaslik = 'Kaydetmeden çıkılsın mı?';
  static const String kaydetmedenCikAciklama =
      'Yaptığınız değişiklikler kaybolacak.';
  static const String vazgec = 'Vazgeç';
  static const String cik = 'Çık';
  static const String arsivle = 'Arşivle';
  static const String arsivleAciklama =
      'Arşivlenen pigment listede görünmez ve yeni reçetelerde seçilemez. '
      'Eski reçeteler değişmez.';
  static const String arsivleOnayBaslik = 'Pigment arşivlensin mi?';
  static String arsivleOnayAciklama(String kod, String ad) =>
      '“$kod · $ad” Pigmentler listesinden kalkacak. İstediğiniz zaman '
      'arşivden çıkarabilirsiniz.';
  static const String kaydedilmemisUyari =
      'Kaydedilmemiş değişiklikleriniz kaydedilmeyecek.';
  static String arsivlendi(String kod) => '$kod arşivlendi.';
  static const String geriAl = 'Geri al';
  static const String pigmentArsivlenemedi =
      'Pigment arşivlenemedi. Lütfen tekrar deneyin.';
  static const String arsivdePigmentBilgi =
      'Bu pigment arşivde. Yeni reçetelerde seçilemez.';
  static const String arsivdenCikar = 'Arşivden çıkar';
  static String arsivdenCikarildi(String kod) => '$kod arşivden çıkarıldı.';

  // TASARIM 7'de olmayan, yazılımcının eklediği metinler (grafiker onayına).
  static const String pigmentArsivdenCikarilamadi =
      'Pigment arşivden çıkarılamadı. Lütfen tekrar deneyin.';
  static const String pigmentBulunamadiBaslik = 'Pigment bulunamadı';
  static const String pigmentBulunamadiAciklama =
      'Bu adreste bir pigment yok. Pigmentler listesinden seçebilirsiniz.';
  static const String pigmentlereDon = 'Pigmentlere dön';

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
