# Durum

## Şu an

- Aktif faz: Faz 0 – Fotoğraflı reçete arşivi
- Aktif kilometre taşı: K3 – Fotoğraf ve Foto L*a*b* (K2½ bakım tamam)
- Yarım kalan görev: K3 şema v3 (fotograf, fotograf_dosya) + fotoğraf deposu + görüntü işleme (yazılımcıda)
- Sıradaki görev: K3 fotoğraf sihirbazı ekranları (TASARIM 10), sonra K3 tester turu + iOS CI denemesi (build hook). Renk bilimi modülü tamam (`lib/core/renk/`).
- Tester raporları: `docs/test-raporlari/` (son: `*-k2-2026-12-06.md`)
- Teknik not: arayüz import'u `package:material_ui/material_ui.dart` (flutter/material.dart kullanılmaz). CI Flutter 3.50.2'ye ve action'lar SHA'ya sabit; `pubspec.lock` depoda, CI `--enforce-lockfile` kullanır. Lock dosyasını yenilemek için: CI günlüğünde yazdırıp depoya almak gerekir (artifact indirme engelli). 2026-12-06 (3) oturumunda Flutter 3.50.2 `~/flutter` altına kurulabildi; kurulursa yerelde analyze/test yapılır, araç `analysis_options.yaml`'ı değiştirir — commit öncesi geri alın.

## Furkan'dan beklenenler

- [ ] **Referans kartı:** Fotoğraflarda kullanılacak beyaz/gri referans kartının marka/modeli (gerçek L*a*b* değerleri için). Yoksa varsayılan (beyaz L*95, gri L*50) ile devam edilir.
- [ ] **İzinli alan adları (artık acil değil):** 2026-12-06 (3) oturumunda Flutter SDK ve paketler indirilebildi; izin zaten açık görünüyor, Sorun tekrar ederse: claude.ai → Ayarlar → Capabilities altında `storage.googleapis.com`, `pub.dev`, `pub.dartlang.org` izinli olmalı.
- [ ] **Bulut senkronizasyon (sonra):** Servis seçimi Furkan'da Supabase seçildi (2026-12-06, ücretsiz planla başlanır: 500 MB veritabanı, 1 GB dosya, 1 hafta kullanılmazsa duraklar, otomatik yedek yok). Fotoğraflar yüklenmeden önce küçültülmeli (K3); hesap bulut senkronizasyon fazında açılacak. Faz 0 yerel veritabanıyla ilerler.
- [x] **Apple hesabı:** Furkan'ın Apple hesabı var (2026-12-06). Uygulama yayınlayabildiğini teyit etti (Apple Developer Program üyeliği var).
- [ ] **iOS dağıtımı (K5'te):** TestFlight için Furkan'ın GitHub → Settings → Secrets kısmına eklemesi gerekenler: Team ID, App Store Connect API anahtarı (Issuer ID, Key ID, .p8 dosyası). Anahtarlar sohbete veya depoya yazılmaz. Ekip K5'te CI'daki iOS işini buna göre hazırlayıp adımları ayrıca listeler.

## Son oturum

- 2026-12-06 (3): K2 kapandı. Flutter ortama kuruldu (yerel test). Şema v2 + reçete deposu, reçete listesi/arama/filtreler, reçete formu, reçete detay (gram listesi), TASARIM bölüm 9. Üç tester K2 turu (yüksek bulgu yok), orta/düşük bulgular kapatıldı (UI-301..305, UI-104, B-401..404, G-301, G-303). CI: 516 test yeşil. `develop` → `main` PR'ı açıldı ve birleşti. Dependabot ana sürüm PR'ları bekletiliyor (G-302).
- 2026-12-06 (2): K1 kapandı. Üç tester tam turu (raporlar `docs/test-raporlari/*-k1-2026-12-06.md`), yüksek UI-201 (çift dokunuşta iki form) ve orta bulgular (kod karakter kümesi, fiyat/ısı/uzunluk sınırları, arşivden çıkarma uyarısı, göç düşürme, tohum transaction) düzeltildi. CI: 261 test yeşil, 4 skip (ertelenen bulgular). `develop` → `main` birleşti (PR #2). Ardından B-208: Drift göç testleri ve CI'da katı şema dökümü denetimi (264 test yeşil).
- 2026-12-05: K0 tamamlandı. Tasarım belgesi + simge, Flutter iskeleti (tema, Türkçe metinler, alt menülü boş ana sayfa), CI'da üretilen ios/web dosyaları, material_ui göçü, üç tester turu (26 test yeşil), yüksek bulgular kapatıldı, `develop` → `main` birleşti (PR #1). Ortamda Flutter yok; tüm derleme CI'da.
- 2026-12-06: Proje kuruldu. Ekip rolleri, kurallar, şartname, yol haritası ve CI eklendi. Kod henüz yok.
