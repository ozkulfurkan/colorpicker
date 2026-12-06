import 'package:flutter_test/flutter_test.dart';
import 'package:renk_recetesi/core/renk/renk.dart';

void labYakin(Lab gercek, Lab beklenen, double tol) {
  expect(gercek.l, closeTo(beklenen.l, tol), reason: 'L*');
  expect(gercek.a, closeTo(beklenen.a, tol), reason: 'a*');
  expect(gercek.b, closeTo(beklenen.b, tol), reason: 'b*');
}

void main() {
  group('sRGB → L*a*b* bilinen değerler', () {
    test('beyaz → L 100, a 0, b 0', () {
      labYakin(Srgb.sekizBit(255, 255, 255).lab, const Lab(100, 0, 0), 1e-3);
    });

    test('siyah → L 0, a 0, b 0', () {
      labYakin(Srgb.sekizBit(0, 0, 0).lab, const Lab(0, 0, 0), 1e-9);
    });

    test('orta gri 128 → L 53,585, nötr', () {
      labYakin(Srgb.sekizBit(128, 128, 128).lab, const Lab(53.585, 0, 0), 1e-3);
    });

    test('nötr griler a* = b* = 0', () {
      for (var v = 0; v <= 255; v += 15) {
        final lab = Srgb.sekizBit(v, v, v).lab;
        expect(lab.a.abs(), lessThan(1e-6), reason: 'gri $v');
        expect(lab.b.abs(), lessThan(1e-6), reason: 'gri $v');
      }
    });

    test('saf kırmızı, yeşil, mavi (yaygın referans, ±0,01)', () {
      labYakin(Srgb.sekizBit(255, 0, 0).lab,
          const Lab(53.2408, 80.0925, 67.2032), 0.01);
      labYakin(Srgb.sekizBit(0, 255, 0).lab,
          const Lab(87.7347, -86.1827, 83.1793), 0.01);
      labYakin(Srgb.sekizBit(0, 0, 255).lab,
          const Lab(32.2970, 79.1875, -107.8602), 0.01);
    });

    test('beyaz XYZ = D65 beyaz noktası', () {
      final xyz = Srgb.sekizBit(255, 255, 255).xyz;
      expect(xyz.x, closeTo(0.95047, 1e-5));
      expect(xyz.y, closeTo(1.0, 1e-5));
      expect(xyz.z, closeTo(1.08883, 1e-5));
    });
  });

  group('Aktarım işlevi', () {
    test('uçlar ve doğrusal parça sınırı', () {
      expect(srgbdenDogrusala(0), 0);
      expect(srgbdenDogrusala(1), closeTo(1, 1e-12));
      expect(srgbdenDogrusala(0.04045), closeTo(0.04045 / 12.92, 1e-12));
      expect(srgbdenDogrusala(0.5), closeTo(0.214041, 1e-6));
      expect(dogrusaldanSrgbye(0.0031308), closeTo(0.0031308 * 12.92, 1e-9));
    });

    test('tablo işlevle aynı', () {
      for (var i = 0; i < 256; i++) {
        expect(sekizBitDogrusal[i], srgbdenDogrusala(i / 255));
      }
    });

    test('gidiş-dönüş tüm 8 bit değerlerde', () {
      for (var i = 0; i < 256; i++) {
        expect(dogrusaldanSrgbye(srgbdenDogrusala(i / 255)),
            closeTo(i / 255, 1e-12));
      }
    });
  });

  group('Gidiş-dönüş', () {
    test('sRGB → Lab → sRGB 8 bit değerleri korur', () {
      for (var r = 0; r <= 255; r += 51) {
        for (var g = 0; g <= 255; g += 51) {
          for (var b = 0; b <= 255; b += 51) {
            final geri = Srgb.sekizBit(r, g, b).lab.srgb;
            expect(geri.r, closeTo(r / 255, 1e-9));
            expect(geri.g, closeTo(g / 255, 1e-9));
            expect(geri.b, closeTo(b / 255, 1e-9));
            expect(geri.sekizBit, (r, g, b));
          }
        }
      }
    });

    test('koyu renklerde (doğrusal L* parçası) Lab → XYZ → Lab', () {
      for (final lab in const [Lab(2, 1, -1), Lab(5, 0, 0), Lab(7.9, -3, 4)]) {
        labYakin(lab.xyz.lab, lab, 1e-9);
      }
    });
  });

  group('B12 aralığı', () {
    test('aralikta ve sinirli', () {
      expect(const Lab(50, 0, 0).aralikta, isTrue);
      expect(const Lab(100, 127, -128).aralikta, isTrue);
      expect(const Lab(100.1, 0, 0).aralikta, isFalse);
      expect(const Lab(50, -128.5, 0).aralikta, isFalse);
      expect(const Lab(50, 0, 127.2).aralikta, isFalse);
      expect(const Lab(-1, 200, -300).sinirli, const Lab(0, 127, -128));
      expect(const Lab(42, 3, -28).sinirli, const Lab(42, 3, -28));
    });

    test('tüm sRGB küpü B12 aralığında (b* mavide −107,9)', () {
      for (var r = 0; r <= 255; r += 17) {
        for (var g = 0; g <= 255; g += 17) {
          for (var b = 0; b <= 255; b += 17) {
            expect(Srgb.sekizBit(r, g, b).lab.aralikta, isTrue);
          }
        }
      }
    });

    test('kroma', () {
      expect(const Lab(50, 3, 4).kroma, closeTo(5, 1e-12));
    });
  });

  test('sekizBit kırpar ve yuvarlar', () {
    expect(const Srgb(-0.1, 0.5, 1.2).sekizBit, (0, 128, 255));
  });

  test('eşitlik ve hashCode', () {
    expect(const Lab(1, 2, 3), const Lab(1, 2, 3));
    expect(const Lab(1, 2, 3).hashCode, const Lab(1, 2, 3).hashCode);
    expect(const Srgb(1, 0, 0) == const Srgb(0, 1, 0), isFalse);
  });
}
