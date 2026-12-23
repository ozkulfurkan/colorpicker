# Şartname – Renk Reçetesi Uygulaması

Tam proje dokümanı: https://claude.ai/artifact/LncG5BFwb1CJ6oMMckWLZ2 (Furkan'ın Claude hesabında).
Bu dosya, ekibin ihtiyaç duyduğu kısmın özetidir ve depodaki tek bağlayıcı şartnamedir.

## Amaç

Uzun vadede: ölçülen bir hedef renk için stoktaki pigmentlerle gram bazında reçete vermek ve rengi
ilk denemede ΔE2000 ≤ 2 ile yakalamak; her denemeden öğrenmek.

**Şu anki faz (Faz 0): fotoğraflı reçete arşivi.** Hesaplama motoru ve cihaz ölçümü Faz 1'de (K9–K11) eklendi; yapay zekâ asistanı **yok**.

## Faz 0 kapsamı

1. **Pigment kütüphanesi:** ekle, düzenle, arşivle; stokta var/yok; renk ailesi, tip, tedarikçi, kg fiyatı.
2. **Baz malzemeler:** TPR, PVC Mikrolayt, PVC Airblow, TPU, Diğer (genişletilebilir liste).
3. **Reçeteler:** reçete başlığı + pigment kalemleri (phr). Otomatik: toplam phr, pigment sayısı,
   "stoktaki pigmentlerle yapılabilir mi". Parti büyüklüğü girilince phr → gram listesi.
4. **Fotoğraf:** her reçeteye bir veya daha çok fotoğraf. Fotoğraftan **Foto L\*a\*b\*** çıkarma:
   kullanıcı numune bölgesini seçer; zemin türünü (beyaz/gri) seçip boş zemine dokunarak renk düzeltmesi yapılır
   (beyaz tonlu numuneler gri, diğerleri beyaz zeminde çekilir).
   EXIF konum bilgisi silinir.
5. **Arşiv ve arama:** reçete listesi (renk kutucuğu + ad + kod), arama, baz ve renk ailesi filtresi, "şu an yapılabilir" filtresi.
6. **En yakın renk (kaba):** bir fotoğraf veya L\*a\*b\* girilir; arşivdeki reçeteler ΔE2000'e göre sıralanır.
   Ekranda bunun **yaklaşık** olduğu belirtilir.
7. **İçe / dışa aktarma:** şablon tablodaki üç sayfanın CSV'si içe alınır (Reçeteler, Reçete Pigmentleri, Pigmentler); tüm veri CSV olarak dışa verilir.

## Veri modeli (Faz 0)

| Tablo | Alanlar |
| --- | --- |
| `pigment` | id, kod (benzersiz, ör. P001), ad, renk_ailesi, tip (toz / masterbatch / pasta / boya), tedarikci, kg_fiyati, stokta (bool), isi_dayanimi_c (ops.), not, arsivlendi |
| `baz_malzeme` | id, kod, ad, tip, not, arsivlendi |
| `recete` | id, kod (benzersiz, ör. R001), renk_adi, baz_malzeme_id, cihaz_l/a/b (ops., şimdilik boş), foto_l/a/b (ops.), numune_kalinligi_mm, durum (onaylı / deneme / iptal), musteri, tarih, not, arsivlendi |
| `recete_kalem` | id, recete_id, pigment_id, oran_phr |
| `fotograf` | id, recete_id, dosya, cekim_tarihi, numune_bolgesi (x, y, w, h), duzeltme_bilgisi, foto_l/a/b |

Faz 1 eki (K9): `cihaz_olcum` (recete_id, L\*a\*b\*, reflektans dizisi, ışık, gözlemci, SCI/SCE, tekrar, açıklık, cihaz, kalınlık, yoğunluk, zemin, tarih, geçerli)
ve `ayar` (varsayılan ölçüm koşulları). `recete.cihaz_*` boş kalır.
Faz 1 eki (K10): `hedef` (istenen renk: L\*a\*b\*, reflektans, koşul, fotoğraf) ve `recete.hedef_id`, `recete.deneme_no`, `cihaz_olcum.modele_dahil`.
Hesabın yöntemi ve sınırları: `docs/FORMULASYON.md`.

Kurallar: silme yok, arşivleme var. `foto_*` ile `cihaz_*` alanları asla birbirine kopyalanmaz.
phr = 100 birim baz malzemeye eklenen pigment miktarı. Gram = phr × parti_gram / 100.

## Ekranlar (sade)

1. **Ana sayfa:** arama kutusu + reçete listesi + "Yeni reçete" butonu. Alt menü: Reçeteler · Pigmentler · Renk bul.
2. **Reçete detay:** büyük renk kutusu/fotoğraf, bilgiler, pigment kalemleri, parti büyüklüğü → gram listesi.
3. **Reçete formu:** başlık alanları + pigment kalemi ekleme (pigment seç, phr yaz).
4. **Fotoğraf ekle:** kamera/galeri → numune bölgesini seç → zemin türünü seç ve zemine dokun → kaydet.
5. **Pigmentler:** liste, stok anahtarı satırın üzerinde; ekle/düzenle formu.
6. **Renk bul:** fotoğraf veya L\*a\*b\* gir → en yakın 10 reçete, ΔE ile.
7. **Ayarlar (tek ekran):** içe aktar, dışa aktar, baz malzemeler.

## Teknik

Flutter (iOS, Android, Web), Riverpod, go_router, Drift (yerel SQLite / web wasm). Repository arayüzü ile
ileride Supabase senkronizasyonu eklenebilir. ΔE2000 ve sRGB → L\*a\*b\* (D65) dönüşümü `lib/core/renk/` altında, birim testli.
