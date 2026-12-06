# Tasarım

Bu dosyanın sahibi grafikerdir. Yazılımcı tema kodunu (`lib/core/theme/`) bu belgeden **birebir** üretir.
Burada yazmayan bir değer gerekiyorsa uydurma; grafikerden iste, önce bu belgeye eklensin.

Sürüm: 1 (K0) · Yalnızca açık tema. Koyu tema sonraki sürümde.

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
- **Fotoğraf varsa (detay):** renk kutusunun hemen altında aynı genişlikte fotoğraf gösterilir (köşe 12, `BoxFit.cover`); renk kutusu kaldırılmaz. Listede her zaman renk kutucuğu kullanılır, fotoğraf küçük resmi değil.
- Renk kaynağı etiketi: kutucuk Foto L\*a\*b\*'den geliyorsa detayda altında `bodySmall` "Fotoğraftan (yaklaşık)"; cihaz değerinden geliyorsa "Cihaz ölçümü". İki değer karıştırılmaz.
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
- Stokta olmayan pigment içeriyorsa alt yazının sonuna " · Stok eksik" eklenir (renk değil, metin).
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
  `Semantics(label: '<ad> stokta')` + açık/kapalı durumu.
- Satır gövdesine dokunmak düzenleme formunu açar; anahtar yalnız stoku değiştirir.
- Arşivlenmiş pigment listede gösterilmez.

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
- Filtreler (baz, renk ailesi, yapılabilir) arama kutusunun altına sonraki sürümde gelir; ayrı taslak verilecek.

### 5.3 Sekmelerin şimdilik boş durumları (iskelet sürümü)

Özellikler gelene kadar her sekme yalnız AppBar + `BosDurum` gösterir. FAB, ilgili ekleme özelliği yapılınca eklenir.

| Sekme | AppBar başlığı | İkon (48 px) | Başlık | Açıklama |
| --- | --- | --- | --- | --- |
| Reçeteler | Reçeteler | `receipt_long` (`Icons.receipt_long_outlined`) | Henüz reçete yok | Eklediğiniz reçeteler burada listelenecek. |
| Pigmentler | Pigmentler | `palette` (`Icons.palette_outlined`) | Henüz pigment yok | Eklediğiniz pigmentler burada listelenecek. |
| Renk bul | Renk bul | `colorize` (`Icons.colorize_outlined`) | Renk bul | Fotoğraf ya da L\*a\*b\* değeriyle en yakın reçeteleri bulabileceksiniz. |

Özellik gelince Reçeteler boş durumu: açıklama "İlk reçetenizi eklemek için “Yeni reçete”ye dokunun." olur; Pigmentler için "İlk pigmentinizi eklemek için “Yeni pigment”e dokunun." (FAB metni "Yeni pigment", ikon `add`).

Hitap: arayüz metinlerinde "siz" dili, kısa cümle, teknik terim yok (phr, L\*a\*b\*, ΔE gibi sektör terimleri hariç).

## 6. Uygulama simgesi

- Kaynak: `assets/ikon/uygulama_simgesi.svg` (1024 × 1024, opak kare zemin; iOS köşeleri kendisi yuvarlar).
- Çizim: vurgu mavisi (`#1F5FAD`) zemin üzerinde beyaz renk damlası; damlanın içinde üç pigment numunesi
  (kırmızı `#D93A2F`, sarı `#F2B705`, mavi `#1F5FAD`). Metin yok, telifli öğe yok.
- PNG boyutları (iOS 1024, Web 192/512, favicon 32) bu SVG'den üretilir.

## Yapılacak (grafiker)

- [x] Renk kodları ve tipografi ölçeği
- [x] Bileşenler: renk kutucuğu, reçete satırı, pigment satırı, boş durum, hata durumu, yükleniyor durumu
- [ ] Her ekranın metin tabanlı yerleşim taslağı — ana sayfa + alt menü ve sekme boş durumları yapıldı; reçete detay, reçete formu, fotoğraf ekle, pigment formu, renk bul, ayarlar ekran geldikçe eklenecek
- [x] Uygulama simgesi (`assets/ikon/`)
- [ ] Koyu tema (sonraki sürüm)
