# Tasarım

Bu dosyanın sahibi grafikerdir. Yazılımcı tema kodunu (`lib/core/theme/`) bu belgeden **birebir** üretir.
Burada yazmayan bir değer gerekiyorsa uydurma; grafikerden iste, önce bu belgeye eklensin.

Sürüm: 8 (K6 – Miktarla reçete girişi eklendi) · Yalnızca açık tema. Koyu tema sonraki sürümde.

## İlkeler

- **Çok basit:** her ekranda tek ana iş, tek ana buton.
- Arayüz nötr (beyaz / açık gri / koyu gri metin). Renkler numunelere aittir; arayüz süslenmez.
- Tek vurgu rengi (ana buton, seçili sekme, odak, bağlantı). Başka hiçbir yerde renk yok.
- Büyük dokunma alanları (≥ 48 px), gövde yazısı ≥ 16 px.
- Material 3 bileşenleri, Material Symbols ikonları, **her ikonun yanında metin** (yalnız ikonlu buton yok;
  istisna: arama kutusundaki temizle "×" ikonu, `tooltip: 'Temizle'` ile).
- Animasyon yok; Flutter'ın varsayılan sayfa geçişi dışında ek animasyon eklenmez.

## 1. Renkler

### 1.1 Vurgu rengi

| Ad | Hex | Kullanım |
| --- | --- | --- |
| Vurgu (primary) | `#1F5FAD` | Ana buton dolgusu, seçili sekme ikonu, odak çerçevesi, bağlantı, anahtar (Switch) açık hali |

**Kontrast (WCAG 2.1, göreli parlaklık formülüyle hesaplandı):**

| Ön plan | Arka plan | Oran | Sonuç |
| --- | --- | --- | --- |
| `#FFFFFF` (onPrimary) | `#1F5FAD` (primary) | **6,37 : 1** | AA geçer (≥ 4,5) |
| `#1F5FAD` (primary metin) | `#FFFFFF` (surface) | 6,37 : 1 | AA geçer |
| `#1F5FAD` | `#F2F2F4` (surfaceContainer) | 5,69 : 1 | AA geçer |
| `#0B2A52` (onPrimaryContainer) | `#D6E4F5` (primaryContainer) | 11,09 : 1 | AAA geçer |
| `#1C1C1E` (onSurface) | `#FFFFFF` | 17,01 : 1 | AAA geçer |
| `#1C1C1E` | `#F2F2F4` | 15,22 : 1 | AAA geçer |
| `#5C5C63` (onSurfaceVariant) | `#FFFFFF` | 6,63 : 1 | AA geçer |
| `#5C5C63` | `#E8E8EB` (en koyu zemin) | 5,42 : 1 | AA geçer |
| `#B3261E` (error) | `#FFFFFF` | 6,54 : 1 | AA geçer |
| `#410E0B` (onErrorContainer) | `#F9DEDC` (errorContainer) | 12,77 : 1 | AAA geçer |
| `#8A8A92` (outline, metin değil) | `#FFFFFF` / `#F2F2F4` | 3,43 / 3,06 : 1 | Arayüz öğesi için ≥ 3 geçer |

`outline` (`#8A8A92`) **metin rengi olarak kullanılmaz**; yalnızca kenarlık ve ayırıcı içindir.

### 1.2 Material 3 `ColorScheme` (açık tema)

| Rol | Hex | Not |
| --- | --- | --- |
| `brightness` | `Brightness.light` | |
| `primary` | `#1F5FAD` | Tek vurgu rengi |
| `onPrimary` | `#FFFFFF` | |
| `primaryContainer` | `#D6E4F5` | Seçili satır zemini |
| `onPrimaryContainer` | `#0B2A52` | |
| `secondary` | `#5C5C63` | Nötr gri (ikinci renk yok) |
| `onSecondary` | `#FFFFFF` | |
| `secondaryContainer` | `#D6E4F5` | NavigationBar seçili göstergesi (pill) |
| `onSecondaryContainer` | `#0B2A52` | Seçili sekme ikonu |
| `tertiary` | `#5C5C63` | Kullanılmaz; nötr bırakıldı |
| `onTertiary` | `#FFFFFF` | |
| `tertiaryContainer` | `#E8E8EB` | |
| `onTertiaryContainer` | `#1C1C1E` | |
| `error` | `#B3261E` | Hata rengi |
| `onError` | `#FFFFFF` | |
| `errorContainer` | `#F9DEDC` | Hata kutusu zemini |
| `onErrorContainer` | `#410E0B` | |
| `surface` | `#FFFFFF` | Sayfa zemini (Scaffold) |
| `onSurface` | `#1C1C1E` | Ana metin |
| `onSurfaceVariant` | `#5C5C63` | İkincil metin, pasif ikon |
| `surfaceDim` | `#DEDEE1` | |
| `surfaceBright` | `#FFFFFF` | |
| `surfaceContainerLowest` | `#FFFFFF` | |
| `surfaceContainerLow` | `#F7F7F8` | Kart zemini |
| `surfaceContainer` | `#F2F2F4` | NavigationBar zemini |
| `surfaceContainerHigh` | `#EFEFF1` | Arama kutusu zemini |
| `surfaceContainerHighest` | `#E8E8EB` | Boş renk kutucuğu, metin alanı dolgusu |
| `outline` | `#8A8A92` | Metin alanı kenarlığı |
| `outlineVariant` | `#D9D9DE` | Ayırıcı çizgi, renk kutucuğu kenarlığı |
| `inverseSurface` | `#2F2F33` | SnackBar zemini |
| `onInverseSurface` | `#F2F2F4` | SnackBar metni |
| `inversePrimary` | `#A8C7F0` | SnackBar eylem metni |
| `shadow` | `#000000` | |
| `scrim` | `#000000` | |
| `surfaceTint` | `#00000000` (saydam) | Yükseltilmiş yüzeyler renklenmesin, nötr kalsın |

Koda dökülmüş hali (birebir kullan):

```dart
const renkSemasi = ColorScheme(
  brightness: Brightness.light,
  primary: Color(0xFF1F5FAD),
  onPrimary: Color(0xFFFFFFFF),
  primaryContainer: Color(0xFFD6E4F5),
  onPrimaryContainer: Color(0xFF0B2A52),
  secondary: Color(0xFF5C5C63),
  onSecondary: Color(0xFFFFFFFF),
  secondaryContainer: Color(0xFFD6E4F5),
  onSecondaryContainer: Color(0xFF0B2A52),
  tertiary: Color(0xFF5C5C63),
  onTertiary: Color(0xFFFFFFFF),
  tertiaryContainer: Color(0xFFE8E8EB),
  onTertiaryContainer: Color(0xFF1C1C1E),
  error: Color(0xFFB3261E),
  onError: Color(0xFFFFFFFF),
  errorContainer: Color(0xFFF9DEDC),
  onErrorContainer: Color(0xFF410E0B),
  surface: Color(0xFFFFFFFF),
  onSurface: Color(0xFF1C1C1E),
  onSurfaceVariant: Color(0xFF5C5C63),
  surfaceDim: Color(0xFFDEDEE1),
  surfaceBright: Color(0xFFFFFFFF),
  surfaceContainerLowest: Color(0xFFFFFFFF),
  surfaceContainerLow: Color(0xFFF7F7F8),
  surfaceContainer: Color(0xFFF2F2F4),
  surfaceContainerHigh: Color(0xFFEFEFF1),
  surfaceContainerHighest: Color(0xFFE8E8EB),
  outline: Color(0xFF8A8A92),
  outlineVariant: Color(0xFFD9D9DE),
  inverseSurface: Color(0xFF2F2F33),
  onInverseSurface: Color(0xFFF2F2F4),
  inversePrimary: Color(0xFFA8C7F0),
  shadow: Color(0xFF000000),
  scrim: Color(0xFF000000),
  surfaceTint: Color(0x00000000),
);
```

`ColorScheme.fromSeed` **kullanılmaz** (ürettiği tonlar arayüzü renklendirir).

## 2. Tipografi

- Yazı ailesi: platform varsayılanı (`fontFamily` verilmez; iOS'ta San Francisco, Web'de Roboto). Ek yazı tipi paketi yok.
- Türkçe karakterler (ç ğ ı İ ö ş ü) her iki ailede de tamdır.
- Boyutlar mantıksal piksel (px = Flutter `fontSize`). Satır yüksekliği `height` = satır px / boyut px.
- Metin ölçeklemeye (sistem yazı boyutu) izin verilir; düzenler 1,3× ölçekte taşmamalı.

| `TextTheme` rolü | Boyut px | Satır px | Ağırlık | Kullanım |
| --- | --- | --- | --- | --- |
| `displayLarge` | 45 | 52 | 400 | Kullanılmaz (tanımlı dursun) |
| `displayMedium` | 36 | 44 | 400 | Kullanılmaz |
| `displaySmall` | 32 | 40 | 400 | Kullanılmaz |
| `headlineLarge` | 28 | 36 | 600 | Kullanılmaz |
| `headlineMedium` | 24 | 32 | 600 | Reçete detayında renk adı |
| `headlineSmall` | 22 | 28 | 600 | Boş/hata durumu başlığı |
| `titleLarge` | 22 | 28 | 600 | AppBar başlığı |
| `titleMedium` | 18 | 24 | 600 | Bölüm başlığı, liste satırı başlığı |
| `titleSmall` | 16 | 22 | 600 | Kart içi küçük başlık |
| `bodyLarge` | 16 | 24 | 400 | **Gövde metni**, metin alanı girişi |
| `bodyMedium` | 16 | 24 | 400 | Gövde (bodyLarge ile aynı; 16'nın altına inmez) |
| `bodySmall` | 14 | 20 | 400 | Yalnız ikincil bilgi (satır alt yazısı, yardım metni) |
| `labelLarge` | 16 | 24 | 600 | Buton metni |
| `labelMedium` | 14 | 20 | 600 | Alt menü sekme etiketi, çip |
| `labelSmall` | 12 | 16 | 500 | Yalnız rozet; uzun metin için kullanılmaz |

Harf aralığı (`letterSpacing`) hepsinde `0`. Renk: varsayılan `onSurface`; ikincil metin `onSurfaceVariant`.

## 3. Boşluk, köşe, boyut

### 3.1 Boşluk ölçeği (4'ün katları)

| Ad | px | Kullanım |
| --- | --- | --- |
| `b1` | 4 | İkon ile bitişik küçük öğe |
| `b2` | 8 | İkon ile metin arası, satır içi öğeler |
| `b3` | 12 | Liste satırında kutucuk ile metin arası |
| `b4` | 16 | **Sayfa kenar boşluğu** (sol/sağ), kart iç boşluğu |
| `b6` | 24 | Bölümler arası |
| `b8` | 32 | Boş/hata durumu öğeleri arası büyük boşluk |
| `b12` | 48 | Ekran üstü/altı büyük boşluk |

Web'de içerik genişliği en çok **640 px**, ortalanır (geniş ekranda satırlar uzamasın).
Geniş ekranda AppBar başlığı içerik alanının sol kenarından 16 px içeride başlar (`IcerikAlani.baslikBoslugu`).
Alt menünün zemini ve üst ayırıcısı tam genişliktedir; hedefleri 640 px alanda ortalanır.

### 3.2 Köşe yarıçapları

| Ad | px | Kullanım |
| --- | --- | --- |
| `kXs` | 4 | Rozet |
| `kSm` | 8 | Liste renk kutucuğu |
| `kMd` | 12 | Kart, metin alanı, arama kutusu, detaydaki büyük renk kutusu |
| `kLg` | 16 | Diyalog, alt sayfa (bottom sheet) üst köşeleri |
| `kTam` | 999 | Butonlar (M3 hap biçimi), NavigationBar göstergesi |

### 3.3 Dokunma ve boyutlar

- En küçük dokunma alanı: **48 × 48 px** (`materialTapTargetSize: MaterialTapTargetSize.padded`).
- Buton yüksekliği: **48 px** (`minimumSize: Size(64, 48)`); yatay iç boşluk 24 px. İkonlu butonda ikon 20 px, ikon–metin arası 8 px.
- Ana buton = `FilledButton` (vurgu dolgulu). İkincil = `OutlinedButton`. Üçüncül = `TextButton`. Bir ekranda tek `FilledButton`.
- Listede ana eylem = `FloatingActionButton.extended` (ikon + metin), `primary` / `onPrimary`, yükseklik 56.
- İkon boyutu: 24 px (liste, menü); boş/hata durumunda 48 px.
- Ayırıcı: 1 px `outlineVariant`, sayfa kenar boşluğundan başlar (indent 16).
- Gölge: kart ve AppBar'da `elevation: 0`; ayrım zemin rengiyle yapılır. `scrolledUnderElevation: 0`.

## 4. Bileşenler

### 4.1 Renk kutucuğu (numune) — `RenkKutucugu`

Numunenin rengini gösteren tek bileşen. Uygulamadaki tek "renkli" yüzey budur.

| Özellik | Liste boyu | Detay boyu |
| --- | --- | --- |
| Boyut | 48 × 48 px | tam genişlik × 160 px |
| Köşe | 8 px (`kSm`) | 12 px (`kMd`) |
| Kenarlık | 1 px `outlineVariant` (`#D9D9DE`) — beyaz/çok açık numuneler zeminden ayrılsın | aynı |
| Dolgu | numune rengi (sRGB, opak) | aynı |

- **Renk yoksa:** dolgu `surfaceContainerHighest` (`#E8E8EB`), ortada `format_color_reset` ikonu
  (liste 24 px / detay 48 px, `onSurfaceVariant`). Detayda ikonun altında `bodySmall` "Renk bilgisi yok".
- **Fotoğraf varsa (detay):** renk kutusu ana fotoğrafın Foto L\*a\*b\* rengini gösterir; fotoğraflar detayda ayrı "Fotoğraflar" şeridindedir (10.1). Listede her zaman renk kutucuğu kullanılır, fotoğraf küçük resmi değil.
- Renk kaynağı etiketi: kutucuk Foto L\*a\*b\*'den geliyorsa detayda altında `bodySmall` "Foto L\*a\*b\* (yaklaşık)" ve değerler (10.1); cihaz değeri (Faz 1) "Cihaz ölçümü" etiketiyle ayrı gösterilir. İki değer karıştırılmaz.
- Erişilebilirlik: `Semantics(label: 'Renk numunesi: <renk adı>')`. Renk tek başına bilgi taşımaz; ad hep yanında yazılır.

### 4.2 Reçete satırı — `ReceteSatiri`

```
┌───────────────────────────────────────────────────────┐
│ 16 │■■│ 12  Lacivert Mat                     Deneme  > │  ← en az 72 px yükseklik
│    │■■│     R014 · TPR · 4 pigment                     │
└───────────────────────────────────────────────────────┘
```

- `ListTile`, `minVerticalPadding: 12`, yatay iç boşluk 16, en az yükseklik 72.
- Sol (`leading`): Renk kutucuğu, liste boyu (48 × 48).
- Başlık: `renk_adi` — `titleMedium` (18/600), tek satır, taşarsa `…`.
- Alt yazı: `<kod> · <baz malzeme adı> · <n> pigment` — `bodySmall` (14), `onSurfaceVariant`, tek satır.
- Sağ (`trailing`): durum `onaylı` ise boş; `deneme` → "Deneme", `iptal` → "İptal" (`labelMedium`, `onSurfaceVariant`); ardından `chevron_right` ikonu 24 px `onSurfaceVariant`.
- Stokta olmayan veya arşivli pigment içeriyorsa alt yazının sonuna " · Pigment eksik" eklenir (renk değil, metin). Ayrıntı ve K2 hâli: 9.2.
- Dokununca reçete detayına gider. Basılı durumda M3 varsayılan dalga (ink), ek animasyon yok.
- Satırlar arasında 1 px ayırıcı (`outlineVariant`, indent 76 = 16 + 48 + 12).

### 4.3 Pigment satırı — `PigmentSatiri`

```
┌───────────────────────────────────────────────────────┐
│ 16  P003 · Ultramarin Mavi                Stokta [●=] │  ← en az 72 px
│     Mavi · Toz · Tedarikçi adı                         │
└───────────────────────────────────────────────────────┘
```

- `ListTile`, yatay iç boşluk 16, en az yükseklik 72. Sol kutucuk **yok** (pigmentin ölçülmüş rengi Faz 0'da yok).
- Başlık: `<kod> · <ad>` — `titleMedium`.
- Alt yazı: `<renk ailesi> · <tip> · <tedarikçi>` — `bodySmall`, `onSurfaceVariant`; boş alan atlanır.
- Sağ: stok anahtarı. `Switch` + solunda metin: açıkken "Stokta", kapalıyken "Yok" (`labelMedium`).
  Anahtarın dokunma alanı 48 × 48. Açık renk `primary`, kapalı M3 varsayılanı.
  Ayrıntılı davranış ve ekran okuyucu etiketi: bölüm 7.2.
- Satır gövdesine dokunmak düzenleme formunu açar; anahtar yalnız stoku değiştirir.
- Arşivlenmiş pigment ana listede gösterilmez; arşiv sayfasında anahtarsız biçimi kullanılır (bölüm 7.3).

### 4.4 Boş durum — `BosDurum`

Ekranın ortasında, yatay kenar boşluğu 32, dikey olarak ortalı:

```
            [ikon 48 px, onSurfaceVariant]
                     ↕ 16
        Başlık (headlineSmall 22/600, onSurface)
                     ↕ 8
   Açıklama (bodyLarge 16, onSurfaceVariant, ortalı, en çok 3 satır)
                     ↕ 24
        [isteğe bağlı OutlinedButton — ekranda FAB varsa konmaz]
```

- Açıklama 320 px genişlikte 1,3× yazıda da 3 satırı geçmeyecek kısalıkta yazılır (~70 karakter).
  Kesilmez (`maxLines` / `…` yok); daha büyük yazıda satır sayısı artar, alan kaydırılır.
- Başlık ekran okuyucuya başlık olarak bildirilir (`Semantics(header: true)`).

### 4.5 Hata durumu — `HataDurumu`

Boş durumla aynı yerleşim; farklar:

- İkon: `error_outline`, 48 px, renk `error` (`#B3261E`).
- Başlık: "Bir sorun oluştu".
- Açıklama: kullanıcının anlayacağı tek cümle, teknik ayrıntı yok. Varsayılan: "Bilgiler yüklenemedi. Lütfen tekrar deneyin."
- Buton: `OutlinedButton.icon`, ikon `refresh`, metin "Tekrar dene".
  Basılınca (UI-105) buton pasifleşir, yazısının yerinde 20 px bekleme göstergesi (ekran okuyucu: "Yükleniyor…") en az 600 ms
  ve yeniden yükleme sürdükçe görünür; deneme yine başarısızsa buton geri gelir.
- Satır içi (form alanı) hatası: M3 `InputDecoration.errorText`, renk `error`, `bodySmall`.
- Geçici bilgi/hata (kaydedildi, silinemedi vb.): `SnackBar`, `inverseSurface` zemin, 4 sn, en çok bir eylem.

### 4.6 Yükleniyor durumu — `Yukleniyor`

- Ekran ortasında `CircularProgressIndicator` (varsayılan 40 px, renk `primary`, çizgi 4 px).
- Altında 16 px boşlukla `bodyLarge` "Yükleniyor…" (`onSurfaceVariant`).
- İskelet (shimmer) animasyonu **yok**. 300 ms'den kısa yüklemelerde hiçbir şey gösterilmeyebilir.
- Buton içindeki bekleme: butonun metni yerine 20 px `CircularProgressIndicator` (çizgi 2 px, `onPrimary`), buton pasif.

### 4.7 Diğer ortak ayarlar (`ThemeData`)

- `useMaterial3: true`, `colorScheme: renkSemasi`, `scaffoldBackgroundColor: surface (#FFFFFF)`.
- `AppBarTheme`: zemin `surface`, ön plan `onSurface`, `elevation: 0`, `scrolledUnderElevation: 0`, `centerTitle: false`, başlık `titleLarge`.
- `InputDecorationTheme`: `filled: true`, dolgu `surfaceContainerHighest`, kenarlık `OutlineInputBorder` 12 px köşe, normalde 1 px `outline`, odakta 2 px `primary`, iç boşluk 16 yatay / 14 dikey (alan yüksekliği ≥ 52).
- `SearchBar`: zemin `surfaceContainerHigh`, yükseklik 56, köşe 12 (`kMd`), `elevation: 0`, öndeki ikon `search`, ipucu "Reçete ara".
- `CardTheme`: zemin `surfaceContainerLow`, `elevation: 0`, köşe 12, kenar boşluğu 0.
- `DividerTheme`: renk `outlineVariant`, kalınlık 1, boşluk 1.
- `visualDensity: VisualDensity.standard` (sıkışık düzen yok).

## 5. Ana sayfa ve alt menü

### 5.1 Alt menü — `NavigationBar`

- Üç sekme, sırası sabit. `labelBehavior: NavigationDestinationLabelBehavior.alwaysShow` (etiket hep görünür).
- Yükseklik 80 (M3 varsayılanı). Zemin `surfaceContainer` (`#F2F2F4`), gösterge `secondaryContainer` (`#D6E4F5`), `elevation: 0`, üstünde 1 px `outlineVariant` ayırıcı.
- Seçili: dolgulu ikon, `onSecondaryContainer`; seçili değil: çizgisel ikon, `onSurfaceVariant`. Etiket `labelMedium` (14/600).

| Sıra | Türkçe etiket | Material Symbols adı | Flutter (`Icons`) seçili değil / seçili | Yol (go_router) |
| --- | --- | --- | --- | --- |
| 1 | Reçeteler | `receipt_long` | `Icons.receipt_long_outlined` / `Icons.receipt_long` | `/receteler` |
| 2 | Pigmentler | `palette` | `Icons.palette_outlined` / `Icons.palette` | `/pigmentler` |
| 3 | Renk bul | `colorize` | `Icons.colorize_outlined` / `Icons.colorize` | `/renk-bul` |

Not: Material Symbols adları Flutter'ın yerleşik `Icons` sınıfındaki karşılıklarıyla kullanılır (ek paket yok). Açılış sekmesi: Reçeteler.
Sekme değişiminde animasyon yok (`NavigationBar` gösterge geçişi M3 varsayılanı kalır, ek geçiş eklenmez).
Her sekme kendi gezinme yığınını korur (`StatefulShellRoute.indexedStack`).

### 5.2 Ana sayfa (Reçeteler sekmesi) — yerleşim taslağı

```
┌──────────────────────────────────┐
│ AppBar: "Reçeteler" (titleLarge) │  zemin surface, gölge yok
├──────────────────────────────────┤
│ ↕ 8                              │
│ [🔍 Reçete ara              ×]   │  SearchBar, kenar 16, yükseklik 56
│ ↕ 8                              │
│ ┌ ReceteSatiri ────────────────┐ │
│ ├ ReceteSatiri ────────────────┤ │  ListView, kaydırılır
│ └ ...                          ┘ │
│   (liste boşsa: BosDurum)        │
│                  [+ Yeni reçete] │  FAB.extended, sağ alt, kenar 16
├──────────────────────────────────┤
│ [Reçeteler] [Pigmentler] [Renk bul] │  NavigationBar
└──────────────────────────────────┘
```

- Arama kutusu yazıldıkça listeyi süzer; boşsa "×" görünmez.
- Arama sonucu boşsa: `BosDurum`, ikon `search_off`, başlık "Sonuç yok", açıklama "“<aranan>” ile eşleşen reçete bulunamadı."
- Filtreler (baz, renk ailesi, yapılabilir), arşiv bağlantısı ve boş durumlar: bölüm 9.3.

### 5.3 Sekmelerin şimdilik boş durumları (iskelet sürümü)

Özellikler gelene kadar her sekme yalnız AppBar + `BosDurum` gösterir. FAB, ilgili ekleme özelliği yapılınca eklenir.

| Sekme | AppBar başlığı | İkon (48 px) | Başlık | Açıklama |
| --- | --- | --- | --- | --- |
| Reçeteler | Reçeteler | `receipt_long` (`Icons.receipt_long_outlined`) | Henüz reçete yok | Eklediğiniz reçeteler burada listelenecek. |
| Pigmentler | Pigmentler | `palette` (`Icons.palette_outlined`) | Henüz pigment yok | Eklediğiniz pigmentler burada listelenecek. |
| Renk bul | Renk bul | `colorize` (`Icons.colorize_outlined`) | Renk bul | Fotoğraf ya da L\*a\*b\* değeriyle en yakın reçeteleri bulabileceksiniz. (K4'te kalktı, bkz. 11.1) |

Özellik gelince Reçeteler boş durumu: açıklama "İlk reçetenizi eklemek için “Yeni reçete”ye dokunun." olur; Pigmentler için "İlk pigmentinizi eklemek için “Yeni pigment”e dokunun." (FAB metni "Yeni pigment", ikon `add`).

Hitap: arayüz metinlerinde "siz" dili, kısa cümle, teknik terim yok (phr, L\*a\*b\*, ΔE gibi sektör terimleri hariç).

## 6. Uygulama simgesi

- Kaynak: `assets/ikon/uygulama_simgesi.svg` (1024 × 1024, opak kare zemin; iOS köşeleri kendisi yuvarlar).
- Çizim: vurgu mavisi (`#1F5FAD`) zemin üzerinde beyaz renk damlası; damlanın içinde üç pigment numunesi
  (kırmızı `#D93A2F`, sarı `#F2B705`, mavi `#1F5FAD`). Metin yok, telifli öğe yok.
- PNG boyutları (iOS 1024, Web 192/512, favicon 32) bu SVG'den üretilir.

## 7. Pigmentler ekranları (K1)

Üç ekran, her birinde tek ana iş:

| Ekran | Yol (go_router) | Ana iş | Ana eylem |
| --- | --- | --- | --- |
| Pigment listesi | `/pigmentler` | Pigmentleri görmek, stoku açıp kapamak | FAB "Yeni pigment" |
| Pigment arşivi | `/pigmentler/arsiv` | Arşivdeki bir pigmenti bulmak | (yok; satıra dokunulur) |
| Pigment formu | `/pigmentler/yeni`, `/pigmentler/:id` | Pigmenti eklemek / düzenlemek | `FilledButton` "Kaydet" |

- Liste ve arşiv sayfası Pigmentler sekmesinin dalındadır (alt menü görünür).
- **Karar — form ayrı tam sayfa, alt sayfa (bottom sheet) değil:** dokuz alan ve klavye alt sayfaya sığmaz; tam sayfa kaydırma, geri tuşu ve web adresiyle sorunsuz çalışır.
  Form yolu kök gezgindedir (`parentNavigatorKey` = kök), yani formda **alt menü görünmez**; dikkat tek işe kalır.
- Bütün sayfalarda içerik `IcerikAlani` (en çok 640 px, ortalı) içindedir; AppBar başlığı `titleSpacing: IcerikAlani.baslikBoslugu(context)`.

### 7.1 Pigment listesi — yerleşim taslağı

```
┌──────────────────────────────────────────┐
│ AppBar: "Pigmentler"                      │
├──────────────────────────────────────────┤
│ ┌ PigmentSatiri ─────────── Stokta [●=] ┐ │
│ ├ PigmentSatiri ─────────── Yok    [=○] ┤ │  ListView, koda göre sıralı (depo sırası)
│ ├ ...                                    ┤ │  satırlar arası 1 px ayırıcı, indent 16
│ ├────────────────────────────────────────┤ │
│ │ ▢ Arşivlenen pigmentler (3)          > │ │  yalnız arşivde pigment varsa
│ └────────────────────────────────────────┘ │
│ ↕ 88 (FAB'ın altında son satır kalmasın)  │
│                          [+ Yeni pigment] │  FAB.extended
├──────────────────────────────────────────┤
│ [Reçeteler] [Pigmentler] [Renk bul]       │
└──────────────────────────────────────────┘
```

- Veri: `izle()` (etkin pigmentler) ve arşivdeki sayı için `izle(arsivlilerDahil: true)` üzerinden sayım. Arama kutusu bu sürümde **yok** (pigment sayısı azdır; gerekirse sonra eklenir).
- Satır: `PigmentSatiri` (4.3). Liste üstünde ek başlık, sayaç veya filtre yok.
- **Arşiv bağlantı satırı** (listenin en sonunda, son ayırıcıdan sonra):
  `ListTile`, en az 56 px, yatay iç boşluk 16; `leading` ikon `inventory_2` (`Icons.inventory_2_outlined`, 24 px, `onSurfaceVariant`);
  başlık `bodyLarge` "Arşivlenen pigmentler (<n>)"; `trailing` `chevron_right`. Dokununca `/pigmentler/arsiv`.
  Arşivde pigment yoksa satır hiç gösterilmez. Ekran okuyucu: `Semantics(button: true, label: 'Arşivlenen pigmentler, <n> pigment')`.
- **FAB:** `FloatingActionButton.extended`, ikon `add`, metin "Yeni pigment"; `/pigmentler/yeni` açar. `tooltip` verilmez (metin zaten görünür).
- **Yükleniyor:** ilk veri gelene kadar `Yukleniyor` (ortada). FAB yükleme sırasında da görünür.
- **Hata:** `HataDurumu(tekrarDene: …)` — varsayılan metin; "Tekrar dene" akışı yeniden dinler.
- **Boş durum (hiç pigment yok):** `BosDurum`, ikon `Icons.palette_outlined`, başlık "Henüz pigment yok",
  açıklama "İlk pigmentinizi eklemek için “Yeni pigment”e dokunun." Buton yok (FAB var).
- **Boş durum (etkin yok, arşivde var):** `BosDurum`, aynı ikon, başlık "Listede pigment yok",
  açıklama "Tüm pigmentleriniz arşivde. Yeni pigment ekleyebilir ya da arşivi açabilirsiniz."
  `buton`: `TextButton` "Arşivlenen pigmentler (<n>)" → `/pigmentler/arsiv`.
  (4.4'teki "FAB varsa buton konmaz" kuralının tek istisnası: aksi hâlde arşive yol kalmaz. `TextButton` olduğu için FAB ile yarışmaz.)
- **Geniş ekran:** liste 640 px alanda ortalı. FAB, ekranın değil **içerik alanının** sağ alt köşesine hizalanır:
  sağdan `IcerikAlani.kenarBoslugu(ekranGenisligi) + 16`, alttan 16.

### 7.2 Stok anahtarı (listede)

```
… Ultramarin Mavi        │ Stokta  [●==] │   ← tek dokunma bölgesi, en az 48 px yükseklik
                         └─ InkWell; M3 varsayılan dalga, ek animasyon yok
```

- `trailing` bölgesi = metin (`labelMedium`, `onSurfaceVariant`) + 8 px + `Switch`. Metin ve anahtar **tek** dokunma bölgesidir
  (metne dokunmak da stoku değiştirir); bölge en az 48 px yüksek, sağ kenarda satır iç boşluğu 16.
- Metin: açık → "Stokta", kapalı → "Yok". Renk değişmez; durum metinle ve anahtar konumuyla anlaşılır.
- Değişiklik **hemen kaydedilir** (`stokDegistir`). Kaydet butonu, onay diyaloğu veya başarı SnackBar'ı yok; anahtarın yeni konumu geri bildirimdir.
- İyimser güncelleme: anahtar hemen döner; kayıt başarısızsa eski konumuna döner ve SnackBar
  "Stok durumu kaydedilemedi. Lütfen tekrar deneyin." çıkar.
- Kayıt sürerken aynı anahtar tekrar basılırsa yok sayılır (çift yazım olmasın). Bekleme göstergesi yok.
- Ekran okuyucu: metin + anahtar `MergeSemantics`; `label: '<kod> <ad> stokta'`, `toggled: <stokta>`.
  Örnek okunuş: "P003 Ultramarin Mavi stokta, anahtar, açık".
- Satır gövdesi ayrı bir düğümdür: `Semantics(button: true, label: '<kod>, <ad>, <alt yazı>', onTapHint: 'Düzenle')`.

### 7.3 Pigment arşivi — yerleşim taslağı

```
┌──────────────────────────────────────────┐
│ ← AppBar: "Pigment arşivi"                │  geri oku (BackButton)
├──────────────────────────────────────────┤
│ ┌ P007 · Krom Sarı                     > ┐ │  PigmentSatiri, arşiv biçimi
│ │   Sarı · Toz · Tedarikçi               │ │
│ ├ ...                                    ┤ │
│ └────────────────────────────────────────┘ │
├──────────────────────────────────────────┤
│ [Reçeteler] [Pigmentler] [Renk bul]       │
└──────────────────────────────────────────┘
```

- Başlık "Pigment arşivi" (UI-103: "Arşivlenen pigmentler" 1,3× yazıda dar ekranda kesiliyordu). Listedeki bağlantı satırının metni
  "Arşivlenen pigmentler (n)" aynen kalır (satır kaydığı için kesilmez).
- Veri: `izle(arsivlilerDahil: true)` süzülerek yalnız `arsivlendi == true` olanlar, koda göre.
- Satır: `PigmentSatiri` **arşiv biçimi** — stok anahtarı yok; `trailing` yalnız `chevron_right` (24 px, `onSurfaceVariant`).
  Başlık/alt yazı 4.3 ile aynı. Dokununca `/pigmentler/:id` (form, arşiv hâli: 7.6).
- FAB yok, ana buton yok. Geri oku standart `BackButton` (yalnız ikonlu tek istisna; `tooltip` "Geri" M3 varsayılanıdır).
- Boş (son pigment arşivden çıkarıldıysa): `BosDurum`, ikon `Icons.inventory_2_outlined`, başlık "Arşiv boş",
  açıklama "Arşivlediğiniz pigmentler burada listelenir."
- Yükleniyor / hata: 7.1 ile aynı bileşenler.

### 7.4 Pigment formu — yerleşim taslağı

```
┌──────────────────────────────────────────┐
│ ← AppBar: "Yeni pigment"                  │  düzenlemede: "Pigmenti düzenle"
├──────────────────────────────────────────┤  (alt menü yok)
│ ↕ 16                                      │
│ [ Kod                         ]           │  1
│ ↕ 16                                      │
│ [ Ad                          ]           │  2
│ ↕ 16                                      │
│ [ Renk ailesi              ▾ ]            │  3
│ ↕ 16                                      │
│ [ Tip                      ▾ ]            │  4
│ ↕ 8                                       │
│ Stokta var                      [●==]     │  5  SwitchListTile
│ ↕ 8                                       │
│ [ Tedarikçi                   ]           │  6
│   İsteğe bağlı                            │    helperText
│ ↕ 16                                      │
│ [ Kg fiyatı                  TL/kg ]      │  7
│   İsteğe bağlı                            │
│ ↕ 16                                      │
│ [ Isı dayanımı                 °C ]       │  8
│   İsteğe bağlı                            │
│ ↕ 16                                      │
│ [ Notlar                      ]           │  9  çok satırlı
│ [                             ]           │
│   İsteğe bağlı                            │
│ ↕ 24                                      │
│ ─────────── (yalnız düzenlemede) ──────── │
│ ↕ 24                                      │
│ [▢ Arşivle]                               │  OutlinedButton.icon (7.5)
│ Arşivlenen pigment listede görünmez…      │  bodySmall açıklama
│ ↕ 24                                      │
├──────────────────────────────────────────┤  1 px outlineVariant
│ [              Kaydet                ]    │  sabit alt çubuk, FilledButton tam genişlik
└──────────────────────────────────────────┘
```

- Gövde: `Form` + `SingleChildScrollView`, yatay kenar 16, alanlar tam genişlik (640 px alanda).
- **Alt çubuk:** `Scaffold.bottomNavigationBar` içine `SafeArea` + `Padding(16)` + `FilledButton(minimumSize: Size.fromHeight(48))` "Kaydet"
  (`persistentFooterButtons` kullanılmaz). Zemin `surface`, üstünde 1 px `outlineVariant`.
  Klavye açılınca çubuk klavyenin üstüne çıkar (`resizeToAvoidBottomInset: true`). Geniş ekranda çubuk zemini tam genişlik, buton 640 px alanda.
  **Kısa ekran (UI-202):** klavye açıkken iskelete kalan yükseklik 300 px'ten azsa (yatay iPhone) çubuk alttan kalkar; aynı buton
  kaydırılan gövdede son alandan hemen sonra, düzenlemedeki ayırıcı ve "Arşivle" / "Arşivden çıkar" bölümünden önce (UI-K7-02; üstünde 24 px boşluk, kenarlıksız) gösterilir (`KlavyeDuzeni` + `KaydetCubugu(govdede: true)`).
  Klavye kapanınca çubuk alta döner. Yazı alanlı bütün formlarda (pigment, baz malzeme, reçete, L\*a\*b\* gir) aynı.
- Zorunlu alanlar işaretlenmez; **isteğe bağlı** alanların etiketi yalnız alan adıdır, altında `helperText` "İsteğe bağlı"
  (`Metinler.istegeBagli`) yazar (yıldız yok; ekran okuyucu yıldızı okumaz). Gerekçe (UI-102): "(isteğe bağlı)" ekli etiketler
  320 px ve 1,3× yazıda kesiliyordu; yardım metni alan genişliğinde kaydığı için kesilmez ve ekran okuyucu alanla birlikte okur.
- Yeni pigmentte açılışta odak "Kod" alanındadır (`autofocus`). Düzenlemede otomatik odak yok.
- Klavye: tek satırlı alanlarda `TextInputAction.next`; sonuncu tek satırlı alandan Notlar'a geçer; Notlar'da Enter yeni satır.

#### Alanlar (sıra sabit)

| # | Etiket (`labelText`) | Bileşen | Zorunlu | Ayrıntı | Model alanı |
| --- | --- | --- | --- | --- | --- |
| 1 | Kod | `TextFormField` | Evet | `hintText` "Örn. P001"; `textCapitalization.characters`; kaydederken trim + büyük harf (B4) | `kod` |
| 2 | Ad | `TextFormField` | Evet | `hintText` "Örn. Ultramarin Mavi"; `textCapitalization.sentences` | `ad` |
| 3 | Renk ailesi | `DropdownButtonFormField<RenkAilesi>` | Evet | Başlangıçta seçili değer yok, `hintText` "Seçin"; öğeler 14 aile, B8 sırasıyla, ad `Metinler.renkAilesiAdi` | `renkAilesi` |
| 4 | Tip | `DropdownButtonFormField<PigmentTipi>` | Evet | Başlangıçta seçili değer yok, `hintText` "Seçin"; öğeler Toz, Masterbatch, Pasta, Boya | `tip` |
| 5 | Stokta var | `SwitchListTile` | — | Yeni pigmentte açık (KARARLAR: `stokta` varsayılanı true); `contentPadding` 0; en az 56 px | `stokta` |
| 6 | Tedarikçi | `TextFormField` | Hayır | `helperText` "İsteğe bağlı"; `textCapitalization.words` | `tedarikci` |
| 7 | Kg fiyatı | `TextFormField` | Hayır | `helperText` "İsteğe bağlı"; `suffixText` "TL/kg"; klavye `TextInputType.numberWithOptions(decimal: true)`; virgül ve nokta ondalık ayırıcı kabul; düzenlemede virgülle gösterilir ("245,5") | `kgFiyati` |
| 8 | Isı dayanımı | `TextFormField` | Hayır | `helperText` "İsteğe bağlı"; `suffixText` "°C"; `TextInputType.number`; yalnız rakam (`FilteringTextInputFormatter.digitsOnly`) | `isiDayanimiC` |
| 9 | Notlar | `TextFormField` | Hayır | `helperText` "İsteğe bağlı"; `minLines: 3`, `maxLines: 6`, `TextInputType.multiline` | `notlar` |

- Açılır liste: menü öğeleri en az 48 px yüksek; menü en çok ekran yüksekliğinin yarısı, kaydırılır. Seçili öğe menüde `primaryContainer` zeminle gösterilir (M3 varsayılanı).
  Alanın biçimi diğer metin alanlarıyla aynıdır (`InputDecorationTheme`), ikon `arrow_drop_down`.
- `SwitchListTile` başlığı `bodyLarge` "Stokta var"; alt yazı yok. Satırın tamamı dokunma alanıdır.

#### Doğrulama

- Doğrulama **"Kaydet"e basınca** yapılır; ilk basıştan sonra alanlar yazdıkça yeniden doğrulanır
  (`autovalidateMode: AutovalidateMode.onUserInteraction` ilk basışta açılır). Hatalı ilk alana kaydırılır ve odak verilir.
- Hata metni alanın altında `errorText` (4.5). Kaydet butonu hiçbir zaman pasif bırakılmaz (yalnız kayıt sürerken).

| Alan | Koşul | Mesaj |
| --- | --- | --- |
| Kod | Boş (trim sonrası) | "Kod boş olamaz." (`Metinler.kodBos`) |
| Kod | Başka pigmentte var (arşivliler dahil; depo `KodZatenVarHatasi`) | "“P003” kodu zaten kullanılıyor. Lütfen başka bir kod girin." (`Metinler.kodZatenVar`) |
| Ad | Boş (trim sonrası) | "Ad boş olamaz." (`Metinler.adBos`) |
| Renk ailesi | Seçilmedi | "Lütfen renk ailesi seçin." |
| Tip | Seçilmedi | "Lütfen tip seçin." |
| Kg fiyatı | Sayı değil (ör. "12,5,3", "abc") | "Geçerli bir fiyat girin. Örn. 245,50" |
| Kg fiyatı | Sıfırdan küçük | "Kg fiyatı sıfırdan küçük olamaz." (`Metinler.kgFiyatiGecersiz`) |
| Isı dayanımı | Sayıya çevrilemiyor (yapıştırma vb.) | "Geçerli bir sıcaklık girin. Örn. 220" |

- Kod çakışması depodan döner: alan hatası olarak "Kod" alanında gösterilir (SnackBar değil), odak Kod alanına gider.

#### Kaydetme ve geri bildirim

- Kayıt sürerken "Kaydet" butonunda 20 px bekleme göstergesi (4.6), buton ve form alanları pasif.
- Başarılı: form kapanır, önceki sayfaya dönülür ve SnackBar:
  - yeni pigment → "<kod> eklendi." (ör. "P003 eklendi.")
  - düzenleme → "<kod> kaydedildi."
- Beklenmeyen hata: form açık kalır, girilenler korunur, SnackBar "Pigment kaydedilemedi. Lütfen tekrar deneyin."
- Kaydedilmemiş değişiklikle geri çıkılırsa `AlertDialog`:
  başlık "Kaydetmeden çıkılsın mı?", içerik "Yaptığınız değişiklikler kaybolacak.", eylemler `TextButton` "Vazgeç" · `TextButton` "Çık".
  Değişiklik yoksa diyalog çıkmaz. Uygulama içi geri (AppBar geri oku, iOS kaydırma) `PopScope` ile; web'de tarayıcının geri tuşu ve
  adres değişikliği form yolunun `GoRoute.onExit` geri çağrısıyla aynı soruyu sorar (UI-101). Diyalog bir çıkışta en çok bir kez çıkar.

### 7.5 Arşivle ve onay

- Yalnız **düzenlemede** ve pigment arşivde değilken görünür; Notlar'dan sonra 24 px boşluk, 1 px ayırıcı, 24 px boşluk.
- `OutlinedButton.icon`, ikon `archive` (`Icons.archive_outlined`), metin "Arşivle". Kırmızı değil (işlem geri alınabilir, B5).
- Altında 8 px boşlukla `bodySmall` (`onSurfaceVariant`):
  "Arşivlenen pigment listede görünmez ve yeni reçetelerde seçilemez. Eski reçeteler değişmez."
- Basınca `AlertDialog` (köşe 16, `kLg`):
  - Başlık: "Pigment arşivlensin mi?"
  - İçerik: "“<kod> · <ad>” Pigmentler listesinden kalkacak. İstediğiniz zaman arşivden çıkarabilirsiniz."
  - Formda kaydedilmemiş değişiklik varsa içeriğe ikinci paragraf: "Kaydedilmemiş değişiklikleriniz kaybolacak."
  - Eylemler (sağa yaslı): `TextButton` "Vazgeç" · `TextButton` "Arşivle". Varsayılan odak "Vazgeç".
- Onaylanınca: `arsivle(id)` → form kapanır, listeye dönülür, SnackBar "<kod> arşivlendi." + eylem "Geri al" (`arsivdenCikar`).
  Hata olursa form açık kalır, SnackBar "Pigment arşivlenemedi. Lütfen tekrar deneyin."

### 7.6 Formun arşiv hâli

Arşivdeki pigment (`arsivlendi == true`) arşiv sayfasından açılınca:

- AppBar başlığı "Pigmenti düzenle" (aynı). Alanlar düzenlenebilir, "Kaydet" aynı çalışır.
- Formun en üstünde (alanlardan önce, alttan 16 px boşluk) bilgi kutusu: `Card` (`surfaceContainerLow`, köşe 12, iç boşluk 16),
  solda `Icons.inventory_2_outlined` 24 px `onSurfaceVariant`, 12 px, `bodyLarge` "Bu pigment arşivde. Yeni reçetelerde seçilemez."
  `Semantics(container: true)`; sırada ilk olduğu için ekran okuyucu bu kutuyu alanlardan önce okur.
- "Arşivle" yerine aynı yerde `OutlinedButton.icon`, ikon `unarchive` (`Icons.unarchive_outlined`), metin "Arşivden çıkar"; açıklama metni yok.
  Onay diyaloğu **yok** (zararsız işlem). Basınca `arsivdenCikar(id)` → form kapanır, arşiv sayfasına dönülür, SnackBar "<kod> arşivden çıkarıldı."
- Stok anahtarı formda görünür ve kaydedilir; arşiv listesinde gösterilmez.

### 7.7 SnackBar, geniş ekran ve erişilebilirlik özeti

- SnackBar (4.5): `behavior: SnackBarBehavior.floating`, 4 sn, en çok bir eylem. Geniş ekranda genişlik en çok 608 px (640 − 2 × 16), ortalı;
  dar ekranda kenarlardan 16 px. Pigment listesinde SnackBar FAB'ın üstünde çıkar (Scaffold varsayılanı).
- Diyaloglar en çok 400 px genişlik, ortalı.
- Dokunma alanları: satır ≥ 72 px, arşiv bağlantı satırı ≥ 56 px, stok bölgesi ≥ 48 px, `SwitchListTile` ≥ 56 px,
  form alanları ≥ 52 px, açılır liste öğeleri ≥ 48 px, butonlar 48 px, FAB 56 px.
- Ekran okuyucu etiketleri:

| Öğe | Etiket / davranış |
| --- | --- |
| Pigment satırı gövdesi | `button`, "<kod>, <ad>, <alt yazı>", ipucu "Düzenle" |
| Stok bölgesi | `MergeSemantics`, "<kod> <ad> stokta", `toggled` |
| Arşiv bağlantı satırı | `button`, "Arşivlenen pigmentler, <n> pigment" |
| Arşiv sayfasındaki satır | `button`, "<kod>, <ad>, <alt yazı>, arşivde", ipucu "Düzenle" |
| FAB | Görünen metin "Yeni pigment" yeterli; ek etiket yok |
| Form alanları | `labelText` etiket olarak okunur; "İsteğe bağlı" yardım metni ve hata metni alanla birlikte okunur (M3 varsayılanı) |
| Açılır liste | Etiket "Renk ailesi" / "Tip", seçili değer ya da "Seçin" |
| AppBar başlığı | `Semantics(header: true)` |
| Kayıt sürerken buton | `Semantics(label: 'Kaydediliyor')` |

- 1,3× yazı boyutunda: satır başlığı tek satır, taşarsa `…`; stok metni kesilmez (satır yüksekliği büyür); form alanı etiketleri kesilmez.

### 7.8 Yeni metinler (`Metinler`)

Önerilen sabit adları; değerler birebir kullanılır. Mevcutlar (`kodBos`, `adBos`, `kgFiyatiGecersiz`, `kodZatenVar`, `pigmentlerBosBaslik`) korunur.

| Sabit | Metin |
| --- | --- |
| `pigmentlerBosAciklama` (değişir) | İlk pigmentinizi eklemek için “Yeni pigment”e dokunun. |
| `yeniPigment` | Yeni pigment |
| `pigmentiDuzenle` | Pigmenti düzenle |
| `stokta` | Stokta |
| `stokYok` | Yok |
| `stokVar` | Stokta var |
| `stokKaydedilemedi` | Stok durumu kaydedilemedi. Lütfen tekrar deneyin. |
| `arsivlenenPigmentler(n)` | Arşivlenen pigmentler (n) |
| `pigmentArsiviBaslik` | Pigment arşivi (arşiv sayfası AppBar başlığı, UI-103) |
| `arsivBaglantiEtiketi(n)` | Arşivlenen pigmentler, n pigment (arşiv bağlantı satırının ekran okuyucu etiketi) |
| `listedePigmentYokBaslik` | Listede pigment yok |
| `listedePigmentYokAciklama` | Tüm pigmentleriniz arşivde. Yeni pigment ekleyebilir ya da arşivi açabilirsiniz. |
| `arsivBosBaslik` | Arşiv boş |
| `arsivBosAciklama` | Arşivlediğiniz pigmentler burada listelenir. |
| `duzenle` | Düzenle (satırın ekran okuyucu ipucu) |
| `arsivde` | arşivde (arşiv sayfasındaki satır etiketinin sonu) |
| `pigmentSatiriEtiketi(kod, ad, altYazi, arsivde)` | <kod>, <ad>, <alt yazı>[, arşivde] — boş parça atlanır (7.7) |
| `stokEtiketi(kod, ad)` | <kod> <ad> stokta (7.2) |
| `kod` / `ad` / `renkAilesi` / `tip` | Kod / Ad / Renk ailesi / Tip |
| `tedarikci` | Tedarikçi |
| `kgFiyati` | Kg fiyatı |
| `isiDayanimi` | Isı dayanımı |
| `notlar` | Notlar |
| `istegeBagli` | İsteğe bağlı (isteğe bağlı alanların `helperText`'i, UI-102) |
| `kodOrnek` / `adOrnek` | Örn. P001 / Örn. Ultramarin Mavi |
| `secin` | Seçin |
| `tlKg` / `santigrat` | TL/kg / °C |
| `renkAilesiSecin` | Lütfen renk ailesi seçin. |
| `tipSecin` | Lütfen tip seçin. |
| `fiyatGecersiz` | Geçerli bir fiyat girin. Örn. 245,50 |
| `sicaklikGecersiz` | Geçerli bir sıcaklık girin. Örn. 220 |
| `kaydet` / `kaydediliyor` | Kaydet / Kaydediliyor |
| `eklendi(kod)` / `kaydedildi(kod)` | <kod> eklendi. / <kod> kaydedildi. |
| `pigmentKaydedilemedi` | Pigment kaydedilemedi. Lütfen tekrar deneyin. |
| `kaydetmedenCikBaslik` | Kaydetmeden çıkılsın mı? |
| `kaydetmedenCikAciklama` | Yaptığınız değişiklikler kaybolacak. |
| `vazgec` / `cik` | Vazgeç / Çık |
| `arsivle` | Arşivle |
| `arsivleAciklama` | Arşivlenen pigment listede görünmez ve yeni reçetelerde seçilemez. Eski reçeteler değişmez. |
| `arsivleOnayBaslik` | Pigment arşivlensin mi? |
| `arsivleOnayAciklama(kod, ad)` | “<kod> · <ad>” Pigmentler listesinden kalkacak. İstediğiniz zaman arşivden çıkarabilirsiniz. |
| `kaydedilmemisUyari` | Kaydedilmemiş değişiklikleriniz kaybolacak. |
| `arsivlendi(kod)` | <kod> arşivlendi. |
| `geriAl` | Geri al |
| `pigmentArsivlenemedi` | Pigment arşivlenemedi. Lütfen tekrar deneyin. |
| `arsivdePigmentBilgi` | Bu pigment arşivde. Yeni reçetelerde seçilemez. |
| `arsivdenCikar` | Arşivden çıkar |
| `arsivdenCikarildi(kod)` | <kod> arşivden çıkarıldı. |
| `pigmentArsivdenCikarilamadi` | Pigment arşivden çıkarılamadı. Lütfen tekrar deneyin. |
| `pigmentBulunamadiBaslik` | Pigment bulunamadı |
| `pigmentBulunamadiAciklama` | Bu adreste bir pigment yok. Pigmentler listesinden seçebilirsiniz. |
| `pigmentlereDon` | Pigmentlere dön |
| `pigment` | Pigment (bulunamadı sayfasının AppBar başlığı, UI-106) |

Son dört metin yazılımcı tarafından eklendi, UI testinde (2026-12-06) uygun bulunup buraya alındı:

- `pigmentArsivdenCikarilamadi`: `SnackBar` (4.5). Formun arşiv hâlinde "Arşivden çıkar" başarısız olursa form açık kalır ve bu mesaj çıkar (7.6);
  listede arşivleme SnackBar'ındaki "Geri al" başarısız olursa da aynı mesaj çıkar (7.5). "Pigment arşivlenemedi…" ile aynı kalıptadır.
- **Pigment bulunamadı** (`/pigmentler/:id` kimliği yoksa; ör. web'de elle yazılan ya da eski adres): form yerine AppBar'lı sayfa,
  AppBar başlığı "Pigment" (`Metinler.pigment`; düzenlenecek kayıt olmadığından "Pigmenti düzenle" değil, UI-106), alt menü yok. Gövde `BosDurum`: ikon `Icons.search_off`, başlık `pigmentBulunamadiBaslik`, açıklama `pigmentBulunamadiAciklama`,
  `OutlinedButton` "Pigmentlere dön" → `/pigmentler` (`go`; yığın sıfırlanır). Yükleniyor / hata: `Yukleniyor` / `HataDurumu` aynı sayfada.

## 8. Ayarlar ve baz malzemeler (K1)

Bölüm 7'nin kalıbı birebir izlenir; aşağıda yalnız **farklar ve somut metinler** yazılıdır. Burada yazılmayan her ayrıntı
(boşluklar, doğrulama zamanı, kaydetme akışı, SnackBar, diyalog, PopScope, 1,3× yazı) bölüm 7'deki karşılığıyla aynıdır.

| Ekran | Yol (go_router) | Ana iş | Ana eylem |
| --- | --- | --- | --- |
| Ayarlar | `/ayarlar` | Ayar bölümünü seçmek | (yok; satıra dokunulur) |
| Baz malzeme listesi | `/ayarlar/baz-malzemeler` | Baz malzemeleri görmek | FAB "Yeni baz malzeme" |
| Baz malzeme arşivi | `/ayarlar/baz-malzemeler/arsiv` | Arşivdeki bir baz malzemeyi bulmak | (yok; satıra dokunulur) |
| Baz malzeme formu | `/ayarlar/baz-malzemeler/yeni`, `/ayarlar/baz-malzemeler/:id` | Eklemek / düzenlemek | `FilledButton` "Kaydet" |

- **Bütün Ayarlar yolları kök gezgindedir** (`parentNavigatorKey` = kök, `StatefulShellRoute` dışında üst düzey `GoRoute('/ayarlar')`, altında `baz-malzemeler` → `arsiv`, `yeni`, `:id`; sabit yollar `:id`'den önce).
  Yani Ayarlar ve alt sayfalarında **alt menü görünmez**. Ayarlar bir sekme değil, ara sıra girilen bir yerdir.
- Yeni `Yollar` sabitleri: `ayarlar = '/ayarlar'`, `bazMalzemeler = '/ayarlar/baz-malzemeler'`, `bazMalzemeArsiv = '/ayarlar/baz-malzemeler/arsiv'`,
  `bazMalzemeYeni = '/ayarlar/baz-malzemeler/yeni'`, `bazMalzemeDuzenle(id)` (`Uri.encodeComponent`, pigmentteki gibi).
- Her sayfada içerik `IcerikAlani` (640 px, ortalı), AppBar `titleSpacing: IcerikAlani.baslikBoslugu(context)`.
- **Geri oku ve doğrudan adres (web):** Her sayfada AppBar `leading` = `BackButton`. Yığında önceki sayfa yoksa
  (`!context.canPop()`, ör. adres elle yazıldı) geri oku üst sayfaya `go` ile gider: Ayarlar → `/receteler`,
  baz listesi → `/ayarlar`, arşiv ve form → `/ayarlar/baz-malzemeler`.

### 8.1 Ayarlar'a giriş noktası

**Karar:** Reçeteler AppBar'ının sağında ikon + metinli "Ayarlar" butonu; alt menüye dördüncü sekme eklenmez.
Gerekçe (tek satır): Ayarlar nadiren açılır, günlük iş olan üç sekmenin yanında yer kaplamamalı; açılış sekmesindeki tek buton yeterince bulunur.

```
┌──────────────────────────────────────────┐
│ Reçeteler                    [⚙ Ayarlar] │  AppBar actions
├──────────────────────────────────────────┤
```

- `actions: [TextButton.icon(icon: Icon(Icons.settings_outlined), label: Text('Ayarlar'))]`; ikon 20 px, renk `onSurfaceVariant`,
  metin `labelLarge`, renk `onSurface` (vurgu rengi değil; sayfanın ana işi bu buton değildir). Yükseklik 48, dokunma alanı ≥ 48 × 48.
- Sağ boşluk: `actionsPadding: EdgeInsets.only(right: IcerikAlani.kenarBoslugu(ekranGenisligi) + 8)` — geniş ekranda buton içerik alanının sağ kenarıyla hizalı.
- Yalnız ikon **kullanılmaz** (dişli ikonu tek başına belirsiz sayılır, ilke). `tooltip` verilmez; ekran okuyucu görünen "Ayarlar" metnini okur.
- Dokununca `context.push(Yollar.ayarlar)`. Diğer sekmelerde Ayarlar butonu **yok**.

### 8.2 Ayarlar ekranı — yerleşim taslağı

```
┌──────────────────────────────────────────┐
│ ← AppBar: "Ayarlar"                       │  alt menü yok
├──────────────────────────────────────────┤
│ ↕ 8                                       │
│ ┌────────────────────────────────────────┐ │
│ │ ▤  Baz malzemeler                    > │ │  ListTile, en az 72 px
│ │    TPR, PVC, TPU gibi ana hammaddeler  │ │
│ └────────────────────────────────────────┘ │
│ ──────────────────────────────────────── │  1 px ayırıcı, indent 16
│                                          │
└──────────────────────────────────────────┘
```

- Gövde: `ListView` (kaydırılır), üstte 8 px. Bu sürümde **tek satır** vardır; başka satır, bölüm başlığı, pasif/“yakında” satırı **yoktur**.
- Satır: `ListTile`, yatay iç boşluk 16, en az 72 px; `leading` `Icons.layers_outlined` 24 px `onSurfaceVariant`;
  başlık `titleMedium` "Baz malzemeler"; alt yazı `bodySmall` `onSurfaceVariant` "TPR, PVC, TPU gibi ana hammaddeler";
  `trailing` `chevron_right` 24 px `onSurfaceVariant`. Dokununca `context.push(Yollar.bazMalzemeler)`. Altında 1 px ayırıcı (indent 16).
- Sürüm numarası, hakkında, tema seçimi vb. **yok**.
- **K5 notu (K5'te bölüm 13.1 geçerlidir):** İçe/dışa aktar geldiğinde aynı listeye, "Baz malzemeler" satırının altına aynı biçimde iki satır eklenir:
  `Icons.download_outlined` "İçe aktar" (alt yazı "CSV dosyasından kayıt ekleyin") ve `Icons.upload_outlined` "Dışa aktar"
  (alt yazı "Kayıtları CSV dosyası olarak alın"). Satırlar üç taneyi geçerse bölüm başlıkları ("Veriler", "Liste") o zaman düşünülür; şimdi eklenmez.

### 8.3 Baz malzeme satırı — `BazMalzemeSatiri`

```
┌───────────────────────────────────────────────────────┐
│ 16  PVC-MIK · PVC Mikrolayt                         > │  ← en az 72 px
│     PVC Mikrolayt                                      │
└───────────────────────────────────────────────────────┘
```

- `ListTile`, yatay iç boşluk 16, en az 72 px. Sol kutucuk/ikon **yok** (pigment satırı gibi).
- Başlık: `<kod> · <ad>` — `titleMedium`, tek satır, taşarsa `…`.
- Alt yazı: tip adı `Metinler.bazMalzemeTipiAdi(tip)` — `bodySmall`, `onSurfaceVariant`, tek satır. Notlar satırda **gösterilmez**.
- Sağ: `chevron_right` 24 px `onSurfaceVariant` (listede de, arşivde de; **stok anahtarı yok**).
- Satıra dokunmak formu açar. Satırlar arası 1 px ayırıcı, indent 16.
- Ekran okuyucu: `Semantics(button: true, label: '<kod>, <ad>, <tip adı>', onTapHint: 'Düzenle')`; arşiv sayfasında etiketin sonuna ", arşivde".
  `Metinler.pigmentSatiriEtiketi` ile aynı birleştirme kuralı (boş parça atlanır); ortak bir `satirEtiketi` yardımcısına çevrilebilir.

### 8.4 Baz malzeme listesi — yerleşim taslağı

```
┌──────────────────────────────────────────┐
│ ← AppBar: "Baz malzemeler"                │  alt menü yok
├──────────────────────────────────────────┤
│ ┌ DIGER · Diğer                        > ┐ │
│ ├ PVC-AIR · PVC Airblow                > ┤ │  ListView, koda göre (depo sırası)
│ ├ PVC-MIK · PVC Mikrolayt              > ┤ │
│ ├ TPR · TPR                            > ┤ │  varsayılan 5 kayıt (B9)
│ ├ TPU · TPU                            > ┤ │
│ ├────────────────────────────────────────┤ │
│ │ ▢ Arşivlenen baz malzemeler (1)      > │ │  yalnız arşivde kayıt varsa
│ └────────────────────────────────────────┘ │
│ ↕ 88                                      │
│                     [+ Yeni baz malzeme]  │  FAB.extended
└──────────────────────────────────────────┘
```

- Veri: `izle()` (etkin) ve arşiv sayısı için `izle(arsivlilerDahil: true)` — 7.1 ile aynı. Arama, sayaç, filtre yok.
- **Arşiv bağlantı satırı:** 7.1 ile aynı biçim (`Icons.inventory_2_outlined`, en az 56 px), başlık "Arşivlenen baz malzemeler (<n>)",
  dokununca `/ayarlar/baz-malzemeler/arsiv`. Ekran okuyucu: "Arşivlenen baz malzemeler, <n> baz malzeme".
  Arşiv bağlantı satırı ortak bileşene çıkarılacaksa (`ArsivBaglantiSatiri(metin, etiket, onTap)`) görünüm değişmemeli.
- **FAB:** `FloatingActionButton.extended`, ikon `add`, metin "Yeni baz malzeme" → `/ayarlar/baz-malzemeler/yeni`. Alt menü olmadığı için
  alttan boşluk 16 + `SafeArea` (Scaffold varsayılanı). Geniş ekranda içerik alanının sağ alt köşesine hizalı (7.1).
- **Yükleniyor / hata:** `Yukleniyor`, `HataDurumu(tekrarDene: …)` (7.1).
- **Boş (hiç kayıt yok):** `BosDurum`, ikon `Icons.layers_outlined`, başlık "Henüz baz malzeme yok",
  açıklama "İlk baz malzemenizi eklemek için “Yeni baz malzeme”ye dokunun." Buton yok.
  (Tohumlar B9 ile geldiği için nadirdir, yine de kodlanır.)
- **Boş (etkin yok, arşivde var):** `BosDurum`, aynı ikon, başlık "Listede baz malzeme yok",
  açıklama "Tüm baz malzemeleriniz arşivde. Yenisini ekleyebilir ya da arşivi açabilirsiniz."
  `TextButton` "Arşivlenen baz malzemeler (<n>)" → arşiv (7.1'deki istisnanın aynısı).

### 8.5 Baz malzeme arşivi — yerleşim taslağı

- 7.3'ün aynısı: AppBar "Baz malzeme arşivi" (UI-103 ile aynı gerekçe) + `BackButton`; `BazMalzemeSatiri` (arşiv etiketiyle), koda göre; FAB yok.
- Dokununca `/ayarlar/baz-malzemeler/:id` (formun arşiv hâli, 8.7).
- Boş: `BosDurum`, ikon `Icons.inventory_2_outlined`, başlık "Arşiv boş" (`arsivBosBaslik`), açıklama "Arşivlediğiniz baz malzemeler burada listelenir."

### 8.6 Baz malzeme formu — yerleşim taslağı

```
┌──────────────────────────────────────────┐
│ ← AppBar: "Yeni baz malzeme"              │  düzenlemede: "Baz malzemeyi düzenle"
├──────────────────────────────────────────┤
│ ↕ 16                                      │
│ [ Kod                         ]           │  1
│ ↕ 16                                      │
│ [ Ad                          ]           │  2
│ ↕ 16                                      │
│ [ Tip                      ▾ ]            │  3
│ ↕ 16                                      │
│ [ Notlar                      ]           │  4  çok satırlı
│ [                             ]           │
│   İsteğe bağlı                            │  helperText
│ ↕ 24 · ayırıcı · 24 (yalnız düzenlemede)  │
│ [▢ Arşivle]                               │  OutlinedButton.icon
│ Arşivlenen baz malzeme listede görünmez…  │  bodySmall
├──────────────────────────────────────────┤
│ [              Kaydet                ]    │  sabit alt çubuk (7.4)
└──────────────────────────────────────────┘
```

- Gövde, alt çubuk, odak (yeni kayıtta `autofocus` Kod), klavye (`next` → Notlar'da Enter yeni satır), isteğe bağlı alanın `helperText` "İsteğe bağlı" kuralı: 7.4 ile aynı.
- Stok anahtarı **yok**; renk ailesi, tedarikçi, fiyat, ısı alanları **yok**.

| # | Etiket (`labelText`) | Bileşen | Zorunlu | Ayrıntı | Model alanı |
| --- | --- | --- | --- | --- | --- |
| 1 | Kod | `TextFormField` | Evet | `hintText` "Örn. PVC-MIK"; `textCapitalization.characters`; kaydederken trim + büyük harf (B4, `normallestir`) | `kod` |
| 2 | Ad | `TextFormField` | Evet | `hintText` "Örn. PVC Mikrolayt"; `textCapitalization.sentences` | `ad` |
| 3 | Tip | `DropdownButtonFormField<BazMalzemeTipi>` | Evet | Yeni kayıtta seçili değer yok, `hintText` "Seçin"; öğeler B8 sırasıyla: TPR, PVC Mikrolayt, PVC Airblow, TPU, Diğer (`Metinler.bazMalzemeTipiAdi`); öğe ≥ 48 px | `tip` |
| 4 | Notlar | `TextFormField` | Hayır | `helperText` "İsteğe bağlı"; `minLines: 3`, `maxLines: 6`, `TextInputType.multiline`; boşsa `null` kaydedilir | `notlar` |

**Doğrulama** (zamanlama 7.4 ile aynı):

| Alan | Koşul | Mesaj |
| --- | --- | --- |
| Kod | Boş (trim sonrası) | "Kod boş olamaz." (`kodBos`) |
| Kod | Başka baz malzemede var (arşivliler dahil; `KodZatenVarHatasi`) | "“TPR” kodu zaten kullanılıyor. Lütfen başka bir kod girin." (`kodZatenVar`) — alan hatası, odak Kod |
| Ad | Boş (trim sonrası) | "Ad boş olamaz." (`adBos`) |
| Tip | Seçilmedi | "Lütfen tip seçin." (`tipSecin`) |

**Kaydetme:** 7.4 ile aynı. Başarılı → listeye dönülür, SnackBar "<kod> eklendi." / "<kod> kaydedildi.".
Beklenmeyen hata → SnackBar "Baz malzeme kaydedilemedi. Lütfen tekrar deneyin." Kaydedilmemiş değişiklikle geri → 7.4'teki diyalog.

### 8.7 Arşivle, arşivden çıkar, bulunamadı

- **Arşivle** (yalnız düzenlemede, kayıt arşivde değilken): 7.5'in aynısı; `OutlinedButton.icon` `Icons.archive_outlined` "Arşivle", kırmızı değil.
  - Açıklama (`bodySmall`): "Arşivlenen baz malzeme listede görünmez ve yeni reçetelerde seçilemez. Eski reçeteler değişmez."
  - Diyalog başlığı: "Baz malzeme arşivlensin mi?"
  - Diyalog içeriği: "“<kod> · <ad>” Baz malzemeler listesinden kalkacak. İstediğiniz zaman arşivden çıkarabilirsiniz."
    (+ kaydedilmemiş değişiklik varsa "Kaydedilmemiş değişiklikleriniz kaybolacak.")
  - Eylemler "Vazgeç" (varsayılan odak) · "Arşivle". Sonra listeye dönülür, SnackBar "<kod> arşivlendi." + "Geri al".
  - Hata: "Baz malzeme arşivlenemedi. Lütfen tekrar deneyin."
  - Son etkin baz malzeme de arşivlenebilir (engel yok); liste 8.4'teki "etkin yok, arşivde var" boş durumunu gösterir.
- **Arşiv hâli** (7.6'nın aynısı): en üstte bilgi kartı `Icons.inventory_2_outlined` + "Bu baz malzeme arşivde. Yeni reçetelerde seçilemez.";
  "Arşivle" yerine `Icons.unarchive_outlined` "Arşivden çıkar" (onaysız) → arşiv sayfasına dönülür, SnackBar "<kod> arşivden çıkarıldı.".
  Hata: "Baz malzeme arşivden çıkarılamadı. Lütfen tekrar deneyin."
- **Bulunamadı** (`/ayarlar/baz-malzemeler/<olmayan id>`): AppBar başlığı "Baz malzeme" (UI-106); pigment formundaki gibi `BosDurum`, ikon `Icons.layers_outlined`,
  başlık "Baz malzeme bulunamadı", açıklama "Bu adreste bir baz malzeme yok. Baz malzemeler listesinden seçebilirsiniz.",
  `OutlinedButton` "Baz malzemelere dön" → `/ayarlar/baz-malzemeler`. Alt çubuk (Kaydet) gösterilmez.

### 8.8 Geniş ekran ve erişilebilirlik özeti

- Geniş ekran: 7.7 ile aynı (640 px içerik, FAB içerik alanına hizalı, SnackBar ≤ 608 px, diyalog ≤ 400 px). Ayarlar butonu 8.1'deki sağ boşlukla hizalı.
- Dokunma alanları: Ayarlar butonu ≥ 48 × 48, Ayarlar satırı ≥ 72, baz satırı ≥ 72, arşiv bağlantı satırı ≥ 56, form alanı ≥ 52, açılır liste öğesi ≥ 48, butonlar 48, FAB 56.

| Öğe | Etiket / davranış |
| --- | --- |
| Reçeteler AppBar'ındaki Ayarlar | Görünen metin "Ayarlar", `button`; ek etiket yok |
| Ayarlar satırı | `ListTile` varsayılanı: "Baz malzemeler, TPR, PVC, TPU gibi ana hammaddeler", `button` |
| Baz satırı | `button`, "<kod>, <ad>, <tip adı>", ipucu "Düzenle"; arşivde sonuna ", arşivde" |
| Arşiv bağlantı satırı | `button`, "Arşivlenen baz malzemeler, <n> baz malzeme" |
| Tip açılır listesi | Etiket "Tip", seçili değer ya da "Seçin" |
| AppBar başlıkları | `Semantics(header: true)` |
| Kayıt sürerken buton | "Kaydediliyor" |

- 1,3× yazıda: başlıklar tek satır + `…`; Ayarlar satırının alt yazısı kesilmez (satır uzar); AppBar'daki "Ayarlar" metni kesilmez.

### 8.9 Yeni metinler (`Metinler`)

**Yeniden kullanılanlar (değiştirilmez):** `kod`, `ad`, `tip`, `secin`, `tipSecin`, `notlar`, `istegeBagli`, `kodBos`, `adBos`, `kodZatenVar`,
`kaydet`, `kaydediliyor`, `eklendi`, `kaydedildi`, `kaydetmedenCikBaslik`, `kaydetmedenCikAciklama`, `vazgec`, `cik`, `arsivle`,
`kaydedilmemisUyari`, `arsivlendi`, `geriAl`, `arsivdenCikar`, `arsivdenCikarildi`, `arsivBosBaslik`, `duzenle`, `arsivde`, `bazMalzemeTipiAdi`.

| Sabit | Metin |
| --- | --- |
| `ayarlar` | Ayarlar |
| `bazMalzemeler` | Baz malzemeler |
| `bazMalzemelerAciklama` | TPR, PVC, TPU gibi ana hammaddeler |
| `yeniBazMalzeme` | Yeni baz malzeme |
| `bazMalzemeyiDuzenle` | Baz malzemeyi düzenle |
| `bazKodOrnek` / `bazAdOrnek` | Örn. PVC-MIK / Örn. PVC Mikrolayt |
| `bazMalzemelerBosBaslik` | Henüz baz malzeme yok |
| `bazMalzemelerBosAciklama` | İlk baz malzemenizi eklemek için “Yeni baz malzeme”ye dokunun. |
| `listedeBazMalzemeYokBaslik` | Listede baz malzeme yok |
| `listedeBazMalzemeYokAciklama` | Tüm baz malzemeleriniz arşivde. Yenisini ekleyebilir ya da arşivi açabilirsiniz. |
| `arsivlenenBazMalzemeler(n)` | Arşivlenen baz malzemeler (n) |
| `bazMalzemeArsiviBaslik` | Baz malzeme arşivi |
| `bazArsivBaglantiEtiketi(n)` | Arşivlenen baz malzemeler, n baz malzeme |
| `bazArsivBosAciklama` | Arşivlediğiniz baz malzemeler burada listelenir. |
| `bazMalzemeKaydedilemedi` | Baz malzeme kaydedilemedi. Lütfen tekrar deneyin. |
| `bazArsivleAciklama` | Arşivlenen baz malzeme listede görünmez ve yeni reçetelerde seçilemez. Eski reçeteler değişmez. |
| `bazArsivleOnayBaslik` | Baz malzeme arşivlensin mi? |
| `bazArsivleOnayAciklama(kod, ad)` | “<kod> · <ad>” Baz malzemeler listesinden kalkacak. İstediğiniz zaman arşivden çıkarabilirsiniz. |
| `bazMalzemeArsivlenemedi` | Baz malzeme arşivlenemedi. Lütfen tekrar deneyin. |
| `arsivdeBazMalzemeBilgi` | Bu baz malzeme arşivde. Yeni reçetelerde seçilemez. |
| `bazMalzemeArsivdenCikarilamadi` | Baz malzeme arşivden çıkarılamadı. Lütfen tekrar deneyin. |
| `bazMalzemeBulunamadiBaslik` | Baz malzeme bulunamadı |
| `bazMalzemeBulunamadiAciklama` | Bu adreste bir baz malzeme yok. Baz malzemeler listesinden seçebilirsiniz. |
| `bazMalzemelereDon` | Baz malzemelere dön |
| `bazMalzeme` | Baz malzeme (bulunamadı sayfasının AppBar başlığı) |

İkonlar (Flutter `Icons`): Ayarlar butonu `settings_outlined`; Baz malzemeler satırı ve boş durum `layers_outlined`; arşiv `inventory_2_outlined`,
`archive_outlined`, `unarchive_outlined`; ekle `add`; satır sonu `chevron_right`.

## 9. Reçete ekranları (K2)

Bölüm 7'nin kalıbı izlenir; burada yazılmayan her ayrıntı (doğrulama zamanı, kaydetme akışı, PopScope / `onExit`, SnackBar, diyalog,
1,3× yazı, geniş ekran) bölüm 7'deki karşılığıyla aynıdır. Dart kodu yazılmaz; yazılımcı mevcut ortak bileşenleri kullanır:
`IcerikAlani`, `EkranBasligi`, `BosDurum`, `HataDurumu`, `Yukleniyor`, `ArsivBaglantiSatiri`, `ArsivBilgiKutusu`, `KaydetCubugu`,
`OnayDiyalogu`, `UstSayfaGeriButonu`, `bilgiCubugu` / `bilgiGoster`, `TekGezinme.push`.

| Ekran | Yol (go_router) | Gezgin | Ana iş | Ana eylem |
| --- | --- | --- | --- | --- |
| Reçete listesi | `/receteler` | Sekme dalı (alt menü görünür) | Reçeteyi bulmak | FAB "Yeni reçete" |
| Reçete arşivi | `/receteler/arsiv` | Sekme dalı | Arşivdeki reçeteyi bulmak | (yok; satıra dokunulur) |
| Reçete detay | `/receteler/:id` | Sekme dalı | Reçeteyi okumak ve gramları hesaplamak | (yok; tek giriş alanı "Baz malzeme miktarı") |
| Reçete formu | `/receteler/yeni`, `/receteler/:id/duzenle` | Kök (alt menü yok) | Reçeteyi eklemek / düzenlemek | `FilledButton` "Kaydet" (`KaydetCubugu`) |

- Yeni `Yollar` sabitleri: `receteArsiv = '/receteler/arsiv'`, `receteYeni = '/receteler/yeni'`, `receteDetay(id)`, `receteDuzenle(id)`
  (`Uri.encodeComponent`). Sabit yollar (`arsiv`, `yeni`) `:id`'den **önce** tanımlanır.
- Liste → detay, liste → form, detay → form gezinmeleri `TekGezinme.push` ile (çift dokunuş, UI-201).
- Doğrudan adres (web) ve yığında önceki sayfa yoksa geri oku (`UstSayfaGeriButonu`): arşiv ve detay → `/receteler`; form (yeni) → `/receteler`; form (düzenle) → `/receteler/:id`.

**Temel kararlar (grafiker, 2026-12-06):**

1. **Filtreler tek satır çip** (`Wrap`), ayrı filtre sayfası/alt sayfa düğmesi yok. "Baz malzeme" ve "Renk ailesi" çipleri tek seçimli küçük bir alt sayfa açar; "Şu an yapılabilir" doğrudan açılıp kapanır.
2. **Renk kutusu K3'e kadar renk ailesinin temsilî rengidir** (9.1). Gerçek numune rengi olmadığı detayda yazıyla söylenir.
3. **Kalem sırası = ekleme sırası.** Sürükle-bırak / yukarı-aşağı **yok** (`sira` ekleme sırasıyla yazılır). Sıra değiştirmek isteyen kalemi kaldırıp yeniden ekler.
4. **Arşivle detay sayfasındadır**, formda değil (reçetede arşivleme okuma bağlamında düşünülür; form yalnız veri girişi).
5. **Baz malzeme miktarı kaydedilmez:** detayda geçici giriş; sayfadan çıkınca silinir. Varsayılan boş; boşken gram sütunu görünmez.
6. **Sayılarda binlik ayırıcı yok** ("1037,50 g"): girişte nokta ondalık olarak da kabul edildiği için "1.000" karışıklığı olmasın.

### 9.1 Renk ailesi temsilî renkleri (K3'e kadar)

`RenkKutucugu` (4.1) reçetenin Foto L\*a\*b\* değeri gelene kadar `renk_ailesi`nin aşağıdaki rengini kullanır. Bu renkler **yalnız**
renk kutucuğunda kullanılır (arayüzün başka hiçbir yerinde değil). K3'te reçetenin ana fotoğrafı varsa kutucuk o rengi gösterir; yoksa bu tablo geçerli kalır.

| `RenkAilesi` | Ad | Dolgu hex | Not |
| --- | --- | --- | --- |
| `beyaz` | Beyaz | `#F4F4EF` | Kenarlık (`outlineVariant`) zeminden ayırır |
| `siyah` | Siyah | `#1E1E1E` | |
| `gri` | Gri | `#8E8E8E` | |
| `kirmizi` | Kırmızı | `#C62828` | |
| `turuncu` | Turuncu | `#EF6C00` | |
| `sari` | Sarı | `#F5C400` | |
| `yesil` | Yeşil | `#2E7D32` | |
| `mavi` | Mavi | `#1E4FA0` | |
| `mor` | Mor | `#6A1B9A` | |
| `pembe` | Pembe | `#E57BA6` | |
| `kahverengi` | Kahverengi | `#6D4C41` | |
| `bej` | Bej | `#D9C3A0` | |
| `seffaf` | Şeffaf | `#FFFFFF` | Ortada `Icons.water_drop_outlined` (liste 24 / detay 48 px, `onSurfaceVariant`) |
| `diger` | Diğer | — | 4.1'deki "renk yok" biçimi: `surfaceContainerHighest` + `format_color_reset` |

- Sabit adı önerisi: `renkAilesiTemsiliRenk(RenkAilesi)` → `Color?` (`diger` için `null`), `lib/core/theme/` altında.
- Ekran okuyucu: `Semantics(label: 'Renk ailesi: <ad>')` (4.1'deki "Renk numunesi: …" etiketi gerçek numune rengi gelince kullanılır).

### 9.2 Reçete satırı — `ReceteSatiri` (4.2'nin K2 hâli)

```
┌───────────────────────────────────────────────────────┐
│ 16 │■■│ 12  Lacivert Mat                     Deneme  > │  ← en az 72 px
│    │■■│     R014 · TPR · 4 pigment · Pigment eksik     │
└───────────────────────────────────────────────────────┘
```

- `leading`: `RenkKutucugu` liste boyu (48 × 48), dolgu 9.1.
- Başlık: `renk_adi` — `titleMedium`, tek satır, `…`.
- Alt yazı (`bodySmall`, `onSurfaceVariant`, **en çok 2 satır**, sonra `…`): `<kod> · <baz malzeme adı> · <n> pigment`, ardından:
  - yapılabilir değilse ve en az bir kalem varsa: ` · Pigment eksik` (stokta olmayan **veya** arşivli pigment, B5);
  - kalemi yoksa ek yok ("0 pigment" yeterli; boş reçete yapılabilir sayılmaz ama "eksik" de denmez);
  - yapılabilirse ek yok (olumlu durum "Şu an yapılabilir" filtresiyle ve detayda görünür; satır kalabalıklaşmasın).
- `trailing`: durum metni (`labelMedium`, `onSurfaceVariant`): `onayli` → boş, `deneme` → "Deneme", `iptal` → "İptal"; sonra `chevron_right` 24 px.
- Renk kullanılmaz: "Pigment eksik" kırmızı değildir, metindir.
- Ayırıcı 1 px, indent 76 (4.2). Dokununca `/receteler/:id`.
- Ekran okuyucu: `Semantics(button: true, label: '<renk adı>, <kod>, <baz>, <n> pigment[, <durum>][, pigment eksik]', onTapHint: 'Aç')`.
  Arşiv sayfasında sonuna ", arşivde". Renk kutucuğunun kendi etiketi satır etiketiyle birleştirilmez (`excludeSemantics` satır içinde).

### 9.3 Reçete listesi — yerleşim taslağı

```
┌──────────────────────────────────────────┐
│ Reçeteler                    [⚙ Ayarlar] │  AppBar (8.1)
├──────────────────────────────────────────┤
│ ↕ 8                                       │
│ [🔍 Reçete ara                        ×]  │  SearchBar, kenar 16, yükseklik 56
│ ↕ 8                                       │
│ (Baz malzeme ▾) (Renk ailesi ▾) (Şu an yapılabilir) │  FilterChip'ler, Wrap
│ ↕ 8                                       │
│ ┌ ReceteSatiri ──────────────────────────┐ │
│ ├ ReceteSatiri ──────────────────────────┤ │  ListView (arama ve çipler de aynı kaydırmada)
│ ├ ...                                    ┤ │
│ ├────────────────────────────────────────┤ │
│ │ ▢ Arşivlenen reçeteler (2)           > │ │  ArsivBaglantiSatiri, yalnız arşivde reçete varsa
│ └────────────────────────────────────────┘ │
│ ↕ 88                                      │
│                           [+ Yeni reçete] │  FAB.extended
├──────────────────────────────────────────┤
│ [Reçeteler] [Pigmentler] [Renk bul]       │
└──────────────────────────────────────────┘
```

- Arama kutusu ve çip satırı listenin **ilk öğeleridir** (liste ile birlikte kayar; sabit üst bölüm yok — küçük ekranda listeye yer kalsın).
- Sıra: koda göre artan (depo sırası, pigmentle aynı). Sıralama seçeneği **yok**.
- **Arama:** `SearchBar` (4.7), ipucu "Reçete ara". Kod, renk adı ve müşteri içinde arar; büyük/küçük harf ve Türkçe harf duyarsız
  (`İ/i`, `I/ı` doğru eşlenir; "lacıvert" ile "Lacivert" eşleşmesi gerekmez, yalnız harf büyüklüğü). Yazdıkça süzer; "×" yalnız metin varken, `tooltip` "Temizle".
- **Çipler** (`FilterChip`, `Wrap(spacing: 8, runSpacing: 8)`, yatay kenar 16; 1,3× yazıda alt satıra kayar, kesilmez, yatay kaydırma yok):

| Çip | Seçili değilken etiket | Seçiliyken etiket | Davranış |
| --- | --- | --- | --- |
| Baz malzeme | "Baz malzeme" | "Baz: <baz adı>" (ör. "Baz: TPR") | Alt sayfa açar (aşağıda), tek seçim |
| Renk ailesi | "Renk ailesi" | "Renk: <aile adı>" (ör. "Renk: Mavi") | Alt sayfa açar, tek seçim |
| Şu an yapılabilir | "Şu an yapılabilir" | aynı (onay işaretiyle) | Dokununca açılır/kapanır |

  - Seçili çip M3 varsayılanı: `secondaryContainer` zemin + onay işareti (`showCheckmark: true`). Başka renk yok.
  - Açılır çiplerin sonunda `Icons.arrow_drop_down` 18 px (`onSurfaceVariant`) — alt sayfa açtığı anlaşılsın. "Şu an yapılabilir"de ok yok.
  - Çip görünür yüksekliği 32 px (M3), dokunma alanı **48 px** (`materialTapTargetSize.padded`).
  - Çip seçimleri sekme içinde korunur (sağlayıcıda tutulur), uygulama kapanınca sıfırlanır. Kaydedilmez.
  - Üç süzgeç ve arama **birlikte** (VE) uygulanır.
- **Filtre alt sayfası** (Baz malzeme ve Renk ailesi için aynı kalıp): `showModalBottomSheet`, `showDragHandle: true`, üst köşeler 16 (`kLg`),
  zemin `surface`, en çok ekran yüksekliğinin %60'ı, kaydırılır.

```
┌──────────────────────────────────────────┐
│               ───                         │  sürükleme tutamağı
│ Baz malzeme                               │  titleMedium, kenar 16, Semantics(header)
│ ↕ 8                                       │
│ (●) Tümü                                  │  RadioListTile, en az 56 px
│ ( ) PVC Airblow                           │
│ ( ) TPR                                   │
│ ↕ 16 + SafeArea                           │
└──────────────────────────────────────────┘
```

  - İlk seçenek "Tümü". Sonra **yalnız etkin reçetelerde kullanılan** değerler: baz malzemeler koda göre (arşivli baz da, kullanılıyorsa), renk aileleri B8 sırasıyla.
    Böylece hiçbir seçenek boş sonuç vermez.
  - Bir seçeneğe dokunmak seçer **ve alt sayfayı hemen kapatır** ("Uygula" butonu yok). Filtreyi kaldırmak = "Tümü".
  - Renk ailesi seçeneklerinde başta 24 × 24 px temsilî renk kutucuğu (9.1, köşe 4) + ad; renk yalnız yardımcıdır, ad hep yazılı.
- **Arşiv bağlantı satırı:** `ArsivBaglantiSatiri`, "Arşivlenen reçeteler (<n>)", ekran okuyucu "Arşivlenen reçeteler, <n> reçete"; → `/receteler/arsiv`.
  Arama/filtreden **etkilenmez** (n = tüm arşivli reçeteler); arama ya da filtre doluyken satır **gizlenir** (sonuç listesine karışmasın).
- **FAB:** `FloatingActionButton.extended`, ikon `add`, metin "Yeni reçete" → `/receteler/yeni`. Geniş ekranda içerik alanına hizalı (7.1).
- **Yükleniyor / hata:** `Yukleniyor`, `HataDurumu(tekrarDene: …)`.

**Boş durumlar** (arama kutusu ve çipler hangi durumda görünür, sütunda):

| Durum | Arama + çipler | İkon | Başlık | Açıklama | Buton |
| --- | --- | --- | --- | --- | --- |
| Hiç reçete yok (arşiv dahil) | Gizli | `receipt_long_outlined` | Henüz reçete yok | İlk reçetenizi eklemek için “Yeni reçete”ye dokunun. | Yok (FAB var) |
| Etkin yok, arşivde var | Gizli | `receipt_long_outlined` | Listede reçete yok | Tüm reçeteleriniz arşivde. Yeni reçete ekleyebilir ya da arşivi açabilirsiniz. | `TextButton` "Arşivlenen reçeteler (<n>)" (7.1 istisnası) |
| Arama sonucu yok, filtre yok | Görünür | `search_off` | Sonuç yok | “<aranan>” ile eşleşen reçete bulunamadı. | Yok ("×" ile temizlenir) |
| Filtre (± arama) sonucu yok | Görünür | `search_off` | Sonuç yok | Seçtiğiniz filtrelere uyan reçete yok. | `TextButton` "Filtreleri temizle" (arama ve üç çipi sıfırlar) |

- Sonuç yok durumunda `BosDurum` arama/çiplerin **altında** gösterilir (ekranın ortasına değil), üstten 32 px; böylece kullanıcı çipe hemen dokunabilir.

### 9.4 Reçete arşivi

- 7.3'ün aynısı: AppBar "Reçete arşivi" + geri; `ReceteSatiri` (arşiv etiketiyle, durum metni ve "Pigment eksik" aynı kurallarla), koda göre.
  Arama ve çip **yok**, FAB yok. Dokununca `/receteler/:id` (detayın arşiv hâli, 9.6).
- Boş: `BosDurum`, `Icons.inventory_2_outlined`, "Arşiv boş", "Arşivlediğiniz reçeteler burada listelenir."

### 9.5 Reçete formu — yerleşim taslağı

```
┌──────────────────────────────────────────┐
│ ← AppBar: "Yeni reçete"                   │  düzenlemede: "Reçeteyi düzenle"; alt menü yok
├──────────────────────────────────────────┤
│ ↕ 16                                      │
│ [ Kod                         ]           │  1
│ ↕ 16                                      │
│ [ Renk adı                    ]           │  2
│ ↕ 16                                      │
│ [ Renk ailesi              ▾ ]            │  3
│ ↕ 16                                      │
│ [ Baz malzeme              ▾ ]            │  4
│ ↕ 16                                      │
│ Durum                                     │  5  bodySmall etiket
│ [ Onaylı | ✓ Deneme | İptal ]             │     SegmentedButton, tam genişlik
│ ↕ 24                                      │
│ Pigmentler                                │  titleMedium, Semantics(header)
│ ↕ 8                                       │
│ ┌ P003 · Ultramarin Mavi     [× Kaldır] ┐ │  KalemKarti (9.5.2)
│ │ [ Oran                         phr ]   │ │
│ └────────────────────────────────────────┘ │
│ ↕ 8                                       │
│ ┌ P011 · Titan Beyazı        [× Kaldır] ┐ │
│ │ [ 2,5                          phr ]   │ │
│ └────────────────────────────────────────┘ │
│ ↕ 12                                      │
│ [+ Pigment ekle]                          │  OutlinedButton.icon
│ ↕ 12                                      │
│ Toplam: 3,75 phr · 2 pigment              │  bodyLarge, canlı
│ ↕ 24                                      │
│ Diğer bilgiler                            │  titleMedium, Semantics(header)
│ ↕ 8                                       │
│ [ Müşteri                     ]           │  6
│   İsteğe bağlı                            │
│ ↕ 16                                      │
│ [ Tarih       06.12.2026     × ]          │  7
│   İsteğe bağlı                            │
│ ↕ 16                                      │
│ [ Numune kalınlığı           mm ]         │  8
│   İsteğe bağlı                            │
│ ↕ 16                                      │
│ [ Notlar                      ]           │  9
│   İsteğe bağlı                            │
│ ↕ 24                                      │
├──────────────────────────────────────────┤
│ [              Kaydet                ]    │  KaydetCubugu
└──────────────────────────────────────────┘
```

- **K6:** "Pigmentler" bölümüne `phrAciklama` satırı ve "Parti miktarı" alanı eklenir; parti doluyken kalemler g / kg / mg ile girilir — bkz. **14.3**.
- Gövde, alt çubuk, odak (yeni kayıtta `autofocus` Kod), klavye, "İsteğe bağlı" `helperText`, kaydedilmemiş değişiklik diyaloğu: 7.4 ile aynı.
- Sıra gerekçesi: zorunlu başlık alanları → ana iş (pigmentler) → isteğe bağlı bilgiler en altta.
- **Arşivle butonu formda yok** (karar 4; detayda, 9.6).
- Formdaki "Kaydet" tek `FilledButton`'dır. "Pigment ekle" ikincildir (`OutlinedButton.icon`).

#### 9.5.1 Başlık alanları

| # | Etiket (`labelText`) | Bileşen | Zorunlu | Ayrıntı | Model alanı |
| --- | --- | --- | --- | --- | --- |
| 1 | Kod | `TextFormField` | Evet | `hintText` "Örn. R001"; `textCapitalization.characters`; `maxLength` 20 (sayaç gizli, `sayacsiz`); trim + büyük harf + ASCII (B4, girdi sınırları kararı) | `kod` |
| 2 | Renk adı | `TextFormField` | Evet | `hintText` "Örn. Lacivert Mat"; `textCapitalization.sentences`; `maxLength` 80 | `renkAdi` |
| 3 | Renk ailesi | `DropdownButtonFormField<RenkAilesi>` | Evet | Yeni kayıtta değer yok, `hintText` "Seçin"; 14 aile B8 sırasıyla; her öğede başta 24 px temsilî kutucuk (9.1) + ad | `renkAilesi` |
| 4 | Baz malzeme | `DropdownButtonFormField<String>` (baz id) | Evet | Yeni kayıtta değer yok, "Seçin"; öğeler **etkin** baz malzemeler koda göre, metin "<ad>" (ör. "PVC Mikrolayt"). Düzenlemede reçetenin bazı arşivliyse listede o tek öğe "<ad> (arşivde)" olarak durur; başka arşivli baz seçilemez | `bazMalzemeId` |
| 5 | Durum | `SegmentedButton<ReceteDurumu>` | Evet | Üç bölüm: "Onaylı" · "Deneme" · "İptal"; yeni kayıtta **Deneme** seçili (şema varsayılanı); `showSelectedIcon: true`; yükseklik 48; tam genişlik. Üstünde `bodySmall` `onSurfaceVariant` "Durum" etiketi, 8 px boşluk | `durum` |
| 6 | Müşteri | `TextFormField` | Hayır | `helperText` "İsteğe bağlı"; `textCapitalization.words`; `maxLength` 80 | `musteri` |
| 7 | Tarih | Salt okunur `TextFormField` + `showDatePicker` | Hayır | Yeni kayıtta **bugün** dolu gelir. Alana dokununca tarih seçici (Türkçe yerel ayar, `GG.AA.YYYY`). Doluyken sonda "×" (`tooltip` "Tarihi temizle"; arama kutusundaki istisnanın aynısı). `helperText` "İsteğe bağlı". Gün olarak saklanır (UTC gece yarısı, K2 kararı) | `tarih` |
| 8 | Numune kalınlığı | `TextFormField` | Hayır | `helperText` "İsteğe bağlı"; `suffixText` "mm"; `numberWithOptions(decimal: true)`; virgül/nokta kabul; en çok 2 ondalık; 0 < değer ≤ 50 | `numuneKalinligiMm` |
| 9 | Notlar | `TextFormField` | Hayır | 7.4 ile aynı (`minLines 3`, `maxLines 6`, `maxLength` 2000) | `notlar` |

- Etkin baz malzeme hiç yoksa alan pasiftir ve `helperText`: "Önce Ayarlar > Baz malzemeler bölümünden baz malzeme ekleyin." (formdan ayrılmaya zorlamaz; buton konmaz).

#### 9.5.2 Pigment kalemleri

**Kalem kartı — `KalemKarti`:** `Card` (`surfaceContainerLow`, köşe 12, iç boşluk 16 yatay / 12 dikey), kartlar arası 8 px.

```
┌────────────────────────────────────────┐
│ P003 · Ultramarin Mavi       [× Kaldır] │  titleSmall (16/600), en çok 2 satır │ TextButton.icon
│ Stokta yok                              │  bodySmall onSurfaceVariant (yalnız gerekirse)
│ ↕ 8                                     │
│ [ Oran                          phr ]   │  TextFormField
└────────────────────────────────────────┘
```

- Üst satır: `Row` → `Expanded(Text('<kod> · <ad>'))` + `TextButton.icon` (`Icons.close`, "Kaldır", yükseklik 48). Metin uzunsa 2 satıra kayar, sonra `…`; buton hiç küçülmez.
- Durum notu (renksiz, `bodySmall`): pigment stokta değilse "Stokta yok"; arşivliyse "Arşivde. Kaldırırsanız yeniden eklenemez." Normalde satır yok.
- Oran alanı: `labelText` "Oran", `suffixText` "phr", `numberWithOptions(decimal: true)`, virgül/nokta ondalık; düzenlemede virgülle gösterilir (`fiyatYaz` gibi en kısa yazım). Tam genişlik.
- **Kaldır:** onaysız; kart hemen kalkar, SnackBar "<kod> kaldırıldı." + eylem "Geri al" (kalemi aynı yerine, aynı oranla geri koyar). Değişiklik kaydedilmeden önce olduğu için kalıcı değildir.
- **Sıra:** ekleme sırası (karar 3); `sira` = listedeki konum (0'dan). Sürükleme tutamağı yok.
- **Boşken:** başlığın altında `bodyLarge` `onSurfaceVariant` "Henüz pigment eklenmedi." (kart yok). Boş reçete kaydedilebilir (K2 kararı).
- **Toplam satırı:** kalem varsa, butonun altında `bodyLarge`: "Toplam: <toplam> phr · <n> pigment". Geçerli oranlar toplanır; geçersiz/boş oran 0 sayılır. Toplam en çok 3 ondalık, gereksiz sıfırsız ("3,75"). `Semantics(liveRegion: true)` **yok** (her tuşta okunmasın).

**Pigment ekle** → alt sayfa "Pigment seçin":

```
┌──────────────────────────────────────────┐
│               ───                         │
│ Pigment seçin                             │  titleMedium, header
│ ↕ 8                                       │
│ [🔍 Pigment ara                       ×]  │  SearchBar, yalnız 8'den çok seçenek varsa
│ ↕ 8                                       │
│ P001 · Karbon Siyahı                      │  ListTile, en az 56 px
│ P003 · Ultramarin Mavi                    │
│   Stokta yok                              │  subtitle bodySmall
│ P011 · Titan Beyazı          Reçetede var │  pasif (enabled: false)
│ ↕ 16 + SafeArea                           │
└──────────────────────────────────────────┘
```

- `showModalBottomSheet`, `isScrollControlled: true`, `showDragHandle: true`, en çok ekran yüksekliğinin %85'i, köşe 16. Klavye açılınca sayfa klavyenin üstüne çıkar.
- Öğeler: **yalnız etkin (arşivsiz) pigmentler**, koda göre. Arşivli pigment hiç listelenmez (B5).
- Stokta olmayan pigment **seçilebilir** (reçete kaydı stoktan bağımsızdır); alt yazı "Stokta yok".
- Reçetede zaten olan pigment listede kalır ama pasiftir: `enabled: false`, `trailing` `labelMedium` "Reçetede var". Böylece aynı pigment iki kez eklenemez ve neden seçilemediği görülür.
- Arama: kod ve ad içinde, Türkçe büyük/küçük harf duyarsız. Arama kutusu yalnız 8'den çok pigment varsa gösterilir; ipucu "Pigment ara".
- Dokununca alt sayfa kapanır, yeni kart listenin **sonuna** eklenir, oran alanı boş ve **odaklı** (klavye açılır), sayfa karta kaydırılır.
- Seçilebilecek etkin pigment yoksa alt sayfada `BosDurum` (ikon `palette_outlined`): başlık "Seçilebilecek pigment yok",
  açıklama "Pigmentler sekmesinden pigment ekleyebilirsiniz." Buton yok (formdan çıkarıp veriyi kaybettirmesin).
- Arama sonucu boşsa: `bodyLarge` `onSurfaceVariant` "“<aranan>” ile eşleşen pigment yok." (ortalı değil, arama kutusunun altında 16 px).

#### 9.5.3 Doğrulama

Zamanlama 7.4 ile aynı (ilk "Kaydet"ten sonra yazdıkça). Hatalı ilk alana kaydırılır ve odaklanır; kalem hatasında o kartın oran alanına.

| Alan | Koşul | Mesaj | Sabit |
| --- | --- | --- | --- |
| Kod | Boş | Kod boş olamaz. | `kodBos` |
| Kod | Başka reçetede var (arşivliler dahil) | “R014” kodu zaten kullanılıyor. Lütfen başka bir kod girin. | `kodZatenVar` |
| Renk adı | Boş | Renk adı boş olamaz. | `renkAdiBos` |
| Renk ailesi | Seçilmedi | Lütfen renk ailesi seçin. | `renkAilesiSecin` |
| Baz malzeme | Seçilmedi | Lütfen baz malzeme seçin. | `bazMalzemeSecin` |
| Oran | Boş | Lütfen oranı girin. | `oranBos` |
| Oran | Sayı değil | Geçerli bir oran girin. Örn. 1,25 | `oranGecersiz` |
| Oran | ≤ 0 | Oran sıfırdan büyük olmalı. | `oranSifirdanBuyuk` |
| Oran | 3'ten çok ondalık | En çok 3 ondalık basamak girin. | `oranOndalik` |
| Oran | > 1000 (öneri; depo sınırı proje müdürünce kesinleşmeli) | Oran en çok 1000 phr olabilir. | `oranCokBuyuk` |
| Numune kalınlığı | Sayı değil | Geçerli bir kalınlık girin. Örn. 2,5 | `kalinlikGecersiz` |
| Numune kalınlığı | ≤ 0 veya > 50 | Kalınlık 0 ile 50 mm arasında olmalı. | `kalinlikAralik` |

- Depodan dönen hatalar (form açık kalır, girilenler korunur):
  - `KodZatenVarHatasi` → Kod alanı hatası (SnackBar değil), odak Kod.
  - `KalemTekrarHatasi` (arayüz engellediği için beklenmez) → SnackBar "Aynı pigment reçetede iki kez olamaz. Lütfen tekrarı kaldırın." (`kalemTekrar`).
  - Arşivli pigmentin yeni kalem olarak reddi (ör. başka sekmede arşivlendi) → SnackBar "<kod> arşivlendiği için eklenemez. Lütfen kalemi kaldırın." (`kalemArsivli(kod)`).
  - Diğer → SnackBar "Reçete kaydedilemedi. Lütfen tekrar deneyin." (`receteKaydedilemedi`).

#### 9.5.4 Kaydetme

- Kayıt sürerken `KaydetCubugu` bekleme hâli; alanlar ve "Kaldır"/"Pigment ekle" pasif.
- **Yeni reçete** başarılı → form, yeni reçetenin **detayıyla değiştirilir** (`pushReplacement` / `go` + detay; geri basınca listeye döner). SnackBar "<kod> eklendi."
- **Düzenleme** başarılı → detaya dönülür (`pop`). SnackBar "<kod> kaydedildi."
- "Kaydedilmemiş değişiklik" kalem ekleme/kaldırma/oran değişikliğini de kapsar.

### 9.6 Reçete detay — yerleşim taslağı

```
┌──────────────────────────────────────────┐
│ ← AppBar: "R014"              [✎ Düzenle] │  başlık = kod; TextButton.icon
├──────────────────────────────────────────┤
│ ↕ 16                                      │
│ ┌────────────────────────────────────────┐ │
│ │          (renk ailesi rengi)           │ │  RenkKutucugu, tam genişlik × 96
│ └────────────────────────────────────────┘ │
│ Renk ailesi rengi, gerçek numune rengi değil.│  bodySmall onSurfaceVariant
│ ↕ 16                                      │
│ Lacivert Mat                              │  headlineMedium, header
│ TPR · Deneme                              │  bodyLarge onSurfaceVariant
│ ↕ 16                                      │
│ ┌ ✓ Şu an yapılabilir ───────────────────┐ │  Yapılabilirlik kartı
│ │   Tüm pigmentler stokta.               │ │
│ └────────────────────────────────────────┘ │
│ ↕ 24                                      │
│ Pigmentler                                │  titleMedium, header
│ ↕ 8                                       │
│ [ Baz malzeme miktarı              g ]    │  tek giriş alanı
│   Gramları görmek için girin.             │  helperText
│ ↕ 8                                       │
│ P003 · Ultramarin Mavi        12,50 g     │  kalem satırı
│                               1,25 phr    │
│ ─────────────────────────────────────── │
│ P011 · Titan Beyazı           25,00 g     │
│                               2,5 phr     │
│ ─────────────────────────────────────── │
│ Toplam pigment (2)            37,50 g     │  titleSmall
│                               3,75 phr    │
│ Toplam karışım              1037,50 g     │  yalnız miktar girilince
│ ↕ 24                                      │
│ Bilgiler                                  │  titleMedium, header
│ Renk ailesi        Mavi                   │
│ Müşteri            Örnek Ayakkabı         │  boş alanlar gösterilmez
│ Tarih              06.12.2026             │
│ Numune kalınlığı   2,5 mm                 │
│ Notlar             …                      │
│ ↕ 24 · ayırıcı · 24                       │
│ [▢ Arşivle]                               │  OutlinedButton.icon
│ Arşivlenen reçete listede görünmez…       │  bodySmall
│ ↕ 24                                      │
├──────────────────────────────────────────┤
│ [Reçeteler] [Pigmentler] [Renk bul]       │
└──────────────────────────────────────────┘
```

- **K6:** "Baz malzeme miktarı" alanı **kg** olur, kayıtlı parti varsa onunla dolu gelir; miktarlar girilen birimle ("350 g", "1,2 kg", "800 mg") ve gereksiz sıfırsız gösterilir — bkz. **14.4**, biçim 14.2. Aşağıdaki g'li alan ve "12,50 g" kuralı 14'le değişmiştir.
- Gövde `SingleChildScrollView` + `IcerikAlani`, yatay kenar 16. FAB yok; `FilledButton` yok (ana iş okumak + tek alana yazmak).
- **AppBar:** başlık `kod` (kısa, kesilmez); `actions`: `TextButton.icon(Icons.edit_outlined, 'Düzenle')`, 8.1'deki Ayarlar butonunun biçimiyle (ikon `onSurfaceVariant`, metin `onSurface`, ≥ 48 × 48, aynı sağ boşluk) → `/receteler/:id/duzenle`.
- **Renk kutusu:** `RenkKutucugu` detay biçimi, **yükseklik 96** (gerçek renk değilken büyük yüzey vermiyoruz; K3'te fotoğraf/Foto L\*a\*b\* gelince 4.1'deki 160 px'e döner).
  Altında 8 px ile `bodySmall` "Renk ailesi rengi, gerçek numune rengi değil." (`renkAilesiRengiNotu`). `diger` ailesinde 4.1'deki "Renk bilgisi yok" biçimi ve bu not gösterilmez.
- **Başlık bloğu:** `renk_adi` `headlineMedium` (`Semantics(header: true)`), altında `bodyLarge` `onSurfaceVariant` "<baz adı> · <durum adı>" (durum burada "Onaylı" dahil hep yazılır).
- **Yapılabilirlik kartı** (`Card` `surfaceContainerLow`, köşe 12, iç boşluk 16; solda 24 px ikon `onSurfaceVariant`, 12 px, metinler). Renk kullanılmaz; durum metinle anlatılır.

| Durum | İkon | Başlık (`titleSmall`) | Gövde (`bodyLarge`) |
| --- | --- | --- | --- |
| Yapılabilir | `Icons.check_circle_outline` | Şu an yapılabilir | Tüm pigmentler stokta. |
| Eksik var | `Icons.info_outline` | Şu an yapılamaz | Her eksik pigment ayrı satır: "<kod> · <ad>: stokta yok" ya da "<kod> · <ad>: arşivde" |
| Kalem yok | `Icons.info_outline` | Pigment eklenmemiş | Yapılabilmesi için en az bir pigment gerekir. |

  `Semantics(container: true)`; okunuş: başlık + gövde satırları sırayla.
- **Baz malzeme miktarı** (tek giriş alanı): `TextFormField`, `labelText` "Baz malzeme miktarı", `suffixText` "g", `hintText` "Örn. 1000",
  `helperText` "Gramları görmek için girin.", `numberWithOptions(decimal: true)`, virgül/nokta ondalık, `TextInputAction.done`. Kaydedilmez (karar 5), otomatik odak yok.
  Yazdıkça hesaplanır (buton yok). Kalem yoksa alan **gösterilmez**.
  - Hata (`errorText`, yazdıkça): sayı değil → "Geçerli bir miktar girin. Örn. 1000" (`miktarGecersiz`); ≤ 0 → "Miktar sıfırdan büyük olmalı." (`miktarSifirdanBuyuk`);
    > 1 000 000 → "Miktar en çok 1000000 g olabilir." (`miktarCokBuyuk`). Hatalıyken gram sütunu gizlenir.
- **Kalem satırları** (sıra = `sira`): her satır en az 56 px, yatay 0 (kenar zaten 16), dikey 8; aralarında 1 px ayırıcı (indent 0).
  - Sol: `bodyLarge` "<kod> · <ad>" (en çok 2 satır); gerekiyorsa altında `bodySmall` `onSurfaceVariant` "Stokta yok" / "Arşivde".
  - Sağ (sağa yaslı, `tabularFigures` — rakamlar alt alta hizalı):
    - miktar girilmemişse: yalnız `bodyLarge` "<phr> phr";
    - girilmişse: üstte `titleSmall` "<gram> g", altında `bodySmall` `onSurfaceVariant` "<phr> phr".
  - phr gösterimi: girildiği gibi en kısa ondalık, virgüllü ("1,25", "2,5").
  - **Gram (B7):** `gram = phr × baz_g / 100`; her zaman 2 ondalık ("12,50 g"); 0 < gram < 0,01 ise **"< 0,01 g"**
    (KARARLAR B7; 0,007 g de "< 0,01 g" yazılır). Binlik ayırıcı yok (karar 6).
- **Toplam satırı:** üstünde 1 px ayırıcı; sol `titleSmall` "Toplam pigment (<n>)", sağ gram (girildiyse) + "<toplam phr> phr" (3 ondalığa kadar).
  Toplam gram, yuvarlanmamış gramların toplamı yuvarlanarak bulunur (satırların yuvarlanmış toplamı değil).
  Miktar girildiyse altında `bodyLarge` satır "Toplam karışım" — "<baz + toplam pigment> g" (2 ondalık): tartımda kabın toplam ağırlığı için.
- **Kalem yoksa:** "Pigmentler" başlığının altında `bodyLarge` `onSurfaceVariant` "Bu reçetede pigment yok." ve "Pigment eklemek için “Düzenle”ye dokunun." Miktar alanı ve toplam yok.
- **Bilgiler:** `titleMedium` "Bilgiler"; satırlar iki sütun: sol etiket `bodySmall` `onSurfaceVariant` (genişlik 136; 1,3× yazıda veya 360 px'ten dar ekranda etiket üstte, değer altta),
  sağ değer `bodyLarge`. Sıra: Renk ailesi, Müşteri, Tarih (`GG.AA.YYYY`), Numune kalınlığı ("2,5 mm"), Notlar (tamamı, kesilmez). **Boş alanlar gösterilmez.**
  Satırlar arası 8 px, ayırıcı yok. Kod, baz ve durum yukarıda yazdığı için burada tekrar edilmez. Her satır `MergeSemantics` ("Müşteri, Örnek Ayakkabı").
- **Arşivle:** 7.5'in biçimi (24 · ayırıcı · 24, `OutlinedButton.icon` `archive_outlined` "Arşivle", altında `bodySmall`):
  - Açıklama: "Arşivlenen reçete listede görünmez. Pigmentleri ve bilgileri değişmez." (`receteArsivleAciklama`)
  - `OnayDiyalogu`: başlık "Reçete arşivlensin mi?", içerik "“<kod> · <renk adı>” Reçeteler listesinden kalkacak. İstediğiniz zaman arşivden çıkarabilirsiniz.", eylemler "Vazgeç" (varsayılan odak) · "Arşivle".
  - Onay → `/receteler`'e dönülür (`pop`, yığın yoksa `go`), SnackBar "<kod> arşivlendi." + "Geri al". Hata → SnackBar "Reçete arşivlenemedi. Lütfen tekrar deneyin."
- **Arşiv hâli** (`arsivlendi == true`): en üstte (renk kutusundan önce) `ArsivBilgiKutusu` "Bu reçete arşivde. Reçeteler listesinde görünmez.";
  "Arşivle" yerine `OutlinedButton.icon` `unarchive_outlined` "Arşivden çıkar" (onaysız, açıklama yok) → sayfada kalınır (bilgi kutusu kalkar, buton "Arşivle"ye döner), SnackBar "<kod> arşivden çıkarıldı.".
  Hata: "Reçete arşivden çıkarılamadı. Lütfen tekrar deneyin." Düzenle ve gram hesabı arşivde de çalışır.
- **Bulunamadı** (`/receteler/<olmayan id>` ve `/receteler/<olmayan id>/duzenle`): AppBar "Reçete"; `BosDurum` `search_off`, "Reçete bulunamadı",
  "Bu adreste bir reçete yok. Reçeteler listesinden seçebilirsiniz.", `OutlinedButton` "Reçetelere dön" → `go('/receteler')`. Formda `KaydetCubugu` gösterilmez.
- **Yükleniyor / hata:** `Yukleniyor` / `HataDurumu` gövdede; AppBar başlığı "Reçete", Düzenle butonu veri gelene kadar gizli.

### 9.7 Dokunma alanları ve erişilebilirlik özeti

- Dokunma alanları: reçete satırı ≥ 72; arşiv bağlantı ≥ 56; arama kutusu 56; çip görünür 32 / dokunma ≥ 48; alt sayfa seçenekleri ≥ 56;
  form alanları ≥ 52; `SegmentedButton` 48; "Kaldır" ve "Düzenle" ≥ 48 × 48; "Pigment ekle" 48; kalem satırı (detay) ≥ 56; FAB 56.
- Sayılar `FontFeature.tabularFigures()` ile (detay gram/phr sütunu ve toplam satırı).
- 1,3× yazıda: satır başlığı tek satır + `…`; alt yazı 2 satır; çipler alt satıra kayar; kalem adı 2 satır; "Kaldır" ve "Düzenle" metni kesilmez; Bilgiler satırı alt alta düzene geçer.

| Öğe | Etiket / davranış |
| --- | --- |
| Reçete satırı | `button`, "<renk adı>, <kod>, <baz>, <n> pigment[, <durum>][, pigment eksik]", ipucu "Aç"; arşivde sonuna ", arşivde" |
| Arama kutusu | "Reçete ara", `textField`; "×" → "Temizle" |
| Açılır çip | `button`, "Baz malzeme filtresi, <Tümü / seçili ad>"; "Renk ailesi filtresi, <…>"; ipucu "Seç" |
| "Şu an yapılabilir" çipi | `toggled`/`selected`, "Şu an yapılabilir filtresi" |
| Filtre alt sayfa başlığı | `header` |
| Renk kutucuğu | "Renk ailesi: <ad>" (9.1); satır içinde satır etiketiyle değiştirilir |
| Kalem kartı | `Semantics(container: true, label: 'Pigment: <kod> <ad>[, stokta yok / arşivde]')`; oran alanı "Oran, phr" |
| Kaldır | "<kod> kalemini kaldır" (görünen metin "Kaldır"; etiket bağlamı ekler) |
| Pigment seç öğesi (pasif) | "<kod> <ad>, reçetede var", `enabled: false` |
| Tarih alanı | "Tarih, <GG.AA.YYYY / boş>", ipucu "Tarih seç"; "×" → "Tarihi temizle" |
| Durum | `SegmentedButton` bölümleri `selected` ile okunur; grup etiketi "Durum" |
| Yapılabilirlik kartı | `container`, başlık + gövde |
| Kalem satırı (detay) | `MergeSemantics`: "<kod> <ad>, <gram> gram, <phr> phr" ("< 0,01 g" → "0,01 gramdan az") |
| Toplam satırı | "Toplam pigment, <n> pigment, <gram> gram, <phr> phr" |
| Düzenle | Görünen metin yeterli |
| AppBar başlıkları, bölüm başlıkları ("Pigmentler", "Diğer bilgiler", "Bilgiler") | `header: true` |

### 9.8 Yeni metinler (`Metinler`)

**Yeniden kullanılanlar:** `kod`, `renkAilesi`, `notlar`, `istegeBagli`, `secin`, `kodBos`, `kodZatenVar`, `renkAilesiSecin`, `kaydet`, `kaydediliyor`,
`eklendi`, `kaydedildi`, `kaydetmedenCikBaslik`, `kaydetmedenCikAciklama`, `vazgec`, `cik`, `arsivle`, `kaydedilmemisUyari`, `arsivlendi`,
`geriAl`, `arsivdenCikar`, `arsivdenCikarildi`, `arsivBosBaslik`, `arsivde`, `bazMalzeme`, `renkAilesiAdi`, `receteler`,
`recetelerBosBaslik`, `receteAra`, `temizle`, `sonucYok`. (`stokYok` = "Yok" anahtar metnidir; kalem notu için aşağıdaki `stoktaYok` kullanılır.)
Değeri değişen satırda "(değişir)" yazar.

| Sabit | Metin |
| --- | --- |
| `recetelerBosAciklama` (değişir) | İlk reçetenizi eklemek için “Yeni reçete”ye dokunun. |
| `yeniRecete` | Yeni reçete |
| `receteyiDuzenle` | Reçeteyi düzenle |
| `recete` | Reçete (yükleniyor/bulunamadı AppBar başlığı) |
| `aramaSonucYok(aranan)` | “<aranan>” ile eşleşen reçete bulunamadı. |
| `filtreSonucYok` | Seçtiğiniz filtrelere uyan reçete yok. |
| `filtreleriTemizle` | Filtreleri temizle |
| `filtreBaz` / `filtreBazSecili(ad)` | Baz malzeme / Baz: <ad> |
| `filtreRenk` / `filtreRenkSecili(ad)` | Renk ailesi / Renk: <ad> |
| `filtreYapilabilir` | Şu an yapılabilir |
| `tumu` | Tümü |
| `filtreBazEtiketi(deger)` / `filtreRenkEtiketi(deger)` / `filtreYapilabilirEtiketi` | Baz malzeme filtresi, <değer> / Renk ailesi filtresi, <değer> / Şu an yapılabilir filtresi |
| `sec` | Seç (çip ipucu) |
| `listedeReceteYokBaslik` | Listede reçete yok |
| `listedeReceteYokAciklama` | Tüm reçeteleriniz arşivde. Yeni reçete ekleyebilir ya da arşivi açabilirsiniz. |
| `arsivlenenReceteler(n)` | Arşivlenen reçeteler (n) |
| `receteArsivBaglantiEtiketi(n)` | Arşivlenen reçeteler, n reçete |
| `receteArsiviBaslik` | Reçete arşivi |
| `receteArsivBosAciklama` | Arşivlediğiniz reçeteler burada listelenir. |
| `pigmentSayisi(n)` | n pigment |
| `pigmentEksik` | Pigment eksik |
| `durumAdi(durum)` | Onaylı / Deneme / İptal |
| `ac` | Aç (satır ipucu) |
| `receteSatiriEtiketi(…)` | <renk adı>, <kod>, <baz>, <n> pigment[, <durum>][, pigment eksik][, arşivde] |
| `renkAdi` / `bazMalzeme` / `durum` / `musteri` / `tarih` / `numuneKalinligi` | Renk adı / Baz malzeme / Durum / Müşteri / Tarih / Numune kalınlığı |
| `receteKodOrnek` / `renkAdiOrnek` | Örn. R001 / Örn. Lacivert Mat |
| `mm` / `phr` / `gram` | mm / phr / g |
| `bazYokYardim` | Önce Ayarlar > Baz malzemeler bölümünden baz malzeme ekleyin. |
| `arsivdeEki(ad)` | <ad> (arşivde) |
| `tarihiTemizle` / `tarihSec` | Tarihi temizle / Tarih seç |
| `pigmentlerBaslik` | Pigmentler |
| `digerBilgiler` | Diğer bilgiler |
| `bilgiler` | Bilgiler |
| `pigmentEkle` | Pigment ekle |
| `pigmentSecin` | Pigment seçin |
| `pigmentAra` | Pigment ara |
| `recetedeVar` | Reçetede var |
| `stoktaYok` | Stokta yok |
| `kalemArsivNotu` | Arşivde. Kaldırırsanız yeniden eklenemez. |
| `oran` | Oran |
| `kaldir` | Kaldır |
| `kalemiKaldirEtiketi(kod)` | <kod> kalemini kaldır |
| `kaldirildi(kod)` | <kod> kaldırıldı. |
| `henuzPigmentYok` | Henüz pigment eklenmedi. |
| `formToplam(phr, n)` | Toplam: <phr> phr · <n> pigment |
| `secilebilirPigmentYokBaslik` | Seçilebilecek pigment yok |
| `secilebilirPigmentYokAciklama` | Pigmentler sekmesinden pigment ekleyebilirsiniz. |
| `pigmentAramaSonucYok(aranan)` | “<aranan>” ile eşleşen pigment yok. |
| `renkAdiBos` | Renk adı boş olamaz. |
| `bazMalzemeSecin` | Lütfen baz malzeme seçin. |
| `oranBos` | Lütfen oranı girin. |
| `oranGecersiz` | Geçerli bir oran girin. Örn. 1,25 |
| `oranSifirdanBuyuk` | Oran sıfırdan büyük olmalı. |
| `oranOndalik` | En çok 3 ondalık basamak girin. |
| `oranCokBuyuk` | Oran en çok 1000 phr olabilir. |
| `kalinlikGecersiz` | Geçerli bir kalınlık girin. Örn. 2,5 |
| `kalinlikAralik` | Kalınlık 0 ile 50 mm arasında olmalı. |
| `kalemTekrar` | Aynı pigment reçetede iki kez olamaz. Lütfen tekrarı kaldırın. |
| `kalemArsivli(kod)` | <kod> arşivlendiği için eklenemez. Lütfen kalemi kaldırın. |
| `receteKaydedilemedi` | Reçete kaydedilemedi. Lütfen tekrar deneyin. |
| `duzenleButonu` | Düzenle |
| `renkAilesiRengiNotu` | Renk ailesi rengi, gerçek numune rengi değil. |
| `renkAilesiEtiketi(ad)` | Renk ailesi: <ad> |
| `yapilabilirBaslik` / `yapilabilirAciklama` | Şu an yapılabilir / Tüm pigmentler stokta. |
| `yapilamazBaslik` | Şu an yapılamaz |
| `eksikStokta(kod, ad)` / `eksikArsivde(kod, ad)` | <kod> · <ad>: stokta yok / <kod> · <ad>: arşivde |
| `kalemYokBaslik` / `kalemYokAciklama` | Pigment eklenmemiş / Yapılabilmesi için en az bir pigment gerekir. |
| `bazMiktari` | Baz malzeme miktarı |
| `bazMiktariOrnek` | Örn. 1000 |
| `bazMiktariYardim` | Gramları görmek için girin. |
| `miktarGecersiz` | Geçerli bir miktar girin. Örn. 1000 |
| `miktarSifirdanBuyuk` | Miktar sıfırdan büyük olmalı. |
| `miktarCokBuyuk` | Miktar en çok 1000000 g olabilir. |
| `gramAz` | < 0,01 g |
| `gramAzEtiketi` | 0,01 gramdan az |
| `toplamPigment(n)` | Toplam pigment (n) |
| `toplamKarisim` | Toplam karışım |
| `detayKalemYok` / `detayKalemYokAciklama` | Bu reçetede pigment yok. / Pigment eklemek için “Düzenle”ye dokunun. |
| `receteArsivleAciklama` | Arşivlenen reçete listede görünmez. Pigmentleri ve bilgileri değişmez. |
| `receteArsivleOnayBaslik` | Reçete arşivlensin mi? |
| `receteArsivleOnayAciklama(kod, renkAdi)` | “<kod> · <renk adı>” Reçeteler listesinden kalkacak. İstediğiniz zaman arşivden çıkarabilirsiniz. |
| `receteArsivlenemedi` | Reçete arşivlenemedi. Lütfen tekrar deneyin. |
| `arsivdeReceteBilgi` | Bu reçete arşivde. Reçeteler listesinde görünmez. |
| `receteArsivdenCikarilamadi` | Reçete arşivden çıkarılamadı. Lütfen tekrar deneyin. |
| `receteBulunamadiBaslik` | Reçete bulunamadı |
| `receteBulunamadiAciklama` | Bu adreste bir reçete yok. Reçeteler listesinden seçebilirsiniz. |
| `recetelereDon` | Reçetelere dön |

İkonlar (Flutter `Icons`): liste/boş `receipt_long_outlined`; sonuç yok / bulunamadı `search_off`; ekle `add`; düzenle `edit_outlined`;
kaldır `close`; çip oku `arrow_drop_down`; yapılabilir `check_circle_outline`; yapılamaz / kalem yok `info_outline`; şeffaf `water_drop_outlined`;
arşiv `inventory_2_outlined`, `archive_outlined`, `unarchive_outlined`; satır sonu `chevron_right`; seçilebilir pigment yok `palette_outlined`.

### 9.9 Kapsam dışı (K2'de yapılmaz)

- Fotoğraf, Foto L\*a\*b\*, gerçek numune rengi (K3); "Renk bul" (K4); reçete kopyalama/çoğaltma; sıralama seçeneği; kalem sürükle-bırak;
  baz miktarının hatırlanması; yazdırma/paylaşma; maliyet hesabı (kg fiyatı K2'de gösterilmez).

## 10. Fotoğraf ve Foto L\*a\*b\* ekranları (K3)

Bölüm 7 ve 9'un kalıbı izlenir (PopScope, SnackBar, diyalog, 1,3× yazı, geniş ekran 640 px). Dart kodu yok.
Ortak bileşenler yeniden kullanılır: `IcerikAlani`, `RenkKutucugu`, `BosDurum`, `HataDurumu`, `Yukleniyor`, `KaydetCubugu`,
`OnayDiyalogu`, `UstSayfaGeriButonu`, `bilgiGoster`, `TekGezinme.push`. Veri biçimi KARARLAR B2 ve B13'tedir.

| Ekran | Yol (go_router) | Gezgin | Ana iş | Ana eylem |
| --- | --- | --- | --- | --- |
| Reçete detay (K3 hâli) | `/receteler/:id` | Sekme dalı | Reçeteyi okumak | (yok) · ikincil "Fotoğraf ekle" |
| Kaynak seçimi | — (alt sayfa, yalnız iOS) | Detayın üstünde | Kamera mı galeri mi | Liste öğesine dokunmak |
| Fotoğraf ekle (3 adım) | `/receteler/:id/fotograf-ekle` | Kök (alt menü yok) | Fotoğraftan rengi çıkarmak | `FilledButton` "Devam" → son adımda "Kaydet" |
| Fotoğraf detay | `/receteler/:id/fotograflar/:fotoId` | Sekme dalı | Fotoğrafı ve ölçülen bölgeyi görmek | (yok) · ikincil "Ana fotoğraf yap" |

- Yeni `Yollar`: `fotografEkle(id)`, `fotografDetay(id, fotoId)` (`Uri.encodeComponent`).
- Seçilen fotoğraf yalnız bellekte taşınır; `/receteler/:id/fotograf-ekle` adresi doğrudan açılırsa (web, yenileme) bellekte fotoğraf yoktur →
  sessizce `go('/receteler/:id')`. Fotoğraf detayında `fotoId` bu reçeteye ait değilse ya da yoksa 9.6'daki "bulunamadı" biçimi, metinleri 10.9'da.

**Temel kararlar (grafiker, 2026-12-06):**

1. **Sihirbaz, tek sayfa, üç adım:** Numune bölgesi → Zemin → Sonuç ve kaydet. Her adımda tek talimat, tek `FilledButton`.
   (2026-12-06 güncellemesi, KARARLAR "Fotoğraf düzeni (Furkan)": eski beyaz kare + gri kare adımları kaldırıldı; iki kareli yöntem kodda kalır, arayüzde yoktur.)
   Adımlar ayrı rota değildir (tek rota, iç durum); AppBar geri oku bir önceki adıma döner.
2. **Bölge seçimi = sabit oranlı kare kutu.** Kullanıcı kutuyu sürükler ya da fotoğrafa dokunarak kutunun merkezini oraya getirir.
   Boyut üç seçenekli (`SegmentedButton`: Küçük / Orta / Büyük). **Yakınlaştırma (pinch/zoom) yok**, köşe tutamacı yok, serbest dikdörtgen yok.
   Gerekçe: tek parmakla yapılabilir, klavye ve ekran okuyucuyla aynı modele dönüştürülebilir, hatalı (çok ince) bölge oluşmaz.
3. **Referans = fotoğrafın zemini (tek referans).** Çekim düzeni: beyaz tonlu numuneler **gri**, diğerleri **beyaz** zemin üzerinde çekilir.
   Kullanıcı zemin türünü seçer ve numuneden uzak boş zemine bir kez dokunur; ayrı referans kartı yoktur.
   **Atlanabilir:** eski fotoğraflarda bilinen zemin olmayabilir; atlamak arşivi engellememeli. Atlanırsa sonuç **"Düzeltmesiz"** diye işaretlenir
   (`duzeltme_bilgisi` = `{"v":1,"yontem":"yok"}`) ve bu bilgi sonuçta, detayda ve fotoğraf detayında **yazıyla** gösterilir.
4. **Foto L\*a\*b\* her yerde "Foto L\*a\*b\* (yaklaşık)" etiketiyle** gösterilir. Cihaz L\*a\*b\* K3'te hiçbir ekranda gösterilmez
   (alan boş; Faz 1). İki değer aynı satırda, aynı kutuda, aynı başlık altında asla yer almaz.
5. **Reçetenin ilk fotoğrafı otomatik ana fotoğraftır** (`recete.ana_fotograf_id`). Sonrakiler için son adımda "Ana fotoğraf yap" anahtarı (varsayılan kapalı).
6. Detaydaki renk kutusu ana fotoğrafın **düzeltilmiş** Foto L\*a\*b\* değerinden çizilir ve **160 px** olur (9.6'daki 96 px K3'te yalnız fotoğrafsız reçetede kalır).

### 10.1 Reçete detay — K3 değişiklikleri (9.6'nın üzerine)

```
┌──────────────────────────────────────────┐
│ ← AppBar: "R014"              [✎ Düzenle] │
├──────────────────────────────────────────┤
│ ┌────────────────────────────────────────┐ │
│ │       (ana fotoğrafın rengi)           │ │  RenkKutucugu, tam genişlik × 160
│ └────────────────────────────────────────┘ │
│ Foto L*a*b* (yaklaşık)                    │  bodySmall onSurfaceVariant
│ L* 42,1 · a* 3,2 · b* −28,0               │  bodyLarge, tabularFigures
│ Düzeltmesiz                               │  yalnız düzeltmesizse, bodySmall
│ ↕ 16                                      │
│ Lacivert Mat / TPR · Deneme / kart …      │  (9.6 ile aynı)
│ Pigmentler … Toplam …                     │  (9.6 ile aynı)
│ ↕ 24                                      │
│ Fotoğraflar (3)                           │  titleMedium, header
│ ↕ 8                                       │
│ ┌────┐ ┌────┐ ┌────┐                      │  yatay şerit, 96 × 96, aralık 8
│ │ Ana│ │    │ │    │  →                   │  ana fotoğraf hep ilk
│ └────┘ └────┘ └────┘                      │
│ ↕ 12                                      │
│ [📷 Fotoğraf ekle]                         │  OutlinedButton.icon
│ İpucu: beyaz tonlu numuneyi gri, diğer-   │  bodySmall onSurfaceVariant
│ lerini beyaz zemin üzerinde çekin. Her    │  (fotografIpucu, 10.5)
│ çekimde aynı zemin ve aynı ışık; flaş yok.│
│ ↕ 24                                      │
│ Bilgiler …                                │  (9.6 ile aynı)
│ Arşivle …                                 │  (9.6 ile aynı)
└──────────────────────────────────────────┘
```

- **Renk kutusu:** ana fotoğraf varsa ve `foto_l/a/b` doluysa: dolgu = Foto L\*a\*b\* → sRGB (D65; gamut dışı değerler 0–255'e kırpılır), **160 px**,
  `renkAilesiRengiNotu` **gösterilmez**. Altında 8 px ile iki satır: `bodySmall` `onSurfaceVariant` "Foto L\*a\*b\* (yaklaşık)" ve
  `bodyLarge` "L\* 42,1 · a\* 3,2 · b\* −28,0" (1 ondalık, virgül, eksi için "−" U+2212, `tabularFigures`).
  Ana fotoğraf düzeltmesizse üçüncü satır `bodySmall` "Düzeltmesiz" (`duzeltmesiz`). Zemine göre düzeltilmişse satır yoktur (detay kısa kalsın). Bu satır 4.1'deki "Fotoğraftan (yaklaşık)" etiketinin yerini alır.
- Ana fotoğraf yoksa 9.6 aynen geçerlidir (96 px, renk ailesi rengi ve notu).
- **Fotoğraflar bölümü** "Pigmentler" ile "Bilgiler" arasındadır (4.1'deki "renk kutusunun altında tam genişlik fotoğraf" kuralı kaldırıldı: detay kısa kalsın, fotoğraf şeritte).
  - Başlık `titleMedium` "Fotoğraflar (n)", `header: true`. Arşivlenen fotoğraflar sayılmaz ve gösterilmez (öneri 10.6).
  - Şerit: yatay `ListView`, yükseklik 96, öğe 96 × 96, köşe 8 (`kSm`), kenarlık 1 px `outlineVariant`, `BoxFit.cover`, aralık 8; kenar boşluğu 16'dan başlar.
    Sıra: ana fotoğraf ilk, sonra `cekim_tarihi` yeniden eskiye. Küçük resim `cacheWidth` ile 192 px çözülür (bellek).
  - Ana fotoğrafın sol altında rozet: zemin `surface` %90, metin `labelSmall` "Ana" (`onSurface`), köşe 4, iç boşluk 4 × 2. Renk ile değil yazıyla ayrılır.
  - Öğeye dokunma → fotoğraf detayı (`TekGezinme.push`). Dokunma alanı 96 × 96.
  - Fotoğraf yoksa şerit yerine `bodyLarge` `onSurfaceVariant` "Henüz fotoğraf yok." (`BosDurum` değil; sayfa içi bölüm).
  - "Fotoğraf ekle": `OutlinedButton.icon(Icons.add_a_photo_outlined)`, 48 px; altında 8 px ile ipucu metni (her zaman görünür, kaynak seçiminden önce okunsun).
    Ekranda hâlâ `FilledButton` yok (ana iş okumak).
- Arşivli reçeteye de fotoğraf eklenebilir (Düzenle gibi).

### 10.2 Kaynak seçimi

- **iOS:** "Fotoğraf ekle" → modal alt sayfa (`showModalBottomSheet`, üst köşeler 16, sürükleme tutamacı var). İçerik:
  - Başlık `titleMedium` "Fotoğraf ekle" (`header`), kenar 16.
  - `ListTile` ≥ 56: `Icons.photo_camera_outlined` "Kamera ile çek"; `ListTile` ≥ 56: `Icons.photo_library_outlined` "Galeriden seç".
  - Kamerası olmayan cihazda (simülatör) "Kamera ile çek" gösterilmez.
- **Web:** alt sayfa **yok**; "Fotoğraf ekle" doğrudan dosya seçiciyi açar (`accept="image/jpeg,image/png"`). Mobil tarayıcı kendi "kamera/dosya" seçeneğini sunarsa o kullanılır; biz ayrı kamera ekranı yapmayız.
- Seçici iptal edilirse **hiçbir şey olmaz** (mesaj yok).
- Seçimden sonra detay ekranında, fotoğraf işlenirken (EXIF yönü, küçültme 1600 px, EXIF silme — B13) tam ekran olmayan bekleme:
  "Fotoğraf ekle" butonu 4.6'daki buton içi bekleme hâline geçer ve `Semantics(label: 'Fotoğraf hazırlanıyor')`. Hazır olunca sihirbaz açılır (`push`, kök gezgin).

### 10.3 Fotoğraf ekle — ortak çerçeve

```
┌──────────────────────────────────────────┐
│ ← AppBar: "Fotoğraf ekle"                 │  kök gezgin, alt menü yok
├──────────────────────────────────────────┤
│ Adım 1 / 3                                │  bodySmall onSurfaceVariant
│ Numune bölgesini seçin                    │  titleMedium, header
│ Kutuyu numunenin düz ve gölgesiz bir      │  bodyLarge onSurfaceVariant
│ yerine taşıyın.                           │  (en çok 2 satır)
│ ↕ 12                                      │
│ ┌────────────────────────────────────────┐ │
│ │                                        │ │  Fotoğraf alanı: kalan yüksekliği
│ │        [fotoğraf, BoxFit.contain]      │ │  doldurur, zemin
│ │              ┌──────┐                  │ │  surfaceContainerHighest, köşe 12
│ │              │      │  seçim kutusu    │ │
│ │              └──────┘                  │ │
│ └────────────────────────────────────────┘ │
│ ↕ 12                                      │
│ (adıma özgü satırlar: 10.4 / 10.5)        │
├──────────────────────────────────────────┤
│                         [ Devam ]         │  KaydetCubugu biçimi, FilledButton
└──────────────────────────────────────────┘
```

- Fotoğraf hiçbir adımda kırpılmaz, döndürülmez, yakınlaştırılmaz (`BoxFit.contain`); boş kalan alan nötr zemin.
  Fotoğraf alanı en az 240 px yüksekliktedir; ekran daha kısaysa (1,3× yazı, yatay telefon) gövde kaydırılır, fotoğraf alanı 240 px'te kalır.
  Kaydırma ile sürükleme çakışmasın diye fotoğraf alanındaki dikey sürükleme kaydırmaya **verilmez**.
- Üst blok (adım, başlık, talimat) her adımda aynı yerde; yalnız metin değişir. Adım geçişinde animasyon yok.
- Alt çubuk (`KaydetCubugu` biçimi): sağda `FilledButton` ("Devam" / son adımda "Kaydet"); solunda gerekirse tek `TextButton` (10.5'te "Referans yok").
  "Devam" koşul sağlanmadıysa pasiftir (Adım 2'de zemin türü seçilip zemine dokunulmadan).
- **Geri:** AppBar geri oku / sistem geri hareketi önceki adıma döner. Adım 1'de geri → `OnayDiyalogu`
  "Fotoğraf eklenmeden çıkılsın mı?" / "Seçtiğiniz fotoğraf ve bölge kaydedilmeyecek." / "Vazgeç" (varsayılan odak) · "Çık". (Web sekme kapatma: 7'deki `onExit` kalıbı.)
- **Seçim işaretleri** (kutu ve zemin dairesi) her renkli zeminde görünsün diye çift çizgi: içte 2 px `#FFFFFF`, dışta 1 px `#1C1C1E` (`onSurface`). Başka renk kullanılmaz.
- Geniş ekran: içerik 640 px'te ortalı; fotoğraf alanı en çok 640 × 640.

### 10.4 Adım 1 — Numune bölgesi

```
│ ┌ fotoğraf alanı ───────────────────────┐ │
│ │              ┌──────┐                  │ │  kare kutu, varsayılan: ortada, "Orta"
│ │              └──────┘                  │ │
│ └────────────────────────────────────────┘ │
│ ↕ 12                                      │
│ Kutu boyutu  [Küçük | Orta | Büyük]       │  SegmentedButton, 48 px
│ ↕ 12                                      │
│ ┌──┐ Seçilen bölgenin rengi               │  RenkKutucugu liste boyu (48) + bodyLarge
│ └──┘ (düzeltmeden önce)                   │  bodySmall onSurfaceVariant
│ Bölgede farklı renkler var. Düz bir alan  │  yalnız uyarı varsa, bodySmall
│ seçin.                                    │
│ [⌨ Düğmelerle taşı]                        │  TextButton.icon
```

- **Kutu:** kare (fotoğraf pikselinde kare); kenar uzunluğu fotoğrafın kısa kenarının **Küçük %8 · Orta %15 · Büyük %25**'i. Varsayılan Orta, merkezde.
  - Sürükleme: kutunun içinden ya da dışından tek parmakla sürüklemek kutuyu taşır (parmağın hareketi kadar). Dokunma: kutunun merkezi dokunulan noktaya gelir.
  - Kutu fotoğrafın dışına taşamaz (kenara yapışır). Boyut değişince merkez korunur, gerekirse içeri itilir.
  - Kaydedilen: `bolge_x`, `bolge_y`, `bolge_gen`, `bolge_yuk` (0–1, döndürülmüş fotoğrafa göre; B13).
- **Canlı renk önizlemesi:** kutu içindeki piksellerin ortalaması (ortalama yöntemi renk modülünün işi), sürükleme sırasında en çok ~10 kez/sn, bırakınca kesin değer.
  48 × 48 `RenkKutucugu` + `bodyLarge` "Seçilen bölgenin rengi" + `bodySmall` "(düzeltmeden önce)". Bu adımda L\*a\*b\* sayısı **gösterilmez** (henüz düzeltilmedi; sayı sonuçta).
- **Uyarılar** (engellemez, "Devam" açık kalır; en çok biri gösterilir, sıra bu):
  1. Bölgedeki piksellerin %5'inden fazlası doymuş (herhangi bir kanal ≥ 250) → "Bu bölge çok parlak. Parlamayan bir yer seçin ya da yeniden çekin." (`bolgeCokParlak`)
  2. Bölgede renk farkı büyük (eşik backend/renk modülü önerisi, ör. piksellerin ΔE2000 standart sapması > 3) → "Bölgede farklı renkler var. Düz bir alan seçin." (`bolgeKarisik`)
  Uyarı satırı `Semantics(liveRegion: true)`; ikon yok, yalnız metin, `onSurfaceVariant` (hata değil).
- "Devam" bu adımda hep açıktır (varsayılan kutu zaten bir seçimdir).

### 10.5 Adım 2 — Zemin (tek referans)

| Adım | Başlık | Talimat |
| --- | --- | --- |
| 2 / 3 | Zemine dokunun | Zemin türünü seçin, sonra numuneden uzakta boş zemine dokunun. |

```
│ ┌ fotoğraf alanı ───────────────────────┐ │
│ │      ┌─┐ (numune kutusu, ince, soluk)  │ │  Adım 1'in kutusu: yalnız 1 px dış çizgi
│ │                    ( ◯ ) Zemin         │ │  dokunulan yer: örnek dairesi + etiket
│ └────────────────────────────────────────┘ │
│ ↕ 12                                      │
│ Zemin türü [Beyaz zemin | Gri zemin]      │  SegmentedButton, 48 px, başta seçili yok
│ Beyaz tonlu numuneler gri zeminde,        │  bodySmall onSurfaceVariant (zeminIpucu)
│ diğerleri beyaz zeminde çekilir.          │
│ ↕ 12                                      │
│ ┌──┐ Seçilen zemin                        │  48 px kutucuk + bodyLarge
│ └──┘                                      │
│ Zemin çok parlak. …                       │  yalnız hata varsa, error, bodySmall
│ [⌨ Düğmelerle taşı]                        │
├──────────────────────────────────────────┤
│ [Referans yok]                [ Devam ]   │  TextButton · FilledButton
```

- **Zemin türü:** `SegmentedButton` (tek seçim, `emptySelectionAllowed: true`), segmentler yalnız metin: "Beyaz zemin" / "Gri zemin".
  **Varsayılan yok; kullanıcı her fotoğrafta seçer** (grafiker kararı). Gerekçe: yanlış tür sessizce büyük renk hatası üretir
  (gri zemin "beyaz" sayılırsa numune koyulaşır, beyaz zemin "gri" sayılırsa açılır ve ikincisini eşikler yakalamaz);
  "son kullanılan" ise kalıcı bir ayar ve onu açıklayan metin gerektirir, beyaz/gri numuneler sırayla girildiğinde de yanlış seçimi öne çıkarır.
  Tek dokunuşluk ek iş, hatasız veriden ucuzdur. Altındaki ipucu satırı her zaman görünür.
- **Zemine dokunma:** dokunma örnek noktasını koyar; yeniden dokunmak taşır (sürükleme de olur). Sıra serbesttir: önce tür ya da önce dokunma.
  Örnek alanı nokta çevresinde **daire, çapı fotoğrafın kısa kenarının %6'sı** (KARARLAR K3). İşaret bu daire, gerçek boyutunda çizilir
  (ekranda en az 24 px), 10.3'teki çift çizgiyle; sağında `labelMedium` "Zemin" etiketi (yarı saydam `surface` zeminli).
  Daire fotoğrafın dışına taşmaz (merkez kenara yapışır).
- **Önizleme:** 48 × 48 `RenkKutucugu` + `bodyLarge` "Seçilen zemin"; nokta yokken 4.1'in "renk yok" biçimi.
- **"Devam":** zemin türü seçilip zemine dokunulmadan pasif (ek açıklama yok, talimat yeterli).
- **Kontrol ("Devam"a basınca, `tekReferansKur`):** hata varsa adım geçmez, satır içinde `error` renginde `bodySmall`, `Semantics(liveRegion: true)`:
  - `zeminCokParlak` (zemin örneğinde kanal ≥ 250 ya da doymuş piksel > %5): "Zemin çok parlak. Parlamayan bir yere dokunun ya da ışığı azaltıp yeniden çekin."
  - `zeminCokKoyu` (beyaz zemin L\* < 60, gri zemin L\* < 20 ya da bir kanal neredeyse sıfır): "Zemin, seçtiğiniz türe göre çok koyu. Zemin türünü kontrol edin ya da gölgesiz bir yere dokunun."
  - `zeminUyumsuz` (zemin kroması C\*ab > 12 ya da gri zemin L\* > 75; K3 kapanışı, B-501/B-502): "Dokunduğunuz yer seçtiğiniz zemine benzemiyor. Boş zemine dokunun ya da zemin türünü kontrol edin."
  - Hata satırı kullanıcı noktayı taşıyınca ya da türü değiştirince kaybolur. Hata hâlinde "Referans yok" ile düzeltmesiz devam her zaman mümkündür.
- **"Referans yok"** (`TextButton`, ≥ 48): `OnayDiyalogu` değil, doğrudan Adım 3'e geçer; seçilen tür ve nokta silinir. Sonuç "Düzeltmesiz" işaretlenir.
  Adım 3'ten geri gelinirse Adım 2 boş açılır.
- **Çekim ipucu** (`fotografIpucu`, 10.1'deki "Fotoğraf ekle" altında; sihirbazda tekrar edilmez):
  "İpucu: beyaz tonlu numuneyi gri, diğerlerini beyaz zemin üzerinde çekin. Her çekimde aynı zemin malzemesini ve aynı ışığı kullanın; flaş kullanmayın."
- Kaydedilen (`duzeltme_bilgisi`, B13 v1): `{"v":1,"yontem":"beyaz_zemin","zemin":{x,y,rgb}}`, `{"v":1,"yontem":"gri_zemin","zemin":{x,y,rgb}}` ya da `{"v":1,"yontem":"yok"}`.
  İki kareli `referans` yöntemi arayüzden üretilmez (modülde kalır).

### 10.6 Adım 3 — Sonuç ve kaydet

```
│ Adım 3 / 3                                │
│ Sonucu kontrol edin                       │  titleMedium, header
│ ↕ 12                                      │
│ ┌────────────────────────────────────────┐ │
│ │       (düzeltilmiş numune rengi)       │ │  RenkKutucugu, tam genişlik × 160
│ └────────────────────────────────────────┘ │
│ ↕ 12                                      │
│ Foto L*a*b* (yaklaşık)                    │  titleSmall
│ L*  42,1                                  │  bodyLarge, etiket 48 px sütun,
│ a*   3,2                                  │  değer sağa yaslı, tabularFigures
│ b* −28,0                                  │
│ ↕ 8                                       │
│ Beyaz zemine göre düzeltildi              │  bodySmall onSurfaceVariant
│ (ya da) Gri zemine göre düzeltildi        │
│ (ya da) Düzeltmesiz                       │
│         Zemin referansı kullanılmadı;     │  yalnız düzeltmesizse ikinci satır
│         renk daha az güvenilir.           │
│ ↕ 16                                      │
│ [Ana fotoğraf yap              (  ●) ]    │  SwitchListTile ≥ 56, yalnız 2.+ fotoğrafta
│ ↕ 8                                       │
│ Değerler fotoğraftan hesaplanır; cihaz    │  bodySmall onSurfaceVariant
│ ölçümünün yerini tutmaz.                  │
├──────────────────────────────────────────┤
│                         [ Kaydet ]        │  FilledButton (KaydetCubugu)
```

- Fotoğraf bu adımda gösterilmez (kutu ve sayılar ana iş). Kutunun rengi = düzeltilmiş Foto L\*a\*b\* → sRGB.
- **Düzeltme etiketi** (sonuç, fotoğraf detayı; 10.1'de yalnız düzeltmesizde): `beyaz_zemin` → "Beyaz zemine göre düzeltildi", `gri_zemin` → "Gri zemine göre düzeltildi",
  `yok` → "Düzeltmesiz". Arayüzün üretmediği `referans` kaydı okunursa "Referans kartıyla düzeltildi". Renk değil yazı; ikon yok.
- Reçetenin ilk fotoğrafıysa anahtar yerine `bodySmall` "Bu, reçetenin ana fotoğrafı olacak." (`ilkFotografAna`).
- **Kaydet:** `KaydetCubugu` bekleme hâli → başarılı: sihirbaz kapanır, detaya dönülür (`pop`), SnackBar "Fotoğraf eklendi." (`fotografEklendi`).
  Ana yapıldıysa detaydaki renk kutusu hemen yeni rengi gösterir. Hata: SnackBar "Fotoğraf kaydedilemedi. Lütfen tekrar deneyin." (`fotografKaydedilemedi`), adımda kalınır.
- `cekim_tarihi`: EXIF silinmeden önce okunan çekim tarihi; yoksa kayıt zamanı.

### 10.7 Fotoğraf detay

```
┌──────────────────────────────────────────┐
│ ← AppBar: "Fotoğraf"                      │
├──────────────────────────────────────────┤
│ ┌────────────────────────────────────────┐ │
│ │  [fotoğraf, contain] + numune kutusu   │ │  en çok 640 × 480; kutu ve noktalar
│ │  + zemin dairesi ("Zemin")             │ │  10.3'teki çizgiyle, salt okunur
│ └────────────────────────────────────────┘ │
│ ↕ 16                                      │
│ ┌──┐ Foto L*a*b* (yaklaşık)               │  48 px kutucuk + bodySmall
│ └──┘ L* 42,1 · a* 3,2 · b* −28,0          │  bodyLarge
│ Beyaz zemine göre düzeltildi              │  bodySmall onSurfaceVariant (10.6 etiketi)
│ Çekim tarihi   06.12.2026                 │  9.6 "Bilgiler" satır biçimi
│ ↕ 24                                      │
│ Ana fotoğraf                              │  ana ise: bodyLarge + check_circle_outline
│ (ya da) [★ Ana fotoğraf yap]              │  OutlinedButton.icon
│ ↕ 24 · ayırıcı · 24                       │
│ [▢ Fotoğrafı arşivle]                     │  ÖNERİ (10.8), yalnız ana değilse
└──────────────────────────────────────────┘
```

- Ana iş bakmak; `FilledButton` yok. "Ana fotoğraf yap" (`Icons.star_outline`) onaysız → SnackBar "Ana fotoğraf değişti." (`anaFotografDegisti`), buton yerine "Ana fotoğraf" satırı gelir.
  Hata: "Ana fotoğraf değiştirilemedi. Lütfen tekrar deneyin."
- Bölgeyi/zemin noktasını sonradan değiştirmek **yok** (K3). Yanlış ölçülen fotoğraf yeniden eklenir (gerekirse ana yapılır).
- Fotoğraf büyütme (tam ekran, zoom) yok.

### 10.8 Fotoğrafı kaldırma — PROJE MÜDÜRÜ KARARI GEREKİR

Kural: silme yok, arşiv var (B5). Grafiker önerisi (en basit, geri alınabilir):

- `fotograf` tablosuna `arsivlendi` (bool, varsayılan false) eklenir (B13'e ek; şema işi).
- Fotoğraf detayında, **yalnız ana olmayan** fotoğrafta `OutlinedButton.icon(Icons.archive_outlined)` "Fotoğrafı arşivle" + `bodySmall`
  "Arşivlenen fotoğraf reçetede görünmez. Rengi ve dosyası silinmez." Onay diyaloğu **yok**; SnackBar "Fotoğraf arşivlendi." + "Geri al" → detaya dönülür.
- Ana fotoğrafta buton yerine `bodySmall` "Ana fotoğraf arşivlenemez. Önce başka bir fotoğrafı ana yapın." Böylece `ana_fotograf_id` hiçbir zaman arşivli fotoğrafı göstermez
  ve tek fotoğraflı reçetede ana fotoğraf kaldırılamaz (yanlışsa doğrusu eklenip ana yapılır, sonra eski arşivlenir).
- Arşivlenmiş fotoğraf listesi / arşivden çıkarma ekranı K3'te **yok** (SnackBar "Geri al" dışında). Veri durur; ileride gerekirse eklenir.
- Alternatif (daha da basit): K3'te kaldırma hiç yok. Grafiker önerisi yukarıdaki; seçim proje müdürünün.

### 10.9 Hatalar, izinler, boş durumlar

| Durum | Gösterim | Metin |
| --- | --- | --- |
| Kamera izni reddedilmiş (iOS) | `OnayDiyalogu`: "Vazgeç" · "Ayarları aç" (uygulama ayarları) | Başlık "Kamera izni gerekli" · "Fotoğraf çekmek için Ayarlar'dan Renk Reçetesi'ne kamera izni verin. İsterseniz galeriden de seçebilirsiniz." |
| Galeri | İzin istenmez (iOS sistem seçicisi izinsiz çalışır, `requestFullMetadata: false`, G-404) | — |
| Fotoğraflar izni reddedilmiş (iOS `photo_access_denied`; olağan durumda oluşmaz) | Kameradaki gibi `OnayDiyalogu`: "Vazgeç" · "Ayarları aç" | Başlık "Fotoğraf izni gerekli" · "Galeriden seçmek için Ayarlar'dan Renk Reçetesi'ne fotoğraflara erişim izni verin." |
| Dev başlık / bellek bütçesi aşımı (ilerlemeli JPEG > 50 MP, taban JPEG > 120 MP, PNG çözülmüş > 160 MB) | Çok büyük dosya ile aynı | Dosya çok büyük. En çok 30 MB'lık bir fotoğraf seçin. |
| Dosya çok büyük (> 30 MB, işlemeden önce) | SnackBar, detayda kalınır | Dosya çok büyük. En çok 30 MB'lık bir fotoğraf seçin. |
| Desteklenmeyen tür (JPEG/PNG dışı; iOS'ta HEIC seçici tarafından JPEG'e çevrilir) | SnackBar | Bu dosya türü desteklenmiyor. JPEG ya da PNG seçin. |
| Çözülemeyen / bozuk dosya | SnackBar | Fotoğraf açılamadı. Başka bir fotoğraf seçin. |
| Çok küçük (kısa kenar < 400 px) | SnackBar | Fotoğraf çok küçük. Daha yüksek çözünürlüklü bir fotoğraf seçin. |
| İşleme hatası (küçültme/EXIF) | SnackBar | Fotoğraf hazırlanamadı. Lütfen tekrar deneyin. |
| Kaydetme hatası | SnackBar, sihirbazda kalınır | Fotoğraf kaydedilemedi. Lütfen tekrar deneyin. |
| Ana fotoğrafın Foto L\*a\*b\*'i boş (beklenmez) | 9.6'nın renk ailesi biçimi | — |
| Fotoğraf detayı bulunamadı | `BosDurum` `search_off` + `OutlinedButton` "Reçeteye dön" | "Fotoğraf bulunamadı" · "Bu adreste bir fotoğraf yok." |
| Fotoğraf dosyası okunamadı (detay/şerit) | Görsel yerine `surfaceContainerHighest` + `broken_image_outlined` 24/48 px; değerler yine gösterilir | Fotoğraf gösterilemiyor. (yalnız detayda, `bodySmall`) |
| Fotoğrafsız reçete | 10.1 "Henüz fotoğraf yok." | — |
| Fotoğraf listesi yüklenemedi (reçete detayı) | Başlık sayısız "Fotoğraflar"; şerit yerine `error` renginde satır + `TextButton` "Tekrar dene"; renk kutusu aile rengine düşer (UI-401) | Fotoğraflar yüklenemedi. |
| Fotoğraflar yükleniyor (reçete detayı) | Başlık sayısız "Fotoğraflar"; şerit yeri boş; ana fotoğrafı olan reçetede renk kutusu yeri 160 px korunur (UI-405) | — |
| Arşivli fotoğraf adresi | Üstte `ArsivBilgiKutusu`; "Ana fotoğraf yap" ve arşivle butonu yok (UI-402) | Bu fotoğraf arşivde. Reçetede görünmez ve ana fotoğraf yapılamaz. |
| Kayıtlı düzeltme bilgisi çözülemedi (bozuk/ileri sürüm satır) | Düzeltme etiketi yerine; değerler yine gösterilir (B-503) | Düzeltme bilgisi okunamadı |

Hata metinlerinde teknik ayrıntı (MIME, istisna) yok. Seçici iptali hata değildir.

### 10.10 Erişilebilirlik ve klavye

- **Bölge ve zemin noktası seçiminin sürüklemesiz yolu** (zorunlu, iOS VoiceOver ve web klavyesi için):
  - Fotoğraf alanı odaklanabilir (`Focus`, odakta 2 px `primary` çerçeve). Ok tuşları kutuyu/noktayı kısa kenarın **%2**'si, Shift + ok **%10**'u kadar taşır.
    Adım 2'de nokta yokken ilk ok basışı noktayı merkeze koyar. Enter = "Devam" (pasifse etkisiz).
  - `Semantics`: Adım 1 etiketi "Numune bölgesi. Yatayda yüzde <x>, dikeyde yüzde <y>. Boyut <Orta>." Adım 2: "Zemin noktası, <konulmadı / yatayda yüzde x, dikeyde yüzde y>".
    `customSemanticsActions`: "Yukarı taşı", "Aşağı taşı", "Sola taşı", "Sağa taşı" (her biri %2). Değişince yeni konum duyurulur.
  - **"Düğmelerle taşı"** (`TextButton.icon(Icons.keyboard_outlined)`): dokununca altında 2 × 2 düğme ızgarası açılır/kapanır:
    `OutlinedButton.icon` "Yukarı" (`arrow_upward`), "Aşağı" (`arrow_downward`), "Sola" (`arrow_back`), "Sağa" (`arrow_forward`); her biri 48 px, metinli.
    Açıkken düğmenin metni "Düğmeleri gizle". Varsayılan kapalı (sade ekran). Sihirbaz boyunca açık/kapalı durumu korunur.
- Adım 2 sırası (odak/okuma): talimat → fotoğraf alanı → "Zemin türü" `SegmentedButton` (segmentler "Beyaz zemin, seçili/seçili değil") → ipucu satırı → önizleme → hata satırı → "Düğmelerle taşı".
  Hata satırı `liveRegion` ile kendiliğinden okunur. "Devam" pasifken ekran okuyucu "devre dışı" der; neyin eksik olduğu talimatta yazılıdır.
- Önizleme kutucuğu: "Seçilen bölgenin rengi" / "Seçilen zemin" (renk adı yok; ekran okuyucuya L\*a\*b\* Adım 3'te okunur).
- Adım üst bloğu: "Adım 2 / 3" + başlık birlikte okunur (`MergeSemantics`); adım değişince odak başlığa taşınır.
- Sonuç: "Foto L\*a\*b\* yaklaşık: L yıldız 42,1; a yıldız 3,2; b yıldız eksi 28,0" (eksi işareti "eksi" okunsun diye ayrı etiket).
- Şerit öğesi: `button`, "Fotoğraf <sıra>, <GG.AA.YYYY>[, ana fotoğraf]", ipucu "Aç".
- Fotoğraf detayındaki görsel: "Numune fotoğrafı, işaretli bölgeyle"; dekoratif değildir ama değerler metin olarak altında olduğu için ek açıklama gerekmez.
- Dokunma alanları: şerit öğesi 96; alt sayfa öğeleri ≥ 56; `SegmentedButton` (kutu boyutu, zemin türü) 48; yön düğmeleri 48; "Referans yok" ≥ 48; anahtar satırı ≥ 56.
- 1,3× yazı: talimat 2 satırı aşabilir (kesilmez), fotoğraf alanı 240 px'in altına inmez, gövde kaydırılır; L\*a\*b\* satırı detayda iki satıra bölünebilir.

### 10.11 Yeni metinler (`Metinler`)

**Yeniden kullanılanlar:** `vazgec`, `cik`, `kaydet`, `kaydediliyor`, `geriAl`, `ac`, `tarih`, `recetelereDon` (yerine aşağıdaki `receteyeDon`).
**Değişen:** 4.1'deki "Fotoğraftan (yaklaşık)" kullanılmaz; yerine `fotoLabBaslik`.
**Kaldırılan (2026-12-06, zemin tek referans):** `adimBeyaz*`, `adimGri*`, `secilenNokta`, `beyazEtiket`, `griEtiket`, `referansUyumsuz`, `beyazCokParlak`,
`referansKartiYok`, `noktaEtiketi`, `noktaKonulmadi`, `duzeltildi`.

| Sabit | Metin |
| --- | --- |
| `fotograflar(n)` | Fotoğraflar (n) |
| `fotograflarBaslik` / `fotograflarYuklenemedi` | Fotoğraflar (yüklenirken/hatada, sayısız) / Fotoğraflar yüklenemedi. |
| `fotografYok` | Henüz fotoğraf yok. |
| `fotografEkle` | Fotoğraf ekle |
| `fotografIpucu` | İpucu: beyaz tonlu numuneyi gri, diğerlerini beyaz zemin üzerinde çekin. Her çekimde aynı zemin malzemesini ve aynı ışığı kullanın; flaş kullanmayın. |
| `anaRozet` | Ana |
| `kameraIleCek` / `galeridenSec` | Kamera ile çek / Galeriden seç |
| `fotografHazirlaniyor` | Fotoğraf hazırlanıyor |
| `adim(n, toplam)` | Adım n / toplam |
| `adimBolgeBaslik` / `adimBolgeTalimat` | Numune bölgesini seçin / Kutuyu numunenin düz ve gölgesiz bir yerine taşıyın. |
| `adimZeminBaslik` / `adimZeminTalimat` | Zemine dokunun / Zemin türünü seçin, sonra numuneden uzakta boş zemine dokunun. |
| `zeminTuru` / `beyazZemin` / `griZemin` | Zemin türü / Beyaz zemin / Gri zemin |
| `zeminIpucu` | Beyaz tonlu numuneler gri zeminde, diğerleri beyaz zeminde çekilir. |
| `adimSonucBaslik` | Sonucu kontrol edin |
| `devam` | Devam |
| `kutuBoyutu` / `kucuk` / `orta` / `buyuk` | Kutu boyutu / Küçük / Orta / Büyük |
| `secilenBolgeRengi` / `duzeltmedenOnce` | Seçilen bölgenin rengi / (düzeltmeden önce) |
| `secilenZemin` | Seçilen zemin |
| `zeminEtiket` | Zemin (fotoğraftaki işaret) |
| `bolgeCokParlak` | Bu bölge çok parlak. Parlamayan bir yer seçin ya da yeniden çekin. |
| `bolgeKarisik` | Bölgede farklı renkler var. Düz bir alan seçin. |
| `zeminCokParlak` | Zemin çok parlak. Parlamayan bir yere dokunun ya da ışığı azaltıp yeniden çekin. |
| `zeminCokKoyu` | Zemin, seçtiğiniz türe göre çok koyu. Zemin türünü kontrol edin ya da gölgesiz bir yere dokunun. |
| `zeminUyumsuz` | Dokunduğunuz yer seçtiğiniz zemine benzemiyor. Boş zemine dokunun ya da zemin türünü kontrol edin. |
| `referansYok` | Referans yok |
| `dugmelerleTasi` / `dugmeleriGizle` | Düğmelerle taşı / Düğmeleri gizle |
| `yukari` / `asagi` / `sola` / `saga` | Yukarı / Aşağı / Sola / Sağa |
| `yukariTasi` / `asagiTasi` / `solaTasi` / `sagaTasi` | Yukarı taşı / Aşağı taşı / Sola taşı / Sağa taşı |
| `bolgeEtiketi(x, y, boyut)` | Numune bölgesi. Yatayda yüzde x, dikeyde yüzde y. Boyut <boyut>. |
| `zeminNoktaEtiketi(x, y)` / `zeminNoktaKonulmadi` | Zemin noktası, yatayda yüzde x, dikeyde yüzde y / Zemin noktası, konulmadı |
| `fotoLabBaslik` | Foto L\*a\*b\* (yaklaşık) |
| `fotoLabDeger(l, a, b)` | L\* <l> · a\* <a> · b\* <b> |
| `fotoLabEtiketi(l, a, b)` | Foto L\*a\*b\* yaklaşık: L yıldız <l>; a yıldız <a>; b yıldız <b> ("−" → "eksi") |
| `beyazZemineGoreDuzeltildi` | Beyaz zemine göre düzeltildi |
| `griZemineGoreDuzeltildi` | Gri zemine göre düzeltildi |
| `referansKartiylaDuzeltildi` | Referans kartıyla düzeltildi (yalnız eski `referans` kaydı okunursa) |
| `duzeltmesiz` | Düzeltmesiz |
| `duzeltmeOkunamadi` | Düzeltme bilgisi okunamadı |
| `duzeltmesizUyari` | Zemin referansı kullanılmadı; renk daha az güvenilir. |
| `anaFotografYap` | Ana fotoğraf yap |
| `anaFotograf` | Ana fotoğraf |
| `ilkFotografAna` | Bu, reçetenin ana fotoğrafı olacak. |
| `fotoCihazNotu` | Değerler fotoğraftan hesaplanır; cihaz ölçümünün yerini tutmaz. |
| `fotografEklendi` | Fotoğraf eklendi. |
| `fotografKaydedilemedi` | Fotoğraf kaydedilemedi. Lütfen tekrar deneyin. |
| `fotografCikBaslik` / `fotografCikAciklama` | Fotoğraf eklenmeden çıkılsın mı? / Seçtiğiniz fotoğraf ve bölge kaydedilmeyecek. |
| `fotografBaslik` | Fotoğraf (detay AppBar) |
| `cekimTarihi` | Çekim tarihi |
| `anaFotografDegisti` / `anaFotografDegistirilemedi` | Ana fotoğraf değişti. / Ana fotoğraf değiştirilemedi. Lütfen tekrar deneyin. |
| `fotografArsivle` (öneri) | Fotoğrafı arşivle |
| `fotografArsivleAciklama` (öneri) | Arşivlenen fotoğraf reçetede görünmez. Rengi ve dosyası silinmez. |
| `fotografArsivlendi` (öneri) | Fotoğraf arşivlendi. |
| `fotografArsivlenemedi` (öneri) | Fotoğraf arşivlenemedi. Lütfen tekrar deneyin. |
| `anaArsivlenemez` (öneri) | Ana fotoğraf arşivlenemez. Önce başka bir fotoğrafı ana yapın. |
| `kameraIzniBaslik` | Kamera izni gerekli |
| `kameraIzniAciklama` | Fotoğraf çekmek için Ayarlar'dan Renk Reçetesi'ne kamera izni verin. İsterseniz galeriden de seçebilirsiniz. |
| `galeriIzniBaslik` / `galeriIzniAciklama` | Fotoğraf izni gerekli / Galeriden seçmek için Ayarlar'dan Renk Reçetesi'ne fotoğraflara erişim izni verin. |
| `fotografArsivdeBilgi` | Bu fotoğraf arşivde. Reçetede görünmez ve ana fotoğraf yapılamaz. |
| `ayarlariAc` | Ayarları aç |
| `dosyaCokBuyuk` | Dosya çok büyük. En çok 30 MB'lık bir fotoğraf seçin. |
| `dosyaTuruDesteklenmiyor` | Bu dosya türü desteklenmiyor. JPEG ya da PNG seçin. |
| `fotografAcilamadi` | Fotoğraf açılamadı. Başka bir fotoğraf seçin. |
| `fotografCokKucuk` | Fotoğraf çok küçük. Daha yüksek çözünürlüklü bir fotoğraf seçin. |
| `fotografHazirlanamadi` | Fotoğraf hazırlanamadı. Lütfen tekrar deneyin. |
| `fotografGosterilemiyor` | Fotoğraf gösterilemiyor. |
| `fotografBulunamadiBaslik` / `fotografBulunamadiAciklama` | Fotoğraf bulunamadı / Bu adreste bir fotoğraf yok. |
| `receteyeDon` | Reçeteye dön |
| `fotografOgeEtiketi(sira, tarih, ana)` | Fotoğraf <sıra>, <tarih>[, ana fotoğraf] |
| `numuneFotografiEtiketi` | Numune fotoğrafı, işaretli bölgeyle |

İkonlar (Flutter `Icons`): ekle `add_a_photo_outlined`; kamera `photo_camera_outlined`; galeri `photo_library_outlined`; düğmelerle taşı `keyboard_outlined`;
yönler `arrow_upward` / `arrow_downward` / `arrow_back` / `arrow_forward`; ana yap `star_outline`; ana fotoğraf `check_circle_outline`; arşivle `archive_outlined`;
dosya okunamadı `broken_image_outlined`; bulunamadı `search_off`.

### 10.12 Kapsam dışı (K3'te yapılmaz)

- Yakınlaştırma/kaydırma (pinch/zoom), serbest dikdörtgen, çokgen/fırça bölge, birden çok bölge ortalaması.
- Fotoğraf kırpma, döndürme, filtre, parlaklık ayarı; tam ekran fotoğraf görüntüleyici.
- Kaydedilmiş fotoğrafta bölgeyi/referansı sonradan değiştirme; Foto L\*a\*b\*'i elle düzeltme.
- Uygulama içi kamera ekranı (vizör, hizalama kılavuzu); web'de ayrı kamera akışı.
- Arayüzde iki kareli (beyaz + gri kart) düzeltme; zemin türünü hatırlama/varsayılan; otomatik zemin türü tahmini.
- Otomatik zemin bulma, otomatik numune bulma.
- Cihaz L\*a\*b\* girişi veya gösterimi (Faz 1); fotoğraf paylaşma/dışa aktarma (K5 CSV dışında).
- Arşivlenen fotoğraflar listesi (10.8 kabul edilse bile).
- "Renk bul"daki fotoğraf akışı (K4; Adım 1–2 orada yeniden kullanılır, kaydetmeden — bölüm 11).

## 11. Renk bul (K4)

Bölüm 7, 9 ve 10'un kalıbı izlenir (SnackBar, 1,3× yazı, geniş ekran 640 px, `IcerikAlani`). Dart kodu yok.
Kapsam KARARLAR "K4 Renk bul kapsamı"dır: hedef renk fotoğraftan (K3 sihirbazının Bölge + Zemin adımları, **kaydedilmez**) ya da elle L\*a\*b\* ile alınır;
arşivsiz reçetelerin **ana fotoğrafının** Foto L\*a\*b\*'i ile ΔE2000 hesaplanır, en yakın 10 gösterilir. `cihaz_*` hiçbir yerde kullanılmaz ve gösterilmez.
Yeniden kullanılan bileşenler: `IcerikAlani`, `RenkKutucugu`, `BosDurum`, `HataDurumu`, `Yukleniyor`, `KaydetCubugu`, `UstSayfaGeriButonu`, `bilgiGoster`, `TekGezinme.push`,
10.2 kaynak seçimi alt sayfası, 10.3–10.5 sihirbaz çerçevesi ve adımları.

| Ekran | Yol (go_router) | Gezgin | Ana iş | Ana eylem |
| --- | --- | --- | --- | --- |
| Renk bul başlangıç | `/renk-bul` | Sekme dalı (alt menü görünür) | Hedef rengi nasıl vereceğini seçmek | İki seçenek kartı (FilledButton yok) |
| L\*a\*b\* gir | `/renk-bul/lab` | Sekme dalı | Üç değeri yazmak | `FilledButton` "Renk bul" (`KaydetCubugu` biçimi) |
| Fotoğraftan (2 adım) | `/renk-bul/fotograf` | Kök (alt menü yok) | Fotoğraftan hedef rengi ölçmek | `FilledButton` "Devam" → son adımda "Renk bul" |
| Sonuçlar | `/renk-bul/sonuc` | Sekme dalı | En yakın reçeteleri görmek | (yok; satıra dokunulur) · AppBar "Yeni arama" |
| Reçete detay (Renk bul içinden) | ör. `/renk-bul/recete/:id` | Sekme dalı | Reçeteyi okumak | 9.6 / 10.1 ile aynı ekran |

- Yeni `Yollar`: `renkBulLab`, `renkBulFotograf`, `renkBulSonuc` (+ detay yolu). Sabit yollar `:id`'li yoldan **önce** tanımlanır.
- `/renk-bul/fotograf` ve `/renk-bul/sonuc` adresleri doğrudan açılırsa (web, yenileme) bellekte fotoğraf/hedef yoktur → sessizce `go('/renk-bul')`.
- Sonuçtan reçete detayı **Renk bul sekmesinde** açılır: alt menüde Renk bul seçili kalır, geri sonuç listesine döner. Aynı detay ekranı kullanılır;
  yol yapısı (iç içe yol, fotoğraf detayının hangi dalda açılacağı) yazılımcının seçimidir, şart bu iki davranıştır.

**Temel kararlar (grafiker, 2026-12-06):**

1. **Başlangıç ekranının tek işi kaynak seçmek:** iki eşit seçenek kartı, "Fotoğraftan" ve "L\*a\*b\* gir". İkisi de birer sonraki ekran açar; `FilledButton` yoktur
   (iki eşit yoldan biri vurgulanmaz).
2. **Fotoğraf akışı 2 adımdır:** 10.4 Numune bölgesi → 10.5 Zemin. K3'teki Adım 3 (sonuç ve kaydet) yerine **Sonuçlar ekranı** gelir; hiçbir şey kaydedilmez.
   Son adımın `FilledButton`'ı "Renk bul"dur. "Referans yok" doğrudan (düzeltmesiz) sonuçlara geçer.
3. **Tek sonuç ekranı:** iki giriş yolu da aynı Sonuçlar ekranına çıkar. Üstte hedef renk, sonra "yaklaşık" uyarısı, sonra en çok 10 satır.
4. **ΔE yanında sade bir yakınlık sözcüğü** (11.4). Renk ya da ikonla değil, yazıyla.
5. **Son arama uygulama açıkken saklanır, kaydedilmez** (11.5): yalnız bellekte; "Yeni arama" ya da yeni arama yapılınca değişir, uygulama kapanınca silinir.
6. **Sonuç listesi canlıdır:** hedef sabit kalır, sıralama depo değişince (reçete arşivlendi, yeni ana fotoğraf vb.) yeniden hesaplanır. Yeniden sıralamada animasyon yok.

### 11.1 Başlangıç — yerleşim taslağı

```
┌──────────────────────────────────────────┐
│ Renk bul                                  │  AppBar (Ayarlar butonu yok, 8.1)
├──────────────────────────────────────────┤
│ ↕ 16                                      │
│ ┌──┐ Son arama                          > │  yalnız bellekte hedef varsa (11.5)
│ └──┘ L* 42,1 · a* 3,2 · b* −28,0          │  ≥ 72 px, altında 1 px ayırıcı
│ ↕ 16                                      │
│ Aradığınız rengi nasıl vereceksiniz?      │  titleMedium, header
│ ↕ 12                                      │
│ ┌────────────────────────────────────────┐ │
│ │ 📷  Fotoğraftan                       > │ │  SecenekKarti, ≥ 72 px
│ │     Numunenin fotoğrafını çekin ya da │ │
│ │     seçin; rengi fotoğraftan ölçün.   │ │
│ └────────────────────────────────────────┘ │
│ ↕ 12                                      │
│ ┌────────────────────────────────────────┐ │
│ │ ⌗   L*a*b* gir                        > │ │  SecenekKarti, ≥ 72 px
│ │     Bildiğiniz L*a*b* değerini yazın.  │ │
│ └────────────────────────────────────────┘ │
│ ↕ 16                                      │
│ Arşivdeki 24 fotoğraflı reçeteyle         │  bodySmall onSurfaceVariant
│ karşılaştırılır. Sonuç yaklaşıktır.       │
├──────────────────────────────────────────┤
│ [Reçeteler] [Pigmentler] [Renk bul]       │
└──────────────────────────────────────────┘
```

- **Seçenek kartı** (`SecenekKarti`, yeni küçük bileşen): `Card` (`surfaceContainerLow`, köşe 12, `elevation: 0`) içinde `ListTile`;
  en az 72 px, iç boşluk 16; `leading` ikon 24 px `onSurfaceVariant`; başlık `titleMedium`; açıklama `bodySmall` `onSurfaceVariant` (en çok 3 satır, kesilmez);
  `trailing` `chevron_right` 24 px. Tüm kart dokunulabilir (M3 dalga). İkonlar: Fotoğraftan `Icons.photo_camera_outlined`, L\*a\*b\* gir `Icons.pin_outlined`.
- **Fotoğraftan:** iOS'ta 10.2'deki kaynak alt sayfası (Kamera ile çek / Galeriden seç), web'de doğrudan dosya seçici. İptal → hiçbir şey olmaz.
  Hazırlanırken (EXIF yönü, küçültme; 10.2) kartın `chevron_right`'ı yerine 20 px `CircularProgressIndicator` gelir, iki kart da pasif,
  `Semantics(label: 'Fotoğraf hazırlanıyor')`. Hazır olunca sihirbaz `push` ile (kök gezgin) açılır. Hatalar 10.9'daki SnackBar'larla aynı (bu ekranda kalınır).
- **L\*a\*b\* gir:** `TekGezinme.push('/renk-bul/lab')`.
- **Bilgi satırı:** `n` = karşılaştırılabilir reçete sayısı (arşivsiz, ana fotoğrafı ve Foto L\*a\*b\*'i var, düzeltme bilgisi okunabilir). `renkBulKarsilastirmaSayisi(n)`.
- **Boş durum (karşılaştırılabilir reçete yok):** seçenek kartları **gösterilmez** (sonuç çıkmayacak arama başlatılmasın). `BosDurum`,
  ikon `Icons.colorize_outlined`, başlık "Fotoğraflı reçete yok", açıklama "Renk bulmak için önce reçetelerinize fotoğraf ekleyin.",
  `OutlinedButton` "Reçetelere git" → `go('/receteler')`. Hiç reçete olmaması da bu duruma girer (ayrı metin yok).
- Yükleniyor / hata: `Yukleniyor`, `HataDurumu(tekrarDene: …)` (sayım okunamazsa).
- 5.3'teki iskelet boş durumu (`renkBulBosBaslik` / `renkBulBosAciklama`) bu ekranla **kalkar**.

### 11.2 L\*a\*b\* gir — yerleşim taslağı

```
┌──────────────────────────────────────────┐
│ ← L*a*b* gir                              │  AppBar, geri
├──────────────────────────────────────────┤
│ ↕ 16                                      │
│ Aradığınız rengin değerlerini yazın.      │  bodyLarge onSurfaceVariant
│ ↕ 16                                      │
│ [ L*                                  ]   │  TextFormField, tam genişlik
│   0 ile 100 arası                         │  helperText
│ ↕ 12                                      │
│ [ a*                                  ]   │
│   −128 ile 127 arası                      │
│ ↕ 12                                      │
│ [ b*                                  ]   │
│   −128 ile 127 arası                      │
│ ↕ 16                                      │
│ ┌──┐ Önizleme                             │  48 px RenkKutucugu + bodyLarge
│ └──┘ Ekranda yaklaşık gösterilir.         │  bodySmall; yalnız üç değer geçerliyse
│ ↕ 16                                      │
│ Fotoğraftan çıkan değerlerle karşılaştı-  │  bodySmall onSurfaceVariant
│ rılır; sonuç yaklaşıktır.                 │
├──────────────────────────────────────────┤
│                       [ Renk bul ]        │  KaydetCubugu biçimi, FilledButton
├──────────────────────────────────────────┤
│ [Reçeteler] [Pigmentler] [Renk bul]       │
└──────────────────────────────────────────┘
```

- Üç alan **alt alta**, tam genişlik (yan yana değil: 320 px ve 2,0× yazıda sığsın). Etiketler `labelText` "L\*", "a\*", "b\*"; `helperText` aralıklar.
- Klavye: `TextInputType.numberWithOptions(decimal: true, signed: true)` (iOS'ta eksi tuşlu klavye). Kabul: rakam, virgül, nokta, "-" ve "−" (U+2212), baştaki "+" yok sayılır.
  Virgül ve nokta ondalık ayırıcı; binlik ayırıcı yok. En çok **2 ondalık**. Baştaki/sondaki boşluk kırpılır.
- `TextInputAction.next` (L\* → a\* → b\*), b\*'de `done` = "Renk bul". L\* alanı **otomatik odaklı** (ekranın tek işi yazmak; 9.6'daki "otomatik odak yok" kuralının istisnası).
- **Doğrulama** 7'deki gibi: "Renk bul"a basınca; sonra yazdıkça. Hatalı ilk alana odak. Hata metinleri (alan başına, `errorText`):

| Durum | Metin | Sabit |
| --- | --- | --- |
| Boş | L\* değerini girin. (a\*, b\* için aynı kalıp) | `labDegerGirin(ad)` |
| Sayı değil | Geçerli bir sayı girin. Örn. 42,5 | `labSayiGecersiz` |
| L\* aralık dışı | L\* 0 ile 100 arasında olmalı. | `labLAralik` |
| a\*/b\* aralık dışı | a\* −128 ile 127 arasında olmalı. (b\* aynı kalıp) | `labAbAralik(ad)` |
| 2'den çok ondalık | En çok 2 ondalık basamak girin. | `labOndalik` |

  Sınırlar dahildir (0 ve 100, −128 ve 127 geçerli; KARARLAR B12).
- **Önizleme:** üç değer de geçerliyse 48 px kutucuk (L\*a\*b\* → sRGB, D65, kanal başına 0–255 kırpma). Değer sRGB dışındaysa (kırpma gerektiyse)
  alt satır "Bu renk ekranda tam gösterilemiyor." (`labEkrandaGosterilemez`), değilse "Ekranda yaklaşık gösterilir." (`labOnizlemeNotu`). Geçersizken önizleme satırı gizli.
- "Renk bul" her zaman etkindir (pasif buton yerine hata metni). Geçerliyse hedef belleğe yazılır ve `go('/renk-bul/sonuc')` (form yığından çıkar; sonuçtan geri → başlangıç).
- Girilen değer **kaydedilmez**, hiçbir tabloya yazılmaz. Çıkışta onay diyaloğu **yok** (kaybolan yalnız üç sayı).

### 11.3 Fotoğraftan — sihirbaz (10.3–10.5'in yeniden kullanımı)

- Çerçeve 10.3, Adım 1 = 10.4, Adım 2 = 10.5; metin, eşik, uyarı, hata, erişilebilirlik ve "Düğmelerle taşı" **aynen**. Farklar yalnız şunlar:

| Öğe | K3 (fotoğraf ekle) | K4 (renk bul) |
| --- | --- | --- |
| AppBar başlığı | Fotoğraf ekle | Fotoğraftan renk bul (`fotograftanRenkBul`) |
| Adım sayacı | Adım n / 3 | Adım n / 2 |
| Adım 2 `FilledButton` | Devam | Renk bul |
| "Referans yok" | Adım 3'e geçer | Doğrudan sonuçlara geçer (düzeltmesiz) |
| Adım 3 | Sonuç ve kaydet | **Yok**; yerine Sonuçlar ekranı (11.4) |
| Adım 1'de geri | `OnayDiyalogu` | Onaysız çıkış (hiçbir şey kaydedilmeyecekti) |
| Kayıt | `fotograf` satırı + dosya | **Hiçbir şey yazılmaz** |

- Adım 2'de "Renk bul": 10.5'teki zemin kontrolü (`tekReferansKur`) aynen; hata varsa adım geçmez. Geçerse düzeltilmiş Foto L\*a\*b\* hesaplanır,
  hedef (değer + düzeltme yöntemi) belleğe yazılır, sihirbaz kapanır ve `go('/renk-bul/sonuc')`. Fotoğraf baytları bellekten **silinir** (sonuçta fotoğraf gösterilmez).
- Hesap sürerken `FilledButton` 4.6'daki buton içi bekleme, `Semantics(label: 'Hesaplanıyor')`.

### 11.4 Sonuçlar — yerleşim taslağı

```
┌──────────────────────────────────────────┐
│ ← Sonuçlar                [↺ Yeni arama] │  AppBar; TextButton.icon (8.1 biçimi)
├──────────────────────────────────────────┤
│ ↕ 16                                      │
│ Aradığınız renk                           │  titleMedium, header
│ ↕ 8                                       │
│ ┌────────────────────────────────────────┐ │
│ │            (hedef renk)                │ │  RenkKutucugu, tam genişlik × 96
│ └────────────────────────────────────────┘ │
│ ↕ 8                                       │
│ Fotoğraftan · Foto L*a*b* (yaklaşık)      │  bodySmall onSurfaceVariant (kaynak)
│ L* 42,1 · a* 3,2 · b* −28,0               │  bodyLarge, tabularFigures
│ Beyaz zemine göre düzeltildi              │  bodySmall (yalnız fotoğraftan)
│ ↕ 16                                      │
│ ┌ ⓘ Sonuçlar yaklaşıktır. ───────────────┐ │  Card surfaceContainerLow
│ │   Fotoğraftan hesaplanan değerler      │ │
│ │   karşılaştırılır; cihaz ölçümünün     │ │
│ │   yerini tutmaz.                       │ │
│ └────────────────────────────────────────┘ │
│ ↕ 24                                      │
│ En yakın 10 reçete                        │  titleMedium, header
│ ↕ 8                                       │
│ ┌──┐ Lacivert Mat                 ΔE 1,4 │  SonucSatiri, ≥ 88 px
│ └──┘ R014 · TPR                    Yakın │
│      Şu an yapılabilir                    │
│ ─────────────────────────────────────── │
│ ┌──┐ Gece Mavisi                  ΔE 3,8 │
│ └──┘ R022 · PVC Mikrolayt    Fark edilir │
│      Pigment eksik · Düzeltme farklı      │
│ ─────────────────────────────────────── │
│ …                                         │
│ ↕ 16                                      │
│ 3 reçetenin fotoğrafı olmadığı için       │  bodySmall onSurfaceVariant
│ karşılaştırılmadı.                        │  (yalnız n > 0)
│ 1 reçetenin düzeltme bilgisi okunamadığı  │  (yalnız m > 0)
│ için karşılaştırılmadı.                   │
│ ↕ 24                                      │
├──────────────────────────────────────────┤
│ [Reçeteler] [Pigmentler] [Renk bul]       │
└──────────────────────────────────────────┘
```

- Gövde tek `ListView` (hedef bölümü, uyarı, başlık, satırlar ve alt bilgi birlikte kayar), yatay kenar 16. FAB ve `FilledButton` yok.
- **AppBar:** başlık "Sonuçlar"; geri oku → `/renk-bul` (hedef **silinmez**, 11.5). `actions`: `TextButton.icon(Icons.restart_alt, 'Yeni arama')`,
  8.1'deki Ayarlar butonunun biçimiyle (ikon `onSurfaceVariant`, metin `onSurface`, ≥ 48 × 48) → hedef silinir, `go('/renk-bul')`. Onay yok.
- **Hedef bölümü:**
  - Kutu: `RenkKutucugu` detay biçimi, **96 px** (ana iş liste; büyük yüzey gerekmez). Dolgu hedef L\*a\*b\* → sRGB (kırpmalı).
    Elle girilen değer sRGB dışındaysa kutunun altına `bodySmall` "Bu renk ekranda tam gösterilemiyor." eklenir.
  - Kaynak satırı: fotoğraftan → "Fotoğraftan · Foto L\*a\*b\* (yaklaşık)"; elle → "Girdiğiniz L\*a\*b\*".
  - Değer satırı 10.1 biçimi ("L\* 42,1 · a\* 3,2 · b\* −28,0", 1 ondalık, "−" U+2212). Elle girilen değer de 1 ondalıkla gösterilir (hesap girilen tam değerle).
  - Düzeltme satırı yalnız fotoğraftan: 10.6 etiketleri ("Beyaz zemine göre düzeltildi" / "Gri zemine göre düzeltildi" / "Düzeltmesiz").
    Düzeltmesizse ikinci satır: "Zemin referansı kullanılmadı; sonuçlar daha az güvenilir." (`hedefDuzeltmesizUyari`).
- **"Yaklaşık" uyarısı** (her sonuç ekranında, kapatılamaz): `Card` `surfaceContainerLow`, köşe 12, iç boşluk 16; solda `Icons.info_outline` 24 px `onSurfaceVariant`;
  başlık `titleSmall` "Sonuçlar yaklaşıktır.", gövde `bodyLarge` "Fotoğraftan hesaplanan değerler karşılaştırılır; cihaz ölçümünün yerini tutmaz." `Semantics(container: true)`.
- **Başlık:** "En yakın <n> reçete" (n = gösterilen satır, ≤ 10). En yakın sonuç bile "Uzak" ise (ΔE ≥ 5,0) başlığın altında `bodyLarge` `onSurfaceVariant`
  "Arşivde bu renge yakın bir reçete yok. En yakınlar aşağıda." (`yakinReceteYok`).
- **Sıra:** ΔE2000 artan; eşitse koda göre artan. En çok 10; daha az karşılaştırılabilir reçete varsa hepsi.

**Sonuç satırı — `SonucSatiri`:**

- `leading`: `RenkKutucugu` liste boyu 48 × 48, dolgu = reçetenin **ana fotoğrafının** düzeltilmiş Foto L\*a\*b\* rengi (renk ailesi rengi değil).
- Başlık: `renk_adi`, `titleMedium`, en çok 2 satır, sonra `…`.
- 2. satır: "<kod> · <baz adı>" `bodySmall` `onSurfaceVariant`, tek satır, `…`.
- 3. satır (`bodySmall` `onSurfaceVariant`): yapılabilirlik ve gerekirse düzeltme notu, " · " ile:
  - yapılabilir → "Şu an yapılabilir"; eksik stok/arşivli pigment → "Pigment eksik"; kalemi yok → "Pigment yok" (B5, 9.2 ile aynı kurallar).
    Renk Bul'da bu satır olumlu durumu da yazar (9.2'den farkı): burada asıl soru "şimdi üretebilir miyim".
  - **Düzeltme farklı:** hedef ile reçetenin ana fotoğrafı farklı düzeltme durumundaysa (biri `yok`, diğeri `beyaz_zemin`/`gri_zemin`/eski `referans`) → " · Düzeltme farklı".
    Elle girilen hedef **düzeltilmiş** sayılır: reçetenin fotoğrafı düzeltmesizse not çıkar.
- `trailing` (sağa yaslı, `tabularFigures`): üstte `titleSmall` "ΔE 1,4" (ΔE2000, **1 ondalık**, virgül), altında `bodySmall` `onSurfaceVariant` yakınlık sözcüğü.
  **`chevron_right` yok** (dar ekranda ΔE sütununa yer kalsın); satırın tamamı dokunulabilir, ipucu ekran okuyucuda "Aç".
- En az 88 px, iç boşluk 16 yatay / 12 dikey; ayırıcı 1 px, indent 76. Renk kullanılmaz: yakınlık, eksiklik ve düzeltme notu metindir.
- Dokununca reçete detayı (Renk bul sekmesinde, `TekGezinme.push`). Detay 9.6 / 10.1'in aynısıdır.
- **Dar ekran / büyük yazı:** ekran 360 px'ten darsa **ya da** yazı ölçeği ≥ 1,5× ise ΔE bloğu sağ sütundan çıkar, başlığın altına tek satır olarak iner:
  "ΔE 1,4 · Yakın" (`titleSmall`). Böylece 320 px ve 2,0× yazıda başlık sıkışmaz.

**Yakınlık sözcüğü (ΔE2000 bantları):** bant, **ekranda gösterilen 1 ondalıklı** değerden seçilir (yazılan sayı ile sözcük hiç çelişmesin).

| Gösterilen ΔE | Sözcük | Sabit |
| --- | --- | --- |
| 0,0 – 0,9 | Çok yakın | `yakinlikCokYakin` |
| 1,0 – 1,9 | Yakın | `yakinlikYakin` |
| 2,0 – 4,9 | Fark edilir | `yakinlikFarkEdilir` |
| 5,0 ve üstü | Uzak | `yakinlikUzak` |

  Gerekçe: ΔE ≈ 1 eğitimli gözün ancak seçtiği fark; şartname hedefi ΔE ≤ 2 ("Yakın" bandının üst sınırı); 2–5 yan yana bakınca görülen fark; 5 üstü başka renk sayılır.
  Değerler fotoğraftan geldiği için sözcükler de yaklaşıktır (üstteki uyarı kartı bunu söyler). Bantlar gerçek fotoğraflarla gerekirse güncellenir.

- **Alt bilgi** (listenin sonunda, `bodySmall` `onSurfaceVariant`, her biri yalnız sayı > 0 ise):
  - "<n> reçetenin fotoğrafı olmadığı için karşılaştırılmadı." (`fotografsizKarsilastirilmadi(n)`) — arşivsiz, ana fotoğrafı yok ya da ana fotoğrafın Foto L\*a\*b\*'i boş.
  - "<m> reçetenin düzeltme bilgisi okunamadığı için karşılaştırılmadı." (`duzeltmeOkunamadiKarsilastirilmadi(m)`) — B-503 satırları.
  - Arşivli reçeteler sayılmaz ve anılmaz.
- **Boş durum (sonuç yok):** hedef var ama karşılaştırılabilir reçete kalmadıysa (ör. arama sonrası arşivlendi): hedef bölümü ve uyarı kartı yine görünür;
  altında üstten 32 px `BosDurum` `search_off`, "Sonuç yok", "Karşılaştırılabilecek fotoğraflı reçete kalmadı.", `OutlinedButton` "Yeni arama". Alt bilgi satırları yine gösterilir.
- Yükleniyor: hedef bölümü hemen görünür, liste yerinde `Yukleniyor`. Hata: liste yerinde `HataDurumu(tekrarDene: …)`.

### 11.5 Son aramanın saklanması — karar

- Hedef (L\*a\*b\* + kaynak + düzeltme yöntemi) **yalnız bellekte**, uygulama açık kaldıkça tutulur (Riverpod sağlayıcısı, `keepAlive`). Diske, veritabanına, adres çubuğuna yazılmaz.
  Fotoğraf saklanmaz; yalnız hesaplanmış değer kalır.
- Sekme değiştirip dönünce Sonuçlar ekranı aynen durur (`StatefulShellRoute` yığını). Reçete detayından geri → aynı sonuçlar.
- Sonuçlardan geri oku ya da Renk bul sekmesine yeniden dokunma başlangıca döner; hedef **silinmez**, başlangıçta en üstte **"Son arama"** satırı çıkar:
  48 px hedef kutucuğu + `titleMedium` "Son arama" + `bodySmall` değer satırı + `chevron_right`, ≥ 72 px → `go('/renk-bul/sonuc')`.
- Hedef yalnız şunlarla değişir: "Yeni arama" (silinir), yeni bir arama (üzerine yazılır), uygulamanın kapanması / web sayfasının yenilenmesi (silinir).
- Liste hedef sabitken canlıdır (temel karar 6); "Son arama"dan dönülünce güncel arşive göre sıralanır.

### 11.6 Erişilebilirlik, 320 px / 2,0× yazı, klavye

- Dokunma alanları: seçenek kartı ≥ 72; "Son arama" satırı ≥ 72; L\*a\*b\* alanları ≥ 52; `FilledButton` 48; "Yeni arama" ≥ 48 × 48; sonuç satırı ≥ 88; sihirbaz 10.10'daki gibi.
- **320 px ve 2,0× yazı** (bu bölümde hedef 2,0×; 1,3× zaten geçer): hiçbir metin kesilmez (sonuç başlığı 2 satır + `…` hariç), yatay kaydırma yok.
  Seçenek kartlarında açıklama satırları artar; L\*a\*b\* alanları zaten alt alta; "Renk bul" çubuğu yazıyla büyür;
  sonuç satırında ΔE alt satıra iner (11.4); AppBar'da "Yeni arama" metni kesilmez — sığmazsa başlık "Sonuçlar" `…` ile kısalır, buton değil.
  Hedef değer satırı iki satıra bölünebilir. Gövde her ekranda kaydırılır (sabit yükseklik yok; sihirbazın 240 px fotoğraf alanı 10.3'teki gibi).
- **Klavye (web):** Tab sırası görünüm sırasıdır. Başlangıç: "Son arama" → Fotoğraftan → L\*a\*b\* gir; Enter/Boşluk açar.
  L\*a\*b\*: L\* → a\* → b\* → "Renk bul"; b\*'de Enter = "Renk bul". Sonuçlar: geri → "Yeni arama" → satırlar sırayla; Enter açar. Odak çerçevesi 2 px `primary`.
  Sihirbaz: 10.10 (ok tuşları, Enter = son adımda "Renk bul").
- Ekran değişince odak platform varsayılanıyla yeni sayfanın ilk öğesinden başlar (elle odak isteği yok; iOS'ta çift duyuru yapar). L\*a\*b\* ekranında L\* alanı otomatik odaklanır.

| Öğe | Etiket / davranış |
| --- | --- |
| Seçenek kartı | `button`, "<başlık>. <açıklama>", ipucu "Aç"; hazırlanırken "Fotoğraf hazırlanıyor", `enabled: false` |
| Son arama satırı | `button`, "Son arama, <fotoLabEtiketi ya da girilen değer etiketi>", ipucu "Aç" |
| L\*a\*b\* alanları | `labelText` okunur ("L yıldız"), aralık yardım metni ve hata alanla birlikte okunur; "−" "eksi" okunur |
| Önizleme | "Önizleme, <L yıldız …>" |
| Hedef bölümü | `MergeSemantics`: "Aradığınız renk. <kaynak>. L yıldız 42,1; a yıldız 3,2; b yıldız eksi 28,0. <düzeltme etiketi>" |
| Yaklaşık uyarısı | `container`, başlık + gövde |
| Sonuç satırı | `button`, "<sıra>. <renk adı>, <kod>, <baz>, delta E <1,4>, <yakınlık>, <şu an yapılabilir / pigment eksik / pigment yok>[, düzeltme farklı]", ipucu "Aç"; kutucuk etiketi satıra katılmaz |
| "En yakın n reçete", "Aradığınız renk" | `header: true` |
| Liste canlı değişince | Duyuru yok (her depo değişikliğinde okunmasın) |
| Yeni arama | Görünen metin yeterli |

### 11.7 Yeni metinler (`Metinler`)

**Yeniden kullanılanlar:** `renkBul`, `devam`, `referansYok`, `fotoLabBaslik`, `fotoLabDeger`, `fotoLabEtiketi`, `beyazZemineGoreDuzeltildi`, `griZemineGoreDuzeltildi`,
`referansKartiylaDuzeltildi`, `duzeltmesiz`, `kameraIleCek`, `galeridenSec`, `fotografHazirlaniyor`, `adim(n, toplam)`, 10.4/10.5 adım metinleri ve 10.9 hata metinleri, `sonucYok`.
**Kalkan:** `renkBulBosBaslik`, `renkBulBosAciklama` (5.3 iskelet boş durumu).

| Sabit | Metin |
| --- | --- |
| `renkBulSoru` | Aradığınız rengi nasıl vereceksiniz? |
| `fotograftan` / `fotograftanAciklama` | Fotoğraftan / Numunenin fotoğrafını çekin ya da seçin; rengi fotoğraftan ölçün. |
| `labGir` / `labGirAciklama` | L\*a\*b\* gir / Bildiğiniz L\*a\*b\* değerini yazın. |
| `renkBulKarsilastirmaSayisi(n)` | Arşivdeki n fotoğraflı reçeteyle karşılaştırılır. Sonuç yaklaşıktır. |
| `fotografliReceteYokBaslik` / `fotografliReceteYokAciklama` | Fotoğraflı reçete yok / Renk bulmak için önce reçetelerinize fotoğraf ekleyin. |
| `recetelereGit` | Reçetelere git |
| `sonArama` | Son arama |
| `labGirTalimat` | Aradığınız rengin değerlerini yazın. |
| `labL` / `labA` / `labB` | L\* / a\* / b\* |
| `labLAraligi` / `labAbAraligi` | 0 ile 100 arası / −128 ile 127 arası |
| `labDegerGirin(ad)` | <ad> değerini girin. |
| `labSayiGecersiz` | Geçerli bir sayı girin. Örn. 42,5 |
| `labLAralik` | L\* 0 ile 100 arasında olmalı. |
| `labAbAralik(ad)` | <ad> −128 ile 127 arasında olmalı. |
| `labOndalik` | En çok 2 ondalık basamak girin. |
| `onizleme` / `labOnizlemeNotu` | Önizleme / Ekranda yaklaşık gösterilir. |
| `labEkrandaGosterilemez` | Bu renk ekranda tam gösterilemiyor. |
| `labKarsilastirmaNotu` | Fotoğraftan çıkan değerlerle karşılaştırılır; sonuç yaklaşıktır. |
| `renkBulButon` | Renk bul |
| `hesaplaniyor` | Hesaplanıyor |
| `fotograftanRenkBul` | Fotoğraftan renk bul |
| `sonuclar` | Sonuçlar |
| `yeniArama` | Yeni arama |
| `aradiginizRenk` | Aradığınız renk |
| `kaynakFotograf` | Fotoğraftan · Foto L\*a\*b\* (yaklaşık) |
| `kaynakElle` | Girdiğiniz L\*a\*b\* |
| `hedefDuzeltmesizUyari` | Zemin referansı kullanılmadı; sonuçlar daha az güvenilir. |
| `yaklasikBaslik` / `yaklasikGovde` | Sonuçlar yaklaşıktır. / Fotoğraftan hesaplanan değerler karşılaştırılır; cihaz ölçümünün yerini tutmaz. |
| `enYakinReceteler(n)` | En yakın n reçete |
| `yakinReceteYok` | Arşivde bu renge yakın bir reçete yok. En yakınlar aşağıda. |
| `deltaE(d)` | ΔE <d> (1 ondalık, virgül) |
| `deltaEEtiketi(d)` | delta E <d> (ekran okuyucu) |
| `yakinlikCokYakin` / `yakinlikYakin` / `yakinlikFarkEdilir` / `yakinlikUzak` | Çok yakın / Yakın / Fark edilir / Uzak |
| `suAnYapilabilir` / `pigmentEksik` / `pigmentYok` | Şu an yapılabilir / Pigment eksik / Pigment yok |
| `duzeltmeFarkli` | Düzeltme farklı |
| `fotografsizKarsilastirilmadi(n)` | n reçetenin fotoğrafı olmadığı için karşılaştırılmadı. |
| `duzeltmeOkunamadiKarsilastirilmadi(n)` | n reçetenin düzeltme bilgisi okunamadığı için karşılaştırılmadı. |
| `sonucKalmadi` | Karşılaştırılabilecek fotoğraflı reçete kalmadı. |
| `sonucSatiriEtiketi(…)` | <sıra>. <renk adı>, <kod>, <baz>, delta E <d>, <yakınlık>, <yapılabilirlik>[, düzeltme farklı] |
| `sonAramaEtiketi(…)` | Son arama, <değer etiketi> |

(`suAnYapilabilir` ve `pigmentEksik` 9.x'te farklı adla varsa onlar kullanılır; yeni sabit açılmaz.)

İkonlar (Flutter `Icons`): fotoğraftan `photo_camera_outlined`; L\*a\*b\* gir `pin_outlined`; yeni arama `restart_alt`; uyarı kartı `info_outline`;
boş durum `colorize_outlined` / `search_off`; satır sonu `chevron_right` (yalnız seçenek kartı ve "Son arama").

### 11.8 Kapsam dışı (K4'te yapılmaz)

- Hedef ya da sonucun kaydedilmesi, arama geçmişi (son aramadan fazlası), sonuç paylaşma/dışa aktarma.
- Cihaz L\*a\*b\* (`cihaz_*`) ile karşılaştırma ya da gösterim; ölçüm cihazı bağlantısı (Faz 1).
- Reçete önerme/hesaplama (pigment karışımı tahmini) — K4½'de bölüm 12 ile gelir; hedefe göre gram hesabı (Faz 1+).
- Baz malzeme, renk ailesi, "yapılabilir" filtresi veya sıralama seçeneği; 10'dan fazla sonuç; sayfalama.
- Arşivli reçeteler ya da ana olmayan fotoğraflarla karşılaştırma; bir reçetenin birden çok fotoğrafının ortalaması.
- ΔE formülü/ağırlık seçimi (kL, kC, kH sabit 1), ΔE eşiği ayarı.
- Fotoğraf akışında yakınlaştırma, birden çok bölge, renk seçici (eyedropper) ile hedef seçme; hex/RGB girişi.
- Hedef rengi yeni reçete olarak kaydetme ("bu renkten reçete oluştur") — K4½'de yalnız öneri üzerinden (12.4).

## 12. Reçete öner (K4½)

Bölüm 9, 10 ve 11'in kalıbı izlenir (SnackBar, 1,3× / 2,0× yazı, geniş ekran 640 px, `IcerikAlani`, `TekGezinme.push`). Dart kodu yok.
Yöntem KARARLAR "K4½ – Deneysel reçete önerisi (yöntem)"dır: hedef renk + **baz malzeme** → aynı bazda, arşivsiz, ana fotoğrafı **düzeltilmiş**
reçetelerden en yakın k komşu → negatif olmayan, toplamı 1 olan ağırlıklar → önerilen phr = ağırlıklı phr toplamı. Bu bölüm yalnız ekranları tanımlar;
hesap, eşikler ve güven kuralı motorun (yazılımcı + backend tester) işidir. `cihaz_*` hiçbir yerde kullanılmaz ve gösterilmez.
Yeniden kullanılan bileşenler: `RenkKutucugu`, `BosDurum`, `HataDurumu`, `Yukleniyor`, `KaydetCubugu`, `UstSayfaGeriButonu`, `bilgiGoster`, 11.4 yakınlık sözcüğü,
11.4 "yaklaşık" uyarı kartı biçimi, 9.5 reçete formu.

| Ekran | Yol (go_router) | Gezgin | Ana iş | Ana eylem |
| --- | --- | --- | --- | --- |
| Baz seçimi | Alt sayfa (yol yok), Sonuçlar ekranının üstünde | — | Hangi bazda öneri isteneceğini seçmek | (yok; satıra dokunulur) |
| Reçete önerisi | `/renk-bul/sonuc/oneri` | Sekme dalı (alt menü görünür) | Önerilen reçeteyi okumak | `FilledButton` "Reçete olarak kaydet" (`KaydetCubugu` biçimi) |
| Reçete formu (önerili) | 9.5'in yeni reçete formu, öneriyle dolu | Kök (alt menü yok) | Kod ve renk adını yazıp kaydetmek | `FilledButton` "Kaydet" |

- Yeni `Yollar` sabiti: `renkBulOneri = '/renk-bul/sonuc/oneri'`. Seçilen baz, hedefle birlikte **bellekte** tutulur (11.5 ile aynı sağlayıcı ailesi); adres çubuğuna yazılmaz.
  `/renk-bul/sonuc/oneri` doğrudan açılırsa (web, yenileme) bellekte hedef/baz yoktur → sessizce `go('/renk-bul')`.
- Öneri ekranından kaynak reçete detayı Renk bul sekmesinde açılır (11'deki detay yolu); geri öneriye döner.

**Temel kararlar (grafiker, 2026-12-06):**

1. **Giriş yalnız Sonuçlar ekranından.** Öneri bir hedef renk ister; hedef zaten Renk bul'da alınıyor. Başlangıç ekranına (11.1) **eklenmez**:
   onun tek işi kaynak seçmek, üçüncü bir yol karışıklık yaratır. "Son arama" satırı Sonuçlar'a döndüğü için öneriye ikinci kez ulaşmak da kolaydır.
2. **Sonuçlar ekranındaki eylem ikincildir** (`OutlinedButton.icon`): Sonuçlar'ın ana işi listeyi okumak kalır; sayfada yine `FilledButton` yoktur.
3. **Baz seçimi ayrı ekran değil, alt sayfadır.** Tek seçim, dokununca öneri açılır; onay butonu yok. Uygun baz tek olsa bile alt sayfa gösterilir
   (TPR ile PVC'nin karışmaması için baz bilerek seçilsin).
4. **Öneri ekranı tek okumalık özettir:** önce uyarı, sonra renk karşılaştırması, sonra pigmentler, en son kaynaklar. Tek ana eylem "Reçete olarak kaydet".
5. **Öneri ekranında hiçbir şey düzenlenmez.** Ağırlık, k ya da phr değiştirilmez; değişiklik **formda**, kaydetmeden önce yapılır (KARARLAR: "kaydetmeden önce değiştirebilir").
6. **Öneri canlı değildir:** ekran açılınca bir kez hesaplanır, okurken sayılar değişmez. Ekrandan çıkıp yeniden girince yeniden hesaplanır.
   Stok/arşiv notları da o anki duruma göredir; kaydederken form kendi doğrulamasını yine yapar (9.5.3).
7. **Arşivli pigment forma aktarılmaz** (form zaten reddeder, B5). Öneride görünür, açıkça "aktarılmaz" denir ve notlara yazılır (12.3).
8. **Renk yok:** güven, dış değer, stok ve arşiv durumu metinle anlatılır; arayüzde renk yalnız iki renk kutusunda ve kaynakların kutucuklarında.

### 12.1 Giriş — Sonuçlar ekranına eklenen eylem (11.4'ün üzerine)

```
│ Aradığınız renk                           │  titleMedium, header
│ ┌────────────────────────────────────────┐ │
│ │            (hedef renk)                │ │  RenkKutucugu × 96
│ └────────────────────────────────────────┘ │
│ Fotoğraftan · Foto L*a*b* (yaklaşık)      │
│ L* 42,1 · a* 3,2 · b* −28,0               │
│ Beyaz zemine göre düzeltildi              │
│ ↕ 12                                      │
│ [🧪 Bu renge reçete öner              ]   │  OutlinedButton.icon, tam genişlik, 48
│ Arşivdeki reçetelerden deneysel bir       │  bodySmall onSurfaceVariant
│ başlangıç reçetesi hesaplar.              │
│ ↕ 16                                      │
│ ┌ ⓘ Sonuçlar yaklaşıktır. ───────────────┐ │  (11.4'teki gibi)
```

- Konum: hedef bölümünün hemen altı, "yaklaşık" uyarı kartından önce (eylem hedefe aittir, listeye değil).
- `OutlinedButton.icon(Icons.science_outlined, 'Bu renge reçete öner')`, tam genişlik, yükseklik 48; altında 4 px ile açıklama (`oneriGirisAciklama`).
- Dokununca baz seçimi alt sayfası (12.2) açılır.
- **Gizlenir:** Sonuçlar boş durumundayken (11.4 "Sonuç yok") — karşılaştırılabilir fotoğraflı reçete hiç yoksa öneri de yapılamaz. Diğer her durumda görünür;
  hiçbir baz uygun değilse bunu alt sayfa söyler (buton pasif yapılmaz; neden görülsün).

### 12.2 Baz seçimi — alt sayfa

```
┌──────────────────────────────────────────┐
│               ───                         │
│ Hangi baz malzeme için?                   │  titleMedium, header
│ Öneri yalnız aynı bazdaki fotoğraflı      │  bodySmall onSurfaceVariant
│ reçetelerden hesaplanır.                  │
│ ↕ 8                                       │
│ PVC Mikrolayt                           > │  ListTile, ≥ 64 px
│ 14 fotoğraflı reçete                      │  subtitle bodySmall
│ TPR                                     > │
│ 9 fotoğraflı reçete                       │
│ PVC Airblow                               │  pasif (enabled: false)
│ 1 fotoğraflı reçete · en az 2 gerekir     │
│ TPU                                       │  pasif
│ Fotoğraflı reçete yok · en az 2 gerekir   │
│ ↕ 16 + SafeArea                           │
└──────────────────────────────────────────┘
```

- `showModalBottomSheet`, `isScrollControlled: true`, `showDragHandle: true`, en çok ekran yüksekliğinin %85'i, köşe 16 (9.5.2'deki alt sayfa ile aynı).
- Öğeler: **etkin (arşivsiz) baz malzemeler**, koda göre (formdaki sıra, 9.5.1). Arşivli baz listelenmez.
- Sayı `n` = o bazdaki, arşivsiz, ana fotoğrafı olan, ana fotoğrafının Foto L\*a\*b\*'i dolu ve **düzeltilmiş** (beyaz/gri zemin, eski `referans`) reçeteler.
  Düzeltmesiz ya da düzeltme bilgisi okunamayan ana fotoğraflar sayılmaz (yöntem kararı). Kalemi olmayan reçete de sayılmaz (pigment katkısı yok).
- `n ≥ 2` → etkin; başlık baz adı (`bodyLarge`), alt yazı "<n> fotoğraflı reçete", `trailing` `chevron_right`. Dokununca alt sayfa kapanır,
  baz belleğe yazılır, `TekGezinme.push('/renk-bul/sonuc/oneri')`.
- `n < 2` → `enabled: false`, `trailing` yok; alt yazı "1 fotoğraflı reçete · en az 2 gerekir" ya da "Fotoğraflı reçete yok · en az 2 gerekir". Satır yine görünür (neden seçilemediği okunsun).
- **Hiçbir baz uygun değilse** başlık açıklamasının altına 8 px ile `bodyLarge` `onSurfaceVariant`:
  "Öneri için bir bazda en az 2 fotoğraflı reçete gerekir. Reçetelerinize fotoğraf ekledikçe öneri açılır." (`oneriHicBazUygunDegil`). Buton konmaz.
- Etkin baz malzeme hiç yoksa `BosDurum` `palette_outlined`, "Baz malzeme yok", "Ayarlar > Baz malzemeler bölümünden baz malzeme ekleyin." Buton yok.
- Sayım okunurken alt sayfa gövdesinde `Yukleniyor`; okunamazsa `HataDurumu(tekrarDene: …)`.

### 12.3 Reçete önerisi — yerleşim taslağı

```
┌──────────────────────────────────────────┐
│ ← Reçete önerisi                          │  AppBar, geri → Sonuçlar
├──────────────────────────────────────────┤
│ ↕ 16                                      │
│ ┌ 🧪 Deneysel öneri. ────────────────────┐ │  Card surfaceContainerLow, kapatılamaz
│ │   Laboratuvarda deneyip düzeltin.      │ │
│ └────────────────────────────────────────┘ │
│ ↕ 16                                      │
│ PVC Mikrolayt için                        │  bodyLarge onSurfaceVariant
│ ↕ 16                                      │
│ ┌──────────────────┐ ┌──────────────────┐ │
│ │   (hedef renk)   │ │ (tahmini renk)   │ │  iki RenkKutucugu, eşit genişlik × 96, ara 12
│ └──────────────────┘ └──────────────────┘ │
│ Aradığınız           Tahmini              │  bodySmall onSurfaceVariant, kutuların altında
│ ↕ 16                                      │
│ Tahmini fark: ΔE 1,8 · Yakın              │  titleMedium, tabularFigures
│ ↕ 8                                       │
│ Güven: Orta                               │  titleSmall
│ Kaynak reçeteler bu renge biraz uzak;     │  bodyLarge onSurfaceVariant
│ deneme sonucu farklı çıkabilir.           │
│ ↕ 12                                      │
│ ┌ ⓘ Dış değer ───────────────────────────┐ │  yalnız dış değerse
│ │   Aradığınız renk, kaynak reçetelerin  │ │
│ │   renk aralığının dışında. Öneri kaba  │ │
│ │   bir başlangıçtır.                    │ │
│ └────────────────────────────────────────┘ │
│ ↕ 24                                      │
│ Önerilen pigmentler                       │  titleMedium, header
│ ↕ 8                                       │
│ P003 · Ultramarin Mavi          1,312 phr │  kalem satırı (9.6 biçimi)
│ ─────────────────────────────────────── │
│ P011 · Titan Beyazı             2,45 phr  │
│ Stokta yok                                │  bodySmall onSurfaceVariant
│ ─────────────────────────────────────── │
│ P007 · Kadmiyum Sarı            0,2 phr   │
│ Arşivde · reçeteye aktarılmaz             │
│ ─────────────────────────────────────── │
│ Toplam pigment (3)              3,962 phr │  titleSmall
│ ↕ 24                                      │
│ Kaynak reçeteler                          │  titleMedium, header
│ Öneri bu reçetelerin karışımıdır.         │  bodySmall onSurfaceVariant
│ ↕ 8                                       │
│ ┌──┐ Lacivert Mat                    %45 │  KaynakSatiri, ≥ 72 px
│ └──┘ R014 · ΔE 2,3                        │
│ ─────────────────────────────────────── │
│ ┌──┐ Gece Mavisi                     %35 │
│ └──┘ R022 · ΔE 3,1                        │
│ ─────────────────────────────────────── │
│ ┌──┐ Gök Mavisi                      %20 │
│ └──┘ R031 · ΔE 4,0                        │
│ ↕ 24                                      │
├──────────────────────────────────────────┤
│ [          Reçete olarak kaydet        ]  │  KaydetCubugu biçimi, FilledButton
├──────────────────────────────────────────┤
│ [Reçeteler] [Pigmentler] [Renk bul]       │
└──────────────────────────────────────────┘
```

- Gövde tek `ListView`, yatay kenar 16; alt çubuk sabit (L\*a\*b\* gir ekranıyla aynı: `KaydetCubugu` biçimi alt menünün üstünde).
- **Deneysel uyarı kartı** (her öneride, en üstte, kapatılamaz): 11.4'teki uyarı kartının biçimi; ikon `Icons.science_outlined` 24 px `onSurfaceVariant`;
  başlık `titleSmall` "Deneysel öneri.", gövde `bodyLarge` "Laboratuvarda deneyip düzeltin." (`oneriDeneyselBaslik` / `oneriDeneyselGovde`). `Semantics(container: true)`.
- **Baz satırı:** "<baz adı> için" — hangi baz için hesaplandığı unutulmasın. Baz değiştirmek için geri dönülür (bu ekranda baz seçici yok).
- **Renk karşılaştırması:** `Row` içinde iki `Expanded` `RenkKutucugu` (detay biçimi, yükseklik 96, köşe 12, `outlineVariant` kenarlık), aralarında 12 px.
  Sol = hedef (11.4'teki dolgu), sağ = tahmini renk (motorun tahmin ettiği Foto L\*a\*b\* → sRGB, kırpmalı). Her kutunun altında 8 px ile etiket:
  "Aradığınız" / "Tahmini" (`bodySmall` `onSurfaceVariant`). Kutular **320 px'te de yan yana** kalır (her biri ≈ 138 px); yan yanalık karşılaştırmanın ta kendisidir.
  L\*a\*b\* sayıları bu ekranda **gösterilmez** (hedef değerleri Sonuçlar'da var; tahmini değer notlara yazılır, 12.4) — ekran sade kalsın.
- **Tahmini fark satırı:** "Tahmini fark: ΔE 1,8 · Yakın" — ΔE2000, 1 ondalık, bant **11.4'teki tabloyla aynı** (gösterilen değerden). `titleMedium`, `tabularFigures`.
- **Güven** (`titleSmall` "Güven: <düzey>" + `bodyLarge` `onSurfaceVariant` açıklama). Düzey motordan gelir; ekran yalnız şu üç metni gösterir:

| Düzey | Açıklama | Sabit |
| --- | --- | --- |
| İyi | Aradığınız renk, kaynak reçetelerin renkleri arasında ve onlara yakın. | `guvenIyi` / `guvenIyiAciklama` |
| Orta | Kaynak reçeteler bu renge biraz uzak; deneme sonucu farklı çıkabilir. | `guvenOrta` / `guvenOrtaAciklama` |
| Düşük | Kaynak reçeteler bu renge uzak; öneri yalnız kaba bir başlangıçtır. | `guvenDusuk` / `guvenDusukAciklama` |

  Öneri (proje müdürü / motor kesinleştirir, KARARLAR'a yazılır): dış değer → her zaman **Düşük**; değilse tahmini ΔE ≤ 2,0 **ve** en yakın kaynağın ΔE'si ≤ 5,0 → **İyi**;
  tahmini ΔE < 5,0 → **Orta**; diğer → **Düşük**. Hedef fotoğraftan **düzeltmesiz** geldiyse güven en çok **Orta** olur ve güven açıklamasının altına
  `bodySmall` "Aradığınız renk zemine göre düzeltilmedi; öneri daha az güvenilir." (`oneriHedefDuzeltmesiz`) eklenir.
- **Dış değer kartı** (yalnız motor "dış değer" derse; hedef komşuların kapsadığı alanın dışında): uyarı kartı biçimi, ikon `Icons.info_outline`,
  başlık "Dış değer", gövde "Aradığınız renk, kaynak reçetelerin renk aralığının dışında. Öneri kaba bir başlangıçtır." (`disDegerBaslik` / `disDegerGovde`).
  Renk yok; kartın varlığı ve metni yeterli.
- **Önerilen pigmentler** — satırlar 9.6 detay kalem satırının biçimi (en az 56 px, aralarında 1 px ayırıcı), gram sütunu yok:
  - Sol `bodyLarge` "<kod> · <ad>" (en çok 2 satır); gerekiyorsa altında `bodySmall` `onSurfaceVariant` not: "Stokta yok" ya da "Arşivde · reçeteye aktarılmaz".
  - Sağ `bodyLarge` "<phr> phr", `tabularFigures`. phr **3 ondalığa yuvarlanır**, gereksiz sıfırsız ("1,312", "2,45") — form kuralıyla aynı (9.5.3, en çok 3 ondalık).
    Yuvarlanınca 0 olan pigment listelenmez ve forma aktarılmaz.
  - Sıra: phr büyükten küçüğe (en çok katkı yapan üstte); eşitse koda göre.
  - Toplam satırı (9.6 biçimi): "Toplam pigment (<n>)" — "<toplam> phr" (yalnız listelenen pigmentler, arşivliler dahil; satırların yuvarlanmamış toplamı yuvarlanır).
  - Arşivli pigment varsa listenin altına 8 px ile `bodySmall` `onSurfaceVariant`: "Arşivdeki pigmentler kaydederken reçeteye eklenmez; yerine başka pigment seçmeniz gerekebilir." (`oneriArsivliNot`).
- **Kaynak reçeteler** — `KaynakSatiri` (yeni küçük bileşen, 11.4 `SonucSatiri`'nın sadeleşmiş hâli):
  - `leading` 48 × 48 `RenkKutucugu`, dolgu = reçetenin ana fotoğrafının düzeltilmiş Foto L\*a\*b\* rengi.
  - Başlık `renk_adi` `titleMedium` (en çok 2 satır, `…`); 2. satır `bodySmall` `onSurfaceVariant` "<kod> · ΔE <d>" (hedefe uzaklık, 1 ondalık).
  - `trailing` `titleSmall` ağırlık yüzdesi, Türkçe biçim **"%45"** (yüzde işareti önde), tam sayıya yuvarlanır; 0 < ağırlık < %0,5 ise "< %1". Ağırlığı 0 olan komşu **gösterilmez**.
    Yuvarlama nedeniyle toplam 99–101 olabilir; düzeltilmez (yanıltıcı ince ayar yapılmaz).
  - Sıra: ağırlık büyükten küçüğe; eşitse koda göre. `chevron_right` yok (11.4 ile aynı gerekçe).
  - En az 72 px, iç boşluk 16 yatay / 12 dikey; ayırıcı 1 px, indent 76. Dokununca reçete detayı (Renk bul sekmesinde, `TekGezinme.push`); geri öneriye döner, öneri yeniden hesaplanmaz.
- **"Reçete olarak kaydet"** (`FilledButton`, tek ana eylem): 12.4'teki önerili formu kök gezginde açar (`TekGezinme.push`). Öneri ekranı arkada kalır.
- **Yükleniyor:** hesap sürerken gövdede `Yukleniyor` (metin "Hesaplanıyor…", `hesaplaniyor`); alt çubuk gizli.
- **Hata:** gövdede `HataDurumu(tekrarDene: …)`, açıklama "Öneri hesaplanamadı. Lütfen tekrar deneyin." (`oneriHesaplanamadi`); alt çubuk gizli.

### 12.4 Reçete olarak kaydet — önerili form (9.5'in üzerine)

Form 9.5'in **aynısıdır** (yeni reçete); farkları yalnız şunlar (K6: parti alanı boş gelir, kalemler phr ile; parti yazılırsa miktarlar hesaplanır — bkz. **14.5**):

| Alan | Önerili formda |
| --- | --- |
| AppBar başlığı | "Yeni reçete" (değişmez) |
| Formun en üstü | `ArsivBilgiKutusu` biçiminde bilgi kutusu (ikon `Icons.science_outlined`): "Önerilen değerlerle dolduruldu. Kod ve renk adını girin; kaydetmeden önce oranları değiştirebilirsiniz." (`oneriFormBilgi`) |
| Kod | **Boş**, otomatik odaklı (9.5 ile aynı) |
| Renk adı | **Boş** |
| Renk ailesi | **Boş** ("Seçin") — tahmin edilmez; kullanıcı seçer |
| Baz malzeme | Öneride seçilen baz, dolu |
| Durum | **Deneme**, seçili |
| Pigmentler | Önerilen pigmentler, öneri ekranındaki sırayla ve 3 ondalıklı phr ile; **arşivli pigmentler hariç**. Stokta olmayan kalemde kartın normal "Stokta yok" notu |
| Tarih | Bugün (9.5 ile aynı) |
| Müşteri, Numune kalınlığı | Boş |
| Notlar | Aşağıdaki kaynak metni, dolu |

- **Notlar metni** (`oneriNotu(…)`), satır satır:
  ```
  Deneysel öneri (Renk bul, 06.12.2026).
  Hedef: L* 42,1 · a* 3,2 · b* −28,0 (fotoğraftan, beyaz zemine göre düzeltildi)
  Tahmini: L* 43,0 · a* 2,8 · b* −26,9 · ΔE 1,8 · Güven: Orta
  Kaynaklar: R014 %45, R022 %35, R031 %20
  Arşivli olduğu için eklenmedi: P007 0,2 phr
  ```
  Hedef kaynağı elle girildiyse "(elle girildi)". Son satır yalnız arşivli pigment varsa. Dış değerse 3. satırın sonuna " · Dış değer". Metin 2000 karakter sınırını aşmaz (en çok 10 kaynak).
  Kullanıcı metni silebilir ya da değiştirebilir.
- **Kaydedilmemiş değişiklik diyaloğu:** başlangıç durumu = önerili dolu hâl. Kullanıcı hiçbir şeyi değiştirmeden geri dönerse diyalog **çıkmaz** (öneri ekranı arkada duruyor, kayıp yok);
  değiştirdiyse 9.5 / 7.4'teki diyalog.
- **Kaydetme başarılı** → 9.5.4'ten farkı: yeni reçetenin detayı **Reçeteler sekmesinde** açılır (`go(receteDetay(id))`), SnackBar "<kod> eklendi.".
  Renk bul sekmesinin yığını (Sonuçlar → öneri) yerinde kalır. Fotoğraf eklenmez (önerinin fotoğrafı yoktur; laboratuvar numunesi sonra 10'daki akışla eklenir).
- Doğrulama, depo hataları ve bekleme hâli 9.5.3 / 9.5.4 ile aynı (ör. pigment bu arada arşivlendiyse `kalemArsivli` SnackBar'ı).

### 12.5 Yetersiz veri — boş durum

Seçilen bazda öneri hesaplanamıyorsa (alt sayfa açıkken uygun görünüp sonra reçete arşivlendi, fotoğrafı kaldırıldı; ya da motor geçerli bir karışım bulamadı):

- Öneri ekranı gövdesinde, üstten 32 px `BosDurum`: ikon `Icons.science_outlined`, başlık "Öneri için yeterli veri yok" (`oneriYetersizBaslik`),
  açıklama "<baz adı> bazında en az 2 fotoğraflı reçete gerekir. Bu bazdaki reçetelere zemin referanslı fotoğraf ekledikçe öneri yapılabilir." (`oneriYetersizAciklama(baz)`),
  `OutlinedButton` "Sonuçlara dön" → `pop` (yığın yoksa `go('/renk-bul/sonuc')`).
- Deneysel uyarı kartı, renk kutuları ve alt çubuk ("Reçete olarak kaydet") **gösterilmez** (kaydedilecek öneri yok).

### 12.6 Erişilebilirlik, 320 px / 2,0× yazı, klavye

- Dokunma alanları: "Bu renge reçete öner" 48 (tam genişlik); alt sayfa öğesi ≥ 64; kalem satırı ≥ 56; kaynak satırı ≥ 72; `FilledButton` 48; "Sonuçlara dön" 48.
- **320 px ve 2,0× yazı:** hiçbir metin kesilmez (kaynak başlığı 2 satır + `…` hariç), yatay kaydırma yok.
  - İki renk kutusu yan yana kalır; altlarındaki etiketler kutu genişliğinde satır kırar.
  - "Tahmini fark: ΔE 1,8 · Yakın" iki satıra bölünebilir; güven açıklaması serbestçe akar.
  - Kalem satırı ve kaynak satırı: ekran 360 px'ten darsa **ya da** yazı ≥ 1,5× ise sağ sütun (phr / yüzde) adın altına tek satır olarak iner
    ("1,312 phr", "%45 · R014 · ΔE 2,3") — 11.4'teki kuralın aynısı.
  - "Bu renge reçete öner" ve "Reçete olarak kaydet" yazıyla yükselir, metin kesilmez. AppBar başlığı "Reçete önerisi" gerekirse `…` ile kısalır.
- **Klavye (web):** Tab sırası görünüm sırası. Öneri ekranı: geri → kaynak satırları → "Reçete olarak kaydet" (salt metinler odak almaz). Enter açar/kaydeder.
  Alt sayfa: etkin öğeler sırayla, pasifler atlanır; Esc kapatır. Odak çerçevesi 2 px `primary`. Ekran açılınca odak platform varsayılanıdır (ilk öğe; elle odak isteği yok).
- Sayılar `FontFeature.tabularFigures()` ile (phr, toplam, ΔE, yüzde).

| Öğe | Etiket / davranış |
| --- | --- |
| Giriş butonu | Görünen metin + açıklama ipucu: "Bu renge reçete öner", ipucu "Deneysel başlangıç reçetesi hesaplar" |
| Alt sayfa başlığı | `header` |
| Baz öğesi (etkin) | `button`, "<baz>, <n> fotoğraflı reçete", ipucu "Öneri hesapla" |
| Baz öğesi (pasif) | "<baz>, <n> fotoğraflı reçete, en az 2 gerekir", `enabled: false` |
| Deneysel uyarı kartı | `container`, "Deneysel öneri. Laboratuvarda deneyip düzeltin." — ekran açılınca ilk okunan içerik (AppBar'dan sonra) |
| Renk karşılaştırması | Tek `MergeSemantics`: "Aradığınız renk ve tahmini renk. Tahmini fark delta E 1,8, yakın." (kutuların ayrı etiketi yok) |
| Güven | `MergeSemantics`: "Güven orta. <açıklama>" |
| Dış değer kartı | `container`, başlık + gövde |
| Kalem satırı | `MergeSemantics`: "<kod> <ad>, <phr> phr[, stokta yok / arşivde, reçeteye aktarılmaz]" |
| Toplam satırı | "Toplam pigment, <n> pigment, <phr> phr" |
| Kaynak satırı | `button`, "<renk adı>, <kod>, yüzde <45>, delta E <2,3>", ipucu "Aç" ("< %1" → "yüzde birden az") |
| "Önerilen pigmentler", "Kaynak reçeteler" | `header: true` |
| Önerili formdaki bilgi kutusu | `container`; form açılınca odak yine Kod alanında (9.5), bilgi kutusu odak almaz ama Kod'dan önce okunur |

### 12.7 Yeni metinler (`Metinler`)

**Yeniden kullanılanlar:** `yakinlikCokYakin` … `yakinlikUzak`, `deltaE(d)`, `deltaEEtiketi(d)`, `hesaplaniyor`, `stoktaYok` / arşiv notları (9.x adıyla), `toplamPigment(n)` (9.6),
`receteEklendi(kod)` (9.5.4), 9.5 form metinlerinin tamamı.

| Sabit | Metin |
| --- | --- |
| `buRengeReceteOner` | Bu renge reçete öner |
| `oneriGirisAciklama` | Arşivdeki reçetelerden deneysel bir başlangıç reçetesi hesaplar. |
| `oneriBazSoru` | Hangi baz malzeme için? |
| `oneriBazAciklama` | Öneri yalnız aynı bazdaki fotoğraflı reçetelerden hesaplanır. |
| `fotografliReceteSayisi(n)` | n fotoğraflı reçete (n = 0 → "Fotoğraflı reçete yok") |
| `enAzIkiGerekir` | en az 2 gerekir |
| `oneriHicBazUygunDegil` | Öneri için bir bazda en az 2 fotoğraflı reçete gerekir. Reçetelerinize fotoğraf ekledikçe öneri açılır. |
| `bazMalzemeYokBaslik` / `bazMalzemeYokAciklama` | Baz malzeme yok / Ayarlar > Baz malzemeler bölümünden baz malzeme ekleyin. (8.x'te varsa o kullanılır) |
| `receteOnerisi` | Reçete önerisi |
| `oneriDeneyselBaslik` / `oneriDeneyselGovde` | Deneysel öneri. / Laboratuvarda deneyip düzeltin. |
| `oneriBazIcin(baz)` | <baz> için |
| `aradiginiz` / `tahmini` | Aradığınız / Tahmini |
| `tahminiFark(d, yakinlik)` | Tahmini fark: ΔE <d> · <yakınlık> |
| `guven(duzey)` | Güven: <düzey> |
| `guvenIyi` / `guvenOrta` / `guvenDusuk` | İyi / Orta / Düşük |
| `guvenIyiAciklama` | Aradığınız renk, kaynak reçetelerin renkleri arasında ve onlara yakın. |
| `guvenOrtaAciklama` | Kaynak reçeteler bu renge biraz uzak; deneme sonucu farklı çıkabilir. |
| `guvenDusukAciklama` | Kaynak reçeteler bu renge uzak; öneri yalnız kaba bir başlangıçtır. |
| `oneriHedefDuzeltmesiz` | Aradığınız renk zemine göre düzeltilmedi; öneri daha az güvenilir. |
| `disDegerBaslik` / `disDegerGovde` | Dış değer / Aradığınız renk, kaynak reçetelerin renk aralığının dışında. Öneri kaba bir başlangıçtır. |
| `onerilenPigmentler` | Önerilen pigmentler |
| `arsivdeAktarilmaz` | Arşivde · reçeteye aktarılmaz |
| `oneriArsivliNot` | Arşivdeki pigmentler kaydederken reçeteye eklenmez; yerine başka pigment seçmeniz gerekebilir. |
| `kaynakReceteler` / `kaynakRecetelerAciklama` | Kaynak reçeteler / Öneri bu reçetelerin karışımıdır. |
| `yuzde(p)` | %<p> (p < 0,5 → "< %1") |
| `receteOlarakKaydet` | Reçete olarak kaydet |
| `oneriHesaplanamadi` | Öneri hesaplanamadı. Lütfen tekrar deneyin. |
| `oneriYetersizBaslik` | Öneri için yeterli veri yok |
| `oneriYetersizAciklama(baz)` | <baz> bazında en az 2 fotoğraflı reçete gerekir. Bu bazdaki reçetelere zemin referanslı fotoğraf ekledikçe öneri yapılabilir. |
| `sonuclaraDon` | Sonuçlara dön |
| `oneriFormBilgi` | Önerilen değerlerle dolduruldu. Kod ve renk adını girin; kaydetmeden önce oranları değiştirebilirsiniz. |
| `oneriNotu(…)` | 12.4'teki beş satırlık kalıp ("Deneysel öneri (Renk bul, <tarih>)." …) |

İkonlar (Flutter `Icons`): öneri girişi, deneysel kartı, form bilgi kutusu ve yetersiz veri `science_outlined`; dış değer `info_outline`; baz öğesi `chevron_right`.

### 12.8 Kapsam dışı (K4½'de yapılmaz)

- Öneri ekranında ağırlık, k (komşu sayısı), phr ya da kaynak reçete düzenleme / çıkarma; "başka öneri göster", birden çok öneri, kıyaslama.
- Kubelka-Munk ya da başka fiziksel karışım modeli, kalibrasyon merdiveni, spektral veri, `cihaz_*` (Faz 1).
- Önerinin ayrıca saklanması, öneri geçmişi, paylaşma/dışa aktarma (kaydedilen reçete ve notları yeterli).
- Farklı bazlardan karışım; arşivli, düzeltmesiz ya da ana olmayan fotoğraflı reçetelerin kaynak olması.
- Öneri ekranında gram hesabı (kaydettikten sonra reçete detayında yapılır, 9.6); stok düşme.
- Renk ailesi ya da renk adı tahmini; arşivli pigment yerine otomatik pigment önerme.
- Başlangıç ekranından (11.1) ya da Reçeteler sekmesinden öneri girişi.
- Deneme sonucunu (laboratuvar numunesi) öneriyle otomatik karşılaştırma / düzeltme döngüsü (Faz 2+).

## 13. İçe / dışa aktarma (K5)

Bölüm 8'in (Ayarlar) ve 9–12'nin kalıbı izlenir (SnackBar, 1,3× / 2,0× yazı, geniş ekran 640 px, `IcerikAlani`, `KaydetCubugu`, `BosDurum`,
`HataDurumu`, `Yukleniyor`, `UstSayfaGeriButonu`, `bilgiGoster`). Dart kodu yok. Şartname madde 7: "şablon tablodaki üç sayfanın CSV'si içe alınır
(Reçeteler, Reçete Pigmentleri, Pigmentler); tüm veri CSV olarak dışa verilir." Dışa aktarma aynı zamanda yerel verinin **yedeğidir** (G-207;
Supabase ücretsiz planında yedek yok, KARARLAR). Hedef kullanım: Furkan'ın ≥ 200 renklik arşivinin Excel'den toplu girişi.

| Ekran | Yol (go_router) | Gezgin | Ana iş | Ana eylem |
| --- | --- | --- | --- | --- |
| Ayarlar (değişen) | `/ayarlar` | Kök | Bölüm seçmek | (yok; satıra dokunulur) |
| İçe aktar | `/ayarlar/ice-aktar` | Kök (alt menü yok) | CSV dosyalarındaki kayıtları eklemek | Duruma göre tek `FilledButton`: "Dosya seç" → "Kayıtları ekle" → "Reçetelere git" |
| Dışa aktar | `/ayarlar/disa-aktar` | Kök (alt menü yok) | Tüm kayıtları tek dosyada almak | `FilledButton` "Dışa aktar" |

- Yeni `Yollar` sabitleri: `iceAktar = '/ayarlar/ice-aktar'`, `disaAktar = '/ayarlar/disa-aktar'` (8'deki gibi `/ayarlar` altında, kök gezgin).
  Doğrudan adres (web) açılırsa geri oku `/ayarlar`'a `go` eder (8'deki kural).
- İçe aktarma **tek ekran, sırayla değişen durumlar** (13.3): ayrı sihirbaz sayfaları yok; geri oku her durumda Ayarlar'a döner
  (ön izleme belleği atılır, hiçbir şey yazılmamıştır).

**Temel kararlar (grafiker, 2026-12-07; KARARLAR'a yazılmak üzere):**

1. **Giriş Ayarlar'da iki ayrı satır:** "İçe aktar" ve "Dışa aktar" (8.2'deki K5 notu). Araya "Veri aktarımı" gibi bir ara sayfa **konmaz**
   (bir dokunuş fazlası, ana iş değişmez). Ayarlar'da üç satır olur; bölüm başlığı yine eklenmez.
2. **Çakışma kuralı: aynı kod varsa atlanır, var olan kayda dokunulmaz.** Güncelleme yok, sorulmaz.
   Gerekçe: içe aktarma geri alınamaz (silme yok, B5); uygulamada düzeltilmiş bir kaydın Excel'deki eski hâliyle sessizce ezilmesi
   en pahalı hatadır. Kural aynı dosyayı tekrar yüklemeyi de güvenli yapar: hatalı satırlar Excel'de düzeltilip **aynı dosya** yeniden seçilir,
   önceden eklenenler "zaten var" olarak atlanır, yalnız düzeltilenler eklenir. Var olan kaydı değiştirmek için uygulamadaki form kullanılır.
3. **Reçete ile pigment satırları birlikte gelir:** reçete pigmenti satırı yalnız **aynı içe aktarmada eklenen** reçeteye eklenir.
   Reçete atlanırsa (zaten var) ya da hatalıysa, onun bütün pigment satırları da atlanır. Bir reçetenin pigment satırlarından **biri** hatalıysa
   reçete hiç eklenmez (yarım reçete olmasın) — reçete ve satırları birlikte hatalı sayılır.
4. **Hatalı satır diğerlerini durdurmaz:** geçerli satırlar eklenir, hatalılar raporlanır (2'deki kural sayesinde düzeltip yeniden yüklemek kolay).
   Ekleme tek veritabanı işleminde (transaction) yapılır: ya ön izlemede söylenenlerin hepsi eklenir ya hiçbiri.
5. **Önce ön izleme, sonra onay:** dosya seçilince hiçbir şey yazılmaz; sayılar ve hatalar gösterilir, "Kayıtları ekle" ile yazılır.
6. **Biçim Türkçe Excel'in kendi biçimi:** ayırıcı `;`, ondalık virgül, UTF-8 BOM'lu (13.5). Türkçe Excel'de "Farklı Kaydet → CSV UTF-8"
   tam olarak bunu üretir; dışa aktarılan dosya çift tıklayınca Türkçe Excel'de sütunlarına ayrılmış ve Türkçe harfleri doğru açılır.
7. **Fotoğraflar CSV ile gelmez, gitmez.** İçe aktarılan reçeteler fotoğrafsızdır; fotoğraf reçete detayından eklenir (10).
   Dışa aktarmada reçetenin ana fotoğrafının Foto L\*a\*b\*'i **bilgi amaçlı** `foto_l/a/b` sütunlarına yazılır; içe aktarmada bu sütunlar **okunmaz**.
8. **`cihaz_*` hiç yok:** ne şablonda ne dışa aktarmada. İçe aktarılan dosyada `cihaz_*` sütunu varsa **okunmaz** ve ön izlemede bir uyarı satırı çıkar.
   Gerekçe: Faz 0'da cihaz değeri yok, B2 "cihaz_* alanlarına Faz 1'e kadar hiçbir kod yazmaz"; foto/cihaz ayrımı kuralı CSV yolundan da delinmesin.
9. **Dışa aktarma tek dosya (ZIP):** dört CSV + açıklama dosyası tek ZIP'te. Web'de birden çok indirme tarayıcı izni ister; iOS'ta tek dosya paylaşmak daha basit.
   İçe aktarma bu ZIP'i de kabul eder → aynı dosya hem yedek hem yeni cihaza taşıma yoludur (boş uygulamaya yüklenince her şey eklenir; kural 2).

### 13.1 Ayarlar — K5 hâli (8.2'nin üzerine)

```
┌──────────────────────────────────────────┐
│ ← AppBar: "Ayarlar"                       │
├──────────────────────────────────────────┤
│ ▤  Baz malzemeler                       > │  (8.2, değişmez)
│    TPR, PVC, TPU gibi ana hammaddeler     │
│ ──────────────────────────────────────── │
│ ⤓  İçe aktar                            > │  ListTile ≥ 72
│    CSV dosyasından kayıt ekleyin          │
│ ──────────────────────────────────────── │
│ ⤒  Dışa aktar                           > │  ListTile ≥ 72
│    Tüm kayıtların yedeğini alın           │
│ ──────────────────────────────────────── │
└──────────────────────────────────────────┘
```

- Satırlar 8.2'deki satırın birebir biçimi (`leading` ikon 24 px `onSurfaceVariant`, `titleMedium` başlık, `bodySmall` alt yazı, `chevron_right`, ayırıcı indent 16).
- İkonlar: İçe aktar `Icons.download_outlined`, Dışa aktar `Icons.upload_outlined` (8.2 notundaki karar; anlamı metin taşır).
- Dışa aktar alt yazısı 8.2 notundaki "Kayıtları CSV dosyası olarak alın" yerine **"Tüm kayıtların yedeğini alın"**: kullanıcı için asıl amaç yedek.

### 13.2 İçe aktar — başlangıç durumu

```
┌──────────────────────────────────────────┐
│ ← AppBar: "İçe aktar"                     │
├──────────────────────────────────────────┤
│ ↕ 16                                      │
│ Excel'de hazırladığınız CSV dosyalarından │  bodyLarge
│ pigment ve reçete ekleyin.                │
│ ↕ 16                                      │
│ Dosyalar                                  │  titleMedium, header
│ ↕ 8                                       │
│ • pigmentler.csv — Pigmentler             │  bodyLarge, 3 satır
│ • receteler.csv — Reçeteler               │
│ • recete_pigmentleri.csv — Reçetelerdeki  │
│   pigmentler ve oranları (phr)            │
│ Birini, ikisini ya da üçünü birlikte      │  bodySmall onSurfaceVariant
│ seçebilirsiniz. Yedek ZIP dosyası da      │
│ seçilebilir.                              │
│ ↕ 12                                      │
│ [⤓ Şablonu indir]                         │  OutlinedButton.icon, 48
│ ↕ 24                                      │
│ ┌ ⓘ Bilmeniz gerekenler ─────────────────┐ │  Card surfaceContainerLow (11.4 uyarı kartı biçimi)
│ │ • Aynı kodlu kayıt uygulamada varsa     │ │  bodyLarge
│ │   değiştirilmez, atlanır.               │ │
│ │ • Fotoğraflar dosyayla gelmez; reçete   │ │
│ │   detayından eklenir.                   │ │
│ │ • Baz malzemeler uygulamada olmalı      │ │
│ │   (Ayarlar > Baz malzemeler).           │ │
│ └────────────────────────────────────────┘ │
│ ↕ 24                                      │
├──────────────────────────────────────────┤
│ [          📄 Dosya seç                ]  │  KaydetCubugu biçimi, FilledButton
└──────────────────────────────────────────┘
```

- Gövde `ListView`, yatay kenar 16; alt çubuk sabit (`KaydetCubugu` biçimi, alt menü yok, `SafeArea`).
- Madde işaretli listeler `Row(• + Expanded(Text))`, maddeler arası 4 px; ekran okuyucu her maddeyi ayrı okur.
- **"Şablonu indir"** (`OutlinedButton.icon`, `Icons.download_outlined`): `renk-recetesi-sablon.zip` dosyasını 13.7'deki paylaşım yoluyla verir.
  İçinde yalnız başlık satırı olan üç CSV (13.5) ve `OKU-BENI.txt` (sütunların anlamı, zorunlu olanlar, izinli değerler, 13.5'teki tabloların düz metni).
  Örnek veri satırı **konmaz** (unutulup içe aktarılmasın). Başarıda SnackBar yok (paylaşım sayfası / indirme kendisi geri bildirimdir);
  hata → SnackBar "Şablon hazırlanamadı. Lütfen tekrar deneyin."
- **"Dosya seç"** (`FilledButton.icon`, `Icons.description_outlined`): sistem dosya seçicisi, **çoklu seçim**, uzantı `.csv` ve `.zip`
  (iOS: Dosyalar uygulaması, iCloud Drive dahil — UTI `public.comma-separated-values-text`, `public.plain-text`, `public.zip-archive`;
  web: tarayıcı seçicisi `accept=".csv,.zip,text/csv"`). Seçim iptal edilirse hiçbir şey olmaz.
- Paket önerisi (yazılımcı + siber tester onaylar): seçici `file_selector` (yayıncı flutter.dev, iOS + web). Kamera/galeri seçicisi (`image_picker`) CSV için kullanılmaz.

### 13.3 İçe aktar — durumlar

Aynı ekranda gövde ve alt çubuk duruma göre değişir:

| Durum | Gövde | Alt çubuk (`FilledButton`) | Geri oku |
| --- | --- | --- | --- |
| Başlangıç | 13.2 | "Dosya seç" | Ayarlar |
| Okunuyor | `Yukleniyor`, metin "Dosyalar okunuyor…" | gizli | Ayarlar (okuma iptal) |
| Dosya hatası | 13.4.1 | "Başka dosya seç" | Ayarlar |
| Ön izleme | 13.4 | "Kayıtları ekle" (eklenecek yoksa gizli) | Ayarlar |
| Ekleniyor | ön izleme yerinde, pasif | bekleme hâli (4.6), "Ekleniyor" | **pasif** (`PopScope(canPop: false)`) |
| Sonuç | 13.6 | "Reçetelere git" | Ayarlar |

- Okuma (ayrıştırma + doğrulama) isolate'te yapılır (K3'teki dosya hazırlama gibi); 300 ms'den kısa sürerse `Yukleniyor` görünmeyebilir (4.6).
- Ekleme hatası (transaction başarısız) → ön izleme durumuna dönülür, SnackBar "Kayıtlar eklenemedi. Hiçbir kayıt değiştirilmedi. Lütfen tekrar deneyin."
- Ön izleme ile onay arasında veri başka yerden değişirse (web'de ikinci sekme) ekleme anında kurallar yeniden uygulanır; sonuç ekranı **gerçekte** eklenen sayıları yazar.

### 13.4 Ön izleme / doğrulama özeti

```
┌──────────────────────────────────────────┐
│ ← AppBar: "İçe aktar"                     │
├──────────────────────────────────────────┤
│ ↕ 16                                      │
│ Seçilen dosyalar                          │  titleMedium, header
│ ↕ 8                                       │
│ 📄 pigmentler.csv                         │  bodyLarge (dosya adı, en çok 2 satır)
│    Pigmentler · 42 satır                  │  bodySmall onSurfaceVariant
│ 📄 receteler.csv                          │
│    Reçeteler · 212 satır                  │
│ 📄 recete_pigmentleri.csv                 │
│    Reçete pigmentleri · 655 satır         │
│ ↕ 24                                      │
│ Özet                                      │  titleMedium, header
│ ↕ 8                                       │
│ ┌────────────────────────────────────────┐ │  Card surfaceContainerLow, iç boşluk 16
│ │ Pigmentler                             │ │  titleSmall
│ │ 40 eklenecek · 1 zaten var · 1 hatalı  │ │  bodyLarge, tabularFigures
│ │ ↕ 12                                   │ │
│ │ Reçeteler                              │ │
│ │ 205 eklenecek · 4 zaten var · 3 hatalı │ │
│ │ ↕ 12                                   │ │
│ │ Reçete pigmentleri                     │ │
│ │ 630 eklenecek · 15 atlanacak ·         │ │
│ │ 10 hatalı                              │ │
│ └────────────────────────────────────────┘ │
│ ↕ 12                                      │
│ ┌ ⓘ cihaz_l, cihaz_a, cihaz_b sütunları ┐ │  uyarı kartı, yalnız gerekiyorsa (13.5.6)
│ │   okunmadı. Cihaz ölçümleri Faz 0'da  │ │
│ │   yok.                                │ │
│ └────────────────────────────────────────┘ │
│ ↕ 24                                      │
│ Hatalı satırlar (14)                      │  titleMedium, header
│ Bu satırlar eklenmez. Excel'de düzeltip   │  bodySmall onSurfaceVariant
│ aynı dosyayı yeniden seçebilirsiniz.      │
│ ↕ 8                                       │
│ pigmentler.csv · Satır 7                  │  titleSmall
│ kg_fiyati: Sayı olmalı. Örn. 125,50       │  bodyLarge
│ ─────────────────────────────────────── │
│ receteler.csv · Satır 15                  │
│ baz_kod: “PVC-X” adlı baz malzeme yok.    │
│ ─────────────────────────────────────── │
│ receteler.csv · Satır 31                  │
│ Bu reçetenin pigment satırlarından biri   │
│ hatalı (recete_pigmentleri.csv satır 96). │
│ ─────────────────────────────────────── │
│ …                                         │
│ ↕ 8                                       │
│ [⤒ Raporu kaydet]                         │  TextButton.icon
│ ↕ 12                                      │
│ [📄 Başka dosya seç]                      │  OutlinedButton.icon
│ ↕ 24                                      │
├──────────────────────────────────────────┤
│ [           Kayıtları ekle             ]  │  KaydetCubugu biçimi
└──────────────────────────────────────────┘
```

- **Seçilen dosyalar:** her dosya için `leading` `Icons.description_outlined` 24 px `onSurfaceVariant`; başlık dosya adı (seçicideki ad), alt yazı
  "<tür adı> · <n> satır" (n = başlık hariç veri satırı; boş satırlar sayılmaz). ZIP seçildiyse içindeki her CSV ayrı satır, adı "yedek.zip › receteler.csv".
  Dosya türü **adından değil, başlık satırından** tanınır (13.5.1); iOS'un "pigmentler 2.csv" gibi yeniden adlandırması sorun olmaz.
- **Özet kartı:** yalnız seçilen türler listelenir; sıra her zaman Pigmentler → Baz malzemeler (yalnız yedekte) → Reçeteler → Reçete pigmentleri.
  Sıfır olan parça yazılmaz ("40 eklenecek · 1 hatalı"). Reçete pigmentlerinde "zaten var" yerine **"atlanacak"** (reçetesi zaten var olduğu için, karar 3).
  Hiçbir parça yoksa (dosya yalnız başlık satırı) "Satır yok". Renk yok; sayılar `tabularFigures`.
- **Uyarı kartları** (11.4 uyarı kartı biçimi, `Icons.info_outline`), yalnız gerekince, özet kartının altında, aralarında 8 px:
  - `cihaz_*` sütunu varsa: "cihaz_l, cihaz_a, cihaz_b sütunları okunmadı. Cihaz ölçümleri Faz 0'da yok." (yalnız bulunan sütun adları yazılır)
  - `foto_*` sütunu varsa: "foto_l, foto_a, foto_b sütunları okunmadı. Foto L\*a\*b\* yalnız fotoğraftan hesaplanır."
  - Tanınmayan başka sütun varsa: "Şu sütunlar tanınmadı ve okunmadı: <ad>, <ad>." (en çok 5 ad, sonra "ve <n> sütun daha")
  - Yalnız reçete pigmentleri dosyası seçildiyse: "Pigment satırları yalnız aynı anda eklenen reçetelere eklenir. receteler.csv dosyasını da seçin."
- **Hatalı satırlar:** dosya sırası (özetteki sıra), sonra satır numarası. **Satır numarası Excel'deki satır numarasıdır** (başlık = 1, ilk veri = 2).
  Her hata ayrı öğe: 1. satır `titleSmall` "<dosya adı> · Satır <n>"; 2. satır `bodyLarge` "<sütun>: <neden>" (sütuna bağlı olmayan hatada yalnız neden).
  Öğe en az 56 px, iç boşluk 12 dikey, ayırıcı 1 px indent 0. Bir satırda birden çok hata varsa her biri ayrı öğe (aynı başlıkla).
  Ekranda **ilk 100** hata gösterilir; fazlası varsa altında `bodyLarge` "ve <n> hata daha. Tamamı için raporu kaydedin."
  Hata yoksa bu bölüm hiç görünmez.
- **"Raporu kaydet"** (`TextButton.icon`, `Icons.upload_outlined`): `ice-aktarma-raporu-2026-12-07.csv` — sütunlar `dosya;satir;sutun;durum;neden`,
  hatalı **ve** atlanan ("Zaten var") bütün satırlar; biçim 13.5 ile aynı (Excel'de açılır, satır numarasıyla düzeltilir). Paylaşım yolu 13.7.
  Yalnız hatalı ya da atlanan satır varsa görünür.
- **"Başka dosya seç"** (`OutlinedButton.icon`): seçiciyi yeniden açar; seçim yapılırsa ön izleme yenisiyle değişir, iptal edilirse ön izleme kalır.
- **"Kayıtları ekle"**: yalnız en az bir eklenecek kayıt varsa görünür. Onay diyaloğu **yok** (ön izleme zaten onay adımıdır).
  Hiç eklenecek kayıt yoksa alt çubuk gizlenir ve özet kartının üstünde `bodyLarge` "Eklenecek yeni kayıt yok." yazılır; "Başka dosya seç" kalır.

#### 13.4.1 Dosya düzeyi hatalar

Dosyanın tamamı okunamıyorsa satır raporu yerine ön izlemede o dosyanın satırı hata gösterir; diğer dosyalar yine işlenir. Hiçbir dosya okunamazsa
gövde `HataDurumu` biçiminde (ikon `error_outline`, başlık "Dosya okunamadı", açıklama aşağıdaki neden), buton yerine alt çubukta "Başka dosya seç".

| Durum | Metin (dosya satırının alt yazısı) | Sabit |
| --- | --- | --- |
| Türü tanınmadı | Bu dosya tanınmadı. Şablondaki sütun adlarını kullanın. | `dosyaTaninmadi` |
| Zorunlu sütun yok | “<sütun>” sütunu yok. | `sutunYok(s)` |
| Aynı türde iki dosya | Aynı türde iki dosya seçildi; yalnız ilki okundu. | `ayniTurIkiDosya` |
| Boyut sınırı | Dosya çok büyük (en çok 5 MB). | `dosyaCokBuyuk` |
| Satır sınırı | Dosyada çok fazla satır var (en çok 20.000). | `satirCokFazla` |
| CSV değil / bozuk | Dosya CSV olarak okunamadı. | `csvOkunamadi` |
| Başlık tekrarı | “<sütun>” sütunu iki kez var. | `sutunTekrar(s)` |
| ZIP bozuk ya da içinde CSV yok | ZIP dosyası açılamadı ya da içinde CSV yok. | `zipOkunamadi` |

- Sınırlar (siber tester kesinleştirir): CSV ≤ 5 MB ve ≤ 20.000 veri satırı; ZIP ≤ 20 MB, açılmış toplam ≤ 50 MB, yalnız kökteki `.csv` dosyaları okunur
  (klasör yolu, `..` ve diğer dosyalar yok sayılır).

### 13.5 CSV biçimi

#### 13.5.1 Genel kurallar

| Konu | Karar | Gerekçe |
| --- | --- | --- |
| Kodlama | UTF-8, **BOM'lu** yazılır. Okurken BOM varsa atılır; BOM yoksa UTF-8 denenir, geçersizse **Windows-1254** (Türkçe) olarak okunur | Türkçe Excel BOM'suz UTF-8'i bozuk açar; eski "CSV (virgülle ayrılmış)" seçeneği Windows-1254 yazar |
| Ayırıcı | Yazarken `;`. Okurken başlık satırından tanınır: `;` varsa `;`, yoksa `,`, yoksa sekme | Türkçe Windows'ta liste ayırıcısı `;`; İngilizce Excel'den gelen dosya da okunur |
| Ondalık | `;` ve sekme dosyalarında **virgül** (`1,25`); `,` dosyalarında nokta (`1.25`). Binlik ayırıcı **yok** (`1250`, `1.250` değil) | Türkçe Excel'in yazdığı ve okuduğu biçim; binlik ayırıcı phr/fiyatta yanlış okumaya yol açar |
| Tırnak | RFC 4180: ayırıcı, tırnak ya da satır sonu içeren alan `"…"` içinde, içteki `"` → `""`. Notlarda çok satır olabilir | Excel uyumu |
| Satır sonu | Yazarken CRLF; okurken CRLF ve LF | Excel uyumu |
| Başlık | İlk satır zorunlu başlık. Sütun adları Türkçe snake_case, ASCII. Okurken trim, büyük/küçük harf ve Türkçe harf duyarsız (`Renk_Adı` = `renk_adi`). Sütun sırası serbest | Elle düzenlenen dosyada küçük farklar sorun olmasın |
| Boş satır | Tamamen boş (ya da yalnız ayırıcılardan oluşan) satır atlanır, hata sayılmaz | Excel sonda boş satır bırakır |
| Boş hücre | İsteğe bağlı alanda boş = değer yok; zorunlu alanda hata | — |
| Metin | Baştaki/sondaki boşluklar kırpılır; `metinTemizle` (G-301) uygulanır; uzunluk sınırları formla aynı (ad 80, notlar 2000, kod 1–20) | Formla aynı kurallar |
| Kod | Formla aynı: trim + büyük harf + Türkçe harf → ASCII, yalnız `A-Z 0-9 - _ .` (B4, girdi sınırları kararı) | CSV eşleştirmesi güvenli olsun |
| Tarih | **`GG.AA.YYYY`** (07.12.2026); okurken `G.A.YYYY` ve ISO `YYYY-AA-GG` de kabul. Yıl 2000 … bu yıl + 5 (G-303). Saat yok | Türkçe Excel tarih hücresini böyle yazar |
| Evet/hayır | `evet` / `hayır`; okurken `e`, `h`, `1`, `0`, `true`, `false`, `hayir` de kabul | Okunaklı |
| Sabit listeler | Türkçe adlar (`Metinler`'deki görünen ad, ör. `Kırmızı`, `Masterbatch`, `PVC Mikrolayt`, `Onaylı`); okurken ASCII anahtar da kabul (`kirmizi`, `pvc_mikrolayt`, `onayli`), büyük/küçük harf ve Türkçe harf duyarsız | Excel'de elle yazmak kolay olsun; B8 anahtarları da geçerli |
| Formül koruması | Dışa aktarmada **metin** hücresi `=`, `+`, `-`, `@`, sekme ya da CR ile başlıyorsa başına `'` eklenir; içe aktarmada metin alanının başındaki tek `'` bu karakterlerden biri izliyorsa atılır. Sayı sütunlarına uygulanmaz (`-28,0`) | CSV formül enjeksiyonu (siber tester onaylar) |
| Kimlik, zaman damgası | `id`, `olusturma_zamani`, `guncelleme_zamani` **yazılmaz, okunmaz**; kayıtlar kodla eşleşir, içe aktarmada yeni UUID ve şimdiki zaman | Kod benzersiz (B4); dosya elle düzenlenebilir kalsın |

**Dosya türü tanıma** (zorunlu sütun kümesiyle; dosya adı önemsiz):

| Tür | Şablon dosya adı | Tanıyan sütunlar |
| --- | --- | --- |
| Pigmentler | `pigmentler.csv` | `kod`, `ad`, `renk_ailesi`, `tip` (ve `renk_adi`, `baz_kod` yok) |
| Baz malzemeler (yalnız yedek) | `baz_malzemeler.csv` | `kod`, `ad`, `tip` (ve `renk_ailesi` yok) |
| Reçeteler | `receteler.csv` | `kod`, `renk_adi`, `baz_kod` |
| Reçete pigmentleri | `recete_pigmentleri.csv` | `recete_kod`, `pigment_kod`, `oran_phr` |

#### 13.5.2 `pigmentler.csv`

| Sütun | Zorunlu | Biçim / izinli değer | Boşsa |
| --- | --- | --- | --- |
| `kod` | Evet | Kod kuralı, ör. `P001` | hata |
| `ad` | Evet | ≤ 80 | hata |
| `renk_ailesi` | Evet | Beyaz, Siyah, Gri, Kırmızı, Turuncu, Sarı, Yeşil, Mavi, Mor, Pembe, Kahverengi, Bej, Şeffaf, Diğer | hata |
| `tip` | Evet | Toz, Masterbatch, Pasta, Boya | hata |
| `tedarikci` | Hayır | ≤ 80 | yok |
| `kg_fiyati` | Hayır | TL/kg, 0 … 1.000.000, en çok 2 ondalık | yok |
| `stokta` | Hayır | evet / hayır | **evet** |
| `isi_dayanimi_c` | Hayır | Tam sayı, 0 … 500 | yok |
| `notlar` | Hayır | ≤ 2000, çok satır olabilir | yok |
| `arsivlendi` | Hayır | evet / hayır | hayır |

#### 13.5.3 `baz_malzemeler.csv` (yalnız dışa aktarma / yedek; şablonda yok)

`kod`, `ad`, `tip` (TPR, PVC Mikrolayt, PVC Airblow, TPU, Diğer), `notlar`, `arsivlendi` — kurallar 8.6 ile aynı. İçe aktarmada okunur (yedekten geri yükleme
için); aynı kod varsa atlanır (B9 tohumları bu yüzden çoğalmaz).

#### 13.5.4 `receteler.csv`

K6: isteğe bağlı `parti_miktari_kg` sütunu eklendi — bkz. **14.6**.

| Sütun | Zorunlu | Biçim / izinli değer | Boşsa |
| --- | --- | --- | --- |
| `kod` | Evet | Kod kuralı, ör. `R001` | hata |
| `renk_adi` | Evet | ≤ 80 | hata |
| `renk_ailesi` | Evet | Pigmentlerle aynı liste | hata |
| `baz_kod` | Evet | Uygulamadaki ya da aynı içe aktarmadaki `baz_malzemeler.csv`'deki **baz kodu** (ör. `TPR`, `PVC-MIK`); ad değil | hata |
| `durum` | Hayır | Onaylı, Deneme, İptal | **Deneme** |
| `musteri` | Hayır | ≤ 80 | yok |
| `tarih` | Hayır | `GG.AA.YYYY` | **yok** (formdaki "bugün" varsayılanı uygulanmaz; tarih bilinmiyorsa boş kalır) |
| `numune_kalinligi_mm` | Hayır | 0 < x ≤ 50, en çok 2 ondalık | yok |
| `notlar` | Hayır | ≤ 2000 | yok |
| `arsivlendi` | Hayır | evet / hayır | hayır |
| `foto_l`, `foto_a`, `foto_b` | — | **Yalnız dışa aktarmada yazılır**: ana fotoğrafın Foto L\*a\*b\*'i, 1 ondalık; fotoğraf yoksa ya da düzeltme bilgisi okunamıyorsa boş. İçe aktarmada okunmaz (uyarı kartı) | — |

#### 13.5.5 `recete_pigmentleri.csv`

K6: isteğe bağlı `miktar` + `birim` sütunları eklendi, `oran_phr` partili reçetede zorunlu değil; tür tanıma ve yeni hatalar — bkz. **14.6**.

| Sütun | Zorunlu | Biçim | Boşsa |
| --- | --- | --- | --- |
| `recete_kod` | Evet | Aynı içe aktarmada **eklenen** reçetenin kodu (karar 3) | hata |
| `pigment_kod` | Evet | Uygulamadaki ya da aynı içe aktarmadaki pigmentin kodu | hata |
| `oran_phr` | Evet | 0 < x ≤ 1000, en çok 10 ondalık (K6, 14.6) | hata |

- Bir reçetenin satırları **dosyadaki sırayla** `sira` alır (0'dan). Satırların ardışık olması gerekmez.
- Dışa aktarmada reçete koduna, sonra `sira`'ya göre yazılır.

#### 13.5.6 Foto / cihaz ayrımı (özet)

| Sütun | Şablon | Dışa aktarma | İçe aktarma |
| --- | --- | --- | --- |
| `foto_l/a/b` | yok | var (bilgi; ana fotoğraftan) | okunmaz, uyarı |
| `cihaz_l/a/b` | yok | **yok** | okunmaz, uyarı |

Foto değeri hiçbir zaman cihaz sütununa, cihaz değeri hiçbir zaman foto sütununa yazılmaz; içe aktarma ikisine de **hiç yazmaz**. Faz 1'de cihaz ölçümü
gelince `cihaz_*` dışa aktarmaya ayrı sütun olarak eklenir; içe aktarma kararı o fazda verilir.

#### 13.5.7 Satır hataları (nedenler)

Her hata: dosya + satır no + sütun + neden. Metinler "siz" dilinde, kısa, düzeltmeyi söyler.

| Durum | Neden metni | Sabit |
| --- | --- | --- |
| Zorunlu boş | Boş olamaz. | `csvBos` |
| Kod karakteri | Yalnız harf, rakam ve - _ . kullanılabilir. | `csvKodKarakter` |
| Uzun metin | En çok <n> karakter olabilir. | `csvCokUzun(n)` |
| Sayı değil | Sayı olmalı. Örn. <örnek> (`kg_fiyati` 125,50 · `oran_phr` 1,25 · `numune_kalinligi_mm` 2,5 · `isi_dayanimi_c` 220) | `csvSayiDegil(ornek)` |
| Yanlış ondalık ayırıcı | Ondalık ayırıcı virgül olmalı. Örn. 1,25 (`,` ayırıcılı dosyada: "nokta olmalı. Örn. 1.25") | `csvOndalikVirgul` / `csvOndalikNokta` |
| Aralık dışı | <alt> ile <üst> arasında olmalı. | `csvAralik(alt, ust)` |
| Sıfır ya da negatif oran | Sıfırdan büyük olmalı. | `csvSifirdanBuyuk` |
| Fazla ondalık | En çok <n> ondalık basamak olabilir. | `csvOndalikSayisi(n)` |
| Tam sayı değil | Tam sayı olmalı. | `csvTamSayi` |
| Tanınmayan liste değeri | “<değer>” geçerli değil. Şunlardan biri olmalı: <liste>. | `csvGecersizDeger(d, liste)` |
| Evet/hayır değil | “evet” ya da “hayır” olmalı. | `csvEvetHayir` |
| Tarih | Tarih GG.AA.YYYY biçiminde olmalı. Örn. 07.12.2026 | `csvTarihBicim` |
| Tarih aralığı | Yıl 2000 ile <üst> arasında olmalı. | `csvTarihAralik(ust)` |
| Dosyada tekrar eden kod | Bu kod dosyada daha önce geçti (satır <n>). | `csvKodTekrar(n)` |
| Baz yok | “<kod>” kodlu baz malzeme yok. Önce Ayarlar > Baz malzemeler bölümünden ekleyin. | `csvBazYok(kod)` |
| Baz arşivde (uygulamada) | “<kod>” arşivde. Önce arşivden çıkarın. | `csvArsivde(kod)` |
| Pigment yok | “<kod>” kodlu pigment ne uygulamada ne pigmentler dosyasında var. | `csvPigmentYok(kod)` |
| Pigment arşivde (uygulamada) | “<kod>” arşivde. Önce arşivden çıkarın. | `csvArsivde(kod)` |
| Pigment satırı hatalı | Bu pigment hatalı olduğu için eklenmez (pigmentler.csv satır <n>). | `csvPigmentHatali(n)` |
| Reçete yok | “<kod>” kodlu reçete bu içe aktarmada yok. | `csvReceteYok(kod)` |
| Reçete hatalı | Reçete hatalı olduğu için eklenmez (receteler.csv satır <n>). | `csvReceteHatali(n)` |
| Reçetenin bir pigment satırı hatalı | Bu reçetenin pigment satırlarından biri hatalı (recete_pigmentleri.csv satır <n>). | `csvKalemHatali(n)` |
| Aynı reçetede aynı pigment | Bu pigment bu reçetede daha önce geçti (satır <n>). | `csvKalemTekrar(n)` |
| Zaten var (rapor dosyasında `durum` = "Atlandı") | Uygulamada aynı kodlu kayıt var; değiştirilmedi. | `csvZatenVar` |
| Reçetesi zaten var (pigment satırı) | Reçete uygulamada zaten var; pigment satırı eklenmedi. | `csvReceteZatenVar` |

- **Arşiv bayrağı:** içe aktarmada önce bütün kayıtlar etkin olarak eklenir, `arsivlendi = evet` olanlar **en sonda** (aynı işlemde) arşivlenir. Böylece
  yedekteki arşivli pigmenti kullanan reçete de geri yüklenir ve B5 depo kuralı (yeni kalemde arşivli pigment olmaz) delinmez.
  **Uygulamada zaten arşivde olan** baz/pigmente başvuran satır ise hatadır (yukarıdaki tablo) — formdaki kuralla aynı.

### 13.6 Sonuç durumu

```
┌──────────────────────────────────────────┐
│ ← AppBar: "İçe aktar"                     │
├──────────────────────────────────────────┤
│ ↕ 48                                      │
│              [task_alt 48 px]             │  onSurfaceVariant (renk yok)
│                  ↕ 16                     │
│        İçe aktarma tamamlandı             │  headlineSmall, header
│                  ↕ 8                      │
│   40 pigment, 205 reçete ve 630 reçete    │  bodyLarge onSurfaceVariant, ortalı
│   pigmenti eklendi.                       │
│   34 satır eklenmedi (hatalı ya da        │
│   zaten var).                             │
│                  ↕ 16                     │
│   Fotoğrafları reçete detayından          │  bodySmall onSurfaceVariant, ortalı
│   ekleyebilirsiniz.                       │
│                  ↕ 24                     │
│           [⤒ Raporu kaydet]               │  TextButton.icon, yalnız eklenmeyen satır varsa
├──────────────────────────────────────────┤
│ [           Reçetelere git             ]  │  KaydetCubugu biçimi
└──────────────────────────────────────────┘
```

- `BosDurum` yerleşimi (4.4) ama açıklama 3 satırla sınırlı değil (sayılar uzayabilir); gövde kaydırılır.
- Sayı cümlesi yalnız sıfır olmayan türleri sayar, Türkçe birleştirme: "A, B ve C eklendi." / "A ve B eklendi." / "A eklendi." Baz malzeme de varsa onun da adı geçer.
- Hiç eklenmeyen satır yoksa ikinci cümle ve "Raporu kaydet" yok. Rapor ön izlemedekiyle aynı dosyadır.
- "Reçetelere git" → `go('/receteler')` (Reçeteler sekmesi, liste yeni kayıtlarla canlı). Geri oku → Ayarlar.
- Ayrıca SnackBar **yok** (sonuç ekranı zaten geri bildirim).

### 13.7 Dışa aktar

```
┌──────────────────────────────────────────┐
│ ← AppBar: "Dışa aktar"                    │
├──────────────────────────────────────────┤
│ ↕ 16                                      │
│ Kayıtlarınız yalnız bu cihazda (web'de    │  bodyLarge
│ bu tarayıcıda) saklanır. Düzenli olarak   │
│ yedek alın.                               │
│ ↕ 24                                      │
│ Yedekte olacaklar                         │  titleMedium, header
│ ↕ 8                                       │
│ Pigmentler                            42  │  bodyLarge, sağda tabularFigures
│ Baz malzemeler                         5  │  satır ≥ 48, ayırıcısız
│ Reçeteler                            212  │
│ Reçete pigmentleri                   655  │
│ Arşivdekiler dahildir.                    │  bodySmall onSurfaceVariant
│ ↕ 16                                      │
│ ┌ ⓘ Fotoğraflar yedeğe eklenmez. ────────┐ │  uyarı kartı (11.4 biçimi)
│ │   Reçetelerin Foto L*a*b* değerleri    │ │
│ │   yazılır.                             │ │
│ └────────────────────────────────────────┘ │
│ ↕ 16                                      │
│ Dosyada müşteri adları da bulunur;        │  bodySmall onSurfaceVariant
│ güvenli bir yerde saklayın.               │
│ ↕ 24                                      │
├──────────────────────────────────────────┤
│ [          ⤒ Dışa aktar                ]  │  KaydetCubugu biçimi, FilledButton.icon
└──────────────────────────────────────────┘
```

- Sayılar depodan canlı okunur (`Yukleniyor` / `HataDurumu(tekrarDene)`); 0 olan tür de yazılır ("0"). Hepsi 0 olsa bile buton etkindir (baz tohumları vardır).
- **Dosya:** `renk-recetesi-yedek-YYYY-AA-GG.zip` (ör. `renk-recetesi-yedek-2026-12-07.zip`; ISO tarih dosya listesinde sıralı dursun, aynı gün ikinci yedekte
  iOS/tarayıcı kendisi ad ekler). İçinde: `pigmentler.csv`, `baz_malzemeler.csv`, `receteler.csv`, `recete_pigmentleri.csv` (13.5 biçimi, kod sırasıyla)
  ve `OKU-BENI.txt` (şablondakiyle aynı açıklama + "Bu dosya <tarih> tarihinde Renk Reçetesi uygulamasından alındı. Fotoğraflar dahil değildir.").
  `pubspec`: ZIP için `archive` (zaten `image` paketinin bağımlılığı; doğrudan bağımlılık olarak eklenir — yazılımcı/siber tester onaylar).
- **Paylaşım (ortak yardımcı `dosyaPaylas(ad, bayt)`; şablon, yedek ve hata raporu aynı yolu kullanır):**
  - **iOS:** sistem paylaşım sayfası (Dosyalar'a Kaydet, AirDrop, Mail…). iPad için kaynak dikdörtgeni butonun konumu. Paket önerisi `share_plus`.
  - **Web:** tarayıcı indirmesi (`Blob` + `<a download>`); paylaşım sayfası yok.
- **Bekleme:** dosya hazırlanırken buton bekleme hâli "Hazırlanıyor" (4.6), geri oku etkin kalır. Hazırlama isolate'te.
- **Başarı:** iOS'ta paylaşım sayfası kendisi geri bildirimdir; kullanıcı kaydettiyse ya da paylaştıysa SnackBar "Yedek dosyası hazırlandı." Paylaşım iptal edilirse mesaj yok.
  Web'de indirme başladıktan sonra SnackBar "Yedek dosyası indirildi." Ekranda kalınır.
- **Hata:** SnackBar "Yedek dosyası hazırlanamadı. Lütfen tekrar deneyin."
- "Son yedek tarihi", otomatik/zamanlı yedek, yedek hatırlatıcısı **yok** (13.10).

### 13.8 Erişilebilirlik, 320 px / 2,0× yazı, klavye

- Dokunma alanları: Ayarlar satırları ≥ 72; tüm butonlar 48; hata öğesi ≥ 56; dışa aktarma sayı satırları ≥ 48 (salt metin, odak almaz).
- **320 px ve 2,0× yazı:** hiçbir metin kesilmez, yatay kaydırma yok. Dosya adı en çok 2 satır + `…` (orta kısaltma yok). Özet satırı ("40 eklenecek · 1 zaten var · 1 hatalı")
  serbestçe satır kırar. Dışa aktarmadaki "Pigmentler … 42" satırında yazı ≥ 1,5× ya da ekran < 360 px ise sayı adın altına iner (11.4 / 12.6 kuralı).
  Buton metinleri yazıyla yükselir, kesilmez.
- **Klavye (web):** Tab sırası görünüm sırası: İçe aktar başlangıçta geri → "Şablonu indir" → "Dosya seç"; ön izlemede geri → "Raporu kaydet" → "Başka dosya seç" → "Kayıtları ekle".
  Hata öğeleri salt metindir, odak almaz (okuyucu ok tuşlarıyla okur). Odak çerçevesi 2 px `primary`. Ekran açılınca odak platform varsayılanı (KARARLAR).
- **Durum değişimi duyurusu:** okuma bitince özet kartı **bir kez** `SemanticsService.announce` ile okunur: "Dosyalar okundu. <n> kayıt eklenecek, <m> satır hatalı."
  Sonuç durumunda "İçe aktarma tamamlandı." duyurulur. Başka canlı bölge yok.

| Öğe | Etiket / davranış |
| --- | --- |
| Ayarlar satırları | `ListTile` varsayılanı: "İçe aktar, CSV dosyasından kayıt ekleyin" / "Dışa aktar, Tüm kayıtların yedeğini alın", `button` |
| Dosya satırı | `MergeSemantics`: "<dosya adı>, <tür>, <n> satır" (ya da hata metni) |
| Özet kartı | Her tür `MergeSemantics`: "Pigmentler: 40 eklenecek, 1 zaten var, 1 hatalı" |
| Uyarı kartları | `container`, metin |
| "Hatalı satırlar (n)", "Seçilen dosyalar", "Özet", "Yedekte olacaklar" | `header: true` |
| Hata öğesi | `MergeSemantics`: "<dosya>, satır <n>, <sütun>: <neden>" |
| "Kayıtları ekle" bekleme | "Ekleniyor" |
| "Dışa aktar" bekleme | "Hazırlanıyor" |
| Sayı satırı (dışa aktar) | `MergeSemantics`: "Reçeteler, 212" |

### 13.9 Yeni metinler (`Metinler`)

**Yeniden kullanılanlar:** `ayarlar`, `bazMalzemeler`, `tekrarDene`, `yukleniyor`, 4.5 hata metinleri, renk ailesi / tip / durum / baz tipi adları (`…Adi`).

| Sabit | Metin |
| --- | --- |
| `iceAktar` | İçe aktar |
| `iceAktarAciklama` | CSV dosyasından kayıt ekleyin |
| `disaAktar` | Dışa aktar |
| `disaAktarAciklama` | Tüm kayıtların yedeğini alın |
| `iceAktarGiris` | Excel'de hazırladığınız CSV dosyalarından pigment ve reçete ekleyin. |
| `dosyalar` | Dosyalar |
| `dosyaPigmentler` | pigmentler.csv — Pigmentler |
| `dosyaReceteler` | receteler.csv — Reçeteler |
| `dosyaRecetePigmentleri` | recete_pigmentleri.csv — Reçetelerdeki pigmentler ve oranları (phr) |
| `dosyaSecimAciklama` | Birini, ikisini ya da üçünü birlikte seçebilirsiniz. Yedek ZIP dosyası da seçilebilir. |
| `sablonuIndir` | Şablonu indir |
| `sablonHazirlanamadi` | Şablon hazırlanamadı. Lütfen tekrar deneyin. |
| `bilmenizGerekenler` | Bilmeniz gerekenler |
| `iceAktarKuralKod` | Aynı kodlu kayıt uygulamada varsa değiştirilmez, atlanır. |
| `iceAktarKuralFoto` | Fotoğraflar dosyayla gelmez; reçete detayından eklenir. |
| `iceAktarKuralBaz` | Baz malzemeler uygulamada olmalı (Ayarlar > Baz malzemeler). |
| `dosyaSec` | Dosya seç |
| `baskaDosyaSec` | Başka dosya seç |
| `dosyalarOkunuyor` | Dosyalar okunuyor… |
| `dosyaOkunamadiBaslik` | Dosya okunamadı |
| `secilenDosyalar` | Seçilen dosyalar |
| `dosyaTurSatir(tur, n)` | <tür> · <n> satır |
| `turPigmentler` / `turBazMalzemeler` / `turReceteler` / `turRecetePigmentleri` | Pigmentler / Baz malzemeler / Reçeteler / Reçete pigmentleri |
| `ozet` | Özet |
| `eklenecek(n)` / `zatenVar(n)` / `atlanacak(n)` / `hatali(n)` | <n> eklenecek / <n> zaten var / <n> atlanacak / <n> hatalı (" · " ile birleşir) |
| `satirYok` | Satır yok |
| `eklenecekKayitYok` | Eklenecek yeni kayıt yok. |
| `cihazSutunlariOkunmadi(adlar)` | <adlar> sütunları okunmadı. Cihaz ölçümleri Faz 0'da yok. |
| `fotoSutunlariOkunmadi(adlar)` | <adlar> sütunları okunmadı. Foto L\*a\*b\* yalnız fotoğraftan hesaplanır. |
| `taninmayanSutunlar(adlar)` | Şu sütunlar tanınmadı ve okunmadı: <adlar>. |
| `yalnizKalemDosyasi` | Pigment satırları yalnız aynı anda eklenen reçetelere eklenir. receteler.csv dosyasını da seçin. |
| `hataliSatirlar(n)` | Hatalı satırlar (<n>) |
| `hataliSatirlarAciklama` | Bu satırlar eklenmez. Excel'de düzeltip aynı dosyayı yeniden seçebilirsiniz. |
| `dosyaSatir(dosya, n)` | <dosya> · Satır <n> |
| `sutunNeden(sutun, neden)` | <sütun>: <neden> |
| `dahaFazlaHata(n)` | ve <n> hata daha. Tamamı için raporu kaydedin. |
| `raporuKaydet` | Raporu kaydet |
| `kayitlariEkle` | Kayıtları ekle |
| `ekleniyor` | Ekleniyor |
| `kayitlarEklenemedi` | Kayıtlar eklenemedi. Hiçbir kayıt değiştirilmedi. Lütfen tekrar deneyin. |
| `iceAktarmaTamamlandi` | İçe aktarma tamamlandı |
| `eklendiOzeti(…)` | <A>, <B> ve <C> eklendi. (ör. "40 pigment, 205 reçete ve 630 reçete pigmenti eklendi.") |
| `eklenmeyenSatir(n)` | <n> satır eklenmedi (hatalı ya da zaten var). |
| `fotograflariDetaydanEkleyin` | Fotoğrafları reçete detayından ekleyebilirsiniz. |
| `recetelereGit` | Reçetelere git |
| `dosyalarOkunduDuyuru(n, m)` | Dosyalar okundu. <n> kayıt eklenecek, <m> satır hatalı. |
| `disaAktarGiris` | Kayıtlarınız yalnız bu cihazda (web'de bu tarayıcıda) saklanır. Düzenli olarak yedek alın. |
| `yedekteOlacaklar` | Yedekte olacaklar |
| `arsivdekilerDahil` | Arşivdekiler dahildir. |
| `fotograflarYedekteYokBaslik` / `fotograflarYedekteYokGovde` | Fotoğraflar yedeğe eklenmez. / Reçetelerin Foto L\*a\*b\* değerleri yazılır. |
| `yedekMusteriUyari` | Dosyada müşteri adları da bulunur; güvenli bir yerde saklayın. |
| `hazirlaniyor` | Hazırlanıyor |
| `yedekHazirlandi` / `yedekIndirildi` | Yedek dosyası hazırlandı. / Yedek dosyası indirildi. |
| `yedekHazirlanamadi` | Yedek dosyası hazırlanamadı. Lütfen tekrar deneyin. |
| (rapor başlık satırı) | dosya;satir;sutun;durum;neden — `durum` değerleri "Hatalı" / "Atlandı" |
| 13.4.1 ve 13.5.7 tablolarındaki bütün `dosya…` / `csv…` sabitleri | tablolardaki metinler |

İkonlar (Flutter `Icons`): İçe aktar satırı ve "Şablonu indir" `download_outlined`; Dışa aktar satırı, "Dışa aktar" ve "Raporu kaydet" `upload_outlined`;
"Dosya seç", "Başka dosya seç" ve dosya satırı `description_outlined`; uyarı kartları `info_outline`; sonuç `task_alt`; dosya hatası `error_outline`.

### 13.10 Kapsam dışı (K5'te yapılmaz)

- Var olan kaydı CSV ile güncelleme, "üzerine yaz" seçeneği, satır satır karar verme; içe aktarmayı geri alma (silme yok).
- Fotoğrafların (JPEG) içe/dışa aktarılması; fotoğrafsız reçeteye toplu fotoğraf eşleştirme.
- `cihaz_*` değerleri (Faz 1); `id` ve zaman damgalarının korunması.
- Excel (`.xlsx`) dosyası okuma/yazma; sütun eşleştirme ekranı (sütun adı şablondaki gibi olmalı).
- Otomatik / zamanlı yedek, "son yedek" hatırlatıcısı, buluta yedek (Supabase fazı).
- Ön izlemede satır düzeltme; hatalı satırları uygulamada düzenleme.
- Filtreli ya da tek reçete dışa aktarma; PDF/yazdırma.

## 14. Miktarla reçete girişi (K6)

Furkan'ın isteği (KARARLAR 2026-12-07, şema v5): reçeteyi üretimdeki gibi yazabilmek — "350 kg baz malzemeye 1,2 kg beyaz, 350 g mavi, 800 mg siyah".
Bu bölüm 9.5 (form), 9.6 (detay), 12.4 (önerili form) ve 13.5 (CSV) üzerine yazılır; çelişkide **bu bölüm geçerlidir**. Dart kodu yok.

**Değişmeyen ilke:** **phr kanonik değerdir.** Öneri motoru, Renk bul, ölçekleme ve CSV yine phr ile çalışır. Miktar ve birim yalnız "kullanıcının
nasıl yazdığı"dır; ekranda aynı biçimde geri gösterilmek için saklanır.

### 14.0 Temel kararlar (grafiker, 2026-12-07)

| # | Karar | Gerekçe |
| --- | --- | --- |
| 1 | **Mod anahtarı yok.** "Parti miktarı" doluysa kalemler miktar (g/kg/mg) ile, boşsa phr ile girilir. | Tek ana iş; kullanıcı "phr mı miktar mı" diye ayrı bir karar vermez — partiyi yazmak zaten kararın kendisi. Anahtar + alan iki kontrol olurdu, ikisi çelişebilirdi. |
| 2 | Parti alanı formda **"Pigmentler" bölümünün en üstünde**, kalemlerden hemen önce; birimi sabit **kg**. | Pigment girişinin biçimini o belirliyor; "Diğer bilgiler"in en altında kalırsa kullanıcı onu görmeden phr yazmaya başlar. Furkan bazı kg ile düşünüyor (350 kg). |
| 3 | Parti değeri **alan odaktan çıkınca (ya da klavyede "Bitti")** uygulanır, her tuşta değil. | "700" yazarken "7" ve "70" ara değerleriyle kartlar zıplamasın. Kaydet'e basılırsa önce uygulanır. |
| 4 | Parti **değişirse phr sabit kalır, miktarlar yeni partiye göre yeniden hesaplanır** ve bir kez SnackBar ile söylenir, **"Geri al"** ile. | Reçete = renk; renk phr'dedir. Partiyi değiştiren çoğunlukla "bu kez 700 kg yapacağım" der. Yanlışlıkla değiştirdiyse "Geri al" eski parti ve miktarları tek dokunuşla getirir (PM önerisine yalnız "Geri al" eklendi). |
| 5 | Miktarlar her zaman **phr'den** hesaplanır (bir önceki miktardan değil). Kullanıcının dokunmadığı hesaplanmış alan, ekranda yuvarlanmış görünse de **kesin phr'yi** taşır. | Arka arkaya parti değişikliklerinde yuvarlama birikmez; sil-geri al döngüsü değeri bozmaz. |
| 6 | Detaydaki "Baz malzeme miktarı" alanının birimi **g → kg** olur; kayıtlı parti varsa onunla **dolu** gelir. | Form ve detay aynı birimle konuşsun. Furkan detayı açınca yazdığı reçeteyi aynen görsün; farklı miktar yazarsa ölçeklenmiş hâli görür. |
| 7 | Gösterimde **gereksiz sıfır yok** ("12,5 g", "1,2 kg", "800 mg"); 9.6'daki "her zaman 2 ondalık (12,50 g)" kuralının yerine geçer. | Birimler karışık olduğu için sabit ondalık zaten hizalamıyor; Furkan'ın yazdığı biçimle aynı olsun. |
| 8 | CSV'de **miktar + birim + parti desteklenir** (isteğe bağlı sütunlar); phr ile yazılmış dosyalar aynen çalışır. | Furkan'ın 200+ eski reçetesi büyük olasılıkla gramla tutuluyor; elle phr'ye çevirtmek hem yük hem hata kaynağı. |

### 14.1 Veri (yazılımcı için, şema v5)

| Tablo.alan | Tür | Kural |
| --- | --- | --- |
| `recete.parti_miktari_kg` | REAL, NULL olabilir | NULL ya da 0 < x ≤ **10 000**; en çok 3 ondalık (1 g çözünürlük). CHECK ile |
| `recete_kalem.oran_phr` | REAL, NOT NULL (değişmez) | 0 < x ≤ 1000 (CHECK aynı). Miktarla girilen kalemde **yuvarlanmadan** saklanır: `phr = miktar_kg ÷ parti_kg × 100` |
| `recete_kalem.giris_miktari` | REAL, NULL olabilir | NULL ya da > 0; en çok 3 ondalık (girildiği birimde) |
| `recete_kalem.giris_birimi` | TEXT, NULL olabilir | NULL ya da `'g'`, `'kg'`, `'mg'`. CHECK: `giris_miktari` ve `giris_birimi` ikisi birlikte NULL ya da birlikte dolu |

- **Depo kuralı (CHECK değil, `ReceteDeposu` doğrular):** reçetede `parti_miktari_kg` doluysa **her** kalemde miktar + birim dolu; boşsa hiçbir kalemde dolu değil.
  Doluysa `|oran_phr − miktar_kg ÷ parti × 100|` göreli olarak ≤ 1e-9 değilse kayıt reddedilir (`MiktarTutarsizHatasi`; arayüz engellediği için beklenmez → `receteKaydedilemedi`).
- v4 → v5 göçü: iki alan eklenir, eski reçetelerde NULL kalır (davranış değişmez).
- Birim çarpanları: `mg = 0,000001 kg`, `g = 0,001 kg`, `kg = 1 kg`.
- **phr ≤ 1000'in miktardaki karşılığı:** `miktar_kg ≤ parti_kg × 10` (pigment, bazın en çok 10 katı).

**Uygun birim** (uygulama bir miktarı kendisi ürettiğinde — phr'den çevirme, CSV'de birimsiz satır, phr ile girilmiş reçetenin detayı):
gram cinsinden `g < 1` → **mg**; `1 ≤ g < 1000` → **g**; `g ≥ 1000` → **kg**.

### 14.2 Sayı gösterimi ve yuvarlama

| Değer | Gösterim | Örnek |
| --- | --- | --- |
| Kullanıcının yazdığı miktar (form alanı, detayda parti = kayıtlı parti) | Yazıldığı gibi, en kısa, virgüllü. Kayıtlı `giris_miktari` 3 ondalıkla tam ifade edilemiyorsa hesaplanmıştır: aşağıdaki hesaplanan miktar kuralıyla (mg 1, g 2, kg 3 ondalık) gösterilir; formda dokunulmazsa kesin phr korunur (UI-4) | "350 g", "1,2 kg", "800 mg"; "1166,67 g" |
| Hesaplanan miktar — **mg** | en çok 1 ondalık, gereksiz sıfırsız; 0 < x < 0,1 → **"< 0,1 mg"** | "812,5 mg", "8 mg" |
| Hesaplanan miktar — **g** | en çok 2 ondalık | "12,5 g", "349,99 g" |
| Hesaplanan miktar — **kg** | en çok 3 ondalık | "1,2 kg", "2,45 kg" |
| phr (miktardan hesaplanan) | en çok 4 ondalık, gereksiz sıfırsız; 0 < x < 0,0001 → **"< 0,0001 phr"** | "0,3429 phr", "0,1 phr" |
| phr (phr ile girilen) | girildiği gibi (en çok 3 ondalık, 9.5.3 değişmez) | "1,25 phr" |
| Parti / baz | kg, en çok 3 ondalık | "350 kg", "12,5 kg" |
| Toplam pigment | toplamın **uygun birimi**nde, yukarıdaki kurallarla | "1,562 kg" |
| Toplam karışım | kg, en çok 3 ondalık | "351,562 kg" |

- Yuvarlama yarımı yukarı (0,005 → 0,01). Toplamlar yuvarlanmamış değerlerin toplamı yuvarlanarak bulunur (9.6 ile aynı).
- **Ölçeklenen / hesaplanan miktarın birimi (B4, UI-6):** **uygun birim**, gösterimdeki yuvarlamadan **sonra** seçilir: yuvarlanmış değer < 1 g → mg, < 1000 g → g, değilse kg.
  Kalemin giriş birimi korunmaz (350 kg → 500 kg: 750 g → "1,071 kg", 800 mg → "1,14 g"); 999,996 g → "1 kg", 999,96 mg → "1 g", 9999,996 g → "10 kg".
- Binlik ayırıcı yok (karar 6, 9). `tabularFigures` sürer.

### 14.3 Reçete formu (9.5'in üzerine)

Yalnız "Pigmentler" bölümü değişir; başlık alanları ve "Diğer bilgiler" aynı.

**Partisiz (phr modu, bugünkü hâl + iki ek):**

```
│ Pigmentler                                │  titleMedium, header
│ phr: 100 kg baz malzemeye katılan          │  bodySmall onSurfaceVariant (phrAciklama)
│ pigmentin kg'ı.                            │
│ ↕ 12                                      │
│ [ Parti miktarı                   kg ]    │  YENİ — TextFormField
│   İsteğe bağlı. Girerseniz pigmentleri     │  helperText (2 satır olabilir)
│   g, kg veya mg ile yazarsınız.            │
│ ↕ 12                                      │
│ ┌ P003 · Ultramarin Mavi     [× Kaldır] ┐ │  KalemKarti (9.5.2, değişmez)
│ │ [ Oran                         phr ]   │ │
│ └────────────────────────────────────────┘ │
│ ↕ 12                                      │
│ [+ Pigment ekle]                          │
│ ↕ 12                                      │
│ Toplam: 3,75 phr · 2 pigment              │  9.5.2 ile aynı
```

**Partili (miktar modu):**

```
│ Pigmentler                                │
│ phr: 100 kg baz malzemeye katılan          │
│ pigmentin kg'ı.                            │
│ ↕ 12                                      │
│ [ Parti miktarı              350  kg ]    │
│   İsteğe bağlı. Girerseniz pigmentleri     │
│   g, kg veya mg ile yazarsınız.            │
│ ↕ 12                                      │
│ ┌ P011 · Titan Beyazı        [× Kaldır] ┐ │  KalemKarti — miktar hâli
│ │ [ Miktar          1,2 ] [ kg      ▾ ] │ │  TextFormField (Expanded) + birim seçici (104 px)
│ │   0,3429 phr                          │ │  helperText = hesaplanan phr
│ └────────────────────────────────────────┘ │
│ ↕ 8                                       │
│ ┌ P003 · Ultramarin Mavi     [× Kaldır] ┐ │
│ │ [ Miktar          350 ] [ g       ▾ ] │ │
│ │   0,1 phr                             │ │
│ └────────────────────────────────────────┘ │
│ ↕ 8                                       │
│ ┌ P001 · Karbon Siyahı       [× Kaldır] ┐ │
│ │ [ Miktar          800 ] [ mg      ▾ ] │ │
│ │   0,0002 phr                          │ │
│ └────────────────────────────────────────┘ │
│ ↕ 12                                      │
│ [+ Pigment ekle]                          │
│ ↕ 12                                      │
│ Toplam pigment: 1,551 kg · 0,4431 phr     │  bodyLarge
│ 3 pigment · Toplam karışım: 351,551 kg    │  bodyLarge onSurfaceVariant
```

#### 14.3.1 Parti miktarı alanı

| Özellik | Değer |
| --- | --- |
| Bileşen | `TextFormField`, tam genişlik, ≥ 52 px |
| `labelText` | "Parti miktarı" (`partiMiktari`) |
| `suffixText` | "kg" |
| `hintText` | "Örn. 350" (`partiMiktariOrnek`) |
| `helperText` | "İsteğe bağlı. Girerseniz pigmentleri g, kg veya mg ile yazarsınız." (`partiMiktariYardim`); en çok 2 satır, kesilmez |
| Klavye | `numberWithOptions(decimal: true)`, virgül/nokta ondalık, `TextInputAction.done` |
| Sınır | boş ya da 0 < x ≤ 10 000, en çok 3 ondalık |
| Uygulanma | odak çıkınca / "Bitti" / Kaydet'e basınca (karar 3) |
| Model alanı | `partiMiktariKg` |

- Yeni reçetede boş, otomatik odak yok (odak Kod'da kalır, 9.5).
- **Hata (yazdıkça, 9.5.3 zamanlamasıyla):** sayı değil → `partiGecersiz`; ≤ 0 → `miktarSifirdanBuyuk`; > 10 000 → `partiCokBuyuk`; > 3 ondalık → `oranOndalik`.
  Parti hatalıyken kartlar bir önceki geçerli hâlinde kalır (mod değişmez); Kaydet hatalı alana kaydırır.

#### 14.3.2 Parti uygulandığında kalemler

| Önceki → yeni | Kalemlere ne olur | Kullanıcıya |
| --- | --- | --- |
| boş → değer | Her kalem miktar hâline geçer: miktar = phr × parti ÷ 100, **uygun birim**de, 14.2'ye göre yuvarlanmış gösterim; kesin phr korunur (karar 5). Oranı boş/hatalı kalemin miktarı boş, birimi **g** | Mesaj yok (kartlar görünür biçimde değişir) |
| değer → başka değer | phr sabit; miktarlar yeni partiyle yeniden hesaplanır, birim uygun birim kuralıyla yeniden seçilir (14.2; < 1 g mg, < 1000 g g, değilse kg). Parti değiştikten sonra kalem eklenir ya da kaldırılırsa "Geri al" çubuğu kapanır. Kullanıcının o anda hatalı yazdığı miktar alanına dokunulmaz | SnackBar `partiDegisti(kg)` "Miktarlar <kg> kg'a göre yeniden hesaplandı. Oranlar (phr) değişmedi." + "Geri al" |
| değer → boş | Kalemler phr hâline döner: oran alanında phr en çok 3 ondalıkla görünür (3 ondalıkta 0'a düşen çok küçük değer 4 anlamlı basamakla, ör. "0,0002286"); dokunulmadıkça kesin phr korunur. "En çok 3 ondalık" doğrulaması yalnız kullanıcının yazdığı metne uygulanır | SnackBar `partiSilindi` "Parti miktarı silindi. Pigmentler phr ile gösteriliyor." + "Geri al" |

- "Geri al": partiyi ve bütün kalem alanlarını (metin + birim) bir önceki hâline getirir. SnackBar süresi 7.7 ile aynı.
- Düzenlemede kayıtlı parti varsa form partili açılır; kalemler **kayıtlı miktar + birim** ile (yeniden hesaplanmaz).

#### 14.3.3 Kalem kartı — miktar hâli

```
┌────────────────────────────────────────┐
│ P011 · Titan Beyazı          [× Kaldır] │  9.5.2 ile aynı
│ Stokta yok                              │  (yalnız gerekirse)
│ ↕ 8                                     │
│ [ Miktar                1,2 ] [ kg ▾ ]  │  Row: Expanded(TextFormField) · 8 · SizedBox(104, DropdownButtonFormField)
│   0,3429 phr                            │  helperText
└────────────────────────────────────────┘
```

- **Miktar alanı:** `labelText` "Miktar" (`miktar`), `suffixText` yok (birim yandaki seçicide), `numberWithOptions(decimal: true)`, virgül/nokta; ≥ 52 px.
- **Birim seçici:** `DropdownButtonFormField<MiktarBirimi>`, genişlik 104, ≥ 52 px (miktar alanıyla aynı yükseklik), `labelText` "Birim" (`birim`).
  Öğeler sırayla **g · kg · mg** (en sık kullanılan önde), her biri ≥ 48 px. `SegmentedButton` değil: 320 px'te miktar alanını 90 px'e düşürürdü.
- **Yeni kalemin birimi:** bu formda en son seçilen birim; hiç seçilmediyse **g**. Pigment eklenince miktar alanı boş ve odaklı (9.5.2 gibi).
- **Birim değişince** yazılı sayı **aynı kalır**, phr yeniden hesaplanır (kullanıcı "350"yi g yerine kg seçtiyse kastettiği 350 kg'dır; çevirmek yanlış olur).
- **`helperText` (canlı, her tuşta):**
  - geçerli miktar → "<phr> phr" (14.2) — Furkan'ın "phr nedir" sorusunun pratik cevabı: yazdığının karşılığını görür;
  - uyarı varsa (aşağıda) → "<phr> phr · <uyarı>";
  - boş/hatalı → helper yok (hata `errorText`'te).
- **Yumuşak uyarılar** (kaydı engellemez; asıl amaç **birim hatasını** yakalamak — "350"yi g yerine kg seçmek gibi):

| Koşul | Uyarı (helperText sonuna) | Sabit |
| --- | --- | --- |
| phr > 20 (pigment bazın %20'sinden fazla) | Çok fazla görünüyor; birimi kontrol edin. | `miktarCokFazlaUyari` |
| 0 < phr < 0,0001 (350 kg partide 35 mg'dan az) | Çok az görünüyor; birimi kontrol edin. | `miktarCokAzUyari` |

  Uyarılar renksiz (`onSurfaceVariant`); hata rengi yalnız gerçek hatada.

- **Hatalar (`errorText`, 9.5.3 zamanlaması):**

| Koşul | Mesaj | Sabit |
| --- | --- | --- |
| Boş | Lütfen miktarı girin. | `miktarBos` |
| Sayı değil | Geçerli bir miktar girin. Örn. 350 | `kalemMiktarGecersiz` |
| ≤ 0 | Miktar sıfırdan büyük olmalı. | `miktarSifirdanBuyuk` (var) |
| > 3 ondalık | En çok 3 ondalık basamak girin. | `oranOndalik` (var) |
| phr > 1000 (miktar_kg > parti × 10) | Bu miktar parti için çok fazla. En çok <parti × 10> kg olabilir. | `miktarPartiIcinFazla(ustKg)` |

#### 14.3.4 Toplam satırı (miktar hâli)

- İki satır, kalem varsa, "Pigment ekle"nin altında:
  1. `bodyLarge`: "Toplam pigment: <toplam miktar> · <toplam phr> phr" (`formToplamMiktar`)
  2. `bodyLarge` `onSurfaceVariant`: "<n> pigment · Toplam karışım: <parti + toplam pigment> kg" (`formToplamKarisim`)
- Geçerli kalemler toplanır, boş/hatalı 0 sayılır (9.5.2 gibi). `liveRegion` yok.
- Partisizken 9.5.2'deki tek satır ("Toplam: 3,75 phr · 2 pigment") aynen kalır.

#### 14.3.5 Kaydetme

- Parti doluysa her kalem: `giris_miktari` = yazılan sayı (ya da dokunulmamış hesaplanmış alanda gösterilen yuvarlanmış sayı), `giris_birimi`,
  `oran_phr` = **yazılan miktardan** hesaplanan kesin değer; dokunulmamış hesaplanmış alanda kesin phr korunur ve miktar ondan yeniden türetilir
  (depo tutarlılık kuralı 14.1 sağlansın diye yazılımcı `miktar`'ı kesin phr'den hesaplar, gösterim yuvarlaması yalnız ekrandadır).
- Parti boşsa kalemlerde miktar/birim NULL (bugünkü kayıt).
- "Kaydedilmemiş değişiklik" parti, miktar ve birim değişikliklerini de kapsar.

### 14.4 Reçete detay (9.6'nın üzerine)

```
│ Pigmentler                                │  titleMedium, header
│ phr: 100 kg baz malzemeye katılan          │  bodySmall onSurfaceVariant (phrAciklama)
│ pigmentin kg'ı.                            │
│ ↕ 8                                       │
│ [ Baz malzeme miktarı        350  kg ]    │  kayıtlı parti ile dolu
│   Kayıtlı parti 350 kg. Başka miktar       │  helperText
│   yazarsanız miktarlar ölçeklenir.         │
│ ↕ 8                                       │
│ P011 · Titan Beyazı           1,2 kg      │  girilen birimle
│                               0,3429 phr  │
│ ─────────────────────────────────────── │
│ P003 · Ultramarin Mavi        350 g       │
│                               0,1 phr     │
│ ─────────────────────────────────────── │
│ P001 · Karbon Siyahı          800 mg      │
│                               0,0002 phr  │
│ ─────────────────────────────────────── │
│ Toplam pigment (3)            1,551 kg    │  titleSmall
│                               0,4431 phr  │
│ Toplam karışım              351,551 kg    │
```

- **Alan birimi kg** (karar 6): `suffixText` "kg", `hintText` "Örn. 350" (`partiMiktariOrnek`), sınır 0 < x ≤ 10 000, en çok 3 ondalık.
  Hatalar: `partiGecersiz`, `miktarSifirdanBuyuk`, `partiCokBuyuk`, `oranOndalik`; hatalıyken miktar sütunu gizlenir (9.6 gibi). `miktarGecersiz` / `miktarCokBuyuk` (g'li eski metinler) kalkar.
- **Kayıtlı parti varsa:** alan açılışta partiyle dolu; `helperText` `detayPartiYardim(kg)` "Kayıtlı parti <kg> kg. Başka miktar yazarsanız miktarlar ölçeklenir."
  - Alan = parti → kalemler **kayıtlı miktar + birim**, yazıldığı gibi ("350 g").
  - Alan ≠ parti → miktar = phr × alan ÷ 100, kalemin kendi biriminde, 14.2 kuralları ve birim geçişiyle.
  - Alan boşaltılırsa yalnız phr gösterilir (9.6'nın miktarsız hâli). Alan **kaydedilmez** (9 karar 5 sürer): sayfadan çıkınca parti değerine döner.
- **Partisiz reçete:** alan boş, `helperText` `bazMiktariYardim` (değişir) "Pigment miktarlarını görmek için girin."; girilince her kalem **uygun birim**de.
- **Kalem satırı:** sağ sütun üstte `titleSmall` miktar, altta `bodySmall` "<phr> phr" (9.6 düzeni; yalnız biçim 14.2'ye göre). "< 0,1 mg" ve "< 0,0001 phr" yazımları geçerli.
- **Toplam pigment:** toplam miktar uygun birimde + toplam phr. **Toplam karışım:** "<alan + toplam pigment> kg".

### 14.5 Önerili form (12.4'ün üzerine) ve öneri ekranı (12.3)

- Öneri ekranı (12.3) değişmez: öneri phr verir; ekrana parti alanı **eklenmez** (tek iş: öneriyi değerlendirmek). Yalnız "Önerilen pigmentler" başlığının altına
  `phrAciklama` satırı eklenir (bodySmall onSurfaceVariant, 4 px).
- Önerili formda parti alanı **boş** gelir → kalemler phr hâlinde (12.4'teki gibi, 3 ondalık).
  Kullanıcı parti yazıp alandan çıkarsa 14.3.2 "boş → değer" satırı uygulanır: miktarlar önerilen phr'den, uygun birimde hesaplanır; kesin (3 ondalıklı) phr korunur.
- Kaydedilmemiş değişiklik: parti yazmak değişikliktir (12.4'teki "dokunmadan geri" kuralı aynen).

### 14.6 CSV (13.5'in üzerine)

**`receteler.csv` — yeni isteğe bağlı sütun:**

| Sütun | Zorunlu | Biçim | Boşsa |
| --- | --- | --- | --- |
| `parti_miktari_kg` | Hayır | 0 < x ≤ 10 000, en çok 3 ondalık | yok (phr ile reçete) |

**`recete_pigmentleri.csv` — yeni isteğe bağlı sütunlar, `oran_phr` koşullu zorunlu olur:**

| Sütun | Zorunlu | Biçim | Boşsa |
| --- | --- | --- | --- |
| `oran_phr` | Reçetede parti **yoksa** evet; varsa hayır | 0 < x ≤ 1000; partili ve partisiz reçetede en çok **10** ondalık (B1: parti silinip kaydedilen kesin phr de geri yüklenir; formdaki 3 ondalık yalnız kullanıcının yazdığı metin içindir) | partisizde hata |
| `miktar` | Hayır (yalnız partili reçetede) | > 0, en çok 3 ondalık | — |
| `birim` | `miktar` doluysa evet | `g`, `kg`, `mg` (büyük/küçük harf duyarsız; `gr`, `gram`, `kilogram`, `miligram` da kabul) | — |

**Okuma kuralları (satır başına):**

1. Reçetede parti **var**, `miktar` + `birim` dolu → phr = miktar_kg ÷ parti × 100; `oran_phr` doluysa **yok sayılır** (dışa aktarılmış dosya tutarlıdır; düzeltilen değer miktardır).
2. Reçetede parti **var**, `miktar` boş, `oran_phr` dolu → miktar phr'den **uygun birim**de hesaplanır (eski phr listesine yalnız parti eklemek yeter).
3. Reçetede parti **yok** → `oran_phr` zorunlu; `miktar` ya da `birim` doluysa hata `csvPartiYok`.
4. Ne `oran_phr` ne `miktar` → hata `csvOranYaDaMiktar` (sütun `oran_phr`).

- **Dosya türü tanıma** (13.5.1 tablosu değişir): reçete pigmentleri = `recete_kod` + `pigment_kod` + (`oran_phr` **ya da** `miktar`). Gramla tutulmuş dosyada `oran_phr` sütunu hiç olmayabilir.
- **Dışa aktarma:** `parti_miktari_kg` (doluysa); her kalemde `oran_phr` **her zaman** — üssüz, en çok 10 ondalık, gereksiz sıfırsız (B3); 10 ondalıkta 0'a düşen çok küçük phr "0" değil "0,0000000001" yazılır (0 phr asla yazılmaz).
  `miktar` + `birim` kayıtlıysa, en çok 3 ondalıkla; miktar 3 ondalıkta 0'a yuvarlanıyorsa ikisi de boş kalır, geri yüklemede phr'den hesaplanır (kural 2). Sütun sırası: `recete_kod; pigment_kod; oran_phr; miktar; birim`.
- **Şablon:** `receteler.csv` başlığına `parti_miktari_kg`, `recete_pigmentleri.csv` başlığına `miktar; birim` eklenir. `OKU-BENI.txt`'e kısa paragraf:
  "Pigmentleri gramla yazmak için receteler.csv'de parti_miktari_kg (ör. 350) girin; recete_pigmentleri.csv'de miktar (ör. 350) ve birim (g, kg ya da mg) yazın.
  Parti yoksa oran_phr kullanılır. phr: 100 kg baz malzemeye katılan pigmentin kg'ı. İkisi birden yazılırsa miktar geçerlidir."
- **Yeni satır hataları** (13.5.7 tablosuna eklenir):

| Durum | Neden metni | Sabit |
| --- | --- | --- |
| Miktar var, birim boş | Birim boş olamaz. g, kg ya da mg yazın. | `csvBirimBos` |
| Birim tanınmadı | `csvGecersizDeger(d, "g, kg, mg")` (var) | — |
| Birim var, miktar boş | Boş olamaz. | `csvBos` (var, sütun `miktar`) |
| Partisiz reçetede miktar | Miktar için receteler.csv'de bu reçetenin parti_miktari_kg değeri gerekir. Ya parti girin ya da oran_phr kullanın. | `csvPartiYok` |
| Ne oran ne miktar | oran_phr ya da miktar ve birim girin. | `csvOranYaDaMiktar` |
| phr > 1000 (miktardan) | Bu miktar parti için çok fazla. En çok <parti × 10> kg olabilir. | `csvMiktarPartiIcinFazla(ustKg)` |
| `miktar` / `parti_miktari_kg` sayı değil, ≤ 0, fazla ondalık, aralık dışı | Var olan `csvSayiDegil` (örnek: `miktar` 350 · `parti_miktari_kg` 350), `csvSifirdanBuyuk`, `csvOndalikSayisi(3)`, `csvAralik(0, 10000)` | — |

- Reçete satırının `parti_miktari_kg`'si hatalıysa reçete eklenmez; kalemleri `csvReceteHatali(n)` alır (13.5.7 akışı). Yumuşak uyarılar (14.3.3) CSV'de **yoktur**.

### 14.7 Erişilebilirlik, 320 px / 2,0× yazı, klavye

- Dokunma: parti alanı ve miktar alanı ≥ 52; birim seçici ≥ 52 (açılan öğeler ≥ 48); "Geri al" SnackBar eylemi ≥ 48.
- **320 px veya yazı ≥ 1,5×:** kalem kartında birim seçici miktar alanının **altına** iner (sola yaslı, genişlik 120, 8 px boşluk); helper metni (phr + uyarı) serbestçe satır kırar.
  Toplam satırları serbestçe akar, kesilmez. Detayda 12.6 / 11.4'teki kural: ekran < 360 px ya da yazı ≥ 1,5× ise miktar ve phr adın altına tek satır iner ("350 g · 0,1 phr").
  `phrAciklama`, formdaki parti yardım metni ve detaydaki baz alanı yardım metni **satır sınırı olmadan** kırılır, hiçbir genişlik/yazı boyunda kesilmez (UI-5; yardım `helper` widget'ıyla verilir).
- **Klavye (web):** kart içinde Tab sırası: Kaldır → Miktar → Birim. Parti alanında Enter = "Bitti" = uygula. Birim seçici ok tuşları + Enter.
- **iOS ondalık klavye ("Bitti" yok, UI-3):** formdaki parti alanının ve detaydaki baz alanının dışına dokunmak odağı kaldırır (`onTapOutside`); parti böylece uygulanır.
- Detay baz alanı en çok 15 karakter (G-704).
- `tabularFigures`: helper phr, detay miktar/phr sütunu, toplamlar.

| Öğe | Etiket / davranış |
| --- | --- |
| `phrAciklama` | Düz metin; başlıktan hemen sonra okunur |
| Parti alanı | "Parti miktarı, kilogram, <değer / boş>"; helper okunur |
| Baz alanı (detay) | "Baz malzeme miktarı, kilogram, <değer / boş>" (UI-8); helper okunur |
| Miktar alanı | "Miktar, <birim adı>" ("Miktar, gram"); helper "0,3429 phr" ve uyarı okunur |
| Birim seçici | "Birim, <gram / kilogram / miligram>"; öğeler tam adla okunur ("gram"), görünen "g" |
| Kalem satırı (detay) | `MergeSemantics`: "<kod> <ad>, 350 gram, 0,1 phr" ("< 0,1 mg" → "0,1 miligramdan az"; "< 0,0001 phr" → "0,0001 phr'den az") |
| Toplam (detay) | "Toplam pigment, <n> pigment, <miktar birim adıyla>, <phr> phr"; "Toplam karışım, <x> kilogram" |
| Toplam (form) | İki satır ayrı okunur; `liveRegion` yok |
| SnackBar'lar | Varsayılan duyuru; "Geri al" eylemi okunur |

### 14.8 Yeni / değişen metinler (`Metinler`)

| Sabit | Metin |
| --- | --- |
| `phrAciklama` | phr: 100 kg baz malzemeye katılan pigmentin kg'ı. |
| `partiMiktari` | Parti miktarı |
| `partiMiktariOrnek` | Örn. 350 |
| `partiMiktariYardim` | İsteğe bağlı. Girerseniz pigmentleri g, kg veya mg ile yazarsınız. |
| `partiGecersiz` | Geçerli bir miktar girin. Örn. 350 |
| `partiCokBuyuk` | Parti en çok 10000 kg olabilir. |
| `partiDegisti(kg)` | Miktarlar <kg> kg'a göre yeniden hesaplandı. Oranlar (phr) değişmedi. |
| `partiSilindi` | Parti miktarı silindi. Pigmentler phr ile gösteriliyor. |
| `miktar` | Miktar |
| `birim` | Birim |
| `birimKisa(b)` / `birimAdi(b)` | g · kg · mg / gram · kilogram · miligram |
| `miktarBos` | Lütfen miktarı girin. |
| `kalemMiktarGecersiz` | Geçerli bir miktar girin. Örn. 350 |
| `miktarPartiIcinFazla(ustKg)` | Bu miktar parti için çok fazla. En çok <ustKg> kg olabilir. |
| `miktarCokFazlaUyari` | Çok fazla görünüyor; birimi kontrol edin. |
| `miktarCokAzUyari` | Çok az görünüyor; birimi kontrol edin. |
| `formToplamMiktar(miktar, phr)` | Toplam pigment: <miktar> · <phr> phr |
| `formToplamKarisim(n, kg)` | <n> pigment · Toplam karışım: <kg> kg |
| `detayPartiYardim(kg)` | Kayıtlı parti <kg> kg. Başka miktar yazarsanız miktarlar ölçeklenir. |
| `bazMiktariYardim` (değişir) | Pigment miktarlarını görmek için girin. |
| `bazMiktariOrnek` (değişir) | Örn. 350 |
| `mgAz` / `mgAzEtiketi` | < 0,1 mg / 0,1 miligramdan az |
| `phrAz` / `phrAzEtiketi` | < 0,0001 phr / 0,0001 phr'den az |
| `csvBirimBos` | Birim boş olamaz. g, kg ya da mg yazın. |
| `csvPartiYok` | Miktar için receteler.csv'de bu reçetenin parti_miktari_kg değeri gerekir. Ya parti girin ya da oran_phr kullanın. |
| `csvOranYaDaMiktar` | oran_phr ya da miktar ve birim girin. |
| `csvMiktarPartiIcinFazla(ustKg)` | Bu miktar parti için çok fazla. En çok <ustKg> kg olabilir. |

**Kalkanlar:** `miktarGecersiz` ("… Örn. 1000"), `miktarCokBuyuk` ("… 1000000 g …"), `gramAz` / `gramAzEtiketi` ("< 0,01 g") — yerlerini `partiGecersiz`, `partiCokBuyuk`, `mgAz` alır.
`gram` ("g") sabiti `birimKisa(g)` ile değişir. `<ustKg>` 14.2 kg kuralıyla yazılır ("3500").

İkon yok (yeni bileşenler metinli alanlardır).

### 14.9 Kapsam dışı (K6'da yapılmaz)

- Parti miktarının baz malzemeye ya da kullanıcıya göre hatırlanması / varsayılan parti; ton, lb, oz gibi birimler.
- Bazın "toplam karışım"a göre yazılması (parti her zaman **baz malzeme** miktarıdır, pigmentler hariç).
- Miktarla girilmiş reçetede "phr ile düzenle" anahtarı (partiyi silmek bunu yapar).
- Terazi bağlantısı, tartım listesi yazdırma.

## 15. Bulut: giriş, yetki ve bağlantı (K8)

Veriler merkezi veritabanında (Supabase, KARARLAR 2026-12-07). İnternet şarttır; çevrimdışı çalışma yoktur.
İki rol: **yönetici** (Furkan; her şeyi ekler, düzenler, arşivler, içe/dışa aktarır) ve **izleyici** (çalışanlar; yalnız görür).
Hesapları Furkan Supabase panelinden açar; uygulamada "Kayıt ol" yoktur. Bölüm 4'teki bileşenler (`BosDurum`, `HataDurumu`, `Yukleniyor`,
SnackBar, `KaydetCubugu`) aynen kullanılır; yeni renk, yeni ikon ailesi, animasyon yok.

**Temel kararlar (grafiker, 2026-12-07; KARARLAR'a yazılmak üzere):**

1. **"Parolamı unuttum" yok.** Parolayı Furkan panelden sıfırlar; giriş hatasında bu yazılır. Gerekçe: e-postayla sıfırlama
   e-posta şablonu, yönlendirme adresi ve ikinci bir ekran ister; kullanıcı sayısı birkaç kişi, yöneticisi aynı yerde.
2. **Oturum açık kalır** (oturum yenilenir; süre dolarsa giriş ekranına sessizce dönülür). Çıkış ve "kim olarak girildi" **Ayarlar**'dadır;
   izleyici de Ayarlar'ı görür (içinde yalnız hesap bölümü).
3. **İzleyicide değiştiren her düğme gizlenir** (devre dışı bırakılmaz). Gerekçe: gri düğme "neden basamıyorum" sorusu doğurur,
   izleyici için ekranı kalabalıklaştırır. Değiştirme yollarına (form adresleri) izleyici doğrudan adresle girerse yönlendirici okuma sayfasına çevirir.
4. **Renk bul ve Reçete öner izleyiciye açık** (okuma işi); öneride "Reçete olarak kaydet" yok.
5. **Bağlantı hatası:** veri hiç yoksa tam ekran `HataDurumu`; veri ekrandayken kopma olursa ekran kalır, yalnız SnackBar.
   Sürekli şerit (banner) **yok** (internet şartı zaten bilinir; ekranı daraltmaz).
6. **Kaydetme başarısızsa form kapanmaz, yazılan hiçbir şey silinmez**; kullanıcı aynı "Kaydet"e tekrar basar.
7. **Çakışmada son yazan kazanmaz:** kayıt başkası tarafından değiştirildiyse kaydetme reddedilir, form açık kalır, kullanıcı karar verir.
8. **Yerelden taşıma uygulama içinde "Buluta taşı" ile** (KARARLAR 2026-12-07; önceki "yalnız ZIP" yolunu değiştirir): yöneticiye
   Reçeteler'de kart → önce zorunlu ZIP yedeği → taşıma, ilerleme, sonuç (15.6). Fotoğraflar da taşınır.

### 15.1 Giriş ekranı

Yol `/giris` (kök gezgin, alt menü yok, AppBar yok). Oturum yoksa her yol buraya yönlenir; girişten sonra istenen yola, yoksa `/receteler`'e gidilir.

```
┌──────────────────────────────────────────┐
│ ↕ 48                                      │
│              [uygulama simgesi 72 px]     │  assets/ikon, Semantics dışı (excludeSemantics)
│ ↕ 16                                      │
│              Renk Reçetesi                │  headlineSmall, ortalı, header
│ ↕ 8                                       │
│   Furkan'ın verdiği hesapla giriş yapın.  │  bodyLarge onSurfaceVariant, ortalı
│ ↕ 32                                      │
│ [ E-posta                             ]   │  TextField
│ ↕ 16                                      │
│ [ Parola                   (👁 Göster) ]   │  TextField + suffix TextButton
│ ↕ 8                                       │
│ (hata kartı — yalnız hata varsa)          │
│ ↕ 24                                      │
│ [            Giriş yap                 ]  │  FilledButton, tam genişlik, 48
│ ↕ 16                                      │
│ Parolanızı unuttuysanız Furkan'dan        │  bodySmall onSurfaceVariant, ortalı
│ sıfırlamasını isteyin.                    │
└──────────────────────────────────────────┘
```

- Gövde `IcerikAlani` içinde, en çok **400 px** genişlik, yatay ortalı, kenar 16; `SingleChildScrollView` (klavye açıkken kayar). `SafeArea`.
- **E-posta:** etiket "E-posta"; `keyboardType: emailAddress`, `textInputAction: next`, `autofillHints: [AutofillHints.email]`
  (iOS'ta "username" olarak da tanınır), `autocorrect: false`, `enableSuggestions: false`, `textCapitalization: none`, baştaki/sondaki boşluk kırpılır.
- **Parola:** etiket "Parola"; `obscureText`, `textInputAction: done` (Bitti → "Giriş yap"), `autofillHints: [AutofillHints.password]`.
  Sağda `TextButton.icon` (ikon + metin, 48 yükseklik): gizliyken `Icons.visibility_outlined` "Göster", açıkken `Icons.visibility_off_outlined` "Gizle".
  Ekran okuyucu: "Parolayı göster" / "Parolayı gizle".
- İki alan `AutofillGroup` içinde; başarılı girişte `TextInput.finishAutofillContext()` (iOS anahtar zinciri / tarayıcı "parolayı kaydet" önerir).
  Web'de alanlar gerçek `<form>` gibi davranır: Enter "Giriş yap"ı tetikler.
- **Doğrulama yalnız "Giriş yap"a basınca** (yazarken hata yok): boş e-posta → alan hatası "E-posta adresinizi yazın.";
  `@` yoksa "Geçerli bir e-posta adresi yazın."; boş parola → "Parolanızı yazın." İlk hatalı alana odak.
- **Basınca:** düğme pasif, metni yerine bekleme göstergesi (4.6); alanlar kilitlenmez ama düğme tekrar basılamaz.
- **Hata kartı** (alanların altında; `Card` `errorContainer` zemin, `onErrorContainer` metin, `error_outline` 24 px, iç boşluk 16, `liveRegion: true`):

| Durum | Metin |
| --- | --- |
| E-posta ya da parola yanlış | "E-posta ya da parola yanlış. Parolanızı unuttuysanız Furkan'dan sıfırlamasını isteyin." |
| İnternet yok / sunucuya ulaşılamıyor | "İnternet bağlantısı yok. Bağlantınızı kontrol edip tekrar deneyin." |
| Hesap kapatılmış / rolü yok | "Bu hesapla giriş yapılamıyor. Furkan'a başvurun." |
| Çok fazla deneme | "Çok fazla deneme yapıldı. Birkaç dakika sonra tekrar deneyin." |
| Diğer sunucu hatası | "Giriş yapılamadı. Lütfen biraz sonra tekrar deneyin." |

- Yanlış bilgide parola alanı **temizlenmez** (göster ile kontrol edilebilsin), e-posta korunur. Kart, alanlardan biri değişince kaybolur.
- "Kayıt ol" ve "Parolamı unuttum" bağlantısı **yok** (karar 1).
- Erişilebilirlik: odak sırası e-posta → parola → Göster → Giriş yap; ekran açılınca e-postaya otomatik odak **yok** (iOS'ta klavye ekranı kapatmasın,
  ekran okuyucu başlığı önce okusun). 2,0× yazıda simge 48 px'e iner, her şey kayar, hiçbir metin kesilmez.

### 15.2 Oturum: kim, çıkış

- Oturum cihazda/tarayıcıda açık kalır; uygulama her açılışta doğrudan Reçeteler'e gelir. Açılışta oturum denetlenirken `Yukleniyor` (metinsiz değil: "Yükleniyor…").
- Süresi dolmuş/iptal edilmiş oturum: giriş ekranına dönülür, e-posta dolu gelir, hata kartı yerine bilgi satırı
  (`bodyLarge` `onSurfaceVariant`): "Oturumunuz sona erdi. Lütfen tekrar giriş yapın."
- **Ayarlar**'ın en altına (yöneticide 13.1'deki satırlardan sonra, 24 px boşluk) **Hesap** bölümü:

```
│ ↕ 24                                      │
│ Hesap                                     │  titleSmall onSurfaceVariant, header
│ ┌────────────────────────────────────────┐ │
│ │ 👤  furkan@ornek.com                    │ │  ListTile ≥ 72, dokunulmaz
│ │     Yönetici                            │ │  ya da "İzleyici (yalnız görüntüleme)"
│ └────────────────────────────────────────┘ │
│ ↕ 16                                      │
│ [⇥ Çıkış yap]                              │  OutlinedButton.icon, sola hizalı, kenar 16
```

- `leading` `Icons.account_circle_outlined` 24 px; başlık e-posta (`titleMedium`, uzunsa `…`, tam metin ekran okuyucuya);
  alt yazı "Yönetici" / "İzleyici (yalnız görüntüleme)" (`bodySmall`).
- "Çıkış yap": `Icons.logout`, `OutlinedButton` (yıkıcı değil, kırmızı değil). Onay diyaloğu:
  başlık "Çıkış yapılsın mı?", metin "Tekrar girmek için e-posta ve parolanız gerekir.", düğmeler "Vazgeç" (`TextButton`) / "Çıkış yap" (`FilledButton`).
  Çıkışta giriş ekranına `go`; bellekteki veri atılır.
- İzleyicide de Reçeteler AppBar'ındaki "Ayarlar" düğmesi (8.1) görünür; Ayarlar'da yalnız **Hesap** bölümü vardır.
  "Hesap" başlığı izleyicide de durur (boş liste görünmesin).

### 15.3 İzleyici görünümü

Kural: **değiştiren her şey gizlenir**, okuma işi aynen kalır. Gizlenen düğmenin yeri boş kalmaz, yerleşim kendiliğinden toplanır.

| Ekran | İzleyicide gizlenen | İzleyicide değişen |
| --- | --- | --- |
| Reçeteler (5.2, 9.3) | FAB "Yeni reçete", "Arşiv" bağlantısı | — |
| Reçete detay (9.6, 10.1, 14.4) | "Düzenle", "Arşivle"/"Arşivden çıkar", "Fotoğraf ekle" | Baz miktarı alanı (gram hesabı) **kalır**: kaydetmez, okuma işidir |
| Fotoğraf detay (10.7) | "Ana fotoğraf yap", "Kaldır" | — |
| Pigmentler (7.1, 7.2) | FAB "Yeni pigment", "Arşiv" bağlantısı, stok **anahtarı** | Anahtarın yerinde yalnız metin "Stokta" / "Yok" (`labelMedium`); satır dokunulmaz, `chevron` yok |
| Renk bul (11) | — | Tamamen açık |
| Reçete önerisi (12.3) | "Reçete olarak kaydet" | Öneri görülür, ölçeklenir |
| Ayarlar (8.2, 13.1) | "Baz malzemeler", "İçe aktar", "Dışa aktar" | Yalnız Hesap bölümü (15.2) |

- **Dışa aktar da gizli:** tüm arşivi tek dosyada dışarı almak yönetici işidir (veri şirket dışına çıkmasın).
- Arşivdeki kayıtlar izleyiciye gösterilmez (arşiv yönetim işidir; listeler zaten yalnız etkin kayıtları gösterir).
- Form ve yönetim yolları (`/receteler/yeni`, `…/:id/duzenle`, `/pigmentler/…`, `/ayarlar/baz-malzemeler…`, `/ayarlar/ice-aktar`, `/ayarlar/disa-aktar`, arşiv yolları)
  izleyici için yönlendiricide engellenir: reçete formu → reçete detayına, diğerleri → üst listeye/Ayarlar'a `go`. SnackBar gösterilmez.
- Gizleme yalnız görünüştür; asıl yetki veritabanı kuralındadır (RLS). Yine de izleyici bir yazma hatası alırsa SnackBar: "Bu işlem için yetkiniz yok."
- **İzleyicinin boş durumları** (ekleme çağrısı yok, düğme yok):

| Ekran | Başlık | Açıklama |
| --- | --- | --- |
| Reçeteler | Henüz reçete yok | Reçeteler eklendiğinde burada listelenecek. |
| Pigmentler | Henüz pigment yok | Pigmentler eklendiğinde burada listelenecek. |
| Reçete detay, fotoğraf yok | (Fotoğraflar şeridi hiç gösterilmez) | — |

Yöneticinin boş durum metinleri değişmez (5.3, 7, 9).

### 15.4 Yükleniyor, bağlantı yok, sunucu hatası

| Durum | Gösterim | Metin |
| --- | --- | --- |
| İlk yükleme (veri yok) | Tam ekran `Yukleniyor` (300 ms'den kısaysa hiçbir şey) | "Yükleniyor…" |
| İlk yükleme, internet yok | Tam ekran `HataDurumu`, ikon `wifi_off` (48, `error`) | Başlık "İnternet bağlantısı yok" · Açıklama "Kayıtlar sunucuda. Bağlantınızı kontrol edip tekrar deneyin." · "Tekrar dene" |
| İlk yükleme, sunucu hatası / zaman aşımı | Tam ekran `HataDurumu` (4.5) | Başlık "Bir sorun oluştu" · "Sunucuya ulaşılamadı. Lütfen biraz sonra tekrar deneyin." · "Tekrar dene" |
| Veri ekranda, yenileme başarısız | Ekran olduğu gibi kalır + SnackBar (eylem "Tekrar dene") | "Bağlantı kesildi. Gösterilenler güncel olmayabilir." |
| Liste içinde sonraki sayfa yüklenemedi | Listenin sonunda satır içi `TextButton.icon` `refresh` | "Daha fazla yüklenemedi. Tekrar dene" |

- Tam ekran hata alt menüyü gizlemez; kullanıcı başka sekmeye geçebilir. "Tekrar dene" davranışı 4.5'teki gibi (en az 600 ms bekleme).
- Sürekli çevrimdışı şeridi **yok** (karar 5). İnternet geri gelince kendiliğinden yenileme yok; kullanıcı "Tekrar dene"ye basar ya da sayfayı yeniden açar.

**Kaydetme sırasında** (tüm formlar, stok anahtarı, arşivle, fotoğraf işlemleri):

- Düğme bekleme göstergesine döner (4.6); form kapanmaz.
- Başarısızsa form **olduğu gibi açık kalır**, yazılanlar silinmez; SnackBar (4 sn, eylem yok — "Kaydet" zaten ekranda):

| Durum | Metin |
| --- | --- |
| İnternet yok | "Kaydedilemedi: internet bağlantısı yok. Yazdıklarınız duruyor; bağlantı gelince tekrar kaydedin." |
| Sunucu hatası | "Kaydedilemedi. Yazdıklarınız duruyor; lütfen tekrar deneyin." |
| Yetki yok | "Bu işlem için yetkiniz yok." |
| Stok anahtarı kaydedilemedi | Anahtar eski hâline döner + "Stok durumu kaydedilemedi. Lütfen tekrar deneyin." |

- Kaydetme sonucu belirsizse (yanıt gelmeden koptu) kullanıcı tekrar bastığında yinelenen kayıt oluşmamalı (yazılımcı: istemcide üretilen kimlik).
  Kod çakışması mesajı (7.4) bu durumda kullanıcının kendi kaydı için gösterilmez.

**Çakışma (başkası aynı kaydı değiştirdi; karar 7):**

- Kaydetme reddedilir, form açık kalır, yazılanlar durur. Formun üstünde `errorContainer` kartı (hata kartı biçimi, 15.1):
  "Bu kayıt siz düzenlerken değiştirildi. Değişikliklerinizi kaydetmek için önce güncel hâlini yükleyin."
  Kartın içinde `OutlinedButton.icon` `refresh` "Güncel hâlini yükle".
- "Güncel hâlini yükle" → onay diyaloğu: başlık "Değişiklikleriniz silinsin mi?", metin "Formdaki yazdıklarınız kaybolur, kaydın güncel hâli açılır.",
  düğmeler "Vazgeç" / "Güncel hâlini yükle". Birleştirme ekranı **yok** (tek yönetici, nadir durum).
- Kayıt bu arada silinmiş/arşivlenmişse: SnackBar "Bu kayıt artık yok ya da arşivlendi." ve üst listeye dönülür (7.4'teki "bulunamadı" kuralı).

### 15.5 Fotoğraf yükleme (bulut)

10.6'daki "Kaydet"in bulut hâli; ölçüm (Foto L\*a\*b\*) cihazda yapılır, yalnız dosya ve değerler yüklenir.

- "Kaydet"e basınca düğme pasif; düğmenin üstünde (alt çubukta, 8 px boşluk) belirli ilerleme çubuğu `LinearProgressIndicator` (yükseklik 4, `primary`)
  ve `bodySmall` "Fotoğraf yükleniyor… %40". Yüzde 10'luk adımlarla güncellenir (ekran okuyucu her adımı okumaz; başta ve sonda bildirir).
  Yükleme süresince geri oku ve sistem geri hareketi onay sorar: başlık "Yükleme durdurulsun mu?", metin "Fotoğraf kaydedilmez.", "Devam et" / "Durdur".
- Başarı: 10.6'daki gibi detaya dönülür, SnackBar "Fotoğraf eklendi."
- Başarısız: ekran ve işaretlenen bölgeler **kalır**, ilerleme kaybolur, düğme "Kaydet" olarak geri gelir; SnackBar (eylem "Tekrar dene"):
  "Fotoğraf yüklenemedi. Bağlantınızı kontrol edip tekrar deneyin."
- Dosya çok büyük (sunucu sınırı): "Fotoğraf çok büyük. Daha küçük bir fotoğraf seçin." (Yazılımcı: yüklemeden önce en uzun kenar 2048 px'e küçültülür; bu durum seyrek kalmalı.)
- Fotoğraf görüntülenirken (detay, şerit) yüklenene kadar kutu `surfaceContainerHighest` zemin + ortada 24 px gösterge; yüklenemezse
  `Icons.broken_image_outlined` + `bodySmall` "Fotoğraf yüklenemedi". Renk değeri (Foto L\*a\*b\*) veritabanından geldiği için görünmeye devam eder.

### 15.6 Yerel veriden buluta taşıma (tek seferlik)

Uygulama içi "Buluta taşı" (KARARLAR 2026-12-07, docs/BULUT.md 7; önceki "ayrı ekran yok, yalnız ZIP" yolunun yerine:
ZIP fotoğrafları taşımaz, Foto L\*a\*b\* kaybolurdu). Web'de eski veri tarayıcı kaynağına bağlıdır: taşıma, eski verinin olduğu
tarayıcıda ve aynı adreste yapılır.

**Kart.** Cihazda buluta taşınmamış eski kayıt varsa **yalnız yöneticiye**, Reçeteler listesinin (ve boş durumunun) üstünde
(`UyariKarti`: `surfaceContainerLow`, `info_outline` 24 px, iç boşluk 16; dış boşluk yanlarda 16, üstte 8):

```
┌ ⓘ Bu cihazda eski kayıtlar var ────────────┐   titleSmall
│ Kayıtlar artık sunucuda tutuluyor. Bu       │   bodyLarge
│ cihazdaki kayıtları fotoğraflarıyla birlikte │
│ sunucuya taşıyın.                            │
│ [☁ Buluta taşı]            [Kapat]           │   OutlinedButton.icon + TextButton (Wrap)
└─────────────────────────────────────────────┘
```

- "Taşınmamış" = yerel baz/pigment bulutta ne kimliğiyle ne koduyla var; reçete/fotoğraf kimliğiyle yok. Yalnız varsayılan baz
  malzemeleri olan cihazda kart çıkmaz (sunucu sorulmaz). Durum okunamazsa kart çıkmaz (liste bozulmaz).
- "Kapat" kartı **bu oturumda** gizler; taşınmamış kayıt kaldıkça sonraki açılışta yeniden çıkar.
- İzleyicide kart çıkmaz; eski veri olduğu yerde kalır.

**Ekran** `/ayarlar/buluta-tasi` (kök gezginde, alt menüsüz; izleyiciye kapalı), başlık "Buluta taşı", geri → Reçeteler:

```
Bu cihazdaki kayıtlar fotoğraflarıyla birlikte sunucuya       bodyLarge
taşınır. Bu cihazdaki kayıtlar silinmez.

1. Önce yedeği indirin                                       titleMedium (BolumBasligi)
Taşımadan önce bu cihazdaki kayıtların yedeği (ZIP) alınır.  bodyLarge
Bir sorun olursa bu dosyayla geri dönülebilir.
[⤓ Yedeği indir]   → sonra  ✓ Yedek alındı.                  OutlinedButton.icon → check_circle_outline (primary)

2. Buluta taşıyın
Taşıma birkaç dakika sürebilir. Yarıda kalırsa yeniden
başlatın: taşınanlar atlanır, kalanlardan devam edilir.
"Buluta taşı" yedek indirildikten sonra açılır.              bodySmall onSurfaceVariant (yedekten önce)
───────────────────────────────────────────────
[████████░░] Taşınıyor… %40                                  yalnız taşırken (15.5 biçimi, %10 adım)
[☁ Buluta taşı]                                              KaydetCubugu; yedekten önce pasif
```

- Yedek 13.7'deki ZIP'in aynısıdır (eski yerel veriden); paylaşım iptal edilirse yedek alınmış sayılmaz.
- Taşırken geri ve sistem geri hareketi kapalıdır (geri oku gizlenir); taşıma tek iştir, yarıda bırakılmaz.
- Hata: ekran kalır, SnackBar "Taşıma yarıda kaldı. Taşınanlar sunucuda; "Buluta taşı" ile kalanlardan devam edin."
- Sonuç (aynı ekranda, `liveRegion`): başlık `titleLarge` "Taşıma tamamlandı" ya da "Bazı kayıtlar taşınamadı";
  "Sunucuda / bu cihazda" (`bodySmall`) altında Reçeteler, Pigmentler, Baz malzemeler, Fotoğraflar satırları "12 / 12" (eş genişlikli rakam, ≥ 48 px);
  kodu sunucuda başka reçetede olan reçeteler ve taşınamayan fotoğraflar için `UyariKarti`; en altta "Bu cihazdaki kayıtlar silinmedi.";
  alt çubukta "Reçetelere dön" (`go`). Kart bir sonraki çizimde kalkar.
- Eşleme kuralları (yazılımcı): baz ve pigment bulutta aynı kodla varsa ona bağlanır (bulut kaydına dokunulmaz); kodu bulutta başka
  reçetede olan reçete ve fotoğrafları taşınmaz, sonuçta listelenir; kimlikler ve zamanlar korunur.
- İçe aktar (13.2–13.6) değişmez; ZIP'ten geri yükleme ayrıca çalışır.

### 15.7 Yeni metinler (`Metinler`) — özet

Giriş: "Renk Reçetesi", "Furkan'ın verdiği hesapla giriş yapın.", "E-posta", "Parola", "Göster", "Gizle", "Parolayı göster", "Parolayı gizle",
"Giriş yap", "Parolanızı unuttuysanız Furkan'dan sıfırlamasını isteyin.", alan hataları ve hata kartı metinleri (15.1),
"Oturumunuz sona erdi. Lütfen tekrar giriş yapın."
Hesap: "Hesap", "Yönetici", "İzleyici (yalnız görüntüleme)", "Çıkış yap", "Çıkış yapılsın mı?", "Tekrar girmek için e-posta ve parolanız gerekir.", "Vazgeç".
İzleyici: "Reçeteler eklendiğinde burada listelenecek.", "Pigmentler eklendiğinde burada listelenecek.", "Bu işlem için yetkiniz yok."
Bağlantı, kaydetme, çakışma, fotoğraf ve taşıma metinleri: 15.4–15.6'daki tablolar ve kartlar (birebir).

### 15.8 Kapsam dışı (K8'de yapılmaz)

- Uygulama içinden kullanıcı ekleme, rol değiştirme, parola sıfırlama (Supabase panelinden yapılır).
- Çevrimdışı önbellek, eşitleme, değişikliklerin canlı (realtime) yansıması, çakışma birleştirme ekranı.
- Kim neyi ne zaman değiştirdi geçmişi → bölüm 16.3'te yapıldı.

## 16. İki adımlı doğrulama ve geçmiş (K8)

Giriş ekranıyla (15.1) aynı yerleşim: AppBar ve alt menü yok, 400 px sütun, başlık `headlineSmall`, en altta `TextButton` "Çıkış yap".
Uygulama ağacı kod doğrulanana kadar kurulmaz. İzleyici bu ekranları görmez.

### 16.1 Doğrulama kodu (yöneticinin her yeni girişinde)

Başlık "Doğrulama kodu" → açıklama → tek alan "6 haneli kod" (sayı klavyesi, `titleLarge`, `oneTimeCode`) → `FilledButton` "Doğrula".
Altıncı hanede kendiliğinden doğrular. Yanlış kodda alan boşalır, odak alanda kalır, hata alanın altında. Altında `bodySmall`: telefona ulaşılamıyorsa ne yapılacağı.

### 16.2 Kurulum (bir kez)

Başlık "İki adımlı doğrulamayı kurun" → tek cümle neden → "1. Doğrulama uygulamasına ekleyin": web'de 200 px karekod (her temada beyaz zemin),
telefonda "Doğrulama uygulamasını aç" düğmesi; ikisinde de seçilebilir **Anahtar** (dörtlü gruplar) + "Kopyala" ve
"parola yöneticinize de kaydedin" notu → "2. Uygulamadaki kodu yazın": 16.1'deki alan ve düğme.

### 16.3 Geçmiş

Reçete detayında Bilgiler'in altında satır: `history` "Geçmiş" / "Kim, ne zaman, neyi değiştirdi" `chevron_right` (≥ 56). Ekran: kaydetme başına bir
olay, yeni → eski; `bodySmall` "07.12.2026 14:05 · e-posta", altında `bodyLarge` satırlar: "P001: 400 g (önceki: 350 g)", "P002 eklendi: 1,2 kg",
"Renk adı: Yeni (önceki: Eski)". Yalnız okunur; izleyici de görür. Boş: "Geçmiş yok".

## 17. Cihaz ölçümü (K9)

Cihaz değeri her yerde **"Cihaz ölçümü"** adıyla, Foto L\*a\*b\*'dan ayrı bölümde durur. Yöntem üç: elle, yapıştırma, CSV. Bluetooth yok.
Baz tipleri listesine "TR Light" eklendi; köpüklü bazlarda yoğunluk alanı üstte ve yıldızsız ama öne çıkar.

### 17.1 Reçete formunda bölüm

Pigmentlerden sonra "Cihaz ölçümü (isteğe bağlı)": L\*, a\*, b\* yan yana üç alan; "Dalga boylarını yapıştır" düğmesi; en altta kapalı "Ölçüm koşulları"
(ışık, gözlemci, SCI/SCE, tekrar, açıklık, cihaz, kalınlık, yoğunluk, zemin, tarih) ve kapalıyken tek satır özeti: "D65 · 10° · SCI · 3 ölçüm".
Yapıştırma alanı okuduğunu yazar ("31 değer, 400–700 nm, 10 nm arayla") ve küçük eğri gösterir. Dalga boyu varsa Lab ondan hesaplanır;
cihazın yazdığıyla ΔE > 0,5 ise uyarı satırı çıkar, kayıt engellenmez. Değerlerin yüzde mi oran mı olduğu anlaşılamazsa (koyu numune) iki seçenek
sorulur. Alan hataları üç kutunun altında tam genişlikte yazılır.

### 17.2 Reçete detayında bölüm

Geçerli ölçüm: renk kutusu, "L\* … a\* … b\* …", koşul özeti. Altında öteki ölçümler, geçerliye göre ΔE; koşullar farklıysa ΔE yerine
"Farklı koşulda ölçüldü, karşılaştırılamaz". Menü: "Geçerli yap", "Düzelt", "Arşivle". Düğme: "Ölçüm ekle".

### 17.3 Ölçüm ekle / düzelt · 17.4 Ölçüm koşulları

17.3 formdaki bölümün aynısı, tek ekranda, altta "Kaydet". 17.4 Ayarlar'da: yeni ölçümlerin başlangıç değerleri (başta D65, 10°, SCI, 3).
Eski ölçümler değişmez.

### 17.5 Hızlı giriş

Detayda iki düğme: "Yeni reçete (aynı baz ve parti)" ve "Bu reçeteden kopyala" (pigment satırları ve renk adı da gelir). Kod, ölçüm ve fotoğraf boş,
tarih bugündür. Arşivli olduğu için kopyalanmayan pigment ya da baz bilgi kutusunda adıyla yazılır.

### 17.6 Eksikler

Reçeteler listesinin üstünde satır: "240 reçetenin 180'i hazır". Dokununca: sayaç, ilerleme çubuğu, süzgeç çipleri (Fotoğraf yok, Ölçüm yok,
Pigment yok), reçete listesi. Fotoğrafı eksik varsa "Toplu fotoğraf ekle" düğmesi.

### 17.7 olcumler.csv

Bölüm 13'teki akışın dördüncü dosyası. Sütunlar: `recete_kod` (ya da `recete_kodu`), `l`, `a`, `b`, `isik`, `gozlemci`, `mod`, `tekrar`,
`aciklik_mm`, `cihaz_adi`, `kalinlik_mm`, `yogunluk`, `zemin`, `tarih`, `gecerli` ve nm değerli dalga boyu sütunları (`400`, `410` …; `R400`, `400 nm`
da okunur). `reflektans_birimi` (yuzde / oran) boşsa dosyada `%` işareti ya da 2'den büyük değer varsa yüzdedir; anlaşılamazsa satırda sorulur. Ölçüm sayılarında nokta da virgül de ondalıktır. Boş koşul Ayarlar'dan gelir. Reçete uygulamada ya da
aynı dosyalarda olmalı. Aynı ölçüm (reçete, renk, koşul, gün) ikinci kez eklenmez. Hatalar öteki dosyalarla aynı listede, satır satır.

### 17.8 Toplu fotoğraf ekle (Ayarlar ve Eksikler)

1. Açıklama, altta "Fotoğrafları seç". Telefonda sorulur: "Dosyalardan seç" (ad korunur, kendiliğinden eşleşir) / "Galeriden seç" (iOS adı vermez).
   Bir seferde en çok 100 fotoğraf.
2. Ön izleme: özet "38 hazır · 2 reçete bekliyor · 1 açılamadı"; satırda 48 px küçük resim, "KOD · Renk adı", dosya adı, uyarı ya da hata.
   Sıra: açılamayan, reçete bekleyen, hazır. Satıra dokununca büyük fotoğraf + aramalı reçete listesi. Eşleştirme yalnız tam koddur.
3. "38 fotoğrafı yükle": sırayla, çubukla. Bağlantı koparsa durur, kalan listede bekler; yeniden denemede çift kayıt olmaz. Çıkışta sorulur.
Renk, fotoğrafın orta karesinden düzeltmesiz ölçülür; orta kare karışık ya da parlaksa satırda söylenir.

## 18. Renk formüle et ve Model durumu (K10)

Renk bul sekmesinin en üstünde "Renk formüle et" kartı ve altında "Model durumu" bağlantısı. Eski arama ("Fotoğraftan", "L\*a\*b\* gir") aynen durur.

### 18.1 Giriş

Tek ekran: baz malzeme, şarj (kg), "İstenen renk" (L\*, a\*, b\* ya da dalga boyları; bölüm 17.1'in aynısı, yoğunluk ve tarih olmadan), isteğe bağlı
fotoğraf. Altta "Reçete hesapla". L\*a\*b\* girilmişse hesap yalnız ondan yapılır, fotoğraf görsel kayıttır. Yalnız fotoğraf varsa eski yaklaşık
yönteme (bölüm 11, "yaklaşık" uyarısıyla) geçilir.

### 18.2 Sonuç

İstenen ve tahmini renk 96 px kutularla yan yana. En çok üç seçenek (üstte "1. seçenek" …). Seçenekte: tahmini ΔE, "Basınca beklenen fark"
(doğrulamadan; söz değildir), tartılacak gramlar, pigment maliyeti (TL/kg), A ve TL84 ışığında fark (dalga boyu varsa), dayandığı reçeteler.
Uyarı yalnız gerektiğinde: bugüne kadarki miktarların dışı, verisi az pigment, ulaşılamayan renk (ΔE > 2), düşük hassasiyet.
Altta "Deneme olarak kaydet": gramları dolu reçete formu, durum "Deneme". İzleyicide düğme yok.
Yeterli veri yoksa öneri verilmez: nedeni ve en yakın üç ölçülmüş reçete.

### 18.3 Model durumu

Baz seçici, üç satırlık tablo (ortanca fark, 10 reçetenin 9'unda en çok, ΔE 2 ve altı) eski yöntemle yan yana, kaç reçeteyle sınandığı ve
"Şu 5 pigmentten birer numune basarsanız doğruluk artar" listesi (nedeniyle).

## 19. Deneme döngüsü (K11)

### 19.1 Reçete detayında "Deneme" bölümü

Yalnız hedefi olan reçetede görünür. İstenen ve çıkan renk yan yana, altında
tek satır sonuç: "ΔE 3,1 · biraz koyu, biraz sarı". Sözcük eşiği: 0,5'in altı söylenmez,
2,5'e kadar "biraz", 6'dan sonra "çok" (tutan denemede hep "biraz"). İstenen renk
zaten sarıysa "mavi" değil "daha az sarı" yazılır. Arşivlenmemiş son denemede tek ana düğme vardır: tuttuysa
"Onayla", tutmadıysa "Düzelt" (Onayla ikincil kalır ve sorar). Tutan önceki denemeler de onaylanabilir. Altında aynı hedefin
bütün denemeleri sırayla listelenir. Ölçüm yoksa düğme yerine ne beklendiği yazar.

### 19.2 Düzelt

İki sekme: **Aynı şarja ekle** (yalnız eklenecek gramlar; gerekiyorsa ek hammadde) ve
**Yeni şarj** (tam reçete). Şarj kurtarılamıyorsa nedeni yazılır ve yeni şarj önerilir.
Tek düğme: "N. deneme olarak kaydet" → dolu reçete formu.

### 19.3 Modele katma

Ölçüm menüsünde "Modele katma / Modele kat". Doğrulamayı kötüleştiren ölçümler
Model durumu'nda "bekletilen" olarak listelenir; "Yine de modele kat" ile alınır.
Aynı ekranda aylık "İlk denemede tutan" oranı vardır.

## Yapılacak (grafiker)

- [x] Renk kodları ve tipografi ölçeği
- [x] Bileşenler: renk kutucuğu, reçete satırı, pigment satırı, boş durum, hata durumu, yükleniyor durumu
- [x] Her ekranın metin tabanlı yerleşim taslağı — bölüm 5, 7–13 (Faz 0 ekranlarının tamamı)
- [x] Uygulama simgesi (`assets/ikon/`)
- [x] K6 miktarla reçete girişi — bölüm 14
- [ ] Koyu tema (sonraki sürüm)
