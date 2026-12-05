# Yol Haritası

Aktif faz: **Faz 0 – Fotoğraflı reçete arşivi.** Görevler sırayla yapılır; tamamlanan işaretlenir (`[x]`).
Proje müdürü görevleri bölebilir veya sırayı değiştirebilir; değişikliği `docs/KARARLAR.md` dosyasına yazar.

## K0 – Altyapı

- [ ] Flutter projesi oluştur (iOS + web), paket adı `com.ozkultermoplastik.renkrecetesi`, uygulama adı "Renk Reçetesi"
- [ ] Paketler: flutter_riverpod, go_router, drift (+ web wasm kurulumu), path_provider, image_picker, csv
- [ ] Klasör yapısı (`lib/core`, `lib/features`), tema, Türkçe metinler dosyası
- [ ] GitHub Actions CI'ı doğrula: analyze + test + web build yeşil
- [x] Grafiker: `docs/TASARIM.md` ilk sürümü ve uygulama simgesi
- [ ] Boş ana sayfa + alt menü (Reçeteler · Pigmentler · Renk bul)

## K1 – Pigmentler ve baz malzemeler

- [ ] Veritabanı şeması: pigment, baz_malzeme (+ göç altyapısı)
- [ ] Pigment listesi, stok anahtarı, ekle/düzenle/arşivle formu
- [ ] Baz malzeme listesi (Ayarlar içinde), varsayılan 5 kayıt
- [ ] Testler (backend + UI), tester turu

## K2 – Reçeteler

- [ ] Şema: recete, recete_kalem
- [ ] Reçete listesi + arama + filtreler (baz, renk ailesi, "şu an yapılabilir")
- [ ] Reçete formu: başlık + pigment kalemleri
- [ ] Reçete detay: hesaplanan alanlar, parti büyüklüğü → gram listesi
- [ ] Testler, tester turu

## K3 – Fotoğraf ve Foto L\*a\*b\*

- [ ] Renk bilimi modülü: sRGB → XYZ → L\*a\*b\* (D65), ΔE2000 (bilinen referans çiftleriyle birim test)
- [ ] Fotoğraf ekleme (kamera/galeri), EXIF temizleme, depolama
- [ ] Numune bölgesi seçimi ve ortalama renk
- [ ] Referans kartı düzeltmesi (beyaz + gri kareye dokunma ile)
- [ ] Testler, güvenlik turu (dosya yükleme)

## K4 – Renk bul

- [ ] Fotoğraf veya L\*a\*b\* girişi → en yakın 10 reçete (ΔE2000), "yaklaşık" uyarısı
- [ ] Testler, tester turu

## K5 – İçe / dışa aktarma ve Faz 0 kapanışı

- [ ] Şablon CSV içe aktarma (3 dosya), hatalı satır raporu
- [ ] Tüm veriyi CSV dışa aktarma
- [ ] Üç tester tam tur, bulguların kapatılması
- [ ] iOS derlemesi CI'da (elle tetikleme), web derlemesi yayına hazır
- [ ] `main` dalına birleştirme, `docs/DURUM.md` içine Faz 0 özeti

## Sonraki fazlar (şimdi yapılmaz)

- Faz 1: spektrofotometre bağlantısı, kalibrasyon merdivenleri, Cihaz L\*a\*b\* ve spektral veri
- Bulut senkronizasyon (Supabase) – Furkan'ın hesap açması gerekir
- Faz 2–4: en yakın reçete (cihaz verisiyle), hesaplama motoru ve düzeltme, öğrenen model
- Bluetooth terazi, QR etiketler, satış modu, bildirimler
- İleride: yapay zekâ asistanı
