// Fotoğrafın renk profilini tanır ve Display P3 pikselleri sRGB'ye çevirir
// (YOL_HARITASI K3, KARARLAR K3). iPhone fotoğrafları Display P3 profiliyle
// gelir; profil kayıtta silindiği için (B13) pikseller önce sRGB'ye
// çevrilmezse doygun renkler soluk/kaymış okunur.
//
// Tanıma: gömülü ICC profili (JPEG APP2 `ICC_PROFILE`, PNG `iCCP`;
// `package:image` çözerken toplar) başlığı ve etiket tablosu okunur.
// Birincil renkler (rXYZ/gXYZ/bXYZ, D50'ye uyarlanmış) ve ton eğrileri
// (rTRC/gTRC/bTRC) bilinen değerlerle karşılaştırılır; açıklama (`desc`)
// yalnız ad olarak raporlanır, karar birincillere göre verilir (birincil
// etiketi olmayan profilde açıklamaya bakılır). ICC yoksa EXIF ColorSpace
// (0xA001) etiketine bakılır: 1 = sRGB, 0xFFFF = "kalibre edilmemiş"
// (genellikle Adobe RGB) → bilinmeyen.
//
// Saf Dart; bozuk profil istisna atmaz, "bilinmeyen" sayılır.

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Fotoğrafın kaynak renk profili türü.
enum RenkProfiliTuru {
  /// Profil yok (ICC yok, EXIF ColorSpace yok): sRGB varsayılır.
  yok,

  /// sRGB (ICC ya da EXIF ColorSpace = 1). Pikseller değişmez.
  srgb,

  /// Display P3 (iPhone). Pikseller sRGB'ye çevrilir.
  displayP3,

  /// Tanınmayan profil (Adobe RGB, ProPhoto, bozuk profil…). Pikseller
  /// değişmez; arayüz ileride uyarabilir.
  bilinmeyen,
}

/// Tanınan profil ve (varsa) profilin kendi adı.
final class RenkProfili {
  const RenkProfili(this.tur, [this.ad]);

  static const RenkProfili yok = RenkProfili(RenkProfiliTuru.yok);

  final RenkProfiliTuru tur;

  /// ICC açıklaması (en çok 64 yazdırılabilir karakter) ya da EXIF'ten
  /// türetilen ad; yoksa `null`.
  final String? ad;

  /// Pikseller sRGB'ye çevrilemedi mi (tanınmayan profil)?
  bool get donusturulemedi => tur == RenkProfiliTuru.bilinmeyen;

  @override
  bool operator ==(Object other) =>
      other is RenkProfili && other.tur == tur && other.ad == ad;

  @override
  int get hashCode => Object.hash(tur, ad);

  @override
  String toString() => 'RenkProfili($tur, $ad)';
}

/// Profil tanıma ve dönüşüm sabitleri.
abstract final class ProfilSabitleri {
  /// Display P3 birincilleri (x,y: R 0,680/0,320, G 0,265/0,690, B
  /// 0,150/0,060; beyaz D65 0,3127/0,3290) → XYZ, Bradford ile D50'ye
  /// uyarlanmış (ICC rXYZ/gXYZ/bXYZ böyle saklar). Sütunlar R, G, B.
  static const List<List<double>> p3D50 = [
    [0.5151021, 0.2411818, -0.0010494],
    [0.2919648, 0.6922363, 0.0418818],
    [0.1571531, 0.0665819, 0.7843776],
  ];

  /// sRGB birincilleri (IEC 61966-2-1), aynı yöntemle D50'ye uyarlanmış.
  static const List<List<double>> srgbD50 = [
    [0.4360280, 0.2224785, 0.0139264],
    [0.3851010, 0.7168974, 0.0970922],
    [0.1430910, 0.0606241, 0.7141914],
  ];

  /// Birincil karşılaştırma toleransı (her XYZ bileşeni). s15Fixed16
  /// yuvarlaması ve üreticilerin (Apple, Adobe, ICC) küçük farkları için;
  /// en yakın başka standart (DCI-P3 beyazı, Adobe RGB) bundan çok uzak.
  static const double birincilTolerans = 0.006;

  /// Ton eğrisi karşılaştırma toleransı (doğrusal değer, 0–1). Gamma 2,2
  /// eğrisi (~0,004 fark) sRGB eğrisi sayılmaz.
  static const double egriTolerans = 0.002;

  /// Doğrusal Display P3 → doğrusal sRGB (ikisi de D65; uyarlama yok).
  /// M = M_srgb⁻¹ · M_p3, birincillerden türetildi; satır toplamları 1
  /// (gri gri kalır). Satır sırasıyla.
  static const List<double> p3tenSrgbye = [
    1.2249402, -0.2249402, 0.0000000, //
    -0.0420570, 1.0420570, 0.0000000, //
    -0.0196376, -0.0786360, 1.0982736, //
  ];

  /// Doğrusal → 8 bit sRGB kodlama tablosunun adım sayısı (64 KB). Adım
  /// 1/16384; en karanlık bölgede bile < 0,25 seviye hata.
  static const int kodlamaAdimi = 16384;

  /// ICC profili bundan büyükse okunmaz (bilinmeyen).
  static const int iccBaytEnCok = 4 * 1024 * 1024;
}

/// [goruntu]'nün kaynak renk profilini bulur (çözülmüş görüntünün ICC ve
/// EXIF bilgisinden; meta veri silinmeden önce çağrılmalı).
RenkProfili renkProfiliBul(img.Image goruntu) {
  final icc = goruntu.iccProfile;
  if (icc != null) {
    try {
      return iccProfiliTani(icc.decompressed());
    } catch (_) {
      return const RenkProfili(RenkProfiliTuru.bilinmeyen);
    }
  }
  final renkUzayi = goruntu.exif.exifIfd[0xA001]?.toInt();
  return switch (renkUzayi) {
    null => RenkProfili.yok,
    1 => const RenkProfili(RenkProfiliTuru.srgb, 'sRGB'),
    0xFFFF => const RenkProfili(RenkProfiliTuru.bilinmeyen, 'Uncalibrated'),
    _ => const RenkProfili(RenkProfiliTuru.bilinmeyen),
  };
}

/// Ham ICC baytlarını tanır. Bozuk ya da desteklenmeyen profil
/// [RenkProfiliTuru.bilinmeyen] döner (istisna atmaz).
RenkProfili iccProfiliTani(Uint8List bayt) {
  try {
    return _iccTani(_Icc(bayt));
  } catch (_) {
    return const RenkProfili(RenkProfiliTuru.bilinmeyen);
  }
}

RenkProfili _iccTani(_Icc icc) {
  if (icc.b.length < 132 || icc.b.length > ProfilSabitleri.iccBaytEnCok) {
    return const RenkProfili(RenkProfiliTuru.bilinmeyen);
  }
  if (icc.imza(36) != 'acsp') {
    return const RenkProfili(RenkProfiliTuru.bilinmeyen);
  }
  final ad = icc.aciklama();
  if (icc.imza(16) != 'RGB ') {
    return RenkProfili(RenkProfiliTuru.bilinmeyen, ad);
  }

  final r = icc.xyz('rXYZ'), g = icc.xyz('gXYZ'), bl = icc.xyz('bXYZ');
  if (r == null || g == null || bl == null) {
    // Birincil etiketi yok (LUT tabanlı profil): yalnız ada bakılır.
    final kucuk = ad?.toLowerCase() ?? '';
    if (kucuk.contains('display p3')) {
      return RenkProfili(RenkProfiliTuru.displayP3, ad);
    }
    if (kucuk.startsWith('srgb')) return RenkProfili(RenkProfiliTuru.srgb, ad);
    return RenkProfili(RenkProfiliTuru.bilinmeyen, ad);
  }
  final birinciller = [r, g, bl];
  bool esit(List<List<double>> beklenen) {
    for (var i = 0; i < 3; i++) {
      for (var j = 0; j < 3; j++) {
        if ((birinciller[i][j] - beklenen[i][j]).abs() >
            ProfilSabitleri.birincilTolerans) {
          return false;
        }
      }
    }
    return true;
  }

  final RenkProfiliTuru tur;
  if (esit(ProfilSabitleri.p3D50)) {
    tur = RenkProfiliTuru.displayP3;
  } else if (esit(ProfilSabitleri.srgbD50)) {
    tur = RenkProfiliTuru.srgb;
  } else {
    return RenkProfili(RenkProfiliTuru.bilinmeyen, ad);
  }
  // İki profil de sRGB ton eğrisini kullanır; başka eğri (gamma 2,2,
  // doğrusal…) bilinmeyen sayılır.
  for (final etiket in const ['rTRC', 'gTRC', 'bTRC']) {
    if (!icc.srgbEgrisiMi(etiket)) {
      return RenkProfili(RenkProfiliTuru.bilinmeyen, ad);
    }
  }
  return RenkProfili(
      tur, ad ?? (tur == RenkProfiliTuru.srgb ? 'sRGB' : 'Display P3'));
}

/// sRGB ton eğrisi (0–1 → doğrusal).
double _srgbCoz(double c) =>
    c <= 0.04045 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();

/// ICC baytları üzerinde sınır denetimli okuyucu (büyük-endian).
final class _Icc {
  _Icc(this.b) : _v = ByteData.sublistView(b);

  final Uint8List b;
  final ByteData _v;

  String imza(int o) => String.fromCharCodes(b.sublist(o, o + 4));

  int u32(int o) => _v.getUint32(o);

  double s15(int o) => _v.getInt32(o) / 65536;

  /// Etiketin (konum, boyut) bilgisi; yoksa ya da dosya dışındaysa `null`.
  (int, int)? etiket(String ad) {
    final sayi = u32(128);
    if (sayi > 1000) return null;
    for (var i = 0; i < sayi; i++) {
      final o = 132 + i * 12;
      if (o + 12 > b.length) return null;
      if (imza(o) == ad) {
        final konum = u32(o + 4), boyut = u32(o + 8);
        if (konum + boyut > b.length || boyut < 8) return null;
        return (konum, boyut);
      }
    }
    return null;
  }

  List<double>? xyz(String ad) {
    final e = etiket(ad);
    if (e == null || e.$2 < 20 || imza(e.$1) != 'XYZ ') return null;
    return [s15(e.$1 + 8), s15(e.$1 + 12), s15(e.$1 + 16)];
  }

  /// `desc` (ICC v2) ya da `mluc` (v4) açıklaması; temizlenmiş.
  String? aciklama() {
    final e = etiket('desc');
    if (e == null) return null;
    final (o, boyut) = e;
    String? ham;
    switch (imza(o)) {
      case 'desc':
        final n = u32(o + 8);
        if (n == 0 || 12 + n > boyut) return null;
        ham = String.fromCharCodes(b.sublist(o + 12, o + 12 + n));
      case 'mluc':
        final kayit = u32(o + 8);
        if (kayit == 0 || boyut < 28) return null;
        final uzunluk = u32(o + 20), konum = u32(o + 24);
        if (konum + uzunluk > boyut) return null;
        final k = StringBuffer();
        for (var i = 0; i + 1 < uzunluk; i += 2) {
          k.writeCharCode(_v.getUint16(o + konum + i));
        }
        ham = k.toString();
      default:
        return null;
    }
    final temiz = ham.replaceAll(RegExp(r'[^\x20-\x7E -ɏ]'), '').trim();
    if (temiz.isEmpty) return null;
    return temiz.length > 64 ? temiz.substring(0, 64) : temiz;
  }

  /// Ton eğrisi etiketi sRGB eğrisine (tolerans içinde) eşit mi?
  bool srgbEgrisiMi(String ad) {
    final e = etiket(ad);
    if (e == null) return false;
    final double Function(double)? f = _egri(e.$1, e.$2);
    if (f == null) return false;
    for (final x in const [0.02, 0.1, 0.2, 0.35, 0.5, 0.65, 0.8, 0.95]) {
      if ((f(x) - _srgbCoz(x)).abs() > ProfilSabitleri.egriTolerans) {
        return false;
      }
    }
    return true;
  }

  double Function(double)? _egri(int o, int boyut) {
    switch (imza(o)) {
      case 'curv':
        final n = u32(o + 8);
        if (12 + n * 2 > boyut) return null;
        if (n == 0) return (x) => x;
        if (n == 1) {
          final g = _v.getUint16(o + 12) / 256;
          return (x) => math.pow(x, g).toDouble();
        }
        final tablo = [
          for (var i = 0; i < n; i++) _v.getUint16(o + 12 + i * 2) / 65535,
        ];
        return (x) {
          final p = x * (n - 1);
          final i = p.floor().clamp(0, n - 2);
          final t = p - i;
          return tablo[i] * (1 - t) + tablo[i + 1] * t;
        };
      case 'para':
        final tip = _v.getUint16(o + 8);
        const parametreSayisi = [1, 3, 4, 5, 7];
        if (tip > 4 || 12 + parametreSayisi[tip] * 4 > boyut) return null;
        final p = [
          for (var i = 0; i < parametreSayisi[tip]; i++) s15(o + 12 + i * 4),
        ];
        double us(double t, double g) => t <= 0 ? 0 : math.pow(t, g).toDouble();
        return switch (tip) {
          0 => (x) => us(x, p[0]),
          1 => (x) => x >= -p[2] / p[1] ? us(p[1] * x + p[2], p[0]) : 0,
          2 => (x) =>
              x >= -p[2] / p[1] ? us(p[1] * x + p[2], p[0]) + p[3] : p[3],
          3 => (x) => x >= p[4] ? us(p[1] * x + p[2], p[0]) : p[3] * x,
          _ => (x) =>
              x >= p[4] ? us(p[1] * x + p[2], p[0]) + p[5] : p[3] * x + p[6],
        };
      default:
        return null;
    }
  }
}

/// 8 bit P3 kanalı → doğrusal (sRGB eğrisi; P3 aynı eğriyi kullanır).
final Float64List _cozmeTablosu = Float64List.fromList(
  [for (var i = 0; i < 256; i++) _srgbCoz(i / 255)],
);

/// Doğrusal (0–1, [ProfilSabitleri.kodlamaAdimi] adım) → 8 bit sRGB.
final Uint8List _kodlamaTablosu = () {
  const n = ProfilSabitleri.kodlamaAdimi;
  final t = Uint8List(n + 1);
  for (var i = 0; i <= n; i++) {
    final c = i / n;
    final s = c <= 0.0031308
        ? c * 12.92
        : 1.055 * math.pow(c, 1 / 2.4).toDouble() - 0.055;
    t[i] = (s * 255).round().clamp(0, 255);
  }
  return t;
}();

int _kodla(double dogrusal) {
  // Gamut eşlemesi: basit kırpma (kanal ayrı ayrı 0–1'e). Ton/doygunluk
  // korunmaz ama gri ve gamut içi renkler kesin; P3'e özgü çok doygun
  // renkler sRGB sınırına kırpılır.
  if (dogrusal <= 0) return 0;
  if (dogrusal >= 1) return 255;
  return _kodlamaTablosu[(dogrusal * ProfilSabitleri.kodlamaAdimi).round()];
}

/// Art arda RGB (3 kanal, 8 bit) Display P3 baytlarını yerinde sRGB'ye
/// çevirir: çözme (tablo) → doğrusal → 3×3 matris → kırpma → sRGB kodlama
/// (tablo).
void p3tenSrgbyeCevir(Uint8List rgb) {
  const m = ProfilSabitleri.p3tenSrgbye;
  final cz = _cozmeTablosu;
  final n = rgb.length - rgb.length % 3;
  for (var i = 0; i < n; i += 3) {
    final r = cz[rgb[i]], g = cz[rgb[i + 1]], b = cz[rgb[i + 2]];
    rgb[i] = _kodla(m[0] * r + m[1] * g + m[2] * b);
    rgb[i + 1] = _kodla(m[3] * r + m[4] * g + m[5] * b);
    rgb[i + 2] = _kodla(m[6] * r + m[7] * g + m[8] * b);
  }
}
