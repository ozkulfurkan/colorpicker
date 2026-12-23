# Bulut mimarisi (K8 – Supabase)

Karar (KARARLAR 2026-12-07): veriler merkezi Supabase'de, internet şart (çevrimdışı yok),
Furkan yönetici (düzenler), çalışanlar izleyici (yalnız görür), hesapları Furkan açar
(açık kayıt kapalı), fotoğraflar Storage'da, mevcut yerel veri buluta taşınır.
Ücretsiz plan: 500 MB veritabanı, 1 GB dosya, 5 GB/ay çıkış trafiği, 1 hafta kullanılmazsa
duraklar, otomatik yedek yok.

Şema taslağı: `supabase/migrations/0001_ilk_sema.sql` (şema + RLS + Storage + tetikleyiciler
+ RPC). Yerel PostgreSQL 16'da, `auth`/`storage` şemaları taklit edilerek çalıştırıldı:
göç hatasız uygulanıyor; CHECK, benzersizlik, RLS (yönetici / izleyici / profilsiz / anon),
sütun yetkileri, arşiv kuralları, B-211 çakışması, parti tutarlılığı, fotoğraf dosyası
denetimi, `toplu_ekle`'nin yeniden çalıştırılabilmesi denendi. Gerçek Supabase'de ilk
çalıştırma CI'daki yerel Supabase işinde doğrulanacak (bölüm 9, adım A).

---

## 1. Postgres şeması

### Tablo eşlemesi

| Drift v5 | Postgres | Not |
| --- | --- | --- |
| `pigment`, `baz_malzeme`, `recete`, `recete_kalem` | aynı adlar, aynı sütunlar | |
| `fotograf` | `fotograf` + `genislik`, `yukseklik`, `boyut_bayt`, `mime`, `dosya_yolu` | |
| `fotograf_dosya` (BLOB) | **yok** → Storage nesnesi `fotograflar/<recete_id>/<fotograf_id>.jpg` | `dosya_yolu` üretilmiş sütun |
| — | `profil` (kullanici_id, rol) | yetki |

Tür eşlemesi: metin UUID → `uuid` (mevcut kimlikler v4 küçük harf; dönüşüm kayıpsız,
Postgres yine küçük harf döndürür, Dart'taki metin karşılaştırmaları bozulmaz). `REAL` →
`double precision` (Dart `double` ile birebir gidiş-dönüş). Bool → `boolean`. Zamanlar →
`timestamptz`, milisaniyeye kırpılır (B-207; web'de Dart `DateTime` milisaniyelidir).
`recete.tarih` → `date` (Dart'ta UTC gece yarısı → `YYYY-AA-GG`). `duzeltme_bilgisi` →
`jsonb` (sürüm ve yöntem CHECK'le doğrulanır; istemci okurken `jsonEncode` ile aynı metne
çevirir). Kimlikler istemcide üretilmeye devam eder (`yeniKimlik`), yoksa `gen_random_uuid()`.

### Kurallar

- **CHECK'ler** Drift v5 ve `GirdiSinirlari` ile birebir: kod `^[A-Z0-9._-]{1,20}$`, ad/renk adı/
  müşteri/tedarikçi 1–80 ve kırpılmış, notlar 1–2000, kg fiyatı 0–1 000 000, ısı 0–500, kalınlık
  0 < x ≤ 50, phr 0 < x ≤ 1000, parti 0 < x ≤ 10 000 ve 3 ondalık, sıra ≥ 0, birim g/kg/mg ve
  miktarla birlikte, L\*a\*b\* B12 aralıkları, bölge 0–1 ve fotoğrafın içinde, JPEG, 5 MB.
  Uzunluk `char_length` (SQLite `length` gibi karakter), kırpma `btrim` (SQLite `trim` gibi
  yalnız boşluk). Tarih alt sınırı 2000-01-01; üst sınır (bu yıl + 5) değişken olduğu için
  uygulamada kalır.
- **Sonlu sayı (G-703, G-305):** `double precision` NaN ve ±Infinity kabul eder. Her sayıya
  alt ve üst sınır yazıldığı için hepsi reddedilir (NaN her sayıdan büyük sayılır). Yalnız
  alt sınırı olan `giris_miktari`'na üst sınır 1e11 eklendi (CSV `miktar` biçimsel sınırı).
- **FK** hepsi `ON DELETE RESTRICT` (B5). `recete.ana_fotograf_id` artık gerçek FK:
  `(ana_fotograf_id, id) → fotograf (id, recete_id)` — ana fotoğraf aynı reçeteye ait olmak
  zorunda (yerelde yalnız depoda korunuyordu).
- **UNIQUE:** üç tabloda `kod` (arşivliler dahil, B4), `(recete_id, pigment_id)`. Kısıt adları
  sabit (`pigment_kod_key`, `recete_kod_key`, `baz_malzeme_kod_key`, `recete_kalem_pigment_key`);
  istemci hatayı bu adla eşler.
- **Zaman tetikleyicisi** (`ozel.zaman_damgasi`): eklemede verilen zaman korunur (taşıma),
  yoksa `now()`; güncellemede `guncelleme_zamani` kesin artar, `olusturma_zamani` değişmez.
- **Arşiv kuralları veritabanında da** (tetikleyici): arşivli pigment yeni kalem olamaz (var
  olan kalır), arşivli baz yeni seçilemez (seçili olan kalır), arşivli fotoğraf ana olamaz,
  ana fotoğraf arşivlenemez, fotoğraf satırı Storage'da dosyası yoksa eklenemez, partili
  reçetenin her kaleminde miktar dolu / partisizde boş (işlem sonunda, DEFERRABLE).
  Gerekçe: artık birden çok istemci ve doğrudan API var; tek doğru kaynak veritabanı olmalı.
  Depolar aynı denetimleri önceden yapmayı sürdürür (hızlı, Türkçe, alan bazlı hata).
- **Silme yok** (B5): yalnız `recete_kalem` silinebilir (düzenlemede kalem çıkarma). Diğer
  tablolarda silme yetkisi verilmez.
- **`cihaz_*` yazılmaz:** `authenticated` rolüne bu sütunlar için INSERT/UPDATE yetkisi
  verilmez (sütun düzeyinde GRANT). Faz 1'de yeni göçle açılır. `foto_*` yalnız `fotograf`
  tablosunda; fotoğraf eklendikten sonra yalnız arşiv bayrağı değişebilir.
- Normalleştirme (kırpma, büyük harf, görünmez karakter silme) **istemcide kalır**; veritabanı
  yalnız sonucu denetler (kırpılmamış ya da küçük harfli kod CHECK'e takılır).
- Tohum: 5 varsayılan baz (B9) göçte eklenir.

## 2. Yetki

- **`profil`** (`kullanici_id` → `auth.users`, `rol` `yonetici` | `izleyici`). Furkan panelden
  hesap açınca tetikleyici satırı **izleyici** olarak oluşturur. Uygulama yalnız kendi satırını
  okur; rol değiştirme yalnız SQL editörü / servis rolüyle (istemciye yazma yetkisi yok).
- Yardımcılar `ozel` şemasında (API'ye açık değil): `ozel.uye_mi()`, `ozel.yonetici_mi()`
  (`security definer`, `search_path = ''`).
- **RLS:** okuma = profili olan oturum (yönetici + izleyici; profilsiz bir hesap hiçbir şey
  görmez); ekleme/güncelleme = yalnız yönetici; silme = yalnız yönetici, yalnız `recete_kalem`.
  `anon` rolünün hiçbir tabloda ve RPC'de yetkisi yok. RLS'nin altında ayrıca tablo/sütun
  GRANT'ları (ikinci kat).
- **İki adımlı doğrulama (TOTP, göç 0002):** yönetici her yeni girişte telefonundaki 6 haneli kodu da yazar.
  Kural arayüzde değil veritabanında: `ozel.yonetici_mi()` yalnız `aal2` (kod girilmiş) oturumda doğru döner;
  bütün yazma politikaları, Storage yüklemesi ve RPC'ler buna bağlıdır. Kurulumdan sonra **okuma** da kod ister
  (`ozel.uye_mi()`): parolası çalınan yöneticinin reçeteleri yalnız parolayla okunamaz. İzleyiciden kod istenmez.
- **Furkan'ın kendini yönetici yapması:** ilk kurulumda SQL editörüne tek satır (bölüm 9).
  E-posta depoya yazılmaz; göçte e-posta yok.
- **Storage:** özel kova `fotograflar` (public değil), `file_size_limit` 5 MB,
  `allowed_mime_types` yalnız `image/jpeg`. Okuma: üyeler. Yükleme: yönetici, yol
  `<recete_uuid>/<fotograf_uuid>.jpg` biçiminde ve reçete var olmalı. Güncelleme/silme
  politikası yok (fotoğraf değişmez, silinmez).
- **Gösterim:** imzalı URL yerine **kimlikli indirme** (`storage.from('fotograflar').download`).
  Gerekçe: `FotografDeposu.baytGetir` zaten bayt döndürüyor (ekranlar değişmez), bağlantı
  adresi sızamaz, CSP `img-src`'ye Supabase eklenmez. İndirilen baytlar oturum boyunca
  bellekte önbelleklenir (dosya değişmediği için önbellek hiç bayatlamaz; çıkış trafiği azalır).

## 3. İyimser eşzamanlılık (B-211)

Kural tetikleyicide, tek yerde: bir UPDATE `guncelleme_zamani` gönderirse bu **beklenen**
değerdir; kayıttakiyle aynı değilse `RR409` hatası ("Bu kayıt siz düzenlerken değiştirildi.
Sayfayı yenileyip yeniden deneyin."). Göndermezse denetim yok.

- Form kaydı (pigment, baz, reçete) beklenen zamanı gönderir → çakışma yakalanır (B-211:
  listeden yapılan stok değişikliği formun eski `stokta` değeriyle ezilmez).
- Tek alanlı işlemler (arşivle, stok değiştir, ana yap) göndermez → son yazan kazanır (zararsız).
- Depo arayüzüne ek: `guncelle(id, girdi, {required DateTime beklenen})` — form, açıldığında
  okuduğu kaydın `guncellemeZamani`'nı verir. Bellek depoları da aynı kuralı uygular.
- Satır yoksa güncelleme 0 satır döner → istemci `KayitBulunamadiHatasi`.

## 4. Çok tablolu işlemler (RPC)

Postgres işlevleri, `security invoker` (RLS ve GRANT'lar aynen geçerli), `search_path = ''`,
her çağrı tek işlem. İzleyici çağırırsa `42501`.

| İşlev | Ne yapar |
| --- | --- |
| `recete_ekle(p_recete, p_kalemler)` | reçete + kalemler |
| `recete_guncelle(p_id, p_beklenen, p_recete, p_kalemler)` | B-211 denetimi + kalemleri eşitler (Drift `_kalemleriYaz` ile aynı: çıkan silinir, kalan kimliğini korur, yeni eklenir) |
| `fotograf_ekle(p_fotograf, p_ana_yap)` | dosya yüklendikten sonra satır; ana yoksa ya da istenirse ana yapar |
| `tasima_ekle(p)` | Yalnız "Buluta taşı": `toplu_ekle` ile aynı, ama arşivli pigment ya da bazı kullanan eski reçete de eklenir (göç 0002) |
| `toplu_ekle(p)` | CSV/ZIP içe aktarma ve buluta taşıma: baz, pigment, reçete, kalem, fotoğraf, ana fotoğraf, en son arşiv bayrakları. Aynı **kimlik** varsa satır atlanır (yeniden çalıştırılabilir), aynı **kod** başka kimlikle varsa 23505 (istemci aynı kodu önceden "Atlandı" sayar, K5) |

Tek tablolu işler (pigment/baz ekle-güncelle, arşivle, stok, ana yap, fotoğraf arşivle)
doğrudan PostgREST ile (`from(...).insert/update`).

## 5. İstemci

- **Paket:** `supabase_flutter: ^2.18.3` (pub.dev'deki son sürüm, Dart ≥ 3.9 / Flutter ≥ 3.35;
  CI Flutter 3.50.2 uygun). Siber tester onayı gerekir. `drift` ve `drift_flutter` taşıma
  bitene kadar kalır.
- **Yapılandırma:** `--dart-define=SUPABASE_URL=… --dart-define=SUPABASE_ANON_KEY=…`
  (`String.fromEnvironment`). İkisi boşsa uygulama "Yapılandırma eksik" ekranı gösterir
  (sessiz yerel moda düşmez). Anahtar alanına yeni "publishable" anahtar da yazılabilir.
- **Oturum:** e-posta + parola (`signInWithPassword`). Kayıt ve "parolamı unuttum" ekranı yok;
  parola sıfırlamayı Furkan panelden yapar (sadelik, açık kayıt kapalı). Oturum
  kalıcı: mobilde güvenli depoda (`GuvenliOturumSaklama`: iOS Keychain, Android Keystore; yalnız bu
  cihazda, yedeğe girmez), web'de localStorage (tarayıcıda güvenli depo yok; koruma katı CSP).
  Erişim anahtarı kendiliğinden yenilenir.
- **Rol:** `profil`'den okunur (`rolProvider`). Profil yoksa "Hesabınız etkin değil, Furkan'a
  başvurun". İzleyicide ekle/düzenle/arşivle/içe aktar düğmeleri **gösterilmez** (devre dışı
  değil; sadelik). Asıl koruma RLS'de.
- **Depolar:** her soyut arayüzün `Supabase*Deposu` uygulaması (`lib/features/*/veri/`),
  sağlayıcılar Supabase'e bağlanır. Testlerde bellek depoları aynen kalır (ekran testleri
  değişmez); Supabase depoları CI'da yerel Supabase'e karşı birim testiyle sınanır.
  PostgREST tek istekte en çok 1000 satır döndürür → listelerde `range()` ile sayfalama.
- **`izle` (Stream) → Realtime yok; çek/yenile.** Akış: ilk açılışta çeker; aynı depodan yapılan
  her yazmadan sonra, uygulama öne gelince (`AppLifecycleState.resumed`) ve listede aşağı
  çekip "yenile" ile yeniden çeker. Gerekçe: yazan tek kişi (Furkan) kendi değişikliğini hemen
  görür; izleyicinin birkaç dakikalık gecikmesi sorun değil; Realtime yayın, RLS'li abonelik,
  yeniden bağlanma ve CSP `wss:` ek karmaşıklık. Gerekirse sonra eklenir, arayüz değişmez.
- **Hata eşleme** (tek işlev `bulutHatasi(Object) → VeriHatasi`):

  | Kaynak | Uygulama hatası / metin |
  | --- | --- |
  | Ağ yok, zaman aşımı, `SocketException`, `ClientException` | yeni `BaglantiYokHatasi`: "Bağlantı yok. İnterneti kontrol edip yeniden deneyin." |
  | `RR409` | yeni `CakismaHatasi` (metin yukarıda) |
  | `RR404`, güncellemede 0 satır | `KayitBulunamadiHatasi` |
  | `RR422` + `detail` (`arsivli_pigment`, `arsivli_baz`, `arsivli_fotograf`, `ana_arsivlenemez`, `kalem_tekrari`, `miktar_tutarsiz`, `dosya_yok`), `hint` = kod | mevcut hata sınıfları |
  | `23505` + kısıt adı | `KodZatenVarHatasi` / `KalemTekrarHatasi` |
  | `23514`, `23502`, `22P02` | `GecersizVeriHatasi` |
  | `42501`, HTTP 401/403 | yeni `YetkiYokHatasi`: "Bu işlem için yetkiniz yok." |
  | JWT süresi doldu, yenilenemedi | giriş ekranına dönüş |

  Ekranların mevcut hata ekranı ve "Tekrar dene" düğmesi (K7) bağlantı hatasında da kullanılır.
- **Drift:** tek kaynak Supabase. Drift yalnız **taşıma için** K8 boyunca tutulur (yerel veriyi
  okumak), taşıma bittikten ve Furkan doğruladıktan sonra ayrı adımda kaldırılır (paket,
  `veritabani.dart`, Drift depoları ve testleri, `web/sqlite3.wasm`, `drift_worker.js`).
- **CSP:** `connect-src 'self' https://<proje>.supabase.co`. Adres depoda yok; CI web
  derlemesinden sonra `build/web/index.html` içindeki `connect-src 'self'`'i `SUPABASE_URL`'den
  türetilen tam adresle değiştirir (joker `*.supabase.co` değil).

## 6. Göç yönetimi ve anahtarlar

- Göçler depoda: `supabase/migrations/NNNN_ad.sql`, yalnız ileri, geriye uyumlu (önce ekle,
  sonra kaldır). Furkan SQL editörüne yapıştırmaz (hata ve unutma riski; kayıt tutulmaz).
- **CI işi `veritabani-goc`:** yalnız `main` push'unda, testlerden sonra, `web-yayin`'dan
  **önce** (yeni uygulama yeni şemayla açılsın): `supabase db push --db-url "$SUPABASE_DB_URL"`.
  Tek gizli: `SUPABASE_DB_URL` (Session pooler bağlantı dizesi, parolası içinde; GitHub
  runner'ları IPv6 doğrudan bağlantıya erişemez). GitHub ortamı `supabase`, yalnız `main`
  dalı. `SUPABASE_ACCESS_TOKEN` + proje kimliği yolu **seçilmedi**: kişisel erişim anahtarı
  hesaptaki bütün projelere (silme dahil) yetki verir; veritabanı parolası yalnız bu projeye.
  Gizli yoksa iş atlanır.
- **CI işi `veritabani-test`** (her push, gizli gerekmez): `supabase start` ile yerel Supabase,
  göçler uygulanır, `supabase test db` (pgTAP; `supabase/tests/`) ve Supabase depolarının Dart
  testleri. Yerel yığının anahtarları herkesçe bilinen geliştirme anahtarlarıdır.
- **Uygulama derlemesi:** `SUPABASE_URL` ve `SUPABASE_ANON_KEY` GitHub gizlileri,
  `--dart-define` ile web derlemesinde (`analiz-test-web`, yalnız `main`'de; PR derlemesinde
  boş → "Yapılandırma eksik") ve TestFlight işinde.
- **Anon anahtar istemcide görünür, bu bilerek kabul edilir:** derlenmiş uygulamada herkes
  okuyabilir; tek başına hiçbir veriye erişmez (anon rolünün yetkisi yok, kayıt kapalı). Bütün
  koruma RLS + GRANT'tadır. `service_role` anahtarı ve veritabanı parolası **asla** istemciye
  ve depoya girmez.

## 7. Taşıma (yerel → bulut)

**Karar: uygulama içi tek seferlik "Buluta taşı", öncesinde zorunlu ZIP yedeği.** Yalnız ZIP
yolu seçilmedi: K5 ZIP'i **fotoğrafları içermez** (KARARLAR K5 kapsam dışı). Fotoğraf
kaybolursa Foto L\*a\*b\* da kaybolur; Renk bul ve öneri motoru boş kalır.

Akış (yalnız yönetici, yalnız cihazda yerel veri varsa Ayarlar'da görünür):
1. "Önce yedek indirin" → mevcut ZIP dışa aktarma (değişmeden).
2. "Buluta taşı": yerel Drift okunur; bazlar **koda göre** buluttakilerle eşlenir (tohumlar
   farklı kimlikli), diğer bütün kimlikler ve zamanlar **korunur**; fotoğraflar
   `<recete_id>/<fotograf_id>.jpg` olarak yüklenir (zaten varsa atlanır), sonra `toplu_ekle`
   parçalar halinde çağrılır. Kimlik korunduğu için yarıda kesilirse yeniden çalıştırılabilir.
3. Sonuç: sayılar (bulut / yerel). Yerel veri silinmez; Drift kaldırılana kadar dokunulmaz.

Önemli: web'de yerel veri tarayıcı **kaynağına** bağlıdır. Yeni sürüm aynı adreste
(`renk-recetesi.pages.dev`) yayınlanmalı ve taşıma Furkan'ın kullandığı tarayıcıda yapılmalı.
iOS dağıtılmadığı için iOS'ta taşınacak veri yok. ZIP içe aktarma ayrıca Supabase deposuna
yönlenir (`toplu_ekle`), yani yedekten geri yükleme de çalışır.

## 8. Yedek ve duraklamayı önleme

- **Haftada iki şifreli yedek (GitHub Actions `yedek.yml`, Pazartesi ve Perşembe 03:17 UTC,
  ayrıca elle "Run workflow"):** yalnız `main` dalında, ortam `supabase`. `tool/yedek_al.sh`:
  veritabanı dökümü (`roller.sql`, `sema.sql`, `veri.sql`) + fotoğraf dosyaları + kayıt sayıları
  (`ozet.txt`) tek `tar` içinde `gpg` AES256 ile şifrelenir (parola stdin'den). Düz metin yalnız
  geçici dizinde durur, her durumda silinir. Açık oturumlar ve tek kullanımlık kodlar yedeğe girmez.
  `YEDEK_PAROLASI` 20 karakterden kısaysa ya da depo herkese açıksa yedek alınmaz (iş kırmızı olur). Artifact `yedek-YYYY-AA-GG`, **14 gün** saklanır
  (özel depoda ücretsiz artifact alanı 500 MB; fotoğraflarla 30 gün sığmaz).
- **Fotoğraflar** salt okunur bir **yedek hesabıyla** (sıradan izleyici) indirilir: servis rolü anahtarı
  GitHub'a girmez, hesap sızsa bile hiçbir şey silinemez/değiştirilemez. Hesap yoksa yalnız veritabanı
  yedeklenir ve uyarı düşer. Bir fotoğraf eksikse yedek yine yüklenir ama iş kırmızı olur.
- **İkinci kopya (GitHub ve Supabase dışında):** önerilen en basit yol, ayda bir en yeni yedek
  dosyasını indirip kendi bilgisayarınıza ve Google Drive'ınıza koymak; dosya zaten şifreli, hesap ya da
  ücret gerekmez. Kendiliğinden olsun istenirse Cloudflare R2 (web yayını için Cloudflare hesabı var;
  R2'yi açmak ödeme yöntemi ister) işe tek adım olarak eklenir. Karar Furkan'da (DURUM.md).
- **Uygulamadaki ZIP dışa aktarma** kalır (Furkan'ın elindeki bağımsız kopya); Ayarlar'da
  hatırlatma yok (sadelik).
- **Duraklama:** ayrı bir "uyandırma" işi yok; yedek işi her çalıştırmada (haftada 2, en çok
  4 gün arayla) veritabanına bağlanıp sorgu çalıştırdığı için proje etkin kalır, bu yeterlidir.
  Ücretsiz plan 7 gün hareketsizlikten önce durdurmaz. Yedek gizlisi eksikse iş bağlanmaz ve
  duraklamayı önlemez. Proje yine durursa Furkan panelden "Restore" eder (veri kaybolmaz).

### Yedekten geri yükleme

`tool/geri_yukle.sh` tek komutla yapar; Claude'dan "yedeği geri yükle" diye isteyebilirsiniz. Değerleri sohbete yazmayın.

1. GitHub → depo → **Actions → Yedek** → istenen tarih → **Artifacts** → `yedek-...` indirin, ZIP'i açın.
2. **Boş** bir Supabase projesi açın (bölüm 9, 1-3. adımlar). Dolu projeye geri yükleme reddedilir.
3. Bilgisayarda `gpg`, `psql`, `python3` ve Supabase CLI 2.122.1 kurulu olmalı. Depo klasöründe:
   `DB_URL=… YEDEK_PAROLASI=… SUPABASE_URL=… SUPABASE_SERVIS_ANAHTARI=… tool/geri_yukle.sh yedek-TARIH.tar.gpg`
   Bağlantı satırı komut çalışırken bilgisayarın süreç listesinde görünür; yalnız kendi bilgisayarınızda çalıştırın.
   Betik şemayı göçlerden kurar, veriyi ve fotoğrafları yükler, kayıt sayılarını karşılaştırır.
4. GitHub'daki `SUPABASE_DB_URL`, `SUPABASE_URL`, `SUPABASE_ANON_KEY` gizlilerini yeni projeyle değiştirin.
   Kullanıcılar, parolaları ve iki adımlı doğrulama kurulumu da yedekten gelir.

**Neden göçlerden:** `supabase db dump` `auth.users` tetikleyicisini ve Storage politikalarını içermez, ayrıca Supabase'in
bazı iç tablolarına yazma yetkisi yoktur. Önceki tarif (`sema.sql` + `veri.sql`) denemede hata verdi; bu yüzden değişti.

**Deneme:** `tool/geri_yukleme_denemesi.sh` yerel Supabase'de uydurma veriyle baştan sona dener (yerel veriyi siler); CI'da `main`'de
de çalışır. Son sonuç: `docs/test-raporlari/backend-k8-2026-12-23.md`.

### Telefon kaybolursa (iki adımlı doğrulama)

1. **Anahtarı parola yöneticinize kaydettiyseniz** (kurulum ekranındaki "Anahtar"): yeni telefonda doğrulama uygulamasına
   elle ekleyin, normal girin.
2. **Kaydetmediyseniz:** bilgisayardan supabase.com'a girin → proje → **SQL Editor → New query**, e-postayı kendinizinkiyle değiştirip
   **Run** (ikinci satır kayıp telefondaki açık oturumu kapatır):
   `delete from auth.mfa_factors where user_id = (select id from auth.users where email = 'E-POSTANIZ');`
   `delete from auth.sessions where user_id = (select id from auth.users where email = 'E-POSTANIZ');`
   Sonra uygulamadan çıkıp yeniden girin; kurulum ekranı gelir.
3. İki durumda da uygulama parolanızı değiştirin (Authentication → Users). 1. yolu kullandıysanız 2. adımdaki `auth.sessions` satırını da çalıştırın.

Bu yol Supabase hesabınıza bağlıdır; Supabase hesabının kendi iki adımlı doğrulamasının kurtarma kodlarını da kâğıtta saklayın.

## 9. Furkan'ın yapacakları ve uygulama sırası

### Furkan'ın adımları (değerleri sohbete, e-postaya, dosyaya yazmayın)

1. supabase.com → ücretsiz hesap → **New project**: ad `renk-recetesi`, bölge **Central EU
   (Frankfurt)**, güçlü veritabanı parolası (parola yöneticisine kaydedin).
2. **Authentication → Sign In / Providers:** "Allow new users to sign up" **kapalı**, Email
   açık; Email içinde "Minimum password length" **12**.
3. **Connect** düğmesi → "Session pooler" bağlantı dizesini kopyalayın, `[YOUR-PASSWORD]`
   yerine 1. adımdaki parolayı yazın.
4. GitHub → depo → **Settings → Environments → New environment** `supabase`; "Deployment
   branches" → yalnız `main`. Bu ortama gizli: `SUPABASE_DB_URL` (3. adım), `YEDEK_PAROLASI`
   (en az 20 karakter; yedeği açmak için gerekir, kaybetmeyin).
5. **Project Settings → API Keys:** proje adresi (Project URL) ve "publishable" (ya da
   "anon") anahtar. GitHub → **Settings → Secrets and variables → Actions → New repository
   secret**: `SUPABASE_URL`, `SUPABASE_ANON_KEY`.
6. Ekip "şema kuruldu" deyince: **Authentication → Users → Add user → Create new user**:
   kendi e-postanız, parola, "Auto Confirm User" işaretli.
7. **SQL Editor → New query**, aşağıdaki satırda e-postayı kendi e-postanızla değiştirip
   **Run** (yalnız bir kez):
   `update public.profil set rol = 'yonetici' where kullanici_id = (select id from auth.users where email = 'E-POSTANIZ');`
   Sonuçta "1 row" görmelisiniz.
8. Çalışanlar için 6. adımı tekrarlayın (otomatik izleyici olurlar). Parola unutulursa:
   Users → kullanıcı → "Send password recovery" ya da yeni parola.
9. Yeni sürüm yayınlanınca, eski verinin olduğu **aynı tarayıcıda** uygulamayı açın, giriş
   yapın, Ayarlar → önce yedeği indirin → "Buluta taşı".

### Uygulama sırası (her adım ayrı commit, testli)

- **A. Veritabanı testi:** CI'ya `veritabani-test` işi + `supabase/tests/*.sql` (pgTAP): bu
  belgedeki her kural için bir test (RLS dört rol, CHECK sınırları, arşiv, B-211, RPC'ler).
  `supabase/config.toml` (`supabase init`). Göçteki hata varsa burada düzeltilir.
- **B. Göç işi:** `veritabani-goc` (main, ortam `supabase`, gizli yoksa atla).
- **C. Yapılandırma:** `supabase_flutter`, `BulutAyarlari` (`--dart-define`), başlatma,
  "Yapılandırma eksik" ekranı, CSP `connect-src` değiştirme adımı; duman testi giriş ekranının
  CSP ihlalsiz açıldığını denetler.
- **D. Oturum ve rol** (grafiker tasarımından sonra): giriş ekranı, `oturumProvider`,
  `rolProvider`, yönlendirici koruması, çıkış (Ayarlar), izleyicide yazma düğmelerinin gizlenmesi.
  Widget testleri sahte oturum/rol sağlayıcılarıyla.
- **E. Hata eşleme:** `bulutHatasi` + `BaglantiYokHatasi`, `CakismaHatasi`, `YetkiYokHatasi`,
  Türkçe metinler `Metinler`'de; birim testleri.
- **F. Depolar** (her biri ayrı adım): baz → pigment (`guncelle` beklenen zaman; arayüz,
  Drift ve bellek depoları da) → reçete (RPC) → fotoğraf (yükle + `fotograf_ekle`, indirme +
  bellek önbelleği) → aktarım (`toplu_ekle`, `yedekVerisi` sayfalı). Yenileme modeli (yaz →
  yeniden çek, öne gelince, aşağı çek). Testler yerel Supabase'e karşı.
- **G. Taşıma ekranı** (bölüm 7) ve testleri (Drift bellek içi → yerel Supabase).
- **H. Yedek işi** `yedek.yml`.
- **I. Tester turu** (RLS ve yetki ağırlıklı); Furkan taşımayı doğruladıktan sonra **J. Drift'in
  kaldırılması**.

## 10. Riskler

- **Yedek / duraklama:** bölüm 8 ile azaltıldı; ikinci kopya elle alınana kadar yedekler yalnız GitHub'da.
- **İmzalı fotoğraf adresi (G-904):** üye, görebildiği fotoğraf için uzun süreli adres üretebilir ve bu adres hesabı
  silindikten sonra da açılır. Ayrılan bir çalışanda şüphe varsa Supabase'den Storage imza (JWT) anahtarı yenilenir.
- **Tek yönetici:** Furkan hesabına erişemezse kimse düzenleyemez; Supabase hesabı sahibi
  olduğu için panelden kendi parolasını sıfırlayabilir.
- **Büyük içe aktarma:** `authenticated` rolünün sorgu zaman aşımı Supabase'de 8 sn. 20 000
  satırlık `toplu_ekle` sınırda olabilir; A/F adımında ölçülür, gerekirse rol için süre
  uzatılır (göçle) — işlem bölünmez (K5: tek transaction).
- **Yetim dosya:** yükleme başarılı, `fotograf_ekle` başarısızsa Storage'da satırsız dosya
  kalır (zararsız, birkaç yüz KB). Silme politikası bilerek yok.
- **Yarış:** aynı anda iki yönetici işlemi (ör. ana yap + arşivle) teorik olarak kuralı
  atlayabilir; tek yönetici olduğu için kabul.
- **Bayat görüntü:** Realtime yok; izleyici yenileyene ya da uygulamaya dönene kadar eski
  veriyi görür.
- **Taşıma kaynağa bağlı:** web adresi değişirse yerel veri yeni adreste görünmez; önce ZIP
  indirilmesi zorunlu tutulur.
- **Yerel sınama:** göç PostgreSQL 16'da taklit `auth`/`storage` ile denendi; gerçek Supabase
  (PG 15/17, gerçek Storage) ile ilk deneme A adımında.
- **Çıkış trafiği 5 GB/ay:** fotoğraflar oturum içinde önbelleklenir; 300 KB × ~16 000
  görüntüleme/ay sınıra kadar yeter.

## 11. Değişiklik geçmişi (göç 0002)

`public.gecmis`: `zaman`, `kullanici_id`, `kullanici_eposta`, `tablo` (reçete / kalem / pigment), `kayit_id`, `recete_id`, `islem`
(ekleme / değişiklik / silme), `eski`, `yeni` (JSON). Yalnız tetikleyici yazar; aynı kaydetmenin satırları aynı `islem_no`'yu taşır.
Hiçbir rol (servis rolü ve tablo sahibi dahil) satır değiştiremez, silemez, tabloyu boşaltamaz. Okuma: üyeler. Pigment ve baz kodu o günkü hâliyle
kopyalanır; kullanıcı silinse de kayıt kalır. Yalnız sıra ya da zaman damgası değişikliği yazılmaz. Göçten önceki değişiklikler yoktur.
Ekran: reçete detayı → "Geçmiş" (TASARIM 16.3).

## 12. Cihaz ölçümleri (göç 0003)

`public.cihaz_olcum`: reçete başına çok ölçüm; arşivsiz olanlardan en çok biri `gecerli` (kısmi tekil dizin). `reflektans` 0–1 dizisi + `baslangic_nm`, `adim_nm`.
`public.ayar`: anahtar → JSON (ilk anahtar `olcum_kosullari`). Yetki öteki tablolarla aynıdır: üyeler okur, yönetici `aal2` ile yazar, doğrudan silme yok.
RPC: `olcum_kaydet`, `olcum_gecerli_yap`, `olcum_arsivle`, `olcum_toplu_ekle` (var olan kimlik atlanır; istemci 200'lük parçalar gönderir),
`recete_ekle` / `recete_guncelle` isteğe bağlı `p_olcum`. Ölçüm değişiklikleri `gecmis`'e yazılır. Yedek ve geri yükleme iki tabloyu da kapsar.

## 13. Hedef ve deneme (göç 0004)

- `hedef`: istenen renk. L\*a\*b\*, isteğe bağlı dalga boyu, ölçüm koşulu, isteğe bağlı fotoğraf (`fotograflar/<hedef>/<hedef>.jpg`, aynı özel kova).
- `recete.hedef_id` ve `recete.deneme_no`: hedefin denemeleri sırayla. Numarayı sunucu verir; aynı hedefte iki deneme aynı numarayı alamaz.
- `cihaz_olcum.modele_dahil`: kapalıysa ölçüm saklanır ama formülasyon modeline girmez.
- `recete_ekle` hedefi de alır; reçete, kalemler, ölçüm ve hedef tek işlemde yazılır. Hedef önceden varsa yalnız bağlanır.
- Yetki aynıdır: okuma etkin kullanıcı, yazma yalnız iki adımı geçmiş yönetici. Yedek ve geri yükleme hedef fotoğraflarını da kapsar.
- CSV/ZIP dışa aktarma hedefi içermez; hedefler veritabanı yedeğindedir.

`ayar` tablosundaki `model:<baz kimliği>` kaydı hangi ölçümlerin modele alındığını ve
hangilerinin bekletildiğini tutar (yalnız yönetici yazar, herkes okur).
