# Durum

## Şu an

- Aktif faz: Faz 0 – Fotoğraflı reçete arşivi
- Aktif kilometre taşı: K2 – Reçeteler (K1 tamamlandı, `main`'e birleşti)
- Yarım kalan görev: K2 reçete formu (yazılımcıda)
- Sıradaki görev: K2 reçete formu (TASARIM 9.5; B-301, B-304 ile), sonra reçete detay (9.6), sonra K2 tester turu ve `develop` → `main`.
- Tester raporları: `docs/test-raporlari/` (son: `backend-k2-sema-2026-12-06.md`, K1: `*-k1-2026-12-06.md`)
- Teknik not: arayüz import'u `package:material_ui/material_ui.dart` (flutter/material.dart kullanılmaz). CI Flutter 3.50.2'ye ve action'lar SHA'ya sabit; `pubspec.lock` depoda, CI `--enforce-lockfile` kullanır. Lock dosyasını yenilemek için: CI günlüğünde yazdırıp depoya almak gerekir (artifact indirme engelli). 2026-12-06 (3) oturumunda Flutter 3.50.2 `~/flutter` altına kurulabildi; kurulursa yerelde analyze/test yapılır, araç `analysis_options.yaml`'ı değiştirir — commit öncesi geri alın.

## Furkan'dan beklenenler

- [ ] **İzinli alan adları (önemli):** Bulut oturumları Flutter SDK'yı ve paketleri indiremiyor.
      claude.ai → Ayarlar → Capabilities altında şu alan adlarına izin verilirse ekip kodu kendi ortamında
      derleyip test edebilir: `storage.googleapis.com`, `pub.dev`, `pub.dartlang.org`.
      İzin verilmezse derleme ve testler sadece GitHub Actions'ta yapılır (daha yavaş ama çalışır).
- [ ] **Bulut senkronizasyon (sonra):** Supabase hesabı açılması. Faz 0 yerel veritabanıyla ilerler.
- [ ] **iOS dağıtımı (sonra):** Apple Developer hesabı (yıllık ücretli). Faz 0 sonunda TestFlight için gerekir.

## Son oturum

- 2026-12-06 (3): Flutter ortama kuruldu (yerel test mümkün). K2 kararları (şema v2, boş reçete yapılabilir değil, sayı sınırları), TASARIM bölüm 9 (reçete ekranları), şema v2 + reçete deposu + hesaplar (B-205, B-207, B-302, B-303 kapandı), backend tester K2 şema turu (yüksek bulgu yok), reçete listesi + arama + filtreler + arşiv. CI yeşil, 381 test.
- 2026-12-06 (2): K1 kapandı. Üç tester tam turu (raporlar `docs/test-raporlari/*-k1-2026-12-06.md`), yüksek UI-201 (çift dokunuşta iki form) ve orta bulgular (kod karakter kümesi, fiyat/ısı/uzunluk sınırları, arşivden çıkarma uyarısı, göç düşürme, tohum transaction) düzeltildi. CI: 261 test yeşil, 4 skip (ertelenen bulgular). `develop` → `main` birleşti (PR #2). Ardından B-208: Drift göç testleri ve CI'da katı şema dökümü denetimi (264 test yeşil).
- 2026-12-05: K0 tamamlandı. Tasarım belgesi + simge, Flutter iskeleti (tema, Türkçe metinler, alt menülü boş ana sayfa), CI'da üretilen ios/web dosyaları, material_ui göçü, üç tester turu (26 test yeşil), yüksek bulgular kapatıldı, `develop` → `main` birleşti (PR #1). Ortamda Flutter yok; tüm derleme CI'da.
- 2026-12-06: Proje kuruldu. Ekip rolleri, kurallar, şartname, yol haritası ve CI eklendi. Kod henüz yok.
