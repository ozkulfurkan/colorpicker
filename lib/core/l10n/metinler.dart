import 'package:renk_recetesi/core/foto/numune_bolgesi.dart';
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
  static const String ayarlar = 'Ayarlar';

  // Boş durumlar (iskelet sürümü)
  static const String recetelerBosBaslik = 'Henüz reçete yok';
  static const String recetelerBosAciklama =
      'İlk reçetenizi eklemek için “Yeni reçete”ye dokunun.';
  static const String pigmentlerBosBaslik = 'Henüz pigment yok';
  static const String pigmentlerBosAciklama =
      'İlk pigmentinizi eklemek için “Yeni pigment”e dokunun.';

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
      '“$kod” kodu başka bir kayıtta (arşivdekiler dahil) kullanılıyor. '
      'Lütfen başka bir kod girin.';
  static const String kayitBulunamadi = 'Kayıt bulunamadı.';
  static const String kodBos = 'Kod boş olamaz.';
  static const String adBos = 'Ad boş olamaz.';
  static const String kgFiyatiGecersiz = 'Kg fiyatı sıfırdan küçük olamaz.';

  // Fotoğraf hazırlama hataları (TASARIM 10.9)
  static const String dosyaCokBuyuk =
      "Dosya çok büyük. En çok 30 MB'lık bir fotoğraf seçin.";
  static const String dosyaTuruDesteklenmiyor =
      'Bu dosya türü desteklenmiyor. JPEG ya da PNG seçin.';
  static const String fotografAcilamadi =
      'Fotoğraf açılamadı. Başka bir fotoğraf seçin.';
  static const String fotografCokKucuk =
      'Fotoğraf çok küçük. Daha yüksek çözünürlüklü bir fotoğraf seçin.';
  static const String fotografHazirlanamadi =
      'Fotoğraf hazırlanamadı. Lütfen tekrar deneyin.';

  // Fotoğraf veri hataları (TASARIM 10.8; depo katmanı)
  static const String anaArsivlenemez =
      'Ana fotoğraf arşivlenemez. Önce başka bir fotoğrafı ana yapın.';
  static const String arsivliFotografAnaOlamaz =
      'Arşivlenen fotoğraf ana fotoğraf yapılamaz.';
  static const String fotografVerisiGecersiz =
      'Fotoğraf bilgileri geçersiz. Lütfen fotoğrafı yeniden ekleyin.';

  // Girdi sınırları (KARARLAR: kod, metin uzunlukları, fiyat, ısı)
  static const String kodGecersiz =
      'Kodda yalnız harf, rakam, “-”, “_” ve “.” olabilir; boşluk olamaz.';

  /// Ör. "Ad en çok 80 karakter olabilir."
  static String enCokKarakter(String alan, int sinir) =>
      '$alan en çok $sinir karakter olabilir.';
  static const String kgFiyatiSinirDisi =
      'Kg fiyatı 0 ile 1.000.000 TL/kg arasında olmalı.';
  static const String kgFiyatiOndalik =
      'Kg fiyatında en çok 2 ondalık basamak olabilir.';
  static const String isiDayanimiSinirDisi =
      'Isı dayanımı 0 ile 500 °C arasında olmalı.';

  // Reçete verisi (K2; KARARLAR v2 şeması)
  static const String renkAdi = 'Renk adı';
  static const String musteri = 'Müşteri';
  static const String renkAdiBos = 'Renk adı boş olamaz.';
  static const String numuneKalinligiSinirDisi =
      'Numune kalınlığı 0’dan büyük ve en çok 50 mm olmalı.';
  static const String oranPhrSinirDisi =
      'Pigment oranı 0’dan büyük ve en çok 1.000 phr olmalı.';
  static String kalemTekrar(String pigmentKod) => pigmentKod.isEmpty
      ? 'Aynı pigment reçetede iki kez var. Lütfen birini kaldırın.'
      : '“$pigmentKod” pigmenti reçetede iki kez var. '
          'Lütfen birini kaldırın.';
  static const String pigmentBulunamadi =
      'Seçilen pigment bulunamadı. Lütfen listeden yeniden seçin.';
  static String arsivliPigmentEklenemez(String kod) =>
      '“$kod” arşivde; yeni reçete kalemi olarak eklenemez.';
  static const String bazMalzemeBulunamadi =
      'Seçilen baz malzeme bulunamadı. Lütfen listeden yeniden seçin.';
  static String arsivliBazMalzemeSecilemez(String kod) =>
      '“$kod” baz malzemesi arşivde; reçetede seçilemez.';

  /// Gram listesinde 0,01 g altı değerler (B7).
  static const String gramCokAz = '< 0,01 g';

  // Pigment listesi ve arşiv (docs/TASARIM.md 7.1–7.3)
  static const String yeniPigment = 'Yeni pigment';
  static const String pigmentiDuzenle = 'Pigmenti düzenle';
  static const String stokta = 'Stokta';
  static const String stokYok = 'Yok';
  static const String stokVar = 'Stokta var';
  static const String stokKaydedilemedi =
      'Stok durumu kaydedilemedi. Lütfen tekrar deneyin.';
  static String arsivlenenPigmentler(int n) => 'Arşivlenen pigmentler ($n)';
  static const String pigmentArsiviBaslik = 'Pigment arşivi';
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
      satirEtiketi(kod, ad, altYazi, arsivde: arsivde);

  /// Liste satırı gövdesinin ekran okuyucu etiketi:
  /// `<kod>, <ad>, <alt yazı>[, arşivde]`; boş parça atlanır (TASARIM 7.7, 8.3).
  static String satirEtiketi(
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
  static const String tedarikci = 'Tedarikçi';
  static const String kgFiyati = 'Kg fiyatı';
  static const String isiDayanimi = 'Isı dayanımı';
  static const String notlar = 'Notlar';

  /// İsteğe bağlı alanların altındaki yardım metni (`helperText`).
  static const String istegeBagli = 'İsteğe bağlı';
  static const String kodOrnek = 'Örn. P001';
  static const String adOrnek = 'Örn. Ultramarin Mavi';
  static const String secin = 'Seçin';
  static const String tlKg = 'TL/kg';
  static const String santigrat = '°C';
  static const String renkAilesiSecin = 'Lütfen renk ailesi seçin.';
  static const String tipSecin = 'Lütfen tip seçin.';
  static const String fiyatGecersiz = 'Geçerli bir fiyat girin. Örn. 245,50';
  static const String sicaklikGecersiz = 'Geçerli bir sıcaklık girin. Örn. 220';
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
      'Kaydedilmemiş değişiklikleriniz kaybolacak.';
  static String arsivlendi(String kod) => '$kod arşivlendi.';
  static const String geriAl = 'Geri al';
  static const String pigmentArsivlenemedi =
      'Pigment arşivlenemedi. Lütfen tekrar deneyin.';
  static const String arsivdePigmentBilgi =
      'Bu pigment arşivde. Yeni reçetelerde seçilemez.';
  static const String arsivdenCikar = 'Arşivden çıkar';

  /// Kaydedilmemiş değişiklik varken "Arşivden çıkar" onayı (UI-203).
  static const String arsivdenCikarOnayBaslik =
      'Pigment arşivden çıkarılsın mı?';
  static String arsivdenCikarildi(String kod) => '$kod arşivden çıkarıldı.';
  static const String pigmentArsivdenCikarilamadi =
      'Pigment arşivden çıkarılamadı. Lütfen tekrar deneyin.';
  static const String pigmentBulunamadiBaslik = 'Pigment bulunamadı';
  static const String pigmentBulunamadiAciklama =
      'Bu adreste bir pigment yok. Pigmentler listesinden seçebilirsiniz.';
  static const String pigmentlereDon = 'Pigmentlere dön';

  /// Bulunamadı sayfasının AppBar başlığı (UI-106).
  static const String pigment = 'Pigment';

  // Ayarlar ve baz malzemeler (docs/TASARIM.md 8)
  static const String bazMalzemeler = 'Baz malzemeler';
  static const String bazMalzemelerAciklama =
      'TPR, PVC, TPU gibi ana hammaddeler';
  static const String yeniBazMalzeme = 'Yeni baz malzeme';
  static const String bazMalzemeyiDuzenle = 'Baz malzemeyi düzenle';
  static const String bazKodOrnek = 'Örn. PVC-MIK';
  static const String bazAdOrnek = 'Örn. PVC Mikrolayt';
  static const String bazMalzemelerBosBaslik = 'Henüz baz malzeme yok';
  static const String bazMalzemelerBosAciklama =
      'İlk baz malzemenizi eklemek için “Yeni baz malzeme”ye dokunun.';
  static const String listedeBazMalzemeYokBaslik = 'Listede baz malzeme yok';
  static const String listedeBazMalzemeYokAciklama =
      'Tüm baz malzemeleriniz arşivde. Yenisini ekleyebilir ya da arşivi '
      'açabilirsiniz.';
  static String arsivlenenBazMalzemeler(int n) =>
      'Arşivlenen baz malzemeler ($n)';
  static const String bazMalzemeArsiviBaslik = 'Baz malzeme arşivi';
  static String bazArsivBaglantiEtiketi(int n) =>
      'Arşivlenen baz malzemeler, $n baz malzeme';
  static const String bazArsivBosAciklama =
      'Arşivlediğiniz baz malzemeler burada listelenir.';
  static const String bazMalzemeKaydedilemedi =
      'Baz malzeme kaydedilemedi. Lütfen tekrar deneyin.';
  static const String bazArsivleAciklama =
      'Arşivlenen baz malzeme listede görünmez ve yeni reçetelerde '
      'seçilemez. Eski reçeteler değişmez.';
  static const String bazArsivleOnayBaslik = 'Baz malzeme arşivlensin mi?';
  static String bazArsivleOnayAciklama(String kod, String ad) =>
      '“$kod · $ad” Baz malzemeler listesinden kalkacak. İstediğiniz zaman '
      'arşivden çıkarabilirsiniz.';
  static const String bazMalzemeArsivlenemedi =
      'Baz malzeme arşivlenemedi. Lütfen tekrar deneyin.';
  static const String arsivdeBazMalzemeBilgi =
      'Bu baz malzeme arşivde. Yeni reçetelerde seçilemez.';
  static const String bazArsivdenCikarOnayBaslik =
      'Baz malzeme arşivden çıkarılsın mı?';
  static const String bazMalzemeArsivdenCikarilamadi =
      'Baz malzeme arşivden çıkarılamadı. Lütfen tekrar deneyin.';
  static const String bazMalzemeBulunamadiBaslik = 'Baz malzeme bulunamadı';
  static const String bazMalzemeBulunamadiAciklama =
      'Bu adreste bir baz malzeme yok. Baz malzemeler listesinden '
      'seçebilirsiniz.';
  static const String bazMalzemelereDon = 'Baz malzemelere dön';

  /// Baz malzeme bulunamadı sayfasının AppBar başlığı (UI-106).
  static const String bazMalzeme = 'Baz malzeme';

  // Reçete listesi ve arşivi (docs/TASARIM.md 9.2–9.4, 9.8)
  static const String yeniRecete = 'Yeni reçete';
  static const String receteyiDuzenle = 'Reçeteyi düzenle';

  /// Yükleniyor / bulunamadı sayfasının AppBar başlığı.
  static const String recete = 'Reçete';
  static String aramaSonucYok(String aranan) =>
      '“$aranan” ile eşleşen reçete bulunamadı.';
  static const String filtreSonucYok = 'Seçtiğiniz filtrelere uyan reçete yok.';
  static const String filtreleriTemizle = 'Filtreleri temizle';
  static const String filtreBaz = 'Baz malzeme';
  static String filtreBazSecili(String ad) => 'Baz: $ad';
  static const String filtreRenk = 'Renk ailesi';
  static String filtreRenkSecili(String ad) => 'Renk: $ad';
  static const String filtreYapilabilir = 'Şu an yapılabilir';
  static const String tumu = 'Tümü';
  static String filtreBazEtiketi(String deger) =>
      'Baz malzeme filtresi, $deger';
  static String filtreRenkEtiketi(String deger) =>
      'Renk ailesi filtresi, $deger';
  static const String filtreYapilabilirEtiketi = 'Şu an yapılabilir filtresi';

  /// Açılır çiplerin ekran okuyucu ipucu.
  static const String sec = 'Seç';
  static const String listedeReceteYokBaslik = 'Listede reçete yok';
  static const String listedeReceteYokAciklama =
      'Tüm reçeteleriniz arşivde. Yeni reçete ekleyebilir ya da arşivi '
      'açabilirsiniz.';
  static String arsivlenenReceteler(int n) => 'Arşivlenen reçeteler ($n)';
  static String receteArsivBaglantiEtiketi(int n) =>
      'Arşivlenen reçeteler, $n reçete';
  static const String receteArsiviBaslik = 'Reçete arşivi';
  static const String receteArsivBosAciklama =
      'Arşivlediğiniz reçeteler burada listelenir.';
  static String pigmentSayisi(int n) => '$n pigment';
  static const String pigmentEksik = 'Pigment eksik';

  /// Reçete satırının ekran okuyucu ipucu.
  static const String ac = 'Aç';
  static String renkAilesiEtiketi(String ad) => 'Renk ailesi: $ad';

  /// Reçete satırının ekran okuyucu etiketi (TASARIM 9.2, 9.7):
  /// `<renk adı>, <kod>, <baz>, <n> pigment[, <durum>][, pigment eksik][, arşivde]`.
  static String receteSatiriEtiketi({
    required String renkAdi,
    required String kod,
    required String baz,
    required int pigmentSayisi,
    String? durum,
    bool pigmentEksik = false,
    bool arsivde = false,
  }) =>
      [
        renkAdi,
        kod,
        baz,
        Metinler.pigmentSayisi(pigmentSayisi),
        if (durum != null && durum.isNotEmpty) durum,
        if (pigmentEksik) 'pigment eksik',
        if (arsivde) Metinler.arsivde,
      ].join(', ');

  // Reçete formu (docs/TASARIM.md 9.5, 9.8)
  static const String receteBulunamadiBaslik = 'Reçete bulunamadı';
  static const String receteBulunamadiAciklama =
      'Bu adreste bir reçete yok. Reçeteler listesinden seçebilirsiniz.';
  static const String recetelereDon = 'Reçetelere dön';
  static const String durum = 'Durum';
  static const String tarih = 'Tarih';
  static const String numuneKalinligi = 'Numune kalınlığı';
  static const String receteKodOrnek = 'Örn. R001';
  static const String renkAdiOrnek = 'Örn. Lacivert Mat';
  static const String mm = 'mm';
  static const String phr = 'phr';
  static const String bazYokYardim =
      'Önce Ayarlar > Baz malzemeler bölümünden baz malzeme ekleyin.';
  static String arsivdeEki(String ad) => '$ad (arşivde)';
  static const String tarihiTemizle = 'Tarihi temizle';
  static const String tarihSec = 'Tarih seç';

  /// Tarih alanının ekran okuyucu etiketi: "Tarih, 06.12.2026" / "Tarih, boş".
  static String tarihEtiketi(String? tarih) =>
      'Tarih, ${tarih == null || tarih.isEmpty ? 'boş' : tarih}';

  /// Depo katmanındaki tarih aralığı hatası (G-303).
  static String tarihSinirDisi(int ilkYil, int sonYil) =>
      'Tarih $ilkYil ile $sonYil yılları arasında olmalı.';

  /// Kalem kartındaki oran alanının ekran okuyucu etiketi (TASARIM 9.7).
  static const String oranEtiketi = 'Oran, phr';
  static const String pigmentlerBaslik = 'Pigmentler';
  static const String digerBilgiler = 'Diğer bilgiler';
  static const String pigmentEkle = 'Pigment ekle';
  static const String pigmentSecin = 'Pigment seçin';
  static const String pigmentAra = 'Pigment ara';
  static const String recetedeVar = 'Reçetede var';
  static const String stoktaYok = 'Stokta yok';
  static const String kalemArsivNotu =
      'Arşivde. Kaldırırsanız yeniden eklenemez.';
  static const String oran = 'Oran';
  static const String kaldir = 'Kaldır';
  static String kalemiKaldirEtiketi(String kod) => '$kod kalemini kaldır';
  static String kaldirildi(String kod) => '$kod kaldırıldı.';
  static const String henuzPigmentYok = 'Henüz pigment eklenmedi.';
  static String formToplam(String phr, int n) =>
      'Toplam: $phr phr · $n pigment';

  /// Kalem kartının ekran okuyucu etiketi (TASARIM 9.7).
  static String kalemKartiEtiketi(String kod, String ad, String? not) =>
      'Pigment: $kod $ad${not == null ? '' : ', $not'}';

  /// Pigment seçim listesinde pasif öğenin ekran okuyucu etiketi.
  static String recetedeVarEtiketi(String kod, String ad) =>
      '$kod $ad, reçetede var';
  static const String secilebilirPigmentYokBaslik = 'Seçilebilecek pigment yok';
  static const String secilebilirPigmentYokAciklama =
      'Pigmentler sekmesinden pigment ekleyebilirsiniz.';
  static String pigmentAramaSonucYok(String aranan) =>
      '“$aranan” ile eşleşen pigment yok.';
  static const String bazMalzemeSecin = 'Lütfen baz malzeme seçin.';
  static const String oranBos = 'Lütfen oranı girin.';
  static const String oranGecersiz = 'Geçerli bir oran girin. Örn. 1,25';
  static const String oranSifirdanBuyuk = 'Oran sıfırdan büyük olmalı.';
  static const String oranOndalik = 'En çok 3 ondalık basamak girin.';
  static const String oranCokBuyuk = 'Oran en çok 1000 phr olabilir.';
  static const String kalinlikGecersiz = 'Geçerli bir kalınlık girin. Örn. 2,5';
  static const String kalinlikAralik = 'Kalınlık 0 ile 50 mm arasında olmalı.';
  static const String kalinlikOndalik = 'En çok 2 ondalık basamak girin.';

  /// TASARIM 9.8'deki `kalemTekrar`; o ad depo hatasının metninde kullanılıyor.
  static const String kalemTekrarFormu =
      'Aynı pigment reçetede iki kez olamaz. Lütfen tekrarı kaldırın.';
  static String kalemArsivli(String kod) =>
      '$kod arşivlendiği için eklenemez. Lütfen kalemi kaldırın.';
  static const String receteKaydedilemedi =
      'Reçete kaydedilemedi. Lütfen tekrar deneyin.';

  // Reçete detay (docs/TASARIM.md 9.6, 9.8)
  static const String duzenleButonu = 'Düzenle';
  static const String renkAilesiRengiNotu =
      'Renk ailesi rengi, gerçek numune rengi değil.';

  /// Detay renk kutusunda "renk yok" biçiminin yazısı (TASARIM 4.1).
  static const String renkBilgisiYok = 'Renk bilgisi yok';
  static const String yapilabilirBaslik = 'Şu an yapılabilir';
  static const String yapilabilirAciklama = 'Tüm pigmentler stokta.';
  static const String yapilamazBaslik = 'Şu an yapılamaz';
  static String eksikStokta(String kod, String ad) => '$kod · $ad: stokta yok';
  static String eksikArsivde(String kod, String ad) => '$kod · $ad: arşivde';
  static const String kalemYokBaslik = 'Pigment eklenmemiş';
  static const String kalemYokAciklama =
      'Yapılabilmesi için en az bir pigment gerekir.';
  static const String bazMiktari = 'Baz malzeme miktarı';
  static const String bazMiktariOrnek = 'Örn. 1000';
  static const String bazMiktariYardim = 'Gramları görmek için girin.';
  static const String miktarGecersiz = 'Geçerli bir miktar girin. Örn. 1000';
  static const String miktarSifirdanBuyuk = 'Miktar sıfırdan büyük olmalı.';
  static const String miktarCokBuyuk = 'Miktar en çok 1000000 g olabilir.';
  static const String gram = 'g';

  /// Detay kalem satırındaki arşiv notu ("Stokta yok"un karşılığı).
  static const String kalemArsivde = 'Arşivde';

  /// "< 0,01 g" ([gramCokAz]) ekran okuyucuda.
  static const String gramAzEtiketi = '0,01 gramdan az';
  static String toplamPigment(int n) => 'Toplam pigment ($n)';
  static const String toplamKarisim = 'Toplam karışım';

  /// "Toplam karışım" satırının ekran okuyucu etiketi:
  /// "Toplam karışım, 1037500,00 gram" (UI-304).
  static String toplamKarisimEtiketi(String gram) => '$toplamKarisim, $gram';
  static const String detayKalemYok = 'Bu reçetede pigment yok.';
  static const String detayKalemYokAciklama =
      'Pigment eklemek için “Düzenle”ye dokunun.';
  static const String bilgiler = 'Bilgiler';

  /// Detay kalem satırının ekran okuyucu etiketi (TASARIM 9.7):
  /// `<kod> <ad>[, <gram> gram], <phr> phr[, <not>]`.
  static String detayKalemEtiketi(
    String kod,
    String ad, {
    String? gram,
    required String phr,
    String? not,
  }) =>
      [
        '$kod $ad',
        if (gram != null) gram,
        '$phr phr',
        if (not != null) not,
      ].join(', ');

  /// Toplam satırının ekran okuyucu etiketi (TASARIM 9.7).
  static String toplamSatiriEtiketi(int n,
          {String? gram, required String phr}) =>
      [
        'Toplam pigment',
        pigmentSayisi(n),
        if (gram != null) gram,
        '$phr phr',
      ].join(', ');
  static const String receteArsivleAciklama =
      'Arşivlenen reçete listede görünmez. Pigmentleri ve bilgileri değişmez.';
  static const String receteArsivleOnayBaslik = 'Reçete arşivlensin mi?';
  static String receteArsivleOnayAciklama(String kod, String renkAdi) =>
      '“$kod · $renkAdi” Reçeteler listesinden kalkacak. İstediğiniz zaman '
      'arşivden çıkarabilirsiniz.';
  static const String receteArsivlenemedi =
      'Reçete arşivlenemedi. Lütfen tekrar deneyin.';
  static const String arsivdeReceteBilgi =
      'Bu reçete arşivde. Reçeteler listesinde görünmez.';
  static const String receteArsivdenCikarilamadi =
      'Reçete arşivden çıkarılamadı. Lütfen tekrar deneyin.';

  // Fotoğraf ve Foto L*a*b* (TASARIM 10.11)
  static String fotograflar(int n) => 'Fotoğraflar ($n)';

  /// Liste gelmeden (yüklenirken ya da hatada) sayısız başlık.
  static const String fotograflarBaslik = 'Fotoğraflar';
  static const String fotograflarYuklenemedi = 'Fotoğraflar yüklenemedi.';
  static const String fotografYok = 'Henüz fotoğraf yok.';
  static const String fotografEkle = 'Fotoğraf ekle';
  static const String fotografIpucu =
      'İpucu: beyaz tonlu numuneyi gri, diğerlerini beyaz zemin üzerinde '
      'çekin. Her çekimde aynı zemin malzemesini ve aynı ışığı kullanın; '
      'flaş kullanmayın.';
  static const String anaRozet = 'Ana';
  static const String kameraIleCek = 'Kamera ile çek';
  static const String galeridenSec = 'Galeriden seç';
  static const String fotografHazirlaniyor = 'Fotoğraf hazırlanıyor';
  static String adim(int n, int toplam) => 'Adım $n / $toplam';
  static const String adimBolgeBaslik = 'Numune bölgesini seçin';
  static const String adimBolgeTalimat =
      'Kutuyu numunenin düz ve gölgesiz bir yerine taşıyın.';
  static const String adimZeminBaslik = 'Zemine dokunun';
  static const String adimZeminTalimat =
      'Zemin türünü seçin, sonra numuneden uzakta boş zemine dokunun.';
  static const String zeminTuru = 'Zemin türü';
  static const String beyazZemin = 'Beyaz zemin';
  static const String griZemin = 'Gri zemin';
  static const String zeminIpucu =
      'Beyaz tonlu numuneler gri zeminde, diğerleri beyaz zeminde çekilir.';
  static const String adimSonucBaslik = 'Sonucu kontrol edin';
  static const String devam = 'Devam';
  static const String kutuBoyutu = 'Kutu boyutu';
  static const String kucuk = 'Küçük';
  static const String orta = 'Orta';
  static const String buyuk = 'Büyük';
  static const String secilenBolgeRengi = 'Seçilen bölgenin rengi';
  static const String duzeltmedenOnce = '(düzeltmeden önce)';
  static const String secilenZemin = 'Seçilen zemin';

  /// Fotoğraftaki zemin işaretinin yanındaki etiket.
  static const String zeminEtiket = 'Zemin';
  static const String bolgeCokParlak =
      'Bu bölge çok parlak. Parlamayan bir yer seçin ya da yeniden çekin.';
  static const String bolgeKarisik =
      'Bölgede farklı renkler var. Düz bir alan seçin.';
  static const String zeminCokParlak =
      'Zemin çok parlak. Parlamayan bir yere dokunun ya da ışığı azaltıp '
      'yeniden çekin.';
  static const String zeminCokKoyu =
      'Zemin, seçtiğiniz türe göre çok koyu. Zemin türünü kontrol edin ya da '
      'gölgesiz bir yere dokunun.';
  static const String zeminUyumsuz =
      'Dokunduğunuz yer seçtiğiniz zemine benzemiyor. Boş zemine dokunun ya '
      'da zemin türünü kontrol edin.';
  static const String referansYok = 'Referans yok';
  static const String dugmelerleTasi = 'Düğmelerle taşı';
  static const String dugmeleriGizle = 'Düğmeleri gizle';
  static const String yukari = 'Yukarı';
  static const String asagi = 'Aşağı';
  static const String sola = 'Sola';
  static const String saga = 'Sağa';
  static const String yukariTasi = 'Yukarı taşı';
  static const String asagiTasi = 'Aşağı taşı';
  static const String solaTasi = 'Sola taşı';
  static const String sagaTasi = 'Sağa taşı';
  static String bolgeEtiketi(int x, int y, String boyut) =>
      'Numune bölgesi. Yatayda yüzde $x, dikeyde yüzde $y. Boyut $boyut.';
  static String zeminNoktaEtiketi(int x, int y) =>
      'Zemin noktası, yatayda yüzde $x, dikeyde yüzde $y';
  static const String zeminNoktaKonulmadi = 'Zemin noktası, konulmadı';
  static const String fotoLabBaslik = 'Foto L*a*b* (yaklaşık)';

  /// "L* 42,1 · a* 3,2 · b* −28,0" (sayılar biçimlenmiş verilir).
  static String fotoLabDeger(String l, String a, String b) =>
      'L* $l · a* $a · b* $b';

  /// Ekran okuyucu: "−" "eksi" okunsun.
  static String fotoLabEtiketi(String l, String a, String b) {
    String oku(String s) => s.replaceAll('\u2212', 'eksi ');
    return 'Foto L*a*b* yaklaşık: L yıldız ${oku(l)}; a yıldız ${oku(a)}; '
        'b yıldız ${oku(b)}';
  }

  static const String beyazZemineGoreDuzeltildi =
      'Beyaz zemine göre düzeltildi';
  static const String griZemineGoreDuzeltildi = 'Gri zemine göre düzeltildi';
  static const String referansKartiylaDuzeltildi =
      'Referans kartıyla düzeltildi';
  static const String duzeltmesiz = 'Düzeltmesiz';

  /// Kayıtlı düzeltme bilgisi çözülemedi (B-503).
  static const String duzeltmeOkunamadi = 'Düzeltme bilgisi okunamadı';
  static const String duzeltmesizUyari =
      'Zemin referansı kullanılmadı; renk daha az güvenilir.';
  static const String anaFotografYap = 'Ana fotoğraf yap';
  static const String anaFotograf = 'Ana fotoğraf';
  static const String ilkFotografAna = 'Bu, reçetenin ana fotoğrafı olacak.';
  static const String fotoCihazNotu =
      'Değerler fotoğraftan hesaplanır; cihaz ölçümünün yerini tutmaz.';
  static const String fotografEklendi = 'Fotoğraf eklendi.';
  static const String fotografKaydedilemedi =
      'Fotoğraf kaydedilemedi. Lütfen tekrar deneyin.';
  static const String fotografCikBaslik = 'Fotoğraf eklenmeden çıkılsın mı?';
  static const String fotografCikAciklama =
      'Seçtiğiniz fotoğraf ve bölge kaydedilmeyecek.';
  static const String fotografBaslik = 'Fotoğraf';
  static const String cekimTarihi = 'Çekim tarihi';
  static const String anaFotografDegisti = 'Ana fotoğraf değişti.';
  static const String anaFotografDegistirilemedi =
      'Ana fotoğraf değiştirilemedi. Lütfen tekrar deneyin.';
  static const String fotografArsivle = 'Fotoğrafı arşivle';
  static const String fotografArsivleAciklama =
      'Arşivlenen fotoğraf reçetede görünmez. Rengi ve dosyası silinmez.';
  static const String fotografArsivlendi = 'Fotoğraf arşivlendi.';

  /// Arşivli fotoğraf adresi açılınca (UI-402).
  static const String fotografArsivdeBilgi =
      'Bu fotoğraf arşivde. Reçetede görünmez ve ana fotoğraf yapılamaz.';
  static const String fotografArsivlenemedi =
      'Fotoğraf arşivlenemedi. Lütfen tekrar deneyin.';
  static const String fotografArsivdenCikarilamadi =
      'Fotoğraf geri alınamadı. Lütfen tekrar deneyin.';
  static const String kameraIzniBaslik = 'Kamera izni gerekli';
  static const String kameraIzniAciklama =
      "Fotoğraf çekmek için Ayarlar'dan Renk Reçetesi'ne kamera izni verin. "
      'İsterseniz galeriden de seçebilirsiniz.';

  /// Fotoğraflar izni reddedildi (iOS, G-404; olağan durumda oluşmaz).
  static const String galeriIzniBaslik = 'Fotoğraf izni gerekli';
  static const String galeriIzniAciklama =
      "Galeriden seçmek için Ayarlar'dan Renk Reçetesi'ne fotoğraflara erişim "
      'izni verin.';
  static const String ayarlariAc = 'Ayarları aç';
  static const String fotografGosterilemiyor = 'Fotoğraf gösterilemiyor.';
  static const String fotografBulunamadiBaslik = 'Fotoğraf bulunamadı';
  static const String fotografBulunamadiAciklama =
      'Bu adreste bir fotoğraf yok.';
  static const String receteyeDon = 'Reçeteye dön';
  static String fotografOgeEtiketi(int sira, String tarih,
          {required bool ana}) =>
      'Fotoğraf $sira, $tarih${ana ? ', ana fotoğraf' : ''}';
  static const String numuneFotografiEtiketi =
      'Numune fotoğrafı, işaretli bölgeyle';
  static String kutuBoyutuAdi(KutuBoyutu boyut) => switch (boyut) {
        KutuBoyutu.kucuk => kucuk,
        KutuBoyutu.orta => orta,
        KutuBoyutu.buyuk => buyuk,
      };

  // Renk bul (K4, TASARIM 11): elle L*a*b* girişi ve yakınlık bantları.
  /// "L* değerini girin." (a*, b* aynı kalıp).
  static String labDegerGirin(String ad) => '$ad değerini girin.';
  static const String labSayiGecersiz = 'Geçerli bir sayı girin. Örn. 42,5';
  static const String labLAralik = 'L* 0 ile 100 arasında olmalı.';

  /// "a* −128 ile 127 arasında olmalı." (b* aynı kalıp).
  static String labAbAralik(String ad) =>
      '$ad \u2212128 ile 127 arasında olmalı.';
  static const String labOndalik = 'En çok 2 ondalık basamak girin.';
  static const String yakinlikCokYakin = 'Çok yakın';
  static const String yakinlikYakin = 'Yakın';
  static const String yakinlikFarkEdilir = 'Fark edilir';
  static const String yakinlikUzak = 'Uzak';

  // Renk bul ekranları (TASARIM 11.1–11.7)
  static const String renkBulSoru = 'Aradığınız rengi nasıl vereceksiniz?';
  static const String fotograftan = 'Fotoğraftan';
  static const String fotograftanAciklama =
      'Numunenin fotoğrafını çekin ya da seçin; rengi fotoğraftan ölçün.';
  static const String labGir = 'L*a*b* gir';
  static const String labGirAciklama = 'Bildiğiniz L*a*b* değerini yazın.';
  static String renkBulKarsilastirmaSayisi(int n) =>
      'Arşivdeki $n fotoğraflı reçeteyle karşılaştırılır. Sonuç yaklaşıktır.';
  static const String fotografliReceteYokBaslik = 'Fotoğraflı reçete yok';
  static const String fotografliReceteYokAciklama =
      'Renk bulmak için önce reçetelerinize fotoğraf ekleyin.';
  static const String recetelereGit = 'Reçetelere git';
  static const String sonArama = 'Son arama';
  static const String labGirTalimat = 'Aradığınız rengin değerlerini yazın.';
  static const String labL = 'L*';
  static const String labA = 'a*';
  static const String labB = 'b*';
  static const String labLAraligi = '0 ile 100 arası';
  static const String labAbAraligi = '−128 ile 127 arası';
  static const String onizleme = 'Önizleme';
  static const String labOnizlemeNotu = 'Ekranda yaklaşık gösterilir.';
  static const String labEkrandaGosterilemez =
      'Bu renk ekranda tam gösterilemiyor.';
  static const String labKarsilastirmaNotu =
      'Fotoğraftan çıkan değerlerle karşılaştırılır; sonuç yaklaşıktır.';
  static const String renkBulButon = 'Renk bul';
  static const String hesaplaniyor = 'Hesaplanıyor';
  static const String fotograftanRenkBul = 'Fotoğraftan renk bul';
  static const String sonuclar = 'Sonuçlar';
  static const String yeniArama = 'Yeni arama';
  static const String aradiginizRenk = 'Aradığınız renk';
  static const String kaynakFotograf = 'Fotoğraftan · Foto L*a*b* (yaklaşık)';
  static const String kaynakElle = 'Girdiğiniz L*a*b*';
  static const String hedefDuzeltmesizUyari =
      'Zemin referansı kullanılmadı; sonuçlar daha az güvenilir.';
  static const String yaklasikBaslik = 'Sonuçlar yaklaşıktır.';
  static const String yaklasikGovde =
      'Fotoğraftan hesaplanan değerler karşılaştırılır; cihaz ölçümünün '
      'yerini tutmaz.';
  static String enYakinReceteler(int n) => 'En yakın $n reçete';
  static const String yakinReceteYok =
      'Arşivde bu renge yakın bir reçete yok. En yakınlar aşağıda.';

  /// "ΔE 1,4" ([d] biçimlenmiş verilir: 1 ondalık, virgül).
  static String deltaE(String d) => 'ΔE $d';

  /// Ekran okuyucu: "delta E 1,4".
  static String deltaEEtiketi(String d) => 'delta E $d';
  static const String pigmentYok = 'Pigment yok';
  static const String duzeltmeFarkli = 'Düzeltme farklı';
  static String fotografsizKarsilastirilmadi(int n) =>
      '$n reçetenin fotoğrafı olmadığı için karşılaştırılmadı.';
  static String duzeltmeOkunamadiKarsilastirilmadi(int n) =>
      '$n reçetenin düzeltme bilgisi okunamadığı için karşılaştırılmadı.';
  static const String sonucKalmadi =
      'Karşılaştırılabilecek fotoğraflı reçete kalmadı.';

  /// Sonuç satırının ekran okuyucu etiketi (TASARIM 11.6).
  static String sonucSatiriEtiketi({
    required int sira,
    required String renkAdi,
    required String kod,
    required String baz,
    required String deltaE,
    required String yakinlik,
    required String yapilabilirlik,
    required bool duzeltmeFarkli,
  }) =>
      '$sira. $renkAdi, $kod, $baz, ${deltaEEtiketi(deltaE)}, $yakinlik, '
      '${yapilabilirlik.toLowerCase()}'
      '${duzeltmeFarkli ? ', düzeltme farklı' : ''}';

  /// "Son arama, `değer etiketi`".
  static String sonAramaEtiketi(String deger) => '$sonArama, $deger';

  /// Elle girilen değerin ekran okuyucu etiketi ("eksi" okunur).
  static String labEtiketi(String l, String a, String b) {
    String oku(String s) => s.replaceAll('−', 'eksi ');
    return 'L yıldız ${oku(l)}; a yıldız ${oku(a)}; b yıldız ${oku(b)}';
  }

  // Reçete öner (K4½, TASARIM 12.1–12.7)
  static const String buRengeReceteOner = 'Bu renge reçete öner';
  static const String oneriGirisAciklama =
      'Arşivdeki reçetelerden deneysel bir başlangıç reçetesi hesaplar.';

  /// Giriş butonunun ekran okuyucu ipucu (TASARIM 12.6).
  static const String oneriGirisIpucu = 'Deneysel başlangıç reçetesi hesaplar';
  static const String oneriBazSoru = 'Hangi baz malzeme için?';
  static const String oneriBazAciklama =
      'Öneri yalnız aynı bazdaki fotoğraflı reçetelerden hesaplanır.';
  static String fotografliReceteSayisi(int n) =>
      n == 0 ? 'Fotoğraflı reçete yok' : '$n fotoğraflı reçete';
  static const String enAzIkiGerekir = 'en az 2 gerekir';

  /// Baz öğesinin alt yazısı: "14 fotoğraflı reçete" ya da (pasifse)
  /// "1 fotoğraflı reçete · en az 2 gerekir".
  static String oneriBazAltYazi(int n, {required bool etkin}) => etkin
      ? fotografliReceteSayisi(n)
      : '${fotografliReceteSayisi(n)} · $enAzIkiGerekir';

  /// Baz öğesinin ekran okuyucu etiketi (TASARIM 12.6).
  static String oneriBazEtiketi(String baz, int n, {required bool etkin}) =>
      '$baz, $n fotoğraflı reçete${etkin ? '' : ', $enAzIkiGerekir'}';
  static const String oneriHesapla = 'Öneri hesapla';
  static const String oneriHicBazUygunDegil =
      'Öneri için bir bazda en az 2 fotoğraflı reçete gerekir. '
      'Reçetelerinize fotoğraf ekledikçe öneri açılır.';
  static const String bazMalzemeYokBaslik = 'Baz malzeme yok';
  static const String bazMalzemeYokAciklama =
      'Ayarlar > Baz malzemeler bölümünden baz malzeme ekleyin.';
  static const String receteOnerisi = 'Reçete önerisi';
  static const String oneriDeneyselBaslik = 'Deneysel öneri.';
  static const String oneriDeneyselGovde = 'Laboratuvarda deneyip düzeltin.';
  static String oneriBazIcin(String baz) => '$baz için';
  static const String aradiginiz = 'Aradığınız';
  static const String tahmini = 'Tahmini';
  static String tahminiFark(String d, String yakinlik) =>
      'Tahmini fark: ΔE $d · $yakinlik';

  /// Renk karşılaştırmasının ekran okuyucu etiketi (TASARIM 12.6).
  static String renkKarsilastirmaEtiketi(String d, String yakinlik) =>
      'Aradığınız renk ve tahmini renk. Tahmini fark delta E $d, '
      '${yakinlik.toLowerCase()}.';
  static String guven(String duzey) => 'Güven: $duzey';

  /// "Güven orta. `açıklama`" (TASARIM 12.6).
  static String guvenEtiketi(String duzey, String aciklama) =>
      'Güven ${duzey.toLowerCase()}. $aciklama';
  static const String guvenIyi = 'İyi';
  static const String guvenOrta = 'Orta';
  static const String guvenDusuk = 'Düşük';
  static const String guvenIyiAciklama =
      'Aradığınız renk, kaynak reçetelerin renkleri arasında ve onlara yakın.';
  static const String guvenOrtaAciklama =
      'Kaynak reçeteler bu renge biraz uzak; deneme sonucu farklı çıkabilir.';
  static const String guvenDusukAciklama =
      'Kaynak reçeteler bu renge uzak; öneri yalnız kaba bir başlangıçtır.';
  static const String oneriHedefDuzeltmesiz =
      'Aradığınız renk zemine göre düzeltilmedi; öneri daha az güvenilir.';
  static const String disDegerBaslik = 'Dış değer';
  static const String disDegerGovde =
      'Aradığınız renk, kaynak reçetelerin renk aralığının dışında. '
      'Öneri kaba bir başlangıçtır.';
  static const String onerilenPigmentler = 'Önerilen pigmentler';
  static const String arsivdeAktarilmaz = 'Arşivde · reçeteye aktarılmaz';

  /// Önerilen kalem satırının ekran okuyucu etiketi (TASARIM 12.6).
  static String oneriKalemEtiketi(
    String kod,
    String ad,
    String phr, {
    bool stoktaYok = false,
    bool arsivde = false,
  }) =>
      '$kod $ad, $phr phr'
      '${arsivde ? ', arşivde, reçeteye aktarılmaz' : stoktaYok ? ', stokta yok' : ''}';
  static const String oneriArsivliNot =
      'Arşivdeki pigmentler kaydederken reçeteye eklenmez; yerine başka '
      'pigment seçmeniz gerekebilir.';
  static const String kaynakReceteler = 'Kaynak reçeteler';
  static const String kaynakRecetelerAciklama =
      'Öneri bu reçetelerin karışımıdır.';

  /// Kaynak yüzdesi ([p] tam sayı, `yuzdeleriDagit` ile; yalnız ağırlığı
  /// 0'dan büyük kaynaklar gösterilir): "%45"; 0 → "< %1".
  static String yuzde(int p) => p == 0 ? '< %1' : '%$p';

  /// Ekran okuyucu: "yüzde 45", "yüzde birden az".
  static String yuzdeEtiketi(int p) => p == 0 ? 'yüzde birden az' : 'yüzde $p';

  /// Kaynak satırının ekran okuyucu etiketi (TASARIM 12.6).
  static String kaynakSatiriEtiketi(
    String renkAdi,
    String kod,
    int yuzdeDegeri,
    String deltaE,
  ) =>
      '$renkAdi, $kod, ${yuzdeEtiketi(yuzdeDegeri)}, ${deltaEEtiketi(deltaE)}';
  static const String receteOlarakKaydet = 'Reçete olarak kaydet';
  static const String hesaplaniyorUc = 'Hesaplanıyor…';
  static const String oneriHesaplanamadi =
      'Öneri hesaplanamadı. Lütfen tekrar deneyin.';
  static const String oneriYetersizBaslik = 'Öneri için yeterli veri yok';
  static String oneriYetersizAciklama(String baz) =>
      '$baz bazında en az 2 fotoğraflı reçete gerekir. Bu bazdaki reçetelere '
      'zemin referanslı fotoğraf ekledikçe öneri yapılabilir.';
  static const String sonuclaraDon = 'Sonuçlara dön';
  static const String oneriFormBilgi =
      'Önerilen değerlerle dolduruldu. Kod ve renk adını girin; kaydetmeden '
      'önce oranları değiştirebilirsiniz.';

  /// Önerili formun notları (TASARIM 12.4); sayılar biçimlenmiş verilir.
  /// [hedefKaynak] "fotoğraftan, beyaz zemine göre düzeltildi" ya da
  /// "elle girildi"; [kaynaklar] "R014 %45"; [arsivliler] "P007 0,2 phr".
  static String oneriNotu({
    required String tarih,
    required String hedefLab,
    required String hedefKaynak,
    required String tahminiLab,
    required String deltaE,
    required String guvenDuzeyi,
    required bool disDeger,
    required List<String> kaynaklar,
    required List<String> arsivliler,
  }) =>
      [
        'Deneysel öneri (Renk bul, $tarih).',
        'Hedef: $hedefLab ($hedefKaynak)',
        'Tahmini: $tahminiLab · ΔE $deltaE · ${guven(guvenDuzeyi)}'
            '${disDeger ? ' · $disDegerBaslik' : ''}',
        'Kaynaklar: ${kaynaklar.join(', ')}',
        if (arsivliler.isNotEmpty)
          'Arşivli olduğu için eklenmedi: ${arsivliler.join(', ')}',
      ].join('\n');
  static const String hedefElleGirildi = 'elle girildi';
  static const String hedefFotograftan = 'fotoğraftan';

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

  static String receteDurumuAdi(ReceteDurumu durum) => switch (durum) {
        ReceteDurumu.onayli => 'Onaylı',
        ReceteDurumu.deneme => 'Deneme',
        ReceteDurumu.iptal => 'İptal',
      };

  static String bazMalzemeTipiAdi(BazMalzemeTipi tip) => switch (tip) {
        BazMalzemeTipi.tpr => 'TPR',
        BazMalzemeTipi.pvc_mikrolayt => 'PVC Mikrolayt',
        BazMalzemeTipi.pvc_airblow => 'PVC Airblow',
        BazMalzemeTipi.tpu => 'TPU',
        BazMalzemeTipi.diger => 'Diğer',
      };
}
