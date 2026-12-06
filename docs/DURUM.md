# Durum

## Şu an

- Aktif faz: Faz 0 – Fotoğraflı reçete arşivi
- Aktif kilometre taşı: K2 – Reçeteler (K1 tamamlandı, `main`'e birleşti)
- Yarım kalan görev: yok
- Sıradaki görev: K2 başı — B-208 göç testleri tamam (SchemaVerifier, CI 264 test yeşil). Önce boş reçetenin "yapılabilir" sayılıp sayılmayacağı kararı; sonra şema v2: recete, recete_kalem. Ertelenen bulgular KARARLAR.md'de (2026-12-06, "K1 kapanışında ertelenenler").
- Tester raporları: `docs/test-raporlari/` (son: `*-k1-2026-12-06.md`)
- Teknik not: arayüz import'u `package:material_ui/material_ui.dart` (flutter/material.dart kullanılmaz). CI Flutter 3.50.2'ye ve action'lar SHA'ya sabit; `pubspec.lock` depoda, CI `--enforce-lockfile` kullanır. Lock dosyasını yenilemek için: CI günlüğünde yazdırıp depoya almak gerekir (ortamda Flutter yok, artifact indirme engelli).

## Furkan'dan beklenenler

- [ ] **İzinli alan adları (önemli):** Bulut oturumları Flutter SDK'yı ve paketleri indiremiyor.
      claude.ai → Ayarlar → Capabilities altında şu alan adlarına izin verilirse ekip kodu kendi ortamında
      derleyip test edebilir: `storage.googleapis.com`, `pub.dev`, `pub.dartlang.org`.
      İzin verilmezse derleme ve testler sadece GitHub Actions'ta yapılır (daha yavaş ama çalışır).
- [ ] **Bulut senkronizasyon (sonra):** Supabase hesabı açılması. Faz 0 yerel veritabanıyla ilerler.
- [ ] **iOS dağıtımı (sonra):** Apple Developer hesabı (yıllık ücretli). Faz 0 sonunda TestFlight için gerekir.

## Son oturum

- 2026-12-06 (2): K1 kapandı. Üç tester tam turu (raporlar `docs/test-raporlari/*-k1-2026-12-06.md`), yüksek UI-201 (çift dokunuşta iki form) ve orta bulgular (kod karakter kümesi, fiyat/ısı/uzunluk sınırları, arşivden çıkarma uyarısı, göç düşürme, tohum transaction) düzeltildi. CI: 261 test yeşil, 4 skip (ertelenen bulgular). `develop` → `main` birleşti (PR #2). Ardından B-208: Drift göç testleri ve CI'da katı şema dökümü denetimi (264 test yeşil).
- 2026-12-05: K0 tamamlandı. Tasarım belgesi + simge, Flutter iskeleti (tema, Türkçe metinler, alt menülü boş ana sayfa), CI'da üretilen ios/web dosyaları, material_ui göçü, üç tester turu (26 test yeşil), yüksek bulgular kapatıldı, `develop` → `main` birleşti (PR #1). Ortamda Flutter yok; tüm derleme CI'da.
- 2026-12-06: Proje kuruldu. Ekip rolleri, kurallar, şartname, yol haritası ve CI eklendi. Kod henüz yok.
