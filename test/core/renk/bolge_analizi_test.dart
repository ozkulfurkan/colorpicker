import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:renk_recetesi/core/renk/renk.dart';

/// [renkler] listesindeki (r, g, b) piksellerden RGBA bayt dizisi.
Uint8List rgba(List<(int, int, int)> renkler) => Uint8List.fromList([
      for (final (r, g, b) in renkler) ...[r, g, b, 255],
    ]);

List<(int, int, int)> tekrar((int, int, int) renk, int adet) =>
    List.filled(adet, renk);

void main() {
  test('düz bölge: ortalama aynı renk, uyarı yok', () {
    final s = bolgeyiAnalizEt(rgba(tekrar((120, 60, 30), 400)));
    expect(s.ortalama.sekizBit, (120, 60, 30));
    expect(s.pikselSayisi, 400);
    expect(s.doymusOran, 0);
    expect(s.deltaESapma, closeTo(0, 1e-9));
    expect(s.uyari, isNull);
    expect(s.lab.l, closeTo(Srgb.sekizBit(120, 60, 30).lab.l, 1e-9));
  });

  test('ortalama doğrusal ışıkta: siyah + beyaz → 188 (gamma ortalaması 128)',
      () {
    final s = bolgeyiAnalizEt(rgba([
      ...tekrar((0, 0, 0), 50),
      ...tekrar((255, 255, 255), 50),
    ]));
    // Doğrusal 0,5 → sRGB 0,7354 → 188.
    expect(s.ortalama.sekizBit, (188, 188, 188));
    expect(s.ortalama.r, closeTo(0.735357, 1e-6));
  });

  test('RGB (3 kanal) girişi', () {
    final bayt = Uint8List.fromList([10, 20, 30, 10, 20, 30]);
    final s = bolgeyiAnalizEt(bayt, kanalSayisi: 3);
    expect(s.pikselSayisi, 2);
    expect(s.ortalama.sekizBit, (10, 20, 30));
  });

  test('RGBA alfa yok sayılır', () {
    final bayt = Uint8List.fromList([10, 20, 30, 0, 10, 20, 30, 128]);
    expect(bolgeyiAnalizEt(bayt).ortalama.sekizBit, (10, 20, 30));
  });

  test('geçersiz giriş', () {
    expect(() => bolgeyiAnalizEt(Uint8List(0)), throwsArgumentError);
    expect(() => bolgeyiAnalizEt(Uint8List(5)), throwsArgumentError);
    expect(() => bolgeyiAnalizEt(Uint8List(6), kanalSayisi: 2),
        throwsArgumentError);
  });

  group('çok parlak (doymuş kanal ≥ 250, oran > %5)', () {
    test('%5 tam: uyarı yok', () {
      final s = bolgeyiAnalizEt(rgba([
        ...tekrar((250, 100, 100), 5),
        ...tekrar((240, 100, 100), 95),
      ]));
      expect(s.doymusOran, closeTo(0.05, 1e-12));
      expect(s.cokParlak, isFalse);
    });

    test('%6: uyarı', () {
      final s = bolgeyiAnalizEt(rgba([
        ...tekrar((100, 100, 252), 6),
        ...tekrar((100, 100, 240), 94),
      ]));
      expect(s.cokParlak, isTrue);
      expect(s.uyari, BolgeUyarisi.cokParlak);
    });

    test('249 doymuş sayılmaz', () {
      final s = bolgeyiAnalizEt(rgba(tekrar((249, 249, 249), 10)));
      expect(s.doymusOran, 0);
    });

    test('çok parlak, karışıktan önce gelir', () {
      final s = bolgeyiAnalizEt(rgba([
        ...tekrar((255, 255, 255), 50),
        ...tekrar((0, 0, 200), 50),
      ]));
      expect(s.cokParlak, isTrue);
      expect(s.karisik, isTrue);
      expect(s.uyari, BolgeUyarisi.cokParlak);
    });
  });

  group('karışık bölge (ΔE2000 sapması > 3)', () {
    test('iki ayrı renk yarı yarıya: karışık', () {
      final s = bolgeyiAnalizEt(rgba([
        ...tekrar((200, 40, 40), 50),
        ...tekrar((40, 40, 200), 50),
      ]));
      expect(s.karisik, isTrue);
      expect(s.uyari, BolgeUyarisi.karisik);
    });

    test('hafif doku (±2 seviye gürültü): karışık değil', () {
      final pikseller = <(int, int, int)>[
        for (var i = 0; i < 400; i++)
          (120 + (i % 5) - 2, 80 + (i % 3) - 1, 60 + (i % 5) - 2),
      ];
      final s = bolgeyiAnalizEt(rgba(pikseller));
      expect(s.deltaESapma, lessThan(2));
      expect(s.uyari, isNull);
    });

    test('büyük bölgede örnekleme sonucu değiştirmez (düz + iki renk)', () {
      final buyuk = bolgeyiAnalizEt(rgba([
        for (var i = 0; i < 20000; i++)
          i.isEven ? (200, 40, 40) : (40, 40, 200),
      ]));
      expect(buyuk.pikselSayisi, 20000);
      expect(buyuk.karisik, isTrue);
      final duz = bolgeyiAnalizEt(rgba(tekrar((90, 90, 90), 20000)));
      expect(duz.karisik, isFalse);
    });
  });
}
