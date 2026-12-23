// Reflektans → L*a*b*: yayımlanmış değerlerle.
//
// - Beyaz noktalar: ASTM E308 / CIE 15 (10° ve 2°, kusursuz yansıtıcı).
// - Yama değerleri: BabelColor'ın 30 ColorChecker ortalaması (D. Pascale),
//   380–730 nm / 10 nm tayf ve D50/2° L*a*b* (colour-science veri kümesi).

import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/renk/renk.dart';

const List<(String, List<double>, Lab)> _yamalar = [
  (
    'dark skin',
    [
      0.055, 0.058, 0.061, 0.062, 0.062, 0.062, 0.062, 0.062, 0.062, 0.062,
      0.062, 0.063, 0.065, 0.07, 0.076, 0.079, 0.081, 0.084, 0.091, 0.103,
      0.119, 0.134, 0.143, 0.147, 0.151, 0.158, 0.168, 0.179, 0.188, 0.19,
      0.186, 0.181, 0.182, 0.187, 0.196, 0.209,
    ],
    Lab(38.45, 13.60, 14.53),
  ),
  (
    'blue sky',
    [
      0.13, 0.177, 0.251, 0.306, 0.324, 0.33, 0.333, 0.331, 0.323, 0.311,
      0.298, 0.285, 0.269, 0.25, 0.231, 0.214, 0.199, 0.185, 0.169, 0.157,
      0.149, 0.145, 0.142, 0.141, 0.141, 0.141, 0.143, 0.147, 0.152, 0.154,
      0.15, 0.144, 0.136, 0.132, 0.135, 0.147,
    ],
    Lab(50.06, -4.51, -22.28),
  ),
  (
    'red',
    [
      0.05, 0.049, 0.048, 0.047, 0.047, 0.047, 0.047, 0.047, 0.046, 0.045,
      0.044, 0.044, 0.045, 0.046, 0.047, 0.048, 0.049, 0.05, 0.054, 0.06,
      0.072, 0.104, 0.178, 0.312, 0.467, 0.581, 0.644, 0.675, 0.69, 0.698,
      0.706, 0.715, 0.724, 0.73, 0.734, 0.738,
    ],
    Lab(42.28, 54.10, 28.67),
  ),
  (
    'yellow',
    [
      0.058, 0.054, 0.052, 0.052, 0.053, 0.054, 0.056, 0.059, 0.067, 0.081,
      0.107, 0.152, 0.225, 0.336, 0.462, 0.559, 0.616, 0.65, 0.672, 0.694,
      0.71, 0.723, 0.731, 0.739, 0.746, 0.752, 0.758, 0.764, 0.769, 0.771,
      0.776, 0.782, 0.79, 0.796, 0.799, 0.804,
    ],
    Lab(82.28, 4.03, 80.01),
  ),
  (
    'cyan',
    [
      0.108, 0.141, 0.192, 0.236, 0.261, 0.286, 0.317, 0.353, 0.39, 0.426,
      0.446, 0.444, 0.423, 0.385, 0.337, 0.283, 0.231, 0.185, 0.146, 0.118,
      0.101, 0.09, 0.082, 0.076, 0.074, 0.073, 0.073, 0.074, 0.076, 0.077,
      0.076, 0.075, 0.073, 0.072, 0.074, 0.079,
    ],
    Lab(50.72, -28.10, -27.96),
  ),
  (
    'white 9.5 (.05 D)',
    [
      0.189, 0.255, 0.423, 0.66, 0.811, 0.862, 0.877, 0.884, 0.891, 0.896,
      0.899, 0.904, 0.907, 0.909, 0.911, 0.91, 0.911, 0.914, 0.913, 0.916,
      0.915, 0.916, 0.914, 0.915, 0.918, 0.919, 0.921, 0.923, 0.924, 0.922,
      0.922, 0.925, 0.927, 0.93, 0.93, 0.933,
    ],
    Lab(96.53, -0.47, 2.38),
  ),
  (
    'neutral 5 (.70 D)',
    [
      0.105, 0.131, 0.163, 0.18, 0.186, 0.19, 0.193, 0.194, 0.194, 0.192,
      0.191, 0.191, 0.191, 0.192, 0.192, 0.192, 0.192, 0.192, 0.192, 0.193,
      0.192, 0.192, 0.191, 0.189, 0.188, 0.186, 0.184, 0.182, 0.181, 0.179,
      0.178, 0.176, 0.174, 0.173, 0.172, 0.171,
    ],
    Lab(50.83, -0.63, -0.16),
  ),
  (
    'black 2 (1.5 D)',
    [
      0.031, 0.032, 0.032, 0.033, 0.033, 0.033, 0.033, 0.033, 0.032, 0.032,
      0.032, 0.032, 0.032, 0.032, 0.032, 0.032, 0.032, 0.032, 0.032, 0.032,
      0.032, 0.032, 0.032, 0.032, 0.032, 0.032, 0.032, 0.032, 0.032, 0.032,
      0.032, 0.032, 0.032, 0.032, 0.032, 0.033,
    ],
    Lab(20.83, 0.03, -0.40),
  ),
  (
    'green',
    [
      0.052, 0.053, 0.054, 0.055, 0.057, 0.059, 0.061, 0.066, 0.075, 0.093,
      0.125, 0.178, 0.246, 0.307, 0.337, 0.334, 0.317, 0.293, 0.262, 0.23,
      0.198, 0.165, 0.135, 0.115, 0.104, 0.098, 0.094, 0.092, 0.093, 0.097,
      0.102, 0.108, 0.113, 0.115, 0.114, 0.114,
    ],
    Lab(55.14, -37.81, 31.63),
  ),
  (
    'blue',
    [
      0.066, 0.079, 0.102, 0.146, 0.2, 0.244, 0.282, 0.309, 0.308, 0.278,
      0.231, 0.178, 0.13, 0.094, 0.07, 0.054, 0.046, 0.042, 0.039, 0.038,
      0.038, 0.038, 0.038, 0.039, 0.039, 0.04, 0.041, 0.042, 0.044, 0.045,
      0.046, 0.046, 0.048, 0.052, 0.057, 0.065,
    ],
    Lab(28.88, 14.80, -50.15),
  ),
];

void main() {
  for (final (isik, gozlemci, x, z) in [
    (Isik.d65, 10, 94.811, 107.304),
    (Isik.d65, 2, 95.047, 108.883),
    (Isik.a, 10, 111.144, 35.200),
    (Isik.tl84, 10, 103.863, 65.607),
    (Isik.d50, 2, 96.422, 82.521),
    (Isik.c, 2, 98.074, 118.232),
  ]) {
    test('beyaz nokta ${isik.ad}/$gozlemci°', () {
      final b = RenkAgirliklari.al(isik, gozlemci, 400, 10, 31).beyaz;
      expect(b.x * 100, closeTo(x, 0.03));
      expect(b.y * 100, closeTo(100, 1e-9));
      expect(b.z * 100, closeTo(z, 0.03));
    });
  }

  for (final (ad, degerler, beklenen) in _yamalar) {
    test('ColorChecker $ad: D50/2°', () {
      final lab = Reflektans(baslangicNm: 380, adimNm: 10, degerler: degerler)
          .lab(isik: Isik.d50, gozlemci: 2);
      expect(deltaE2000(lab, beklenen), lessThan(0.2), reason: '$lab');
    });
  }

  test('kusursuz beyaz ve düz gri her ışıkta nötr', () {
    for (final isik in Isik.values) {
      for (final g in [2, 10]) {
        final beyaz = Reflektans(
          baslangicNm: 400,
          adimNm: 10,
          degerler: List.filled(31, 1),
        ).lab(isik: isik, gozlemci: g);
        expect(beyaz.l, closeTo(100, 1e-6));
        expect(beyaz.kroma, lessThan(1e-6));
        // %18 gri: L* 49,496 (kapalı formül).
        final gri = Reflektans(
          baslangicNm: 360,
          adimNm: 20,
          degerler: List.filled(21, 0.18),
        ).lab(isik: isik, gozlemci: g);
        expect(gri.l, closeTo(49.496, 0.001));
        expect(gri.kroma, lessThan(1e-6));
      }
    }
  });

  test('20 nm ve 400–700 aralığı 380–730/10 nm ile neredeyse aynı', () {
    for (final (ad, degerler, _) in _yamalar) {
      final tam = Reflektans(baslangicNm: 380, adimNm: 10, degerler: degerler);
      final kisa = tam.izgaraya(400, 10, 31);
      expect(deltaE2000(tam.lab(), kisa.lab()), lessThan(0.15), reason: ad);
      expect(deltaE2000(tam.lab(), tam.izgaraya(400, 20, 16).lab()),
          lessThan(0.6),
          reason: ad);
    }
  });

  test('sınırlar', () {
    Reflektans r(List<double> d, {int b = 400, int a = 10}) =>
        Reflektans(baslangicNm: b, adimNm: a, degerler: d);
    expect(r(List.filled(31, 0.5)).gecerli, isTrue);
    expect(r(List.filled(6, 0.5)).gecerli, isFalse);
    expect(r([...List.filled(30, 0.5), -0.1]).gecerli, isFalse);
    expect(r([...List.filled(30, 0.5), double.nan]).gecerli, isFalse);
    expect(r(List.filled(31, 0.5), b: 200).gecerli, isFalse);
    expect(r(List.filled(31, 0.5), a: 0).gecerli, isFalse);
  });

  test('L*a*b* ↔ beyaza bölünmüş oranlar', () {
    const lab = Lab(42, 20, -30);
    final (x, y, z) = labdanOranlar(lab);
    final geri = oranlardanLab(x, y, z);
    expect(deltaE2000(lab, geri), lessThan(1e-9));
  });
}
