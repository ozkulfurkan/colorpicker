# UI test raporu – K1 pigment ekranları (2026-12-06)

Test eden: UI tester · Dal: `develop` (son commit `ed12fa8`) · Yöntem: **kod incelemesi** (ortamda Flutter yok).
Kapsam: pigment listesi + stok anahtarı, arşivlenen pigmentler, pigment formu (ekle / düzenle / arşivle / arşivden çıkar),
`lib/features/pigmentler/` ve `test/pigmentler/`. Karşılaştırma kaynağı: `docs/TASARIM.md` bölüm 7, `docs/SARTNAME.md`.

Yeni testler (`test/pigmentler/pigment_ui_denetim_test.dart`) bu oturumda **yerelde çalıştırılmadı**; ilk CI koşusunda doğrulanmalıdır.
Piksel genişliği tahminleri (UI-102, UI-103) Roboto için ortalama ~0,5 em karakter genişliğiyle hesaplandı; test yazı tipi
(FlutterTest, her karakter 1 em) gerçekten geniş olduğu için widget testiyle güvenilir doğrulanamaz, cihazda / tarayıcıda bakılmalı.

## Özet

| No | Önem | Ekran | Başlık |
| --- | --- | --- | --- |
| UI-101 | Orta | Pigment formu (web) | Tarayıcının geri tuşu "Kaydetmeden çıkılsın mı?" diyaloğunu atlıyor |
| UI-102 | Orta | Pigment formu (320 px, 1,3×) | "(isteğe bağlı)" alan etiketleri kesiliyor (tahmini) |
| UI-103 | Düşük | Arşivlenen pigmentler (1,3×) | AppBar başlığı "Arşivlenen pigm…" diye kesiliyor (tahmini) |
| UI-104 | Düşük | Pigment formu (düzenleme açılışı) | Her açılışta "Yükleniyor…" kısa süre yanıp sönüyor |
| UI-105 | Düşük | Liste, arşiv, form (hata durumu) | "Tekrar dene"ye basınca görünür geri bildirim yok |
| UI-106 | Düşük | Pigment bulunamadı | AppBar başlığı "Pigmenti düzenle"; düzenlenecek bir şey yok |
| UI-107 | Düşük | Pigment listesi | Stok bölgesinin üst/alt şeridi ölü alan |
| UI-108 | Düşük | Metinler / TASARIM 7.8 | Belge ile `Metinler` arasında küçük tutarsızlıklar |

Yüksek önemde bulgu yok. Şartnamedeki pigment akışları (listele, stok aç/kapa, ekle, düzenle, arşivle, geri al,
arşivden çıkar) baştan sona yapılabiliyor; ana işlerin hiçbiri 3 dokunuşu geçmiyor
(stok: 1; arşivle: satır → Arşivle → onay = 3; arşivden çıkar: arşiv bağlantısı → satır → Arşivden çıkar = 3).

## Yazılımcının eklediği iki metnin değerlendirmesi

| Metin | Karar | Gerekçe |
| --- | --- | --- |
| "Pigment bulunamadı" sayfası: başlık "Pigment bulunamadı", açıklama "Bu adreste bir pigment yok. Pigmentler listesinden seçebilirsiniz.", buton "Pigmentlere dön" | **Uygun**, TASARIM 7.8'e eklendi | `BosDurum` + isteğe bağlı `OutlinedButton` kalıbına (4.4) uyuyor; FAB olmadığı için buton serbest. Açıklama 66 karakter (≤ ~70 sınırı). "Siz" dili, teknik terim yok. Go_router'ın İngilizce sayfası yerine Türkçe çıkış yolu veriyor. "Adres" sözcüğü web'e özgü ama K1'de bu sayfaya yalnız elle yazılan / eski adresle gelinir. AppBar başlığı için UI-106'ya bakın. |
| "Pigment arşivden çıkarılamadı. Lütfen tekrar deneyin." | **Uygun**, TASARIM 7.8'e eklendi | "Pigment arşivlenemedi. Lütfen tekrar deneyin." ve "Pigment kaydedilemedi…" ile aynı kalıpta; SnackBar (4.5). İki yerde kullanılıyor: formda "Arşivden çıkar" hatası ve listede "Geri al" hatası. |

TASARIM.md 7.8 tablosuna dört sabit (`pigmentArsivdenCikarilamadi`, `pigmentBulunamadiBaslik`, `pigmentBulunamadiAciklama`,
`pigmentlereDon`) ve kullanıldıkları yerin kısa tarifi eklendi.

## Bulgular

### UI-101 · Orta · Web'de tarayıcı geri tuşu kaydedilmemiş değişikliği sormadan atıyor

- **Yer:** `lib/features/pigmentler/pigment_formu_ekrani.dart` satır 380–382 (`PopScope`), `lib/core/router/yonlendirici.dart` (form yolları).
- **Adımlar:** Web'de Pigmentler → "Yeni pigment" → Kod alanına bir şey yazın → tarayıcının geri tuşuna (veya Alt+←) basın.
- **Beklenen (TASARIM 7.4):** "Kaydetmeden çıkılsın mı?" diyaloğu.
- **Gerçekleşen (kod incelemesi):** `PopScope` yalnız uygulama içi geri (AppBar geri oku, iOS kaydırma hareketi, `maybePop`) için çalışır.
  Flutter web'de tarayıcı geri/ileri tuşu yönlendiriciye yeni adres olarak gelir (`setNewRoutePath`) ve `PopScope`'u sormaz;
  form diyalogsuz kapanır, girilenler kaybolur. iOS etkilenmez. Web ana platformlardan biri olduğu için Orta.
  Tarayıcıda doğrulanmalı (widget testiyle yakalanamaz).
- **Öneri (yazılımcı):** Form yollarına go_router'ın `GoRoute.onExit` geri çağrısını ekleyin (değişiklik varsa aynı diyaloğu gösterip
  `false` döndürür); `PopScope` iOS için kalsın. Davranışın tarayıcı geri tuşunda da tetiklendiği elle denenmeli.

### UI-102 · Orta · Küçük ekran + 1,3× yazıda "(isteğe bağlı)" etiketleri kesiliyor (tahmini)

- **Yer:** `pigment_formu_ekrani.dart` satır 531–582 (Tedarikçi, Kg fiyatı, Isı dayanımı, Notlar alanları).
- **Adımlar:** 320 × 568 ekran (iPhone SE 1. nesil, dar web penceresi), sistem yazı boyutu 1,3×, "Yeni pigment".
- **Beklenen (TASARIM 7.7):** "1,3× yazı boyutunda … form alanı etiketleri kesilmez."
- **Gerçekleşen:** `labelText` M3'te tek satır ve `…` ile kesilir. Alan iç genişliği 320 − 2×16 (sayfa) − 2×16 (iç boşluk) = 256 px.
  "Isı dayanımı (isteğe bağlı)" 27 karakter × 16 px × 1,3 × ~0,5 ≈ 281 px → "Isı dayanımı (isteğe b…" gibi kesilir;
  "Tedarikçi (isteğe bağlı)" ve "Kg fiyatı (isteğe bağlı)" (24 karakter ≈ 250 px) sınırda. 375 px ve üstünde sığıyor.
  Alan odaklanınca etiket küçülüp yukarı çıktığı için okunur; sorun boş, odaksız alandadır.
- **Öneri (grafiker karar verir):** Etiketleri kısaltmak (ör. etiket "Isı dayanımı", altında `helperText` "İsteğe bağlı")
  ya da 7.7'deki kuralı 375 px ve üstüyle sınırlamak. Kod düzeltmesi bu karara bağlı.

### UI-103 · Düşük · Arşiv sayfası başlığı 1,3× yazıda kesiliyor (tahmini)

- **Yer:** `lib/features/pigmentler/arsiv_ekrani.dart` satır 78 (`Metinler.arsivlenenPigmentlerBaslik`).
- **Adımlar:** 375 px genişlik, yazı 1,3×, Pigmentler → "Arşivlenen pigmentler (n)".
- **Gerçekleşen:** AppBar başlığı tek satır ve `…` ile kesilir. Başlık alanı ≈ 375 − 56 (geri oku) − 16 − 16 ≈ 287 px;
  "Arşivlenen pigmentler" 21 karakter × 22 px × 1,3 × ~0,52 ≈ 312 px → "Arşivlenen pigm…". 320 px'te 1,0× yazıda da sınırda.
- **Öneri (grafiker):** Daha kısa başlık (ör. "Pigment arşivi", 14 karakter) ya da kesilmeyi kabul edip belgeye yazmak.
  Liste sonundaki bağlantı satırı metni ("Arşivlenen pigmentler (n)") satır kaydığı için kesilmiyor; değişmesi gerekmez.

### UI-104 · Düşük · Düzenleme formu her açılışta kısa süre "Yükleniyor…" gösteriyor

- **Yer:** `pigment_formu_ekrani.dart` satır 36–48 (`pigmentProvider(id)` → `_DurumSayfasi(govde: Yukleniyor())`).
- **Adımlar:** Pigment listesinde bir satıra dokunun.
- **Gerçekleşen:** Pigment listede zaten yüklü olduğu hâlde form `getir(id)` ile yeniden okunur; `FutureProvider` en az bir kare
  `loading` verir, Drift ile birkaç kare sürer. Sayfa geçişi sırasında ortada dönen gösterge ve "Yükleniyor…" yanıp söner.
- **Beklenen (TASARIM 4.6):** "300 ms'den kısa yüklemelerde hiçbir şey gösterilmeyebilir"; sadelik ilkesi gereksiz görsel değişim istemez.
- **Öneri (yazılımcı):** Pigmenti önce `tumPigmentlerProvider`'ın elindeki değerden almak, yalnız bulunamazsa / doğrudan adresle gelindiğinde
  `getir` kullanmak; ya da `Yukleniyor`'u 300 ms gecikmeyle göstermek.

### UI-105 · Düşük · "Tekrar dene"ye basınca görünür geri bildirim yok

- **Yer:** `pigmentler_ekrani.dart` satır 115–118, `arsiv_ekrani.dart` satır 42–47, `pigment_formu_ekrani.dart` satır 37–53.
- **Adımlar:** Veri yüklenemesin (hata durumu) → "Tekrar dene".
- **Gerçekleşen:** Riverpod 2'de `invalidate` sonrası durum "yükleniyor + önceki hata" olur; kod önce `hasError`'a baktığı
  (formda `when` varsayılanı `skipLoadingOnRefresh: true` olduğu) için yeniden yükleme boyunca hata ekranı aynen kalır.
  İkinci deneme de başarısızsa ekranda hiçbir şey değişmez; kullanıcı butonun çalışıp çalışmadığını anlayamaz.
- **Öneri (yazılımcı):** `durum.isLoading` iken (yeniden yüklemede de) `Yukleniyor` göstermek; formda `when(skipLoadingOnRefresh: false, …)`.

### UI-106 · Düşük · "Pigment bulunamadı" sayfasının AppBar başlığı "Pigmenti düzenle"

- **Yer:** `pigment_formu_ekrani.dart` satır 59–74 (`_DurumSayfasi`).
- **Gerçekleşen:** Bulunamadı, yükleniyor ve hata sayfaları aynı "Pigmenti düzenle" başlığını kullanıyor. Yükleniyor/hata için doğru;
  bulunamadı sayfasında düzenlenecek pigment olmadığından başlık yanıltıcı.
- **Öneri (grafiker karar verir):** Bulunamadı sayfasında başlık "Pigmentler" (ya da başlıksız). Karar 7.8'deki notun yanına yazılmalı.

### UI-107 · Düşük · Stok bölgesinin üst ve alt şeridi ölü alan

- **Yer:** `pigment_liste_satiri.dart` satır 110–118 ve 146–149.
- **Gerçekleşen:** Satır en az 72 px, stok bölgesi 48 px ve dikey ortalı; sağ taraftaki üst/alt ~12 px'lik şeritlere dokunmak ne stoku
  değiştirir ne de formu açar (gövdenin `InkWell`'i yalnız sol bölümde). Tasarıma aykırı değil (≥ 48 px karşılanıyor), ama parmak
  hafif kaydığında "dokunuş boşa gitti" hissi verir.
- **Öneri (yazılımcı):** Satırı `IntrinsicHeight` / `CrossAxisAlignment.stretch` ile kurup stok bölgesini satır yüksekliğine uzatmak.

### UI-108 · Düşük · Metinler ve TASARIM 7.8 arasında küçük tutarsızlıklar

- **Yer:** `lib/core/l10n/metinler.dart` satır 133 ve TASARIM 7.8 tablosu.
- **Gerçekleşen:**
  - `metinler.dart`'taki "TASARIM 7'de olmayan, yazılımcının eklediği metinler (grafiker onayına)" yorumu, bu rapordaki 7.8 eklemesinden sonra
    güncel değil.
  - Kodda olup 7.8 tablosunda olmayan sabitler: `arsivlenenPigmentlerBaslik` ("Arşivlenen pigmentler"), `arsivBaglantiEtiketi(n)`,
    `duzenle` ("Düzenle"), `arsivde` ("arşivde"), `pigmentSatiriEtiketi(…)`, `stokEtiketi(…)`. Değerleri 7.3 ve 7.7'deki metinlerle birebir
    uyumlu; yalnız tabloda eksikler.
- **Öneri:** Yazılımcı yorumu kaldırsın; grafiker bu altı sabiti 7.8 tablosuna eklesin.

## Uygun bulunanlar (kısa)

- **Metinler:** Bütün görünen metinler `Metinler`'den geliyor; 7.8 tablosuyla birebir. Türkçe, yazım hatası yok, tırnaklar tipografik,
  "siz" dili tutarlı. Terimler tutarlı (pigment, arşiv, stok, kod).
- **Durumlar:** Liste: yükleniyor / hata + Tekrar dene / hiç pigment yok / etkin yok–arşivde var (TextButton istisnası) tanımlı.
  Arşiv: yükleniyor / hata / "Arşiv boş" tanımlı. Form: yükleniyor / hata / bulunamadı, alan hataları, kayıt, arşivleme ve arşivden
  çıkarma hataları tanımlı.
- **Ekran okuyucu:** Satır gövdesi (`button`, "<kod>, <ad>, <alt yazı>", ipucu "Düzenle"), arşiv satırında "…, arşivde", stok bölgesi
  (`MergeSemantics`, "<kod> <ad> stokta", `toggled`), arşiv bağlantısı (`button`, "Arşivlenen pigmentler, n pigment"), AppBar başlıkları
  (`header`), boş/hata başlıkları (`header`), kayıt sürerken "Kaydediliyor" etiketi, arşiv bilgi kutusu (`container`) tasarıma uygun.
  Uygulama `tr` yerelinde olduğundan geri okunun ipucu "Geri" okunuyor.
- **Dokunma alanları:** Satır ≥ 72, stok bölgesi ≥ 48, arşiv bağlantısı ≥ 56, butonlar 48, FAB 56, açılır liste öğeleri 48 (M3 varsayılanı),
  `materialTapTargetSize.padded`.
- **Geniş ekran:** Liste, arşiv, form ve "Kaydet" 640 px alanda; FAB içerik alanının sağ alt köşesinde; SnackBar en çok 608 px;
  diyaloglar en çok 400 px; AppBar başlığı içerik alanıyla hizalı.
- **Sadelik:** Listede arama, sayaç, filtre yok; her ekranda tek `FilledButton` ya da tek FAB; ek animasyon yok; başarılı stok
  değişiminde SnackBar yok.
- **Form akışı:** Doğrulama "Kaydet"te başlıyor, sonra yazdıkça; hatalı ilk alana kaydırma ve odak; kod çakışması alan hatası; kayıt
  sürerken alanlar ve geri çıkış kilitli; arşiv onayında kaydedilmemiş değişiklik uyarısı; klavye açılınca alt çubuk yukarı çıkıyor.

## Eklenen testler

`test/pigmentler/pigment_ui_denetim_test.dart` (11 test, yalnız test kodu; uygulama kodu değişmedi):

| Test | Kapsadığı tasarım maddesi |
| --- | --- |
| Stok bölgesi `toggled` durumu bildirir ve değişince günceller | 7.2, 7.7 |
| Arşiv bağlantı satırı: `button`, "Arşivlenen pigmentler, 1 pigment" | 7.1, 7.7 |
| Arşiv sayfası satırı: `button`, "P007, Krom Sarı, Sarı · Toz, arşivde" | 7.3, 7.7 |
| Arşivleme başarısız: form açık, "Pigment arşivlenemedi…" | 7.5 |
| Formda arşivden çıkarma başarısız: form açık, "Pigment arşivden çıkarılamadı…" | 7.6, 7.8 |
| Listede "Geri al" başarısız: bilgi çubuğu, pigment arşivde kalır | 7.5, 7.8 |
| Arşiv sayfası: hata durumu + "Tekrar dene" | 7.3 |
| Klavye açıkken (300 px) "Kaydet" klavyenin üstünde, ≥ 48 px | 7.4 |
| 1280 px: liste 640 px ortada, FAB içerik alanının sağ kenarında | 7.1 |
| 1280 px: form alanı ve "Kaydet" 640 px alanda, kenar 16 | 7.4 |
| 375 × 667 ve 1,3× yazıda liste ve düzenleme formu taşma hatası vermez | 2, 7.7 |

Test edilemeyen / açık kalan: tarayıcı geri tuşu (UI-101), gerçek yazı tipiyle etiket kesilmesi (UI-102, UI-103),
"Kaydediliyor" etiketinin görünmesi (sahte depoda kaydı bekletme düğmesi yok; gerekirse `BellekPigmentDeposu`'na `kayitBekletici` eklenebilir).
