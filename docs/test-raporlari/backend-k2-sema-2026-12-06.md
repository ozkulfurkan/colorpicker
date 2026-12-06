# Backend test raporu – K2 şema v2 (2026-12-06)

- Tester: backend-tester · Dal: `develop` (incelenen commit `0614610`, rapor tabanı `416a3b2`)
- Kapsam: `lib/core/veri/veritabani.dart` (v2 tabloları, v1→v2 göçü), `veri_hatalari.dart` (B-205),
  `zaman.dart` (B-207), `girdi_sinirlari.dart` (K2 sınırları), `lib/features/receteler/veri/` (model, soyut depo,
  Drift deposu, sağlayıcı, `recete_hesaplari.dart`), `drift_schemas/drift_schema_v2.json`,
  `test/yardimcilar/bellek_recete_deposu.dart`, mevcut K2 testleri.
- Ölçüt: `docs/KARARLAR.md` (en üstteki 2026-12-06 satırları: şema v2, uygulama notları, boş reçete, tek işlem,
  K2 sayı sınırları, B-205/B-207) ve `docs/SARTNAME.md` "Veri modeli".
- Ortam: Flutter 3.50.2 yerel. `flutter analyze` temiz; `flutter test` tamamı yeşil (yeni `skip`'ler hariç).
- Önceki rapor: `backend-k1-2026-12-06.md` (B-201..B-214).

## Genel sonuç

K2 şema v2 için **yüksek veya kritik bulgu yok.** Şema v2 kararı koda birebir yansımış: `recete` ve
`recete_kalem` sütunları, NOT NULL'lar, `kod` UNIQUE, `UNIQUE(recete_id, pigment_id)`, `oran_phr > 0` CHECK, yeni
tablolarda enum `IN (...)` CHECK'leri ve üç yabancı anahtarın hepsi `ON DELETE RESTRICT` (şemada `PRAGMA
foreign_key_list` ile doğrulandı; `.references()` yerine ham kısıt kararı doğru çalışıyor). v1→v2 göçü tek
işlemde, yalnız tablo ekliyor; eski pigment/baz verisi bit bit korunuyor, göç sonrası yabancı anahtarlar açık
ve `foreign_key_check` / `integrity_check` temiz. `ekle`/`guncelle` reçete + kalemleri tek işlemde yazıyor;
kalem yazımı ortasında hata çıkınca başlık, silinen kalem ve değişen oran/sıra dahil her şey geri alınıyor.
`cihaz_*` hiçbir yoldan yazılmıyor, güncelleme `ana_fotograf_id`'ye dokunmuyor. Zamanlar milisaniyeye kırpılmış,
`ORDER BY guncelleme_zamani` kronolojik (B-207 kapalı). Kod çakışması, kalem tekrarı ve birincil anahtar
çakışması ayrı ayrı eşleniyor (B-205 kapalı). Pigment stoğu/arşivi ve baz malzeme değişikliği hem `izle` hem
`arsivIzle` akışını yeniden yayıyor. Boş reçete yapılabilir değil; toplam 0, pigment sayısı 0.

Bulguların hepsi **düşük** ya da **bilgi** düzeyinde. En anlamlısı **B-302**: gram gösterimi ikili kayan nokta
yüzünden "yarım kuruşu" aşağı yuvarlıyor (0,5 phr × 201 g = 1,005 g → "1,00 g"). Reçete detay görevi
`gramYaz`'ı zaten değiştirecek (binlik ayırıcı kararı); B-302 ve B-303 o görevde birlikte kapatılabilir.

Not: gram gösterimindeki binlik ayırıcı ("1.234,50 g") yeni kararla kaldırılacak; bulgu sayılmadı. Yeni
testler ayırıcıya bağlı değil.

Önem: **Yüksek** = yanlış/kayıp veri riski · **Orta** = kapanıştan önce düzeltilmeli veya kararla ertelenmeli ·
**Düşük** = iyileştirme · **Bilgi** = not.

## Bulgular

| Kimlik | Önem | Dosya:satır | Açıklama | Önerilen düzeltme |
| --- | --- | --- | --- | --- |
| B-302 | Düşük | `lib/features/receteler/veri/recete_hesaplari.dart:34` (`gramYaz`) | `(gram * 100).round()` ikili kayan noktada yarım kuruşları aşağı yuvarlıyor: `gramHesapla(0.5, 201)` = 1,005 g → "1,00 g" (hesap makinesi 1,01); 2,5 phr × 107 g = 2,675 g → "2,67 g" (beklenen 2,68). Fark 0,01 g ama tartıdaki operatörün elle hesabıyla çelişir; B7 "0,01 g'a yuvarlanır" diyor. Test: `backend_k2_sema_tur_test.dart` › "B-302: yarım kuruş yukarı yuvarlanır" (skip). | Yuvarlamadan önce küçük bir düzeltme: `(gram * 100 + 1e-9).round()` ya da `double.parse(gram.toStringAsFixed(6))` üzerinden yuvarlama; ya da gramı `phr × baz_g` (henüz bölmeden) ile hesaplayıp `/ 100` işlemini kuruş tamsayısında yapın. Reçete detay görevinde (binlik ayırıcı değişikliğiyle birlikte). |
| B-303 | Düşük | `recete_hesaplari.dart:24, 29-42` | `gramHesapla` baz gramını denetlemiyor (negatif, NaN, sonsuz geçer). `gramYaz(-0.5)` işareti kaybediyor: `kurus ~/ 100` = 0, `kurus % 100` = 50 → "0,50 g". Formdaki sınır (0 < baz ≤ 1.000.000 g) tek koruma; formun dışında (ileride hedef renge reçete hesabı, CSV) yanlış ama makul görünen sonuç çıkar. Test: "B-303: negatif ya da sonsuz baz gramı geçersiz…" (skip). | `gramHesapla` içinde `0 < bazGram ≤ 1.000.000` ve sonlu değilse `ArgumentError`/`GecersizVeriHatasi`; `gramYaz` negatif değerde "– g" yazsın. Sınır `GirdiSinirlari.bazMiktariEnCok` olarak eklensin (KARARLAR "K2 sayı sınırları"). |
| B-301 | Düşük | `lib/features/receteler/veri/drift_recete_deposu.dart:106-112`; `test/yardimcilar/bellek_recete_deposu.dart:130-134` | `ReceteDeposu.guncelle` belgesi "Önce kayıt aranır: yoksa `KayitBulunamadiHatasi`; sonra `ekle` ile aynı kurallar" diyor; iki uygulamada da `girdi.normallestir()` aramadan önce çalışıyor. Olmayan kimlik + geçersiz girdi (ör. boş kod) `GecersizVeriHatasi` veriyor. K1'deki B-210 dersinin yarısı: kod çakışması için düzeltilmiş, doğrulama için değil. Kullanıcı etkisi yok denecek kadar küçük (silme yok); sözleşme ile kod ayrışıyor. Test: "B-301: guncelle önce kaydı arar…" (skip, iki uygulamada). | Ya kayıt aramasını `normallestir`'den önce yapın (Drift'te işlem içinde, Bellek'te başta) ya da belgeyi "Önce girdi doğrulanır, sonra kayıt aranır" diye düzeltin. İkisi de sözleşme testine yazılsın. |
| B-304 | Düşük | `test/yardimcilar/bellek_recete_deposu.dart:17-18, 51-56` | Sahte reçete deposunun `izle`'si yalnız kendi değişikliklerinde yayıyor; pigment stoğu/arşivi ya da baz malzeme değişince yeni liste yaymıyor (dosyada belgelenmiş). Drift deposu yayıyor ve `ReceteDeposu.izle` belgesi bunu sözleşme sayıyor. Liste ekranındaki "Şu an yapılabilir" filtresinin stok değişikliğine tepkisi widget testlerinde sahte depoyla doğrulanamaz; gerçek davranıştan sapma (B-209 ile aynı tür). | Sahte depo, pigment/baz depolarının `izle()` akışlarını dinleyip `_degisti`'yi tetiklesin; ardından "izle: pigment stoğu değişince liste yeniden yayılır" testi sözleşme grubuna taşınsın. |
| B-305 | Bilgi | `veri_hatalari.dart` (`KalemTekrarHatasi`), `drift_recete_deposu.dart:227-240` | Veritabanından gelen kalem tekrarı (yalnız eşzamanlı yazımda olası) `KalemTekrarHatasi('')` ile pigment kodu olmadan bildiriliyor; mesaj genel ("Aynı pigment reçetede iki kez var"). Normal yolda `kalemleriDenetle` kodlu mesajı veriyor. Kabul edilebilir. | Gerekirse hata metnindeki `pigment_id` ile kod aranabilir; şimdilik gerek yok. |
| B-306 | Bilgi | `veritabani.dart` (`recete`, `recete_kalem`) | Veritabanı düzeyinde yalnız `oran_phr > 0` var; `oran_phr ≤ 1000`, `0 < numune_kalinligi_mm ≤ 50`, `sira ≥ 0`, kod biçimi ve `renk_adi` boş olmama yalnız Dart'ta (KARARLAR "depo katmanında asıl denetim" ile uyumlu). K5 CSV içe aktarma ve ileride Supabase eşitlemesi mutlaka depo (`normallestir`) üzerinden yazmalı. | K5 içe aktarma tasarımında "tüm satırlar depo üzerinden" kuralı KARARLAR'a; Supabase şemasında aynı CHECK'ler SQL olarak. |
| B-307 | Bilgi | `veritabani.dart:274-283` (`_gocAdimi` `case 1`) | KARARLAR'da kayıtlı risk teyit edildi: `createTable` güncel tanımı kurar; ayrıca Drift `CREATE TABLE IF NOT EXISTS` kullandığından aynı adlı bir tablo/görünüm önceden varsa adım hatasız atlanır (yalnız SchemaVerifier testi yakalar). Bugün sorun değil (göç tek işlemde, yarım kalan v2 olamaz). | v3'te `case 1:` sabit v2 SQL'ine çevrilirken düz `CREATE TABLE` (IF NOT EXISTS'siz) kullanılsın. |
| B-308 | Bilgi | `recete_hesaplari.dart:8-9` | `toplamPhrHesapla` düz toplama: 0,1 + 0,2 = 0,30000000000000004. Hesap doğru; ekran ham değeri yazarsa çirkin görünür. | Reçete detay/liste görevinde toplam phr en çok 3 ondalıkla biçimlensin (formdaki phr hassasiyeti), UI testine bir örnek. |
| B-309 | Bilgi | `drift_recete_deposu.dart:31-95` | `izle` reçete + baz + kalem + pigment birleşimini her pigment/baz/reçete yazımında baştan okuyup grupluyor (sayfalama yok). Birkaç yüz reçetede sorun değil; binlerce reçete ve sık stok değişikliğinde liste ekranı her seferinde tüm arşivi yeniden kurar. | K5 performans kontrolünde 2.000 reçete × 5 kalemle ölçülsün; gerekirse liste için özet sorgu (toplam phr, sayı, yapılabilir SQL'de). |

## Kontrol listesi sonucu

| Madde | Durum |
| --- | --- |
| Veri modeli: `recete`, `recete_kalem` şartname + B1, B2, B5, B6, B8 + şema v2 kararı ile eksiksiz | Uygun (sütunlar, NOT NULL / isteğe bağlı alanlar, `foto_*` yok, `cihaz_*` var ve boş; testli) |
| Benzersiz kodlar (`recete.kod`, arşivliler dahil), `UNIQUE(recete_id, pigment_id)` | Uygun; eşzamanlı iki ekleme ve aynı dosyaya iki bağlantıda da `KodZatenVarHatasi` |
| Yabancı anahtarlar ve ON DELETE RESTRICT (B5) | Uygun: şemada üç FK RESTRICT; kullanılan pigment/baz/reçete silinemiyor, olmayan reçete/pigmente kalem yazılamıyor |
| CHECK kısıtları (`oran_phr > 0`, enum listeleri) | Uygun; üst sınırlar yalnız depoda (B-306) |
| Silme yok, arşiv | Uygun (`sil` metodu yok; arşivli reçete düzenlenince arşivde kalıyor) |
| Arşivli pigment / baz kuralları | Uygun: reçetede zaten olan arşivli pigment kalır ve oranı/sırası değişebilir; çıkarılınca geri eklenemez; başka reçeteye eklenemez; arşivli baz yalnız seçiliyken kalır, başka baza geçip dönülemez |
| Tek işlem (transaction) | Uygun: `ekle` ve `guncelle`'de kalem yazımı ortasında hata → başlık, silinen kalemler, değişen oran/sıra geri alınır |
| Toplam phr, pigment sayısı, yapılabilir (boş = false) | Uygun; arşivli-ama-stokta pigment yapılamaz; B-308 |
| phr → gram (B7) | Formül doğru; 0,001 phr × 100 g → "< 0,01 g", sınır 0,01 / 0,0149 / 0,015 doğru; B-302, B-303 |
| `cihaz_*` hiç yazılmaz, `ana_fotograf_id` korunur (B2) | Uygun (mevcut testler; `lib/` taraması) |
| Zaman damgaları: UTC, milisaniye, sıralama (B-207) | Uygun: mikrosaniyeli yerel saat kırpılıyor, ISO metin hep 3 hane + `Z`, `ORDER BY` kronolojik; reçete `tarih`'i yerel gün → UTC gece yarısı |
| Hata eşleme (B-205) | Uygun: `recete.kod` → `KodZatenVarHatasi`, kalem → `KalemTekrarHatasi`, `recete.id` PK ne kod ne kalem sayılıyor; B-301, B-305 |
| Akış güncellemesi | Uygun (Drift): pigment stoğu/arşivi ve baz adı değişince `izle` ve `arsivIzle` yeniden yayıyor; sahte depoda değil (B-304) |
| `BellekReceteDeposu` ↔ Drift sözleşme eşliği | Yeni senaryolarda iki uygulama aynı sonucu veriyor; fark yalnız B-304 |
| Göç v1 → v2 | Uygun: veri korunuyor, `user_version` 2, FK açık ve işliyor, `foreign_key_check` / `integrity_check` temiz, eski arşivli pigment kuralı göç sonrası da geçerli; B-307 |

### Uygulanamaz (kodu henüz yok)

- L\*a\*b\* aralıkları (B12), ΔE2000, `foto_lab` (fotoğraf tablosu) → K3.
- CSV içe aktarma ve hatalı satır raporu → K5 (B-306 notuyla).

## Bu turda eklenen testler

Yalnız `test/` altında yeni dosyalar; `lib/` ve mevcut testler değişmedi.

- `test/veri/backend_k2_sema_tur_test.dart` – 34 test (30 koşan, 4 `skip`):
  - Sözleşme eşliği (Drift + Bellek, 10 senaryo × 2): çıkarılan arşivli pigmentin geri eklenememesi, arşivli
    pigmentin başka reçeteye eklenememesi, arşivli baza geri dönülememesi, arşivli reçetenin düzenlenmesi,
    kalem sırası değişince kimliklerin korunması, tüm kalemleri kaldırma (boş reçete), bilinmeyen pigment/baz,
    gece yarısına yakın yerel tarih, mikrosaniyeli yerel saat; B-301 (skip)
  - Veritabanı düzeyi: FK listesi ve RESTRICT, kullanılan pigment/baz silinemez, olmayan reçeteye kalem
    yazılamaz, NOT NULL listesi, PK çakışması eşlemesi, eşzamanlı ve iki bağlantılı kod çakışması, zaman
    kırpma ve `ORDER BY`, baz adı / pigment arşivi / arşivdeki reçetenin akış güncellemesi, başarısız
    güncellemede oran ve sıranın geri alınması
  - Hesaplar: toplam/sayı/yapılabilir sınırları, gram en küçük ve en büyük oranlar, yuvarlama sınırları;
    B-302 ve B-303 (skip)
- `test/veri/goc/backend_k2_goc_test.dart` – 2 test: v1 verisiyle göç sonrası `user_version`, FK durumu,
  `foreign_key_check`, `integrity_check`, kısıtların işlemesi; göç sonrası depo ile reçete kaydı ve eski arşivli
  pigmentin yeni kalem olamaması.

`skip`'li testlerin kaldırılınca kırmızı olduğu yerelde doğrulandı.
