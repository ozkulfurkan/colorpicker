# Durum

## Şu an

- Aktif faz: Faz 0 – Fotoğraflı reçete arşivi
- Aktif kilometre taşı: K0 – Altyapı (kod tamam, tester bulguları kapatılıyor)
- Yarım kalan görev: K0 tester bulgularının düzeltilmesi → sonra `develop` → `main` PR
- Sıradaki görev: K1 – Veritabanı şeması (önce `docs/test-raporlari/backend-2026-12-05.md` içindeki karar listesi)
- Tester raporları: `docs/test-raporlari/*-2026-12-05.md`

## Furkan'dan beklenenler

- [ ] **İzinli alan adları (önemli):** Bulut oturumları Flutter SDK'yı ve paketleri indiremiyor.
      claude.ai → Ayarlar → Capabilities altında şu alan adlarına izin verilirse ekip kodu kendi ortamında
      derleyip test edebilir: `storage.googleapis.com`, `pub.dev`, `pub.dartlang.org`.
      İzin verilmezse derleme ve testler sadece GitHub Actions'ta yapılır (daha yavaş ama çalışır).
- [ ] **Bulut senkronizasyon (sonra):** Supabase hesabı açılması. Faz 0 yerel veritabanıyla ilerler.
- [ ] **iOS dağıtımı (sonra):** Apple Developer hesabı (yıllık ücretli). Faz 0 sonunda TestFlight için gerekir.

## Son oturum

- 2026-12-06: Proje kuruldu. Ekip rolleri, kurallar, şartname, yol haritası ve CI eklendi. Kod henüz yok.
