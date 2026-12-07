# Durum

## Şu an

- Aktif faz: Faz 0 – Fotoğraflı reçete arşivi **tamamlandı** (2026-12-07, `main`'e birleşti). Sonraki faz Furkan'a bağlı (aşağıdaki liste).
- Aktif kilometre taşı: yok – dağıtım bekleniyor (TestFlight + web yayını)
- Yarım kalan görev: yok
- Sıradaki görev: (1) Furkan GitHub Secrets'a Apple anahtarlarını ekleyince CI'ya TestFlight yükleme işi + iOS cihaz doğrulamaları (HEIC→JPEG, galeri izni, EXIF tarihi, bellek, dosya seçme/paylaşım). (2) Furkan web barındırmayı seçince yayın (`build/web`, `frame-ancestors 'none'` HTTP başlığı). (3) Beklerken: ertelenen küçük bulgular (UI-105, UI-107, UI-202, UI-208, UI-306, G-304, B-209..B-212) ve Dependabot #3 (birleştirilebilir) / #9 (kilit yeniden üretilmeli).
- Tester raporları: `docs/test-raporlari/` (son: `*-k5-2026-12-07.md`)
- Teknik not: arayüz import'u `package:material_ui/material_ui.dart` (flutter/material.dart kullanılmaz). CI Flutter 3.50.2'ye ve action'lar SHA'ya sabit; `pubspec.lock` depoda, CI `--enforce-lockfile` kullanır. Lock dosyasını yenilemek için: CI günlüğünde yazdırıp depoya almak gerekir (artifact indirme engelli). 2026-12-06 (3) oturumunda Flutter 3.50.2 `~/flutter` altına kurulabildi; kurulursa yerelde analyze/test yapılır, araç `analysis_options.yaml`'ı değiştirir — commit öncesi geri alın.

## Furkan'dan beklenenler

- [ ] **Web yayını – Cloudflare Pages (seçildi, 2026-12-07):** Furkan Cloudflare hesabı açacak, bir API token (yalnız "Cloudflare Pages: Edit" izni) oluşturacak ve GitHub → Settings → Secrets and variables → Actions altına `CLOUDFLARE_API_TOKEN` ve `CLOUDFLARE_ACCOUNT_ID` olarak ekleyecek. Değerler sohbete/depoya yazılmaz.
- [ ] **Spektrofotometre (Faz 1):** Henüz yok, alınması düşünülüyor. Seçerken: bilgisayar/telefon bağlantısı (Bluetooth/USB) ve geliştirici arayüzü (SDK) olan, spektral veri (400–700 nm) verebilen bir model tercih edilmeli. Kalibrasyon merdivenleri için gerekli.
- [ ] **Arşiv:** En az 200 renk girilecek (K5 CSV içe aktarma + her reçeteye fotoğraf). Öneri motorunun kalitesi aynı bazdaki fotoğraflı reçete sayısına bağlı.
- [x] **Referans:** Furkan beyaz tonlar için gri, diğer renkler için beyaz arka plan kullanacak (zemin tek referans olarak kullanılır, KARARLAR).
- [ ] **İzinli alan adları (artık acil değil):** 2026-12-06 (3) oturumunda Flutter SDK ve paketler indirilebildi; izin zaten açık görünüyor, Sorun tekrar ederse: claude.ai → Ayarlar → Capabilities altında `storage.googleapis.com`, `pub.dev`, `pub.dartlang.org` izinli olmalı.
- [ ] **Bulut senkronizasyon (sonra):** Servis seçimi Furkan'da Supabase seçildi (2026-12-06, ücretsiz planla başlanır: 500 MB veritabanı, 1 GB dosya, 1 hafta kullanılmazsa duraklar, otomatik yedek yok). Fotoğraflar yüklenmeden önce küçültülmeli (K3); hesap bulut senkronizasyon fazında açılacak. Faz 0 yerel veritabanıyla ilerler.
- [x] **Apple hesabı:** Furkan'ın Apple hesabı var (2026-12-06). Uygulama yayınlayabildiğini teyit etti (Apple Developer Program üyeliği var).
- [ ] **iOS dağıtımı (K5'te):** TestFlight için Furkan'ın GitHub → Settings → Secrets kısmına eklemesi gerekenler: Team ID, App Store Connect API anahtarı (Issuer ID, Key ID, .p8 dosyası). Anahtarlar sohbete veya depoya yazılmaz. Ekip K5'te CI'daki iOS işini buna göre hazırlayıp adımları ayrıca listeler.

## Son oturum

- 2026-12-07 (2): **Faz 0 kapandı.** K5: şema v4 (B-206, eski tablolara DB CHECK'leri, normalleştiren ve geri alınabilen göç), CSV/ZIP içe aktarma (3 dosyalı şablon, ön izleme, Excel satır numaralı hata raporu, aynı kod atlanır, tek transaction) ve ZIP yedek dışa aktarma (G-207), web CSP (G-205). Üç tester K5 turu: kritik yok; orta G-601 (symlink ZIP bombası) ve UI-1 (web donması) dahil tüm bulgular kapatıldı. 2000 reçete içe aktarma < 1 sn. CI 1133 test yeşil, iOS derlemesi yeşil.

### Faz 0 özeti

Uygulama (iOS + web, Türkçe): pigment ve baz malzeme kataloğu; reçete arşivi (phr, gram hesabı, durum, arşivleme); reçeteye fotoğraf (zemin düzeltmeli Foto L*a*b*, P3→sRGB, EXIF silme); Renk bul (fotoğraf veya L*a*b* → ΔE2000 ile en yakın 10 reçete); deneysel reçete önerisi (aynı bazdaki komşu reçetelerin karışımı, güven derecesi, deneme reçetesi olarak kaydetme); CSV/ZIP içe/dışa aktarma. Veri yerel (Drift/SQLite, web'de IndexedDB). Cihaz (spektrofotometre) alanları ayrılmış, yazılmıyor. Kilometre taşları K0–K5 + K2½ + K4½, her biri üç tester turuyla.

- 2026-12-07: K4 ve K4½ kapandı. Renk bul ekranları (fotoğraftan / L*a*b* gir → en yakın 10 reçete, ΔE2000, yakınlık sözcüğü, yaklaşık uyarısı, son arama yalnız bellekte); K3 sihirbazının Bölge/Zemin adımları ortak bileşene ayrıldı. K4½ deneysel reçete önerisi (Furkan'ın önceliği): aynı bazda en yakın k reçetenin simpleks karışımı, tahmini renk/ΔE, güven, "Reçete olarak kaydet" → durum deneme, önerili form. Üç tester turu: kritik yok, orta 2 + küçük 7 düzeltildi. 200 reçetede öneri ~2 ms. CI 999 test yeşil. Kullanım limiti bir kez doldu, ajan kaldığı yerden devam etti.
- 2026-12-06 (3, devam): K2½ bakım (drift 2.35, Riverpod 3.5, go_router 18.1; kullanılmayan paketler çıkarıldı, Dependabot #4–#6 kapatıldı). K3 kapandı: renk bilimi modülü (ΔE2000, Sharma testli), şema v3 (fotograf, fotograf_dosya), fotoğraf hazırlama (küçültme, EXIF silme, P3→sRGB), zemin tek referans düzeltmesi (Furkan: beyaz tonlar gri, diğerleri beyaz zemin), 3 adımlı fotoğraf sihirbazı, reçete detayında ana fotoğraf rengi. Üç tester K3 turu, orta bulgular kapatıldı. CI 872 test yeşil, iOS derlemesi yeşil. Supabase seçildi (ücretsiz plan). Oturumda iki kez kullanım limiti doldu, ajanlar kaldığı yerden devam etti.
- 2026-12-06 (3): K2 kapandı. Flutter ortama kuruldu (yerel test). Şema v2 + reçete deposu, reçete listesi/arama/filtreler, reçete formu, reçete detay (gram listesi), TASARIM bölüm 9. Üç tester K2 turu (yüksek bulgu yok), orta/düşük bulgular kapatıldı (UI-301..305, UI-104, B-401..404, G-301, G-303). CI: 516 test yeşil. `develop` → `main` PR'ı açıldı ve birleşti. Dependabot ana sürüm PR'ları bekletiliyor (G-302).
- 2026-12-06 (2): K1 kapandı. Üç tester tam turu (raporlar `docs/test-raporlari/*-k1-2026-12-06.md`), yüksek UI-201 (çift dokunuşta iki form) ve orta bulgular (kod karakter kümesi, fiyat/ısı/uzunluk sınırları, arşivden çıkarma uyarısı, göç düşürme, tohum transaction) düzeltildi. CI: 261 test yeşil, 4 skip (ertelenen bulgular). `develop` → `main` birleşti (PR #2). Ardından B-208: Drift göç testleri ve CI'da katı şema dökümü denetimi (264 test yeşil).
- 2026-12-05: K0 tamamlandı. Tasarım belgesi + simge, Flutter iskeleti (tema, Türkçe metinler, alt menülü boş ana sayfa), CI'da üretilen ios/web dosyaları, material_ui göçü, üç tester turu (26 test yeşil), yüksek bulgular kapatıldı, `develop` → `main` birleşti (PR #1). Ortamda Flutter yok; tüm derleme CI'da.
- 2026-12-06: Proje kuruldu. Ekip rolleri, kurallar, şartname, yol haritası ve CI eklendi. Kod henüz yok.
