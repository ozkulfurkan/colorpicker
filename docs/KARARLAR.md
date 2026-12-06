# Kararlar

Proje müdürünün ve Furkan'ın kararları. Her satır: tarih · karar · kısa gerekçe. En yeni en üstte.

| Tarih | Karar | Gerekçe | Veren |
| --- | --- | --- | --- |
| 2026-12-06 | K2 sayı sınırları (TASARIM 9 önerileri onaylandı): oran_phr 0 < x ≤ 1000, formda en çok 3 ondalık; numune kalınlığı 0 < x ≤ 50 mm, en çok 2 ondalık; detaydaki baz malzeme miktarı 0 < x ≤ 1.000.000 g (kaydedilmez). Depo katmanında asıl denetim phr ve kalınlık için | Gerçekçi üst sınırlar, sonsuz/aşırı değer girmesin | Proje müdürü |
| 2026-12-06 | K2 şema v2: `recete` (id, kod UNIQUE, renk_adi, renk_ailesi, baz_malzeme_id → baz_malzeme RESTRICT, numune_kalinligi_mm REAL ops., durum textEnum varsayılan `deneme`, musteri ops., tarih ops. (gün, UTC gece yarısı), notlar, arsivlendi, ana_fotograf_id metin ops. (FK K3'te), cihaz_l/a/b ops. (Faz 1'e kadar yazılmaz), zaman damgaları) ve `recete_kalem` (id, recete_id → recete RESTRICT, pigment_id → pigment RESTRICT, oran_phr REAL CHECK > 0, sira INT, UNIQUE(recete_id, pigment_id), zaman damgaları). Yeni tablolarda enum `IN (...)` CHECK'leri (B-206'nın yeni tablolar kısmı); v1→v2 göçü yalnız tablo ekler | Şartname + B1..B12; eski tabloları yeniden kurmak bu adımda gereksiz risk | Proje müdürü |
| 2026-12-06 | Boş reçete (kalemi yok) "şu an yapılabilir" sayılmaz; toplam phr 0, pigment sayısı 0 gösterilir | Yapılacak bir şey yok; filtre yanıltmasın | Proje müdürü |
| 2026-12-06 | Reçete kalemleri depoda tek işlemle (transaction) kaydedilir: `kaydet(recete, kalemler)` eski kalemleri silip yenilerini yazar; aynı pigment iki kez → `KalemTekrarHatasi`; arşivli pigment yeni kalem olarak eklenemez (zaten kalemde olan kalabilir) | B5, B6; yarım reçete kalmasın | Proje müdürü |
| 2026-12-06 | v2 ile birlikte kapatılır: B-205 (UNIQUE hatası tablo.sütun ile ayırt edilir), B-207 (depo zamanları milisaniyeye kırpılır) | Yeni tablolar aynı hatalarla doğmasın | Proje müdürü |
| 2026-12-06 | Göç testleri (B-208): `make-migrations` yerine CI `drift_dev schema dump` + `schema generate --data-classes --companions drift_schemas/ test/veri/goc/generated/` çalıştırır; `generated/` commit edilmez (`.g.dart` kuralı gibi); `test/veri/goc/goc_test.dart` SchemaVerifier ile her eski sürümden en yeniye göçü doğrular; güncel sürümün dökümü yoksa, kodla uyuşmazsa veya v1..vN arasında boşluk varsa CI kırmızı | `make-migrations` tek sürümde yardımcı üretmez ve dökümü alt klasöre taşır; düz `drift_schemas/` korunur | Proje müdürü |
| 2026-12-06 | K1 kapanışında ertelenenler: B-208 (göç testleri/SchemaVerifier) K2 şeması v2'den ÖNCE; UI-202, UI-104/105/107, B-205..B-212, G-205 (CSP), G-206 (kullanılmayan paketler) K2/K5'e; G-207 (yerel veri yedeği) K5 CSV dışa aktarmayla | Yüksek/kritik değil, K1 kapanışını engellemez | Proje müdürü |
| 2026-12-06 | Liste→form gezinmeleri `context.push` yerine `TekGezinme.push` ile yapılır (çift dokunuşta iki form açılmaz, UI-201) | Eski değerli formun yeni kaydı ezmesini önlemek | Proje müdürü |
| 2026-12-06 | Girdi sınırları (depo katmanında asıl denetim, formda maxLength): kod 1–20, yalnız `A-Z 0-9 - _ .`, Türkçe harfler ASCII'ye çevrilir (B4'e ek); ad/tedarikçi 80, notlar 2000; kg fiyatı 0–1.000.000 sonlu, formda en çok 2 ondalık (kayıtlı değer değişmedikçe sorulmaz); ısı dayanımı 0–500 °C. Şema v1 değişmedi | B-201, G-201..G-204: görünmez karakter ve sonsuz değer girmesin | Proje müdürü |
| 2026-12-06 | Pigment formu ayrı tam sayfa (alt menüsüz); arşive liste sonundaki "Arşivlenen pigmentler (n)" satırıyla gidilir; stok anahtarı onaysız, anında kaydedilir | Dokuz alan alt sayfaya sığmaz; tek ana iş | Proje müdürü |
| 2026-12-06 | Drift web dosyaları depoya konmaz; CI'da `build/web/` içine indirilir (drift_worker.js drift-2.31.0, sqlite3.wasm sqlite3-2.9.4) ve SHA-256 ile doğrulanır. Paket sürümü değişirse dosya sürümleri ve özetler de güncellenir | Lock ile eşleşen sürüm, depo şişmez | Proje müdürü |
| 2026-12-06 | Şema dökümleri `drift_schemas/` altında; CI her koşuda kodla karşılaştırır, uyuşmazsa kırmızı | Göçler test edilebilir kalsın (A4) | Proje müdürü |
| 2026-12-06 | `.g.dart` dosyaları commit edilmez, CI'da build_runner ile üretilir | Ortamda Flutter yok; tek kaynak kod | Proje müdürü |
| 2026-12-06 | Veri katmanı: `lib/core/veri/` (veritabanı, kimlik, sabit listeler, hatalar) + `lib/features/<özellik>/veri/` (model, soyut depo, Drift deposu, sağlayıcı); depolar kendi modellerini döndürür | Ekranlar Drift'e bağlı kalmasın; Supabase ileride ikinci uygulama | Proje müdürü |
| 2026-12-06 | UUID v4 ek paket olmadan `Random.secure()` ile üretilir; `stokta` varsayılanı true, `isi_dayanimi_c` tamsayı °C | Lock dosyası değişmeden ilerlemek | Proje müdürü |
| 2026-12-06 | Geniş ekranda AppBar başlığı 640 px içerik alanının soluna (+16 px) hizalanır; alt menü 640 px ortalı, zemini tam genişlik (UI-04) | Tek sütunlu sade görünüm | Proje müdürü |
| 2026-12-06 | B13: Web'de fotoğraf baytlarının saklama yeri ve `numune_bolgesi`/`duzeltme_bilgisi` biçimi K3 başında kararlaştırılır | K1/K2'yi engellemiyor | Proje müdürü |
| 2026-12-06 | B12: L\* 0–100, a\*/b\* −128…127 dışındaki değerler depo katmanında reddedilir | Bozuk veri girmesin | Proje müdürü |
| 2026-12-06 | B11: `kg_fiyati` REAL, birim TL/kg; tarihler ISO metin (`store_date_time_values_as_text: true`), UTC | CSV ve Supabase uyumu | Proje müdürü |
| 2026-12-06 | B10: `not` sütunu yerine her tabloda `notlar` | SQL ayrılmış kelime | Proje müdürü |
| 2026-12-06 | B9: Baz malzeme tohumları yalnız `onCreate`'te: TPR, PVC-MIK (PVC Mikrolayt), PVC-AIR (PVC Airblow), TPU, DIGER (Diğer) | Her açılışta çoğalmasın | Proje müdürü |
| 2026-12-06 | B8: Sabit listeler ASCII anahtarlı Dart enum + Drift `textEnum`; Türkçe adlar `Metinler`'de. `pigment.tip`: toz, masterbatch, pasta, boya · `recete.durum`: onayli, deneme, iptal · `baz_malzeme.tip`: tpr, pvc_mikrolayt, pvc_airblow, tpu, diger · `renk_ailesi`: beyaz, siyah, gri, kirmizi, turuncu, sari, yesil, mavi, mor, pembe, kahverengi, bej, seffaf, diger | Türkçe karakter/sıra değişikliği göç gerektirmez | Proje müdürü |
| 2026-12-06 | B7: Kullanıcı **baz malzeme miktarını** (g) girer; gram = phr × baz_g / 100; gösterim 0,01 g'a yuvarlanır, 0,01 g altı "< 0,01 g" yazılır | phr tanımına uygun, ekranda tek alan | Proje müdürü |
| 2026-12-06 | B6: `recete_kalem`: UNIQUE(recete_id, pigment_id), `oran_phr > 0`, `sira` tamsayı alanı | Çift kalem ve sıfır oran olmasın | Proje müdürü |
| 2026-12-06 | B5: Silme yok, arşiv var (geri alınabilir). Arşivli pigment yeni reçetede seçilemez, eski reçetelerde görünür; "yapılabilir" = tüm kalem pigmentleri stokta ve arşivsiz. `recete_kalem` düzenlemede silinebilir; depolarda `sil` metodu yok; yabancı anahtarlar ON DELETE RESTRICT | Geçmiş reçeteler bozulmasın | Proje müdürü |
| 2026-12-06 | B4: Kodlar kaydetmeden önce trim + büyük harf; `pigment.kod`, `baz_malzeme.kod`, `recete.kod` arşivliler dahil UNIQUE; otomatik numara şimdilik yok | CSV eşleştirmesi güvenli olsun | Proje müdürü |
| 2026-12-06 | B3: Tüm tablolarda birincil anahtar metin UUID (v4); her tabloda `olusturma_zamani` ve `guncelleme_zamani` | İleride çok cihazlı senkronizasyonda çakışma olmasın | Proje müdürü |
| 2026-12-06 | B2: `recete` tablosunda `foto_*` alanı yok; reçetenin Foto L\*a\*b\* değeri `recete.ana_fotograf_id` ile seçilen fotoğraftan okunur. `cihaz_*` alanlarına Faz 1'e kadar hiçbir kod yazmaz (testle korunur) | Tek kaynak, foto/cihaz ayrımı | Proje müdürü |
| 2026-12-06 | B1: `recete.renk_ailesi` alanı eklenir (pigmentle aynı liste) | Renk ailesi filtresi için gerekli | Proje müdürü |
| 2026-12-05 | K0 `main`'e birleştirildi; orta/düşük bulgular (lock dosyası, action SHA sabitleme, Flutter sürüm sabitleme, CSP, UI-02/04/05/06) K1'de kapatılacak | Yüksek ve kritik bulgu kalmadı | Proje müdürü |
| 2026-12-05 | `package:material_ui ^1.12.0` kullanılır (yayıncı flutter.dev, doğrulandı); CI analizi katı | Flutter 3.47+ material.dart'ı kullanımdan kaldırdı; CI Flutter 3.50.2 | Proje müdürü |
| 2026-12-05 | iOS bundle id `com.ozkultermoplastik.renkRecetesi` (flutter create çıktısı) | App Store'a gönderilene kadar değiştirilebilir | Proje müdürü |
| 2026-12-05 | Platform dosyaları (ios/, web/) CI'da bir kez üretilip commit edildi; yazma yetkili CI işi sonra kaldırıldı | Ortamda Flutter yok; güvenlik bulgusu Y2 | Proje müdürü |
| 2026-12-05 | Arayüz metinleri "siz" diliyle | Kurumsal, nazik ton | Proje müdürü |
| 2026-12-05 | Vurgu rengi #1F5FAD, ColorScheme elle tanımlı (fromSeed yok) | Nötr arayüz, AA kontrast 6,37:1 | Proje müdürü |
| 2026-12-06 | Yapay zekâ asistanı ileriye bırakıldı | Önce arşiv ve hesaplama | Furkan |
| 2026-12-06 | Pigment sayısına sabit üst sınır yok; hedefi tutturan en az sayıda pigment | Sade reçeteler | Furkan |
| 2026-12-06 | İlk hedef Faz 0: fotoğraflı reçete arşivi | Cihaz alınmadan başlanabilir | Furkan |
| 2026-12-06 | Flutter ile tek kod tabanı (iOS + Web) | Tek ekip, iki platform | Furkan |
| 2026-12-06 | İlk sürümde yerel veritabanı (Drift); Supabase sonra | Hesap açılmadan ilerlenebilir | Kurulum |
| 2026-12-06 | Çalışma dalı `develop`; `main` sadece kilometre taşı birleştirmeleri | Kararlı sürüm korunur | Kurulum |
| 2026-12-06 | Ekip 5 saatte bir zamanlanmış oturumla çalışır | Kullanım hakkı döngüsüne uygun | Furkan |
