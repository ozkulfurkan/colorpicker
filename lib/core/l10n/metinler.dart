import 'package:renk_recetesi/core/foto/numune_bolgesi.dart';
import 'package:renk_recetesi/core/renk/renk.dart' show Isik;
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/features/olcumler/veri/eksikler.dart';
import 'package:renk_recetesi/features/olcumler/veri/olcum.dart';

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
  static const String bazMiktariOrnek = 'Örn. 350';
  static const String bazMiktariYardim =
      'Pigment miktarlarını görmek için girin.';
  static const String miktarSifirdanBuyuk = 'Miktar sıfırdan büyük olmalı.';

  /// Detay kalem satırındaki arşiv notu ("Stokta yok"un karşılığı).
  static const String kalemArsivde = 'Arşivde';
  static String toplamPigment(int n) => 'Toplam pigment ($n)';
  static const String toplamKarisim = 'Toplam karışım';

  /// "Toplam karışım" satırının ekran okuyucu etiketi:
  /// "Toplam karışım, 351,562 kilogram" (UI-304, K6 14.7).
  static String toplamKarisimEtiketi(String gram) => '$toplamKarisim, $gram';
  static const String detayKalemYok = 'Bu reçetede pigment yok.';
  static const String detayKalemYokAciklama =
      'Pigment eklemek için “Düzenle”ye dokunun.';
  static const String bilgiler = 'Bilgiler';

  /// Detay kalem satırının ekran okuyucu etiketi (TASARIM 9.7, 14.7):
  /// `<kod> <ad>[, <miktar>], <phr>[, <not>]` ("P003 Mavi, 350 gram,
  /// 0,1 phr"). [phr] birimiyle verilir.
  static String detayKalemEtiketi(
    String kod,
    String ad, {
    String? miktar,
    required String phr,
    String? not,
  }) =>
      [
        '$kod $ad',
        if (miktar != null) miktar,
        phr,
        if (not != null) not,
      ].join(', ');

  /// Toplam satırının ekran okuyucu etiketi (TASARIM 9.7, 14.7). [phr]
  /// birimiyle verilir.
  static String toplamSatiriEtiketi(int n,
          {String? miktar, required String phr}) =>
      [
        'Toplam pigment',
        pigmentSayisi(n),
        if (miktar != null) miktar,
        phr,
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

  // İçe / dışa aktarma (K5; TASARIM 13.9)
  static const String iceAktar = 'İçe aktar';
  static const String iceAktarAciklama = 'CSV dosyasından kayıt ekleyin';
  static const String disaAktar = 'Dışa aktar';
  static const String disaAktarAciklama = 'Tüm kayıtların yedeğini alın';
  static const String iceAktarGiris =
      "Excel'de hazırladığınız CSV dosyalarından pigment ve reçete ekleyin.";
  static const String dosyalar = 'Dosyalar';
  static const String dosyaPigmentler = 'pigmentler.csv — Pigmentler';
  static const String dosyaReceteler = 'receteler.csv — Reçeteler';
  static const String dosyaRecetePigmentleri =
      'recete_pigmentleri.csv — Reçetelerdeki pigmentler ve oranları (phr)';
  static const String dosyaOlcumler =
      'olcumler.csv — Spektrofotometre ölçümleri';
  static const String dosyaSecimAciklama =
      'Birini, ikisini ya da üçünü birlikte seçebilirsiniz. '
      'Yedek ZIP dosyası da seçilebilir.';
  static const String sablonuIndir = 'Şablonu indir';
  static const String sablonHazirlanamadi =
      'Şablon hazırlanamadı. Lütfen tekrar deneyin.';
  static const String bilmenizGerekenler = 'Bilmeniz gerekenler';
  static const String iceAktarKuralKod =
      'Aynı kodlu kayıt uygulamada varsa değiştirilmez, atlanır.';
  static const String iceAktarKuralFoto =
      'Fotoğraflar bu dosyalarla gelmez; Ayarlar > Toplu fotoğraf ekle ile '
      'yükleyin.';
  static const String iceAktarKuralBaz =
      'Baz malzemeler uygulamada olmalı (Ayarlar > Baz malzemeler).';
  static const String dosyaSec = 'Dosya seç';
  static const String baskaDosyaSec = 'Başka dosya seç';
  static const String dosyalarOkunuyor = 'Dosyalar okunuyor…';
  static const String dosyaOkunamadiBaslik = 'Dosya okunamadı';
  static const String secilenDosyalar = 'Seçilen dosyalar';
  static String dosyaTurSatir(String tur, int n) => '$tur · $n satır';

  /// Dosya satırının ekran okuyucu etiketi (UI-5).
  static String dosyaSatiriEtiketi(String dosya, String tur, int n) =>
      '$dosya, $tur, $n satır';
  static String dosyaHataEtiketi(String dosya, String hata) => '$dosya, $hata';
  static const String turPigmentler = 'Pigmentler';
  static const String turBazMalzemeler = 'Baz malzemeler';
  static const String turReceteler = 'Reçeteler';
  static const String turRecetePigmentleri = 'Reçete pigmentleri';
  static const String turOlcumler = 'Cihaz ölçümleri';
  static const String ozet = 'Özet';
  static String eklenecek(int n) => '$n eklenecek';
  static String zatenVar(int n) => '$n zaten var';
  static String atlanacak(int n) => '$n atlanacak';
  static String hatali(int n) => '$n hatalı';
  static const String satirYok = 'Satır yok';
  static const String eklenecekKayitYok = 'Eklenecek yeni kayıt yok.';
  static String cihazSutunlariOkunmadi(String adlar) =>
      '$adlar sütunları okunmadı. Cihaz ölçümlerini olcumler.csv dosyasıyla '
      'ekleyin.';
  static String fotoSutunlariOkunmadi(String adlar) =>
      '$adlar sütunları okunmadı. Foto L*a*b* yalnız fotoğraftan hesaplanır.';
  static String taninmayanSutunlar(String adlar) =>
      'Şu sütunlar tanınmadı ve okunmadı: $adlar.';

  /// Uyarılardaki sütun adı listesi: en çok 5 ad, sonra "ve n sütun daha".
  static String sutunAdlari(List<String> adlar) {
    if (adlar.length <= 5) return adlar.join(', ');
    return '${adlar.take(5).join(', ')} ve ${adlar.length - 5} sütun daha';
  }

  static const String yalnizKalemDosyasi =
      'Pigment satırları yalnız aynı anda eklenen reçetelere eklenir. '
      'receteler.csv dosyasını da seçin.';
  static String hataliSatirlar(int n) => 'Hatalı satırlar ($n)';
  static const String hataliSatirlarAciklama =
      "Bu satırlar eklenmez. Excel'de düzeltip aynı dosyayı yeniden "
      'seçebilirsiniz.';
  static String dosyaSatir(String dosya, int n) => '$dosya · Satır $n';

  /// Hata öğesinin ekran okuyucu etiketi (UI-6).
  static String hataOgesiEtiketi(String dosya, int satir, String neden) =>
      '$dosya, satır $satir, $neden';
  static String sutunNeden(String sutun, String neden) => '$sutun: $neden';
  static String dahaFazlaHata(int n) =>
      've $n hata daha. Tamamı için raporu kaydedin.';
  static const String raporuKaydet = 'Raporu kaydet';
  static const String raporHazirlanamadi =
      'Rapor hazırlanamadı. Lütfen tekrar deneyin.';
  static const String kayitlariEkle = 'Kayıtları ekle';
  static const String ekleniyor = 'Ekleniyor';
  static const String kayitlarEklenemedi =
      'Kayıtlar eklenemedi. Hiçbir kayıt değiştirilmedi. '
      'Lütfen tekrar deneyin.';
  static const String iceAktarmaTamamlandi = 'İçe aktarma tamamlandı';

  /// "40 pigment, 205 reçete ve 630 reçete pigmenti eklendi." Sıfır olan
  /// tür yazılmaz; hepsi sıfırsa "Hiçbir kayıt eklenmedi."
  static String eklendiOzeti({
    int pigment = 0,
    int baz = 0,
    int recete = 0,
    int kalem = 0,
    int olcum = 0,
  }) {
    final parcalar = [
      if (pigment > 0) '$pigment pigment',
      if (baz > 0) '$baz baz malzeme',
      if (recete > 0) '$recete reçete',
      if (kalem > 0) '$kalem reçete pigmenti',
      if (olcum > 0) '$olcum cihaz ölçümü',
    ];
    if (parcalar.isEmpty) return 'Hiçbir kayıt eklenmedi.';
    if (parcalar.length == 1) return '${parcalar.single} eklendi.';
    final bas = parcalar.sublist(0, parcalar.length - 1).join(', ');
    return '$bas ve ${parcalar.last} eklendi.';
  }

  static String eklenmeyenSatir(int n) =>
      '$n satır eklenmedi (hatalı ya da zaten var).';
  static const String fotograflariDetaydanEkleyin =
      'Fotoğrafları Ayarlar > Toplu fotoğraf ekle ile yükleyebilirsiniz.';
  static String dosyalarOkunduDuyuru(int n, int m) =>
      'Dosyalar okundu. $n kayıt eklenecek, $m satır hatalı.';
  static const String disaAktarGiris =
      "Kayıtlarınız yalnız bu cihazda (web'de bu tarayıcıda) saklanır. "
      'Düzenli olarak yedek alın.';
  static const String yedekteOlacaklar = 'Yedekte olacaklar';
  static const String arsivdekilerDahil = 'Arşivdekiler dahildir.';
  static const String fotograflarYedekteYokBaslik =
      'Fotoğraflar yedeğe eklenmez.';
  static const String fotograflarYedekteYokGovde =
      'Reçetelerin Foto L*a*b* değerleri yazılır.';
  static const String yedekMusteriUyari =
      'Dosyada müşteri adları da bulunur; güvenli bir yerde saklayın.';
  static const String hazirlaniyor = 'Hazırlanıyor';
  static const String yedekHazirlandi = 'Yedek dosyası hazırlandı.';
  static const String yedekIndirildi = 'Yedek dosyası indirildi.';
  static const String yedekHazirlanamadi =
      'Yedek dosyası hazırlanamadı. Lütfen tekrar deneyin.';

  // Rapor dosyası (TASARIM 13.4)
  static const String raporDurumHatali = 'Hatalı';
  static const String raporDurumAtlandi = 'Atlandı';

  // Dosya düzeyi hatalar (TASARIM 13.4.1)
  static const String dosyaTaninmadi =
      'Bu dosya tanınmadı. Şablondaki sütun adlarını kullanın.';
  static String sutunYok(String s) => '“$s” sütunu yok.';
  static const String ayniTurIkiDosya =
      'Aynı türde iki dosya seçildi; yalnız ilki okundu.';
  static const String aktarimDosyaCokBuyuk = 'Dosya çok büyük (en çok 5 MB).';
  static const String zipCokBuyuk = 'Dosya çok büyük (en çok 20 MB).';
  static const String zipIcerikCokBuyuk =
      'ZIP dosyasının içeriği çok büyük (en çok 50 MB).';
  static const String satirCokFazla =
      'Dosyada çok fazla satır var (en çok 20.000).';
  static const String csvOkunamadi = 'Dosya CSV olarak okunamadı.';
  static String sutunTekrar(String s) => '“$s” sütunu iki kez var.';
  static const String zipOkunamadi =
      'ZIP dosyası açılamadı ya da içinde CSV yok.';

  // Satır hataları (TASARIM 13.5.7)
  static const String csvBos = 'Boş olamaz.';
  static const String csvKodKarakter =
      'Yalnız harf, rakam ve - _ . kullanılabilir.';
  static String csvCokUzun(int n) => 'En çok $n karakter olabilir.';
  static String csvSayiDegil(String ornek) => 'Sayı olmalı. Örn. $ornek';
  static const String csvOndalikVirgul =
      'Ondalık ayırıcı virgül olmalı. Örn. 1,25';
  static const String csvOndalikNokta =
      'Ondalık ayırıcı nokta olmalı. Örn. 1.25';
  static String csvAralik(String alt, String ust) =>
      '$alt ile $ust arasında olmalı.';
  static const String csvSifirdanBuyuk = 'Sıfırdan büyük olmalı.';
  static String csvOndalikSayisi(int n) =>
      'En çok $n ondalık basamak olabilir.';
  static const String csvTamSayi = 'Tam sayı olmalı.';
  static String csvGecersizDeger(String d, String liste) =>
      '“$d” geçerli değil. Şunlardan biri olmalı: $liste.';
  static const String csvEvetHayir = '“evet” ya da “hayır” olmalı.';
  static const String csvTarihBicim =
      'Tarih GG.AA.YYYY biçiminde olmalı. Örn. 07.12.2026';
  static String csvTarihAralik(int ust) => 'Yıl 2000 ile $ust arasında olmalı.';
  static String csvKodTekrar(int n) =>
      'Bu kod dosyada daha önce geçti (satır $n).';
  static String csvBazYok(String kod) =>
      '“$kod” kodlu baz malzeme yok. Önce Ayarlar > Baz malzemeler '
      'bölümünden ekleyin.';
  static String csvBazHatali(int n) =>
      'Bu baz malzeme hatalı olduğu için eklenmez '
      '(baz_malzemeler.csv satır $n).';
  static String csvArsivde(String kod) =>
      '“$kod” arşivde. Önce arşivden çıkarın.';
  static String csvPigmentYok(String kod) =>
      '“$kod” kodlu pigment ne uygulamada ne pigmentler dosyasında var.';
  static String csvPigmentHatali(int n) =>
      'Bu pigment hatalı olduğu için eklenmez (pigmentler.csv satır $n).';
  static String csvReceteYok(String kod) =>
      '“$kod” kodlu reçete bu içe aktarmada yok.';
  static String csvOlcumReceteYok(String kod) =>
      '“$kod” kodlu reçete ne uygulamada ne de bu dosyalarda var.';
  static const String csvOlcumZatenVar =
      'Aynı ölçüm zaten kayıtlı ya da arşivde; yeniden eklenmedi.';
  static const String csvDalgaBoyuEksik =
      'Dalga boyu değeri eksik. Satırdaki değerler eşit aralıklı olmalı.';
  static String csvReceteHatali(int n) =>
      'Reçete hatalı olduğu için eklenmez (receteler.csv satır $n).';
  static String csvKalemHatali(int n) =>
      'Bu reçetenin pigment satırlarından biri hatalı '
      '(recete_pigmentleri.csv satır $n).';
  static String csvKalemTekrar(int n) =>
      'Bu pigment bu reçetede daha önce geçti (satır $n).';
  static const String csvZatenVar =
      'Uygulamada aynı kodlu kayıt var; değiştirilmedi.';
  static const String csvReceteZatenVar =
      'Reçete uygulamada zaten var; pigment satırı eklenmedi.';

  // Miktarla reçete girişi (docs/TASARIM.md 14, K6)
  static const String phrAciklama =
      "phr: 100 kg baz malzemeye katılan pigmentin kg'ı.";
  static const String partiMiktari = 'Parti miktarı';
  static const String partiMiktariOrnek = 'Örn. 350';
  static const String partiMiktariYardim =
      'İsteğe bağlı. Girerseniz pigmentleri g, kg veya mg ile yazarsınız.';
  static const String partiGecersiz = 'Geçerli bir miktar girin. Örn. 350';
  static const String partiCokBuyuk = 'Parti en çok 10000 kg olabilir.';
  static String partiDegisti(String kg) =>
      "Miktarlar $kg kg'a göre yeniden hesaplandı. Oranlar (phr) değişmedi.";
  static const String partiSilindi =
      'Parti miktarı silindi. Pigmentler phr ile gösteriliyor.';
  static const String miktar = 'Miktar';
  static const String birim = 'Birim';
  static const String kg = 'kg';
  static String birimKisa(MiktarBirimi b) => switch (b) {
        MiktarBirimi.g => 'g',
        MiktarBirimi.kg => 'kg',
        MiktarBirimi.mg => 'mg',
      };
  static String birimAdi(MiktarBirimi b) => switch (b) {
        MiktarBirimi.g => 'gram',
        MiktarBirimi.kg => 'kilogram',
        MiktarBirimi.mg => 'miligram',
      };
  static const String miktarBos = 'Lütfen miktarı girin.';
  static const String kalemMiktarGecersiz =
      'Geçerli bir miktar girin. Örn. 350';
  static String miktarPartiIcinFazla(String ustKg) =>
      'Bu miktar parti için çok fazla. En çok $ustKg kg olabilir.';
  static const String miktarCokFazlaUyari =
      'Çok fazla görünüyor; birimi kontrol edin.';
  static const String miktarCokAzUyari =
      'Çok az görünüyor; birimi kontrol edin.';
  static String formToplamMiktar(String miktar, String phr) =>
      'Toplam pigment: $miktar · $phr phr';
  static String formToplamKarisim(int n, String kg) =>
      '$n pigment · Toplam karışım: $kg kg';
  static String detayPartiYardim(String kg) =>
      'Kayıtlı parti $kg kg. Başka miktar yazarsanız miktarlar ölçeklenir.';
  static const String mgAz = '< 0,1 mg';
  static const String mgAzEtiketi = '0,1 miligramdan az';
  static const String phrAz = '< 0,0001 phr';
  static const String phrAzEtiketi = "0,0001 phr'den az";

  /// Miktar alanının ekran okuyucu etiketi: "Miktar, gram" (TASARIM 14.7).
  static String miktarAlaniEtiketi(MiktarBirimi b) => '$miktar, ${birimAdi(b)}';

  /// Birim seçicinin ekran okuyucu etiketi: "Birim, gram".
  static String birimSeciciEtiketi(MiktarBirimi b) => '$birim, ${birimAdi(b)}';

  /// Parti alanının ekran okuyucu etiketi: "Parti miktarı, kilogram, 350".
  static const String csvBirimBos = 'Birim boş olamaz. g, kg ya da mg yazın.';
  static const String csvPartiYok =
      "Miktar için receteler.csv'de bu reçetenin parti_miktari_kg değeri "
      'gerekir. Ya parti girin ya da oran_phr kullanın.';
  static const String csvOranYaDaMiktar =
      'oran_phr ya da miktar ve birim girin.';
  static String csvMiktarPartiIcinFazla(String ustKg) =>
      'Bu miktar parti için çok fazla. En çok $ustKg kg olabilir.';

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
        BazMalzemeTipi.tr_light => 'TR Light',
        BazMalzemeTipi.pvc_mikrolayt => 'PVC Mikrolayt',
        BazMalzemeTipi.pvc_airblow => 'PVC Airblow',
        BazMalzemeTipi.tpu => 'TPU',
        BazMalzemeTipi.diger => 'Diğer',
      };

  // K8 bulut: yapılandırma (docs/BULUT.md 5)
  static const String yapilandirmaEksikBaslik = 'Yapılandırma eksik';
  static const String yapilandirmaEksikAciklama =
      'Bu sürüm sunucu bilgileri olmadan derlenmiş; kayıtlara ulaşamaz. '
      'Furkan’a başvurun.';

  // K8 giriş (TASARIM 15.1)
  static const String girisAciklama = 'Furkan’ın verdiği hesapla giriş yapın.';
  static const String eposta = 'E-posta';
  static const String parola = 'Parola';
  static const String goster = 'Göster';
  static const String gizle = 'Gizle';
  static const String parolayiGoster = 'Parolayı göster';
  static const String parolayiGizle = 'Parolayı gizle';
  static const String girisYap = 'Giriş yap';
  static const String parolaUnutulduysa =
      'Parolanızı unuttuysanız Furkan’dan sıfırlamasını isteyin.';
  static const String epostaBos = 'E-posta adresinizi yazın.';
  static const String epostaGecersiz = 'Geçerli bir e-posta adresi yazın.';
  static const String parolaBos = 'Parolanızı yazın.';
  static const String girisYanlisBilgi =
      'E-posta ya da parola yanlış. Parolanızı unuttuysanız Furkan’dan '
      'sıfırlamasını isteyin.';
  static const String girisBaglantiYok =
      'İnternet bağlantısı yok. Bağlantınızı kontrol edip tekrar deneyin.';
  static const String girisHesapEtkinDegil =
      'Bu hesapla giriş yapılamıyor. Furkan’a başvurun.';
  static const String girisCokFazlaDeneme =
      'Çok fazla deneme yapıldı. Birkaç dakika sonra tekrar deneyin.';
  static const String girisDiger =
      'Giriş yapılamadı. Lütfen biraz sonra tekrar deneyin.';
  static const String oturumSonaErdi =
      'Oturumunuz sona erdi. Lütfen tekrar giriş yapın.';

  // K8 iki adımlı doğrulama (TASARIM 16)
  static const String ikinciAdimKodBaslik = 'Doğrulama kodu';
  static const String ikinciAdimKodAciklama =
      'Telefonunuzdaki doğrulama uygulamasında “Renk Reçetesi” için görünen '
      '6 haneli kodu yazın.';
  static const String ikinciAdimKod = '6 haneli kod';
  static const String ikinciAdimDogrula = 'Doğrula';
  static const String ikinciAdimTelefonYok =
      'Telefonunuza ulaşamıyorsanız Supabase panelinden iki adımlı '
      'doğrulamayı kaldırıp yeniden kurun.';
  static const String ikinciAdimKurBaslik = 'İki adımlı doğrulamayı kurun';
  static const String ikinciAdimKurAciklama =
      'Reçeteleri yalnız siz değiştirebilin diye parolanın yanında '
      'telefonunuzdaki kod da istenir. Bir kez kurmanız yeterli.';
  static const String ikinciAdimKurAdim1 = '1. Doğrulama uygulamasına ekleyin';
  static const String ikinciAdimKurTara =
      'Google Authenticator gibi bir uygulamayla karekodu tarayın. '
      'Tarayamıyorsanız anahtarı elle yazın.';
  static const String ikinciAdimKurTelefon =
      'Düğmeyle açın ya da anahtarı kopyalayıp Google Authenticator gibi bir '
      'uygulamaya yapıştırın.';
  static const String ikinciAdimUygulamayiAc = 'Doğrulama uygulamasını aç';
  static const String ikinciAdimUygulamaYok =
      'Doğrulama uygulaması açılamadı. Anahtarı kopyalayıp elle ekleyin.';
  static const String ikinciAdimKarekod = 'Kurulum karekodu';
  static const String ikinciAdimAnahtar = 'Anahtar';
  static const String kopyala = 'Kopyala';
  static const String anahtarKopyalandi = 'Anahtar kopyalandı.';
  static const String ikinciAdimAnahtarSakla =
      'Anahtarı parola yöneticinize de kaydedin: telefonunuz kaybolursa '
      'başka telefona bununla kurarsınız.';
  static const String ikinciAdimYenilendi =
      'Bu anahtar yeni. Uygulamaya daha önce eklediğiniz "Renk Reçetesi" '
      'kaydı varsa silin, bunu ekleyin.';
  static const String ikinciAdimKurAdim2 = '2. Uygulamadaki kodu yazın';
  static const String ikinciAdimKodEksik = '6 haneyi de yazın.';
  static const String ikinciAdimYanlisKod =
      'Kod doğru değil ya da süresi doldu. Uygulamadaki yeni kodu yazın.';
  static const String ikinciAdimDiger =
      'Doğrulanamadı. Lütfen biraz sonra tekrar deneyin.';

  // K8 geçmiş (TASARIM 16)
  static const String gecmis = 'Geçmiş';
  static const String gecmisAltYazi = 'Kim, ne zaman, neyi değiştirdi';
  static const String gecmisBosBaslik = 'Geçmiş yok';
  static const String gecmisBosAciklama =
      'Bu reçetede kayıtlı bir değişiklik yok.';
  static const String gecmisSistem = 'Sistem';
  static const String gecmisEklendi = 'Reçete eklendi';
  static const String gecmisBos = 'boş';
  static const String gecmisNotlar = 'Notlar değişti';
  static const String gecmisAnaFotograf = 'Ana fotoğraf değişti';
  static const String gecmisArsivlendi = 'Arşivlendi';
  static const String gecmisArsivdenCikti = 'Arşivden çıkarıldı';
  static String gecmisKalemEklendi(String kod, String miktar) =>
      '$kod eklendi: $miktar';
  static String gecmisKalemCikarildi(String kod, String miktar) =>
      '$kod çıkarıldı (önceki: $miktar)';
  static String gecmisDegisti(String ad, String eski, String yeni) =>
      '$ad: $yeni (önceki: $eski)';

  // K8 hesap (TASARIM 15.2)
  static const String hesap = 'Hesap';
  static const String yonetici = 'Yönetici';
  static const String izleyici = 'İzleyici (yalnız görüntüleme)';
  static const String cikisYap = 'Çıkış yap';
  static const String cikisYapilsinMi = 'Çıkış yapılsın mı?';
  static const String cikisAciklama =
      'Tekrar girmek için e-posta ve parolanız gerekir.';

  // K8 izleyici (TASARIM 15.3)
  static const String recetelerIzleyiciBosAciklama =
      'Reçeteler eklendiğinde burada listelenecek.';
  static const String pigmentlerIzleyiciBosAciklama =
      'Pigmentler eklendiğinde burada listelenecek.';
  static const String sunucuyaUlasilamadi =
      'Sunucuya ulaşılamadı. Lütfen biraz sonra tekrar deneyin.';

  // K8 bulut hataları (docs/BULUT.md 5, TASARIM 15.4)
  static const String baglantiYok =
      'Bağlantı yok. İnterneti kontrol edip yeniden deneyin.';
  static const String cakisma =
      'Bu kayıt siz düzenlerken değiştirildi. Değişikliklerinizi kaydetmek '
      'için önce güncel hâlini yükleyin.';
  static const String yetkiYok = 'Bu işlem için yetkiniz yok.';
  static const String kayitGecersiz =
      'Bilgilerden biri geçersiz. Alanları kontrol edip tekrar deneyin.';
  static const String fotografSunucuIcinCokBuyuk =
      'Fotoğraf çok büyük. Daha küçük bir fotoğraf seçin.';
  static const String internetYokBaslik = 'İnternet bağlantısı yok';
  static const String internetYokAciklama =
      'Kayıtlar sunucuda. Bağlantınızı kontrol edip tekrar deneyin.';
  static const String baglantiKesildi =
      'Bağlantı kesildi. Gösterilenler güncel olmayabilir.';
  static const String dahaFazlaYuklenemedi =
      'Daha fazla yüklenemedi. Tekrar dene';
  static const String kaydedilemediBaglantiYok =
      'Kaydedilemedi: internet bağlantısı yok. Yazdıklarınız duruyor; '
      'bağlantı gelince tekrar kaydedin.';
  static const String kaydedilemediSunucu =
      'Kaydedilemedi. Yazdıklarınız duruyor; lütfen tekrar deneyin.';
  static const String guncelHaliniYukle = 'Güncel hâlini yükle';
  static const String degisikliklerSilinsinMi =
      'Değişiklikleriniz silinsin mi?';
  static const String degisikliklerSilinirAciklama =
      'Formdaki yazdıklarınız kaybolur, kaydın güncel hâli açılır.';
  // K8 fotoğraf yükleme (TASARIM 15.5)
  static String fotografYukleniyor(int yuzde) => 'Fotoğraf yükleniyor… %$yuzde';
  static const String fotografYuklenemedi =
      'Fotoğraf yüklenemedi. Bağlantınızı kontrol edip tekrar deneyin.';
  static const String yuklemeDurdurulsunMu = 'Yükleme durdurulsun mu?';
  static const String fotografKaydedilmez = 'Fotoğraf kaydedilmez.';
  static const String devamEt = 'Devam et';
  static const String durdur = 'Durdur';
  static const String fotografGosterilemedi = 'Fotoğraf yüklenemedi';
  static const String kayitArtikYok = 'Bu kayıt artık yok ya da arşivlendi.';

  // K8 yerelden buluta taşıma (TASARIM 15.6, docs/BULUT.md 7)
  static const String tasimaKartBaslik = 'Bu cihazda eski kayıtlar var';
  static const String tasimaKartGovde =
      'Kayıtlar artık sunucuda tutuluyor. Bu cihazdaki kayıtları '
      'fotoğraflarıyla birlikte sunucuya taşıyın.';
  static const String bulutaTasi = 'Buluta taşı';
  static const String kapat = 'Kapat';
  static const String bulutaTasiGiris =
      'Bu cihazdaki kayıtlar fotoğraflarıyla birlikte sunucuya taşınır. '
      'Bu cihazdaki kayıtlar silinmez.';
  static const String buCihazdakiKayitlar = 'Bu cihazdaki kayıtlar';
  static const String turFotograflar = 'Fotoğraflar';
  static const String tasimaAdim1Baslik = '1. Önce yedeği indirin';
  static const String tasimaAdim1Aciklama =
      'Taşımadan önce bu cihazdaki kayıtların yedeği (ZIP) alınır. '
      'Bir sorun olursa bu dosyayla geri dönülebilir.';
  static const String yedegiIndir = 'Yedeği indir';
  static const String yedekAlindi = 'Yedek alındı.';
  static const String tasimaAdim2Baslik = '2. Buluta taşıyın';
  static const String tasimaAdim2Aciklama =
      'Taşıma birkaç dakika sürebilir. Yarıda kalırsa yeniden başlatın: '
      'taşınanlar atlanır, kalanlardan devam edilir.';
  static const String tasimaOnceYedek =
      '"Buluta taşı" yedek indirildikten sonra açılır.';
  static String tasiniyor(int yuzde) => 'Taşınıyor… %$yuzde';
  static const String tasimaYaridaKaldi =
      'Taşıma yarıda kaldı. Taşınanlar sunucuda; "Buluta taşı" ile '
      'kalanlardan devam edin.';
  static const String tasimaTamamlandi = 'Taşıma tamamlandı';
  static const String tasimaEksikKaldi = 'Bazı kayıtlar taşınamadı';
  static const String sunucudaBuCihazda = 'Sunucuda / bu cihazda';
  static String tasimaSayisi(int bulutta, int yerel) => '$bulutta / $yerel';
  static String kodCakisanReceteler(List<String> kodlar) =>
      'Kodu sunucuda başka bir reçetede olduğu için taşınmayan reçeteler: '
      '${kodlar.join(', ')}.';
  static String atlananFotograflar(int n) =>
      '$n fotoğraf taşınamadı (dosyası okunamadı ya da reçetesi '
      'taşınmadı).';
  static const String yerelSilinmedi = 'Bu cihazdaki kayıtlar silinmedi.';

  // Cihaz ölçümü (K9, TASARIM 17).
  static const String cihazOlcumu = 'Cihaz ölçümü';
  static const String cihazOlcumuYardim =
      'Spektrofotometrenin verdiği değerler. İsteğe bağlı; sonradan da '
      'eklenebilir.';
  static const String cihazLabBaslik = 'Cihaz L*a*b*';
  static const String cihazAdi = 'Cihaz adı';
  static const String olcumDegeriYok =
      'L*, a* ve b* değerlerini ya da dalga boyu verisini girin.';
  static const String labSinirDisi =
      'L* 0 ile 100, a* ve b* −128 ile 127 arasında olmalı.';
  static const String reflektansGecersiz = 'Dalga boyu verisi geçersiz.';
  static const String tekrarGecersiz =
      'Tekrar sayısı 1 ile 100 arasında olmalı.';
  static const String aciklikGecersiz = 'Açıklık 0 ile 100 mm arasında olmalı.';
  static const String yogunlukGecersiz =
      'Yoğunluk 0,05 ile 5 g/cm³ arasında olmalı.';
  static const String dalgaBoyuEkle = 'Dalga boyu verisi ekle';
  static const String dalgaBoyuKaldir = 'Dalga boyu verisini kaldır';
  static const String dalgaBoyuVerisi = 'Dalga boyu verisi';
  static const String dalgaBoyuYardim =
      'Cihaz programından ya da Excel\'den kopyaladığınız değerleri buraya '
      'yapıştırın.';
  static const String dalgaBoyuSayiYok =
      'Yapıştırılan metinde sayı bulunamadı.';
  static String dalgaBoyuSayiDegil(String parca) =>
      '"$parca" sayı olarak okunamadı.';
  static const String dalgaBoyuVirgulBelirsiz =
      'Virgül hem ondalık hem ayırıcı görünüyor. Değerleri alt alta ya da '
      'noktalı virgülle ayırarak yapıştırın.';
  static String dalgaBoyuAz(int n) =>
      'Yalnız $n değer okundu. Renk hesabı için 400–700 nm arası, en çok '
      '20 nm aralıkla en az 16 değer gerekir.';
  static String dalgaBoyuAralikSor(int n) =>
      '$n değer okundu ama dalga boyları anlaşılamadı. İlk dalga boyunu ve '
      'adımı yazın.';
  static const String dalgaBoyuSinirDisi =
      'Dalga boyları 400–700 nm arasını kapsamalı (aralık en çok 20 nm), '
      'değerler %0 ile %200 arasında olmalı.';
  static const String dalgaBoyuBirimi = 'Değerlerin birimi';
  static const String birimYuzde = 'Yüzde (0–100)';
  static const String birimOran = 'Oran (0–1)';
  static const String dalgaBoyuBirimSor =
      'Değerler çok küçük: koyu bir numunenin yüzdesi de oran da olabilir. '
      'Birimini seçin.';
  static const String csvBirimBelirsiz =
      'Dalga boyu değerleri yüzde mi oran mı anlaşılamadı. '
      'reflektans_birimi sütununa yuzde ya da oran yazın.';
  static const String csvLabUyusmuyor =
      'Yazılan L*a*b* ile dalga boyundan hesaplanan çok farklı. Satırların '
      'karışmadığını denetleyin.';
  static const String yalnizYogunluk =
      'Yoğunluk ölçümle birlikte kaydedilir. L*, a*, b* girin ya da yoğunluğu '
      'silin.';
  static String cihazHesapFarki(String de) =>
      'Cihazın verdiği L*a*b* ile fark: ΔE $de. Dalga boyundan hesaplanan '
      'kullanılıyor.';
  static const String dalgaBoyuBaslangic = 'İlk dalga boyu';
  static const String dalgaBoyuAdim = 'Adım';
  static const String nm = 'nm';
  static String dalgaBoyuOkundu(int n, int bas, int bitis, int adim,
          {required bool yuzde}) =>
      '$n değer okundu: $bas–$bitis nm, $adim nm adım, '
      '${yuzde ? 'yüzde' : '0–1 arası oran'} olarak.';
  static String hesaplananLab(String lab) => 'Hesaplanan: $lab';
  static String hesapFarkiUyari(String de) =>
      'Yazdığınız L*a*b* ile dalga boyundan hesaplanan arasında ΔE $de fark '
      'var. Yanlış numune yapıştırılmış ya da ölçüm koşulları farklı olabilir. '
      'Hesaplanan değer kullanılır.';
  static String dalgaBoyuGrafigi(int bas, int bitis) =>
      'Dalga boyu eğrisi, $bas ile $bitis nanometre arası';
  static const String yogunluk = 'Yoğunluk';
  static const String yogunlukBirimi = 'g/cm³';
  static const String yogunlukOnemliYardim =
      'Bu baz köpürür, yoğunluk rengi değiştirir. Ölçüm girerken numunenin '
      'yoğunluğunu da yazın.';
  static const String aciklik = 'Ölçüm açıklığı';
  static const String zemin = 'Numunenin arkasındaki zemin';
  static String zeminAdi(OlcumZemini z) => switch (z) {
        OlcumZemini.beyaz => 'Beyaz',
        OlcumZemini.gri => 'Gri',
        OlcumZemini.siyah => 'Siyah',
        OlcumZemini.diger => 'Diğer',
      };
  static const String belirtilmedi = 'Belirtilmedi';
  static const String olcumKosullari = 'Ölçüm koşulları';
  static const String olcumKosullariAciklama =
      'Yeni ölçümlerde dolu gelen ışık, gözlemci ve cihaz bilgisi';
  static const String olcumKosullariGiris =
      'Cihazınızın ayarlarıyla aynı seçin. Yeni ölçümler bu değerlerle dolu '
      'gelir; eski ölçümler değişmez.';
  static const String olcumKosullariKaydedildi = 'Ölçüm koşulları kaydedildi.';
  static const String isik = 'Işık';
  static const String gozlemci = 'Gözlemci';
  static String derece(int d) => '$d°';
  static const String olcumModu = 'Parlama';
  static String olcumModuAdi(OlcumModu m) => switch (m) {
        OlcumModu.sci => 'SCI (dahil)',
        OlcumModu.sce => 'SCE (hariç)',
      };
  static const String tekrarSayisi = 'Tekrar sayısı';
  static const String tekrarYardim = 'Ortalaması alınan ölçüm sayısı';
  static String kosulOzeti(OlcumKosullari k) =>
      '${k.isik.ad} · ${k.gozlemci}° · ${k.mod.name.toUpperCase()} · '
      '${k.tekrar} tekrar';
  static const String kosulFarkliUyari =
      'Bu ölçümün koşulları varsayılandan farklı. Farklı koşullarda ölçülen '
      'renkler birbiriyle karşılaştırılmaz.';
  static const String olcumTarihi = 'Ölçüm tarihi';
  static const String olcumEkle = 'Ölçüm ekle';
  static const String olcumuDuzenle = 'Ölçümü düzenle';
  static const String gecerliOlcum = 'Geçerli ölçüm';
  static const String digerOlcumler = 'Diğer ölçümler';
  static const String gecerliYap = 'Geçerli yap';
  static const String gecerliOlcumYap = 'Geçerli ölçüm yap';
  static const String gecerliOlcumYapYardim =
      'Reçetenin rengi olarak bu ölçüm kullanılır.';
  static const String gecerliOlcumDegisti = 'Geçerli ölçüm değişti.';
  static const String olcumArsivle = 'Ölçümü arşivle';
  static const String olcumArsivleAciklama =
      'Ölçüm reçeteden kalkar ama silinmez; değişiklik geçmişinde kalır.';
  static const String olcumArsivlendi = 'Ölçüm arşivlendi.';
  static const String olcumKaydedildi = 'Ölçüm kaydedildi.';
  static const String olcumBulunamadi = 'Ölçüm bulunamadı.';
  static const String olcumlerYuklenemedi = 'Ölçümler yüklenemedi.';
  static const String islemYapilamadi = 'İşlem yapılamadı. Tekrar deneyin.';
  static String olcumMenusu(String lab) => 'Ölçüm seçenekleri: $lab';
  static const String gecerliArsivAciklama =
      'Geçerli ölçüm bu. Arşivlenince yerine en yeni ölçüm geçer ve reçetenin '
      'rengi değişir.';
  static const String olcumSilinemez =
      'Kayıtlı ölçüm burada boşaltılamaz. Kaldırmak için reçete sayfasında '
      'ölçümü arşivleyin.';
  static String gecerliyeGoreFark(String de) => 'Geçerli ölçüme göre ΔE $de';
  static const String farkliKosulKarsilastirilmadi =
      'Farklı koşulda ölçüldü; geçerli ölçümle karşılaştırılmadı.';
  static String gecmisOlcumEklendi(String lab) => 'Cihaz ölçümü eklendi: $lab';
  static const String gecmisGecerliOlcum = 'Geçerli ölçüm değişti';
  static const String gecmisOlcumDegisti = 'Cihaz ölçümü değiştirildi';
  static const String gecmisOlcumArsivlendi = 'Cihaz ölçümü arşivlendi';
  static const String dalgaBoyuVar = 'dalga boyu verisi var';

  // Hızlı giriş ve eksikler (K9).
  static const String ayniBazlaYeni = 'Yeni reçete (aynı baz ve parti)';
  static const String buReceteden = 'Bu reçeteden kopyala';
  static String kopyalanmayan(List<String> kodlar) =>
      '${kodlar.join(', ')} arşivde olduğu için kopyalanmadı.';
  static String eklenmeyen(List<String> kodlar) =>
      '${kodlar.join(', ')} arşivde olduğu için eklenmedi; tahmini fark artık '
      'geçerli değil.';
  static String kopyaBilgi(String kod) =>
      '$kod reçetesinden kopyalandı. Yeni kodu yazın; ölçüm ve fotoğraf '
      'kopyalanmaz.';
  static const String eksikler = 'Eksikler';
  static String hazirSayaci(int toplam, int hazir) =>
      '$toplam reçetenin $hazir\'${_iyelikEki(hazir)} hazır';
  static const String eksiklerAciklama =
      'Fotoğrafı, cihaz ölçümü ve pigmenti olan reçete hazır sayılır.';
  static String eksikAdi(Eksik e) => switch (e) {
        Eksik.fotograf => 'Fotoğraf yok',
        Eksik.olcum => 'Ölçüm yok',
        Eksik.pigment => 'Pigment yok',
      };
  static const String topluFotograf = 'Toplu fotoğraf ekle';
  static const String topluFotografAciklama =
      'Birçok kartela fotoğrafını birden yükleyin';
  static const String topluGiris =
      'Dosya adı reçete koduyla aynıysa (ör. MAVI-01.jpg) fotoğraf reçetesiyle '
      'kendiliğinden eşleşir. Kalanları listeden seçersiniz.';
  static const String topluGirisOlcum =
      'Renk, fotoğrafın ortasından ölçülür. Numune fotoğrafın ortasında '
      'olmalı.';
  static const String fotograflariSec = 'Fotoğrafları seç';
  static const String dosyalardanSec = 'Dosyalardan seç';
  static const String dosyalardanSecAciklama =
      'Dosya adı korunur, reçeteler kendiliğinden eşleşir';
  static const String topluGaleriAciklama =
      'Galeri dosya adını vermez, reçeteleri siz seçersiniz';
  static String topluHazirlaniyor(int n, int toplam) =>
      'Fotoğraflar hazırlanıyor: $n / $toplam';
  static String topluYukleniyor(int n, int toplam) =>
      'Fotoğraflar yükleniyor: $n / $toplam';
  static const String topluAcikTutun = 'Bitene kadar uygulamayı açık tutun.';
  static String topluOzet({
    int hazir = 0,
    int secilecek = 0,
    int hatali = 0,
    int yuklenen = 0,
  }) =>
      [
        if (yuklenen > 0) '$yuklenen eklendi',
        if (hazir > 0) '$hazir hazır',
        if (secilecek > 0) '$secilecek reçete bekliyor',
        if (hatali > 0) '$hatali açılamadı',
      ].join(' · ');
  static const String topluEslesmeyenAciklama =
      'Reçetesi bulunamayan fotoğraflar yüklenmez. Dokunup reçetesini seçin.';
  static const String receteSecin = 'Reçete seçin';
  static const String topluHangiRecete = 'Bu fotoğraf hangi reçetenin?';
  static const String topluReceteBulunamadi = 'Reçete bulunamadı.';
  static const String topluFotografiVar = 'Bu reçetenin fotoğrafı var';
  static const String topluCokParlak =
      'Orta bölüm çok parlak; renk yanlış ölçülebilir.';
  static const String topluKarisik =
      'Orta bölümde birden çok renk var; numune ortada olmayabilir.';
  static const String topluEklendi = 'Eklendi';
  static String topluCikar(String ad) => 'Listeden çıkar: $ad';
  static String topluAlinmayan(int secilen, int alinan) =>
      'Seçtiğiniz $secilen fotoğraftan ilk $alinan tanesi alındı. Bunları '
      'yükledikten sonra kalanları seçin.';
  static String topluYukle(int n) => '$n fotoğrafı yükle';
  static const String fotografYukleniyorKisa = 'Yükleniyor';
  static String topluYuklendi(int n) => '$n fotoğraf eklendi.';
  static String topluKalan(int n) =>
      '$n fotoğraf yüklenemedi. Yeniden deneyebilirsiniz.';
  static const String topluCikAciklama =
      'Henüz yüklenmeyen fotoğraflar kaydedilmez. Yüklenenler kalır.';
  static const String eksikYok = 'Eksik yok';
  static const String eksikYokAciklama =
      'Bütün reçetelerin fotoğrafı, ölçümü ve pigmentleri var.';

  /// Sayının Türkçe üçüncü tekil iyelik eki: 1'i, 2'si, 3'ü, 40'ı, 100'ü.
  static String _iyelikEki(int n) {
    if (n == 0) return 'ı';
    if (n % 1000000 == 0) return 'u';
    if (n % 1000 == 0) return 'i';
    if (n % 100 == 0) return 'ü';
    if (n % 10 == 0) {
      return switch (n % 100) {
        10 || 30 => 'u',
        20 || 50 => 'si',
        40 || 60 || 90 => 'ı',
        _ => 'i',
      };
    }
    return switch (n % 10) {
      1 || 5 || 8 => 'i',
      2 || 7 => 'si',
      3 || 4 => 'ü',
      6 => 'sı',
      _ => 'u',
    };
  }

  // Renk formüle et ve Model durumu (TASARIM 18).
  static const String renkFormuleEt = 'Renk formüle et';
  static const String renkFormuleEtAciklama =
      'Cihaz ölçümünden, stoktaki pigmentlerle gram gram reçete.';
  static const String sarjMiktari = 'Şarj miktarı';
  static const String sarjGirin = 'Şarj miktarını kg olarak yazın.';
  static const String sarjCokKucuk = 'Şarj en az 0,01 kg olabilir.';
  static const String sarjBinlik =
      'Binlik ayırmak için nokta koymayın. Örneğin 1000 ya da 1,5 yazın.';
  static const String istenenRenk = 'İstenen renk';
  static const String istenenRenkYardim =
      'Numuneyi cihazla ölçüp L*, a*, b* değerlerini yazın.';
  static const String hedefFotografi = 'Numunenin fotoğrafı (isteğe bağlı)';
  static const String hedefFotografiYardim =
      'Yalnız görsel kayıttır. L*a*b* yazmazsanız fotoğraftan yaklaşık '
      'yöntemle öneri verilir.';
  static const String hedefFotografiSecili = 'Numunenin fotoğrafı seçili';
  static const String fotografiKaldir = 'Fotoğrafı kaldır';
  static const String receteHesapla = 'Reçete hesapla';
  static const String hedefGirin =
      'L*, a*, b* değerlerini yazın ya da fotoğraf ekleyin.';
  static const String modelOgreniyor = 'Reçetelerinizden hesaplanıyor…';
  static const String formulHesaplanamadi = 'Reçete hesaplanamadı.';
  static String formulBaslik(String baz, String kg) => '$baz · $kg kg şarj';
  static String secenekNo(int n) => '$n. seçenek';
  static const String istenen = 'İstenen';
  static String tahminiFarkKisa(String d) => 'Tahmini fark ΔE $d';
  static String tahminiFarkEtiketi(String d) =>
      'Tahmini fark ${deltaEEtiketi(d)}';
  static String beklenenHata(String ortanca, String enCok) =>
      'Basınca beklenen fark: çoğunlukla ΔE $ortanca civarı, 10 baskının '
      '9’unda en çok $enCok.';
  static const String beklenenHataAciklama =
      'Kendi reçetelerinizle yapılan doğrulamadan gelir; söz değildir.';
  static const String dusukHassasiyetBaslik = 'Düşük hassasiyet';
  static const String dusukHassasiyetGovde =
      'Reçetelerinizde yeterli dalga boyu verisi yok; hesap yalnız L*a*b* ile '
      'yapıldı.';
  static const String uzakRenkBaslik = 'Bu renge tam ulaşılamıyor';
  static const String uzakRenkGovde =
      'Stokta olan ve modelin tanıdığı pigmentlerle en yakın sonuç bu.';
  static const String tartilacaklar = 'Tartılacak pigmentler';
  static String aralikDisi(String enAz, String enCok) =>
      'Bu bazda bugüne kadar $enAz ile $enCok arası kullanıldı.';
  static const String pigmentVerisiAz =
      'Bu pigmentin verisi az; sonuç daha belirsiz.';
  static String pigmentMaliyeti(String tl) => 'Pigment maliyeti: $tl TL/kg';
  static const String maliyetBilinmiyor =
      'Pigment maliyeti: fiyatı yazılmamış pigment var.';
  static const String baskaIsikta = 'Başka ışıkta fark';
  static String isikFarki(Isik i, String d) =>
      '${i == Isik.a ? 'Ampul ışığı (A)' : 'Mağaza ışığı (TL84)'}: ΔE $d';
  static const String dayandigiReceteler = 'Dayandığı reçeteler';
  static const String enYakinOlculenler = 'En yakın ölçülmüş reçeteler';
  static const String denemeOlarakKaydet = 'Deneme olarak kaydet';
  static const String yeterliVeriYok = 'Yeterli veri yok';
  static String azReceteAciklama(int var_, int gerekli) =>
      'Bu bazda cihaz ölçümü olan ve sınanabilen $var_ reçete var; en az '
      '$gerekli gerekiyor. Ölçümleri girdikçe öneri açılır.';
  static const String hataBuyukAciklama =
      'Model bu bazdaki reçetelerin rengini henüz yeterince iyi tahmin '
      'edemiyor. Yanıltmamak için reçete verilmedi.';
  static const String kosulUyusmuyor =
      'İstenen renk, reçetelerinizden farklı koşulda ölçülmüş (ör. SCI yerine '
      'SCE). Aynı koşulda yeniden ölçün.';
  static const String uzakRenkVerisiYok =
      'Bu renge benzeyen, cihazla ölçülmüş yeterli reçeteniz yok; hesap '
      'güvenilir olmaz. Yakın renkleri ölçüp girdikçe öneri açılır.';
  static const String pigmentYokAciklama =
      'Bu bazda modelin tanıdığı ve stokta olan pigment yok.';
  static String formulNotu({
    required String tarih,
    required String hedef,
    required String deltaE,
    required String ortanca,
    required String enCok,
  }) =>
      'Renk formüle et önerisi ($tarih)\n'
      'İstenen L*a*b*: $hedef\n'
      'Tahmini fark: ΔE $deltaE\n'
      'Beklenen: çoğunlukla ΔE $ortanca, en çok $enCok';
  static const String denemeFormEkleme =
      'Gramlar şarjın toplamıdır: ilk tartım ve eklenen birlikte. Farklı '
      'tarttıysanız toplamı düzeltin.';
  static const String denemeFormYeniSarj =
      'Farklı tarttıysanız gramları düzeltip kaydedin.';
  static const String denemeFormBilgi =
      'Gramları gerçekten tarttığınız gibi düzeltin. Kod, renk adı ve renk '
      'ailesini yazıp kaydedin.';
  static const String hedefFotografiYuklenemedi =
      'Deneme kaydedildi ama numunenin fotoğrafı yüklenemedi.';

  // Denemeler (TASARIM 19).
  static String yonBiraz(String yon) => 'biraz $yon';
  static String yonCok(String yon) => 'çok $yon';
  static const String yonAzKirmizi = 'daha az kırmızı';
  static const String yonAzYesil = 'daha az yeşil';
  static const String yonAzSari = 'daha az sarı';
  static const String yonAzMavi = 'daha az mavi';
  static const String yonAcik = 'açık';
  static const String yonKoyu = 'koyu';
  static const String yonKirmizi = 'kırmızı';
  static const String yonYesil = 'yeşil';
  static const String yonSari = 'sarı';
  static const String yonMavi = 'mavi';
  static const String yonYok = 'belirgin fark yok';
  static const String denemeler = 'Denemeler';
  static String denemeNo(int n) => '$n. deneme';
  static const String sonuc = 'Sonuç';
  static String sonucFarki(String deltaE, String yon) => 'ΔE $deltaE · $yon';
  static String sonucFarkiEtiketi(String deltaE, String yon) =>
      '${deltaEEtiketi(deltaE)}, $yon';
  static const String denemeOlcumBekliyor =
      'Numuneyi basıp cihazla ölçün; fark burada görünür.';
  static const String denemeOlculmedi = 'Henüz ölçülmedi.';
  static const String denemeArsivde = 'Arşivde';
  static const String denemeKosulFarkli =
      'Sonuç, istenen renkten farklı koşulda ölçülmüş; karşılaştırılamıyor.';
  static const String olculmedi = 'Ölçülmedi';
  static const String denemeTuttu = 'Tuttu: ΔE 2 ve altı.';
  static const String denemeTutmadi = 'Tutmadı: ΔE 2’nin üstünde.';
  static const String denemeyiDuzelt = 'Düzelt';
  static const String onayla = 'Onayla';
  static const String onaylandi = 'Reçete onaylandı.';
  static const String tutmadanOnayBaslik = 'Yine de onaylansın mı?';
  static const String tutmadanOnayAciklama =
      'Bu denemenin rengi istenene ΔE 2’den yakın ölçülmedi.';
  static const String hedefFotografiEtiketi = 'İstenen rengin fotoğrafı';
  static const String olcumBekletildi =
      'Bu ölçüm modele alınmadı: eklenince hesap öteki reçetelerde '
      'kötüleşti. Eski model kullanılıyor. Ölçümü kontrol edin.';
  static const String duzeltmeBaslik = 'Düzeltme';
  static const String ayniSarjaEkle = 'Aynı şarja ekle';
  static const String yeniSarj = 'Yeni şarj';
  static const String eklenecekler = 'Şarja eklenecekler';
  static const String hamBaz = 'Ham baz malzeme';
  static const String hamBazNedeni =
      'Karışımdan pigment çıkarılamaz; fazla pigment ham bazla seyreltilir.';
  static String eklemeSonrasi(String kg) => 'Ekledikten sonra baz: $kg kg';
  static const String eklemeTutmuyor =
      'Bu şarj makul bir eklemeyle tutmuyor. Yeni şarj hazırlayın.';
  static const String eklemeGerekmiyor = 'Eklenecek bir şey bulunmadı.';
  static const String yeniSarjYok =
      'Stoktaki pigmentlerle düzeltilmiş reçete bulunamadı.';
  static const String duzeltmeAciklama =
      'Bu denemede ölçülen gerçek sapma hesaba katıldı.';
  static String sonrakiDenemeKaydet(int n) => '$n. deneme olarak kaydet';
  static const String duzeltmeEksikBilgi =
      'Düzeltmek için önce denemenin cihaz ölçümünü girin.';
  static const String duzeltmePartiYok =
      'Bu denemenin parti miktarı yazılmamış. Reçetede Düzenle’ye basıp kaç '
      'kg hazırlandığını yazın.';
  static String eklemeArsivli(String kodlar) =>
      'Bu şarjda arşivdeki pigment var: $kodlar. Şarja ekleme yapmak için '
      'önce arşivden çıkarın ya da yeni şarj hazırlayın.';
  static const String bekletilenlerKatildi = 'Ölçümler modele katıldı.';
  static const String duzeltmePigment =
      'Denemedeki bir pigmenti model henüz tanımıyor. Ölçümünü modele katın '
      'ya da o pigmentten bir numune basıp ölçün.';
  static String duzeltmeNotu({
    required String kod,
    required String tarih,
    required String istenen,
    required String islem,
  }) =>
      'Düzeltme ($tarih), önceki deneme: $kod\n'
      'İstenen L*a*b*: $istenen\n$islem';
  static String islemEkleme(String kalemler) =>
      'Aynı şarja eklendi: $kalemler';
  static const String islemYeniSarj = 'Yeni şarj';
  static const String modeleKatma = 'Modele katma';
  static const String modeleKat = 'Modele kat';
  static const String modeleKatilmiyor = 'Modele katılmıyor';
  static const String modeleKatildi = 'Ölçüm modele katılacak.';
  static const String modeldenCikarildi = 'Ölçüm modele katılmayacak.';
  static String bekletilenOlcum(int n) =>
      '$n ölçüm modele alınmadı: eklenince doğrulama kötüleşti. Eski model '
      'kullanılıyor.';
  static const String yineDeModeleKat = 'Yine de modele kat';
  static const String ilkDenemedeTutan = 'İlk denemede tutan (ΔE 2 ve altı)';
  static const String ilkDenemeYok = 'Henüz ölçülmüş ilk deneme yok.';
  static String ilkDenemeOrani(int sayi, int tutan, int yuzde) =>
      '%$yuzde ($tutan / $sayi hedef)';
  static String ayAdi(int yil, int ay) => '${const [
        'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran', //
        'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
      ][ay - 1]} $yil';

  static const String modelDurumu = 'Model durumu';
  static const String modelDurumuAciklama =
      'Hesap reçetelerinizi ne kadar iyi tahmin ediyor?';
  static const String modelNasilSinandi =
      'Her reçete sırayla dışarıda bırakıldı, rengi kalan reçetelerden tahmin '
      'edildi ve cihaz ölçümüyle karşılaştırıldı.';
  static const String ortancaFark = 'Ortanca fark';
  static const String onda9Fark = '10 reçetenin 9’unda en çok';
  static const String tutanOran = 'ΔE 2 ve altı';
  static const String yeniYontem = 'Bu yöntem';
  static const String eskiYontem = 'Eski yaklaşık yöntem';
  static String sinananRecete(int n) => '$n reçeteyle sınandı.';
  static String sinanamayanRecete(int n) =>
      '$n reçete sınanamadı: içindeki bir pigment başka reçetede yok.';
  static String farkliKosulRecete(int n) =>
      '$n reçete kullanılmadı: ölçüm koşulu farklı ya da dalga boyu verisi '
      'yok.';
  static const String etkinBazYok = 'Baz malzeme yok';
  static const String etkinBazYokAciklama =
      'Önce Ayarlar’dan bir baz malzeme ekleyin.';
  static const String modelVerisiYok = 'Bu bazda cihaz ölçümü olan reçete yok.';
  static String numuneOnerisi(int n) =>
      'Şu $n pigmentten birer numune basarsanız doğruluk artar';
  static const String numuneOnerisiAciklama =
      'Tek başına ya da yalnız beyazla basıp cihazla ölçün, reçete olarak '
      'girin.';
  static String azRecetedeKullanilmis(int n) => 'Yalnız $n reçetede var';
  static const String miktariHepAyni = 'Miktarı hiç değişmemiş';
  static String hepBirlikte(String kod) =>
      'Hep $kod ile birlikte kullanılmış, etkisi ayırt edilemiyor';

  /// Kaydetme başarısız olunca SnackBar metni (TASARIM 15.4): bağlantı ve
  /// sunucu hatasında "yazdıklarınız duruyor"; diğer veri hatalarında
  /// hatanın kendi metni; bilinmeyen hatada sunucu metni.
  static String kaydetmeHatasi(Object hata) => switch (hata) {
        BaglantiYokHatasi() => kaydedilemediBaglantiYok,
        SunucuHatasi() => kaydedilemediSunucu,
        VeriHatasi(:final mesaj) => mesaj,
        _ => kaydedilemediSunucu,
      };
}
