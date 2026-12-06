# Durum

## Şu an

- Aktif faz: Faz 0 – Fotoğraflı reçete arşivi
- Aktif kilometre taşı: K1 – Pigmentler ve baz malzemeler (K0 tamamlandı, `main`'e birleşti: PR #1)
- Yarım kalan görev: K1 tester turu yapıldı (raporlar `docs/test-raporlari/*-k1-2026-12-06.md`); bulguların düzeltilmesi sürüyor
- Sıradaki görev: K1 kapanışı — üç tester tam tur (UI, backend, güvenlik), bulguların düzeltilmesi, `develop` → `main` PR. CI'da 137 test yeşil. Ertelenen düşük UI bulguları: UI-104, UI-105, UI-107.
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

- 2026-12-05: K0 tamamlandı. Tasarım belgesi + simge, Flutter iskeleti (tema, Türkçe metinler, alt menülü boş ana sayfa), CI'da üretilen ios/web dosyaları, material_ui göçü, üç tester turu (26 test yeşil), yüksek bulgular kapatıldı, `develop` → `main` birleşti (PR #1). Ortamda Flutter yok; tüm derleme CI'da.
- 2026-12-06: Proje kuruldu. Ekip rolleri, kurallar, şartname, yol haritası ve CI eklendi. Kod henüz yok.
