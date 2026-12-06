// Renk uzayı dönüşümleri: sRGB ↔ doğrusal RGB ↔ XYZ (D65) ↔ CIE L*a*b*.
//
// Saf Dart; Flutter içe aktarmaz (SARTNAME "Teknik", K3).
//
// - sRGB aktarım işlevi IEC 61966-2-1'den; matris aynı standardın birincil
//   renkleri ve D65 beyazından 7 basamakla türetilmiş hâli.
// - Beyaz nokta: sRGB beyazının (1, 1, 1) XYZ'si, yani ileri matrisin
//   satır toplamları (0,95047; 1,0000; 1,08883). Böylece sRGB beyazı tam
//   L* 100, a* 0, b* 0 olur ve nötr griler a* = b* = 0 verir (D65/2°).
// - Ters matris, ileri matrisin sayısal tersidir (gidiş-dönüş kaybı yok).
// - L*a*b* sabitleri CIE'nin kesin kesirleri: ε = 216/24389, κ = 24389/27.

import 'dart:math' as math;

/// sRGB rengi; kanallar 0–1 arası (gamma uygulanmış). Sınır dışı değerler
/// (gamut dışı) taşınabilir; 8 bite çevirirken kırpılır.
final class Srgb {
  const Srgb(this.r, this.g, this.b);

  /// 0–255 arası 8 bit kanallardan.
  Srgb.sekizBit(int r, int g, int b) : this(r / 255, g / 255, b / 255);

  final double r;
  final double g;
  final double b;

  /// 8 bit kanallar (yuvarlanır, 0–255'e kırpılır).
  (int, int, int) get sekizBit => (_bayt(r), _bayt(g), _bayt(b));

  DogrusalRgb get dogrusal => DogrusalRgb(
      srgbdenDogrusala(r), srgbdenDogrusala(g), srgbdenDogrusala(b));

  Xyz get xyz => dogrusal.xyz;

  Lab get lab => dogrusal.xyz.lab;

  static int _bayt(double c) => (c * 255).round().clamp(0, 255);

  @override
  bool operator ==(Object other) =>
      other is Srgb && other.r == r && other.g == g && other.b == b;

  @override
  int get hashCode => Object.hash(r, g, b);

  @override
  String toString() => 'Srgb($r, $g, $b)';
}

/// Doğrusal ışık (gamma çözülmüş) sRGB; kanallar 0–1 arası.
final class DogrusalRgb {
  const DogrusalRgb(this.r, this.g, this.b);

  final double r;
  final double g;
  final double b;

  Srgb get srgb =>
      Srgb(dogrusaldanSrgbye(r), dogrusaldanSrgbye(g), dogrusaldanSrgbye(b));

  Xyz get xyz {
    const m = RenkSabitleri.srgbdenXyz;
    return Xyz(
      m[0] * r + m[1] * g + m[2] * b,
      m[3] * r + m[4] * g + m[5] * b,
      m[6] * r + m[7] * g + m[8] * b,
    );
  }

  /// Kanalları 0–1 arasına kırpar.
  DogrusalRgb get kirpilmis =>
      DogrusalRgb(r.clamp(0.0, 1.0), g.clamp(0.0, 1.0), b.clamp(0.0, 1.0));

  @override
  bool operator ==(Object other) =>
      other is DogrusalRgb && other.r == r && other.g == g && other.b == b;

  @override
  int get hashCode => Object.hash(r, g, b);

  @override
  String toString() => 'DogrusalRgb($r, $g, $b)';
}

/// CIE XYZ (D65, Y beyazda 1).
final class Xyz {
  const Xyz(this.x, this.y, this.z);

  final double x;
  final double y;
  final double z;

  DogrusalRgb get dogrusal {
    final m = RenkSabitleri.xyzdenSrgb;
    return DogrusalRgb(
      m[0] * x + m[1] * y + m[2] * z,
      m[3] * x + m[4] * y + m[5] * z,
      m[6] * x + m[7] * y + m[8] * z,
    );
  }

  Lab get lab {
    final fx = _f(x / RenkSabitleri.beyazX);
    final fy = _f(y / RenkSabitleri.beyazY);
    final fz = _f(z / RenkSabitleri.beyazZ);
    return Lab(116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz));
  }

  static double _f(double t) => t > RenkSabitleri.epsilon
      ? math.pow(t, 1 / 3).toDouble()
      : (RenkSabitleri.kappa * t + 16) / 116;

  @override
  bool operator ==(Object other) =>
      other is Xyz && other.x == x && other.y == y && other.z == z;

  @override
  int get hashCode => Object.hash(x, y, z);

  @override
  String toString() => 'Xyz($x, $y, $z)';
}

/// CIE L*a*b* (D65/2°).
final class Lab {
  const Lab(this.l, this.a, this.b);

  final double l;
  final double a;
  final double b;

  /// B12: saklanan L* 0–100, a*/b* −128…127.
  static const double lEnAz = 0;
  static const double lEnCok = 100;
  static const double abEnAz = -128;
  static const double abEnCok = 127;

  /// B12 aralığında mı?
  bool get aralikta =>
      l >= lEnAz &&
      l <= lEnCok &&
      a >= abEnAz &&
      a <= abEnCok &&
      b >= abEnAz &&
      b <= abEnCok;

  /// B12 aralığına kırpılmış kopya. Hesaplanan değerler saklanmadan önce
  /// bundan geçer (depo katmanı aralık dışını reddeder).
  Lab get sinirli => Lab(
        l.clamp(lEnAz, lEnCok),
        a.clamp(abEnAz, abEnCok),
        b.clamp(abEnAz, abEnCok),
      );

  /// Kroma C*ab.
  double get kroma => math.sqrt(a * a + b * b);

  Xyz get xyz {
    const e = RenkSabitleri.epsilon;
    const k = RenkSabitleri.kappa;
    final fy = (l + 16) / 116;
    final fx = fy + a / 500;
    final fz = fy - b / 200;
    final fx3 = fx * fx * fx;
    final fz3 = fz * fz * fz;
    final xr = fx3 > e ? fx3 : (116 * fx - 16) / k;
    final yr = l > k * e ? fy * fy * fy : l / k;
    final zr = fz3 > e ? fz3 : (116 * fz - 16) / k;
    return Xyz(
      xr * RenkSabitleri.beyazX,
      yr * RenkSabitleri.beyazY,
      zr * RenkSabitleri.beyazZ,
    );
  }

  /// sRGB'ye çevirir (gamut dışıysa kanallar 0–1 dışına çıkabilir).
  Srgb get srgb => xyz.dogrusal.srgb;

  @override
  bool operator ==(Object other) =>
      other is Lab && other.l == l && other.a == a && other.b == b;

  @override
  int get hashCode => Object.hash(l, a, b);

  @override
  String toString() => 'Lab($l, $a, $b)';
}

/// sRGB kanalı (0–1) → doğrusal ışık (IEC 61966-2-1).
double srgbdenDogrusala(double c) =>
    c <= 0.04045 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();

/// Doğrusal ışık → sRGB kanalı (IEC 61966-2-1). Negatif değer negatif kalır
/// (doğrusal parça), gamut dışı izlenebilsin.
double dogrusaldanSrgbye(double c) => c <= 0.0031308
    ? c * 12.92
    : 1.055 * math.pow(c, 1 / 2.4).toDouble() - 0.055;

/// 8 bit sRGB kanalı → doğrusal ışık; 256 girişlik tablo (bölge ortalaması
/// gibi çok pikselli işler için).
final List<double> sekizBitDogrusal = List<double>.unmodifiable(
  List<double>.generate(256, (i) => srgbdenDogrusala(i / 255)),
);

abstract final class RenkSabitleri {
  /// CIE ε = 216/24389.
  static const double epsilon = 216 / 24389;

  /// CIE κ = 24389/27.
  static const double kappa = 24389 / 27;

  /// Doğrusal sRGB → XYZ (satır sırasıyla). IEC 61966-2-1'in birincil
  /// renkleri ve Lindbloom'un D65 beyazından (X 0,95047; Y 1; Z 1,08883,
  /// yaklaşık x 0,31273, y 0,32902) 7 basamakla türetilmiş yaygın matris.
  /// Tam x 0,3127, y 0,3290'dan türetilen matris (0,4123908…) bundan
  /// ≤ 7e-5 farklıdır (ΔE ≪ 0,01, B-504). Standardın 4 basamaklı
  /// yuvarlanmış tablosu yaygın referans değerlerinden ~0,02 sapar.
  static const List<double> srgbdenXyz = [
    0.4124564, 0.3575761, 0.1804375, //
    0.2126729, 0.7151522, 0.0721750, //
    0.0193339, 0.1191920, 0.9503041, //
  ];

  /// Beyaz nokta = sRGB beyazının XYZ'si (ileri matrisin satır toplamları).
  static const double beyazX = 0.4124564 + 0.3575761 + 0.1804375;
  static const double beyazY = 0.2126729 + 0.7151522 + 0.0721750;
  static const double beyazZ = 0.0193339 + 0.1191920 + 0.9503041;

  /// XYZ → doğrusal sRGB: [srgbdenXyz]'nin sayısal tersi.
  static final List<double> xyzdenSrgb = List<double>.unmodifiable(
    _ters3x3(srgbdenXyz),
  );

  static List<double> _ters3x3(List<double> m) {
    final a = m[0], b = m[1], c = m[2];
    final d = m[3], e = m[4], f = m[5];
    final g = m[6], h = m[7], i = m[8];
    final det = a * (e * i - f * h) - b * (d * i - f * g) + c * (d * h - e * g);
    return [
      (e * i - f * h) / det, (c * h - b * i) / det, (b * f - c * e) / det, //
      (f * g - d * i) / det, (a * i - c * g) / det, (c * d - a * f) / det, //
      (d * h - e * g) / det, (b * g - a * h) / det, (a * e - b * d) / det, //
    ];
  }
}
