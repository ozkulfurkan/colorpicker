# Yol Haritası

Aktif faz: **Faz 0 – Fotoğraflı reçete arşivi.** Görevler sırayla yapılır; tamamlanan işaretlenir (`[x]`).
Proje müdürü görevleri bölebilir veya sırayı değiştirebilir; değişikliği `docs/KARARLAR.md` dosyasına yazar.

## K0 – Altyapı

- [x] Flutter projesi oluştur (iOS + web), paket adı `com.ozkultermoplastik.renkrecetesi`, uygulama adı "Renk Reçetesi"
- [x] Paketler: flutter_riverpod, go_router, drift, path_provider, image_picker, csv (drift web wasm kurulumu K1 şemasına taşındı)
- [x] Klasör yapısı (`lib/core`, `lib/features`), tema, Türkçe metinler dosyası
- [x] GitHub Actions CI'ı doğrula: analyze + test + web build yeşil (8 test)
- [x] Grafiker: `docs/TASARIM.md` ilk sürümü ve uygulama simgesi
- [x] Boş ana sayfa + alt menü (Reçeteler · Pigmentler · Renk bul)
- [x] `package:flutter/material.dart` → `package:material_ui` göçü (Flutter 3.47+ uyarısı)
- [x] K0 tester turu (UI, backend, güvenlik); UI-01, UI-03, Y2, O3 kapatıldı
- [x] `material_ui` sürümünü sabitle (Y1: ^1.12.0, yayıncı flutter.dev)
- [x] `develop` → `main` birleştirmesi

## K1 – Pigmentler ve baz malzemeler

- [x] K0'dan kalan: `pubspec.lock` commit + `--enforce-lockfile`, action'ları SHA'ya ve Flutter sürümünü (3.50.2) sabitle, Dependabot
- [x] K0'dan kalan UI: UI-02 (Renk bul metni kesilmesi), UI-04 (geniş ekran AppBar/alt menü), UI-05 (hata/yükleniyor bileşenleri), UI-06 (başlık semantiği)
- [x] Şema kararları: backend raporundaki B1–B11 (renk_ailesi, kimlik tipi, zaman damgaları, phr→gram tanımı vb.) `docs/KARARLAR.md`'ye
- [x] Veritabanı şeması: pigment, baz_malzeme (+ göç altyapısı, drift web wasm: sqlite3.wasm + drift_worker.js)
- [x] Pigment listesi, stok anahtarı, ekle/düzenle/arşivle formu
- [x] Baz malzeme listesi (Ayarlar içinde), varsayılan 5 kayıt
- [x] Testler (backend + UI), tester turu (üç tester K1 turu; orta bulgular kapatıldı, 261 test yeşil)
- [x] `develop` → `main` birleştirmesi

## K2 – Reçeteler

- [x] Şema: recete, recete_kalem
- [x] Reçete listesi + arama + filtreler (baz, renk ailesi, "şu an yapılabilir")
- [x] Reçete formu: başlık + pigment kalemleri
- [x] Reçete detay: hesaplanan alanlar, parti büyüklüğü → gram listesi
- [x] Testler, tester turu (üç tester K2 turu; orta bulgular kapatıldı, 516 test yeşil)

- [x] `develop` → `main` birleştirmesi

## K2½ – Bakım (K2 birleşmesinden sonra)

- [x] Bağımlılık yükseltme: drift ailesi (+ worker/wasm SHA, G-206), Riverpod 3, go_router 18 (G-302)

## K3 – Fotoğraf ve Foto L\*a\*b\*

- [x] Renk bilimi modülü: sRGB → XYZ → L\*a\*b\* (D65), ΔE2000 (bilinen referans çiftleriyle birim test)
- [x] Fotoğraf ekleme (kamera/galeri), EXIF temizleme, depolama
- [x] Numune bölgesi seçimi ve ortalama renk
- [x] Zemin düzeltmesi (beyaz/gri zemine tek dokunuş; KARARLAR "zemin tek referans")
- [x] iPhone Display P3 → sRGB dönüşümü (fotoğraf hazırlamada)
- [x] Testler, güvenlik turu (dosya yükleme) (üç tester K3 turu; orta bulgular kapatıldı, 872 test yeşil, iOS CI derlemesi yeşil)
- [x] `develop` → `main` birleştirmesi

## K4 – Renk bul

- [x] Fotoğraf veya L\*a\*b\* girişi → en yakın 10 reçete (ΔE2000), "yaklaşık" uyarısı
- [x] Testler, tester turu

## K4½ – Deneysel reçete önerisi (Furkan'ın önceliği)

- [x] Öneri motoru: aynı bazda en yakın k reçetenin ağırlıklı karışımı (negatif olmayan, toplamı 1), tahmini renk/ΔE, güven göstergesi
- [x] Tasarım + ekran: hedef + baz seç → önerilen reçete → formu doldur (durum "deneme")
- [x] Testler, tester turu

## K5 – İçe / dışa aktarma ve Faz 0 kapanışı

- [x] Şablon CSV içe aktarma (3 dosya), hatalı satır raporu
- [x] Tüm veriyi CSV dışa aktarma
- [x] Üç tester tam tur, bulguların kapatılması
- [x] iOS derlemesi CI'da (elle tetikleme), web derlemesi yayına hazır (CSP'li, CDN'siz)
- [x] `main` dalına birleştirme, `docs/DURUM.md` içine Faz 0 özeti

## K6 – Miktarla reçete girişi (Furkan'ın isteği, 2026-12-07)

- [x] Tasarım: parti miktarı + pigment g/kg/mg girişi, detay ve öneri formuyla uyum
- [x] Şema v5 (parti miktarı, kalem giriş birimi), form, detay, CSV
- [x] Testler, tester turu

## K7 – Dağıtım hazırlığı ve bakım (Furkan'ı beklerken, 2026-12-07)

- [x] TestFlight CI işi (Apple anahtarları yoksa atlanır; eklenince main'de otomatik yükleme)
- [x] Ertelenen bulgular: UI-105, UI-107, UI-202, UI-208, UI-306, B-209, B-210, B-212 (B-212 CI kısmı: `curl --retry`, CI duman testi açık; elle `tool/web_duman_testi.sh`)
- [x] Dependabot PR'ları (#3, #9) – değişiklikler develop'a elle alındı — #9 develop'a elle alındı (build_runner 2.17.1)
- [x] Testler, tester turu (K7 turu: UI-K7-01/02, B-701..703, G-801..806 kapatıldı)

## K8 – Merkezi veritabanı (Supabase) (Furkan'ın isteği, 2026-12-07)

- [x] Mimari: şema (Postgres), RLS (yönetici / izleyici), Storage, göç yönetimi, anahtarlar
- [x] Tasarım: giriş ekranı, izleyici (salt okunur) görünüm, bağlantı yok durumu, oturum
- [x] Supabase depoları (mevcut depo arayüzleriyle), oturum açma, fotoğraf yükleme
- [x] Yerelden buluta taşıma (uygulama içi "Buluta taşı", önce ZIP yedeği)
- [x] İki adımlı doğrulama (yazma RLS'de `aal2`'ye bağlı), değiştirilemez geçmiş, güvenli oturum saklama
- [x] Fotoğraflı şifreli yedek (H) ve gerçek geri yükleme denemesi
- [ ] Yerel veritabanının kaldırılması (Furkan taşımayı doğrulayınca, J)
- [x] Testler, tester turu (RLS ve yetki ağırlıklı)

# Faz 1 (aktif faz, Furkan'ın 2026-12-23 istekleri)

`main`'e birleşme: K8–K11 birlikte, K11 bitince (Furkan'ın kararı).

## K9 – Cihaz ölçümü

- [x] Göç 0003: `cihaz_olcum`, `ayar`, RLS, geçmiş, baz tipi TR Light
- [x] Reflektans → L\*a\*b\* (CIE 15 ağırlıkları, yayımlanmış değerlerle test)
- [x] Reçete formunda ölçüm, dalga boyu yapıştırma, hızlı giriş, Eksikler listesi
- [x] olcumler.csv (içe, dışa, şablon), toplu fotoğraf
- [x] 300 reçeteyle süre ölçümü (liste 0,1 sn'nin altında)
- [x] Tester turu (`docs/test-raporlari/k9-2026-12-23.md`)

## K10 – Formülasyon motoru

- [x] İki sabitli Kubelka-Munk modeli, baz başına öğrenme, doğrulama
- [x] "Renk formüle et" ve "Model durumu" ekranları
- [x] `docs/FORMULASYON.md`, tester turu

## K11 – Deneme döngüsü ve Android

- [x] Deneme kaydı, aynı şarja ekleme, yeni şarj, modelin denemelerden öğrenmesi
- [x] Android platformu, imzalı derleme, Google Play kapalı test yolu
- [x] Tester turu (`docs/test-raporlari/k11-2026-12-23.md`), `main`'e birleştirme

## Sonraki fazlar (şimdi yapılmaz)
- Bluetooth terazi, QR etiketler, satış modu, bildirimler
- İleride: yapay zekâ asistanı
