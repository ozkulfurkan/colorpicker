import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/features/pigmentler/sayi_bicimi.dart';

void main() {
  group('fiyatCoz', () {
    test('virgül ve nokta ondalık ayırıcı kabul edilir', () {
      expect(fiyatCoz('245,5'), 245.5);
      expect(fiyatCoz('245.50'), 245.5);
      expect(fiyatCoz(' 12 '), 12);
      expect(fiyatCoz(',5'), 0.5);
      expect(fiyatCoz('0'), 0);
    });

    test('eksi değer sayı olarak döner (sınırı form denetler)', () {
      expect(fiyatCoz('-5'), -5);
    });

    test('sayı olmayanlar null', () {
      for (final metin in ['', ' ', 'abc', '12,5,3', '1.245,50', '1e3',
          'NaN', 'Infinity', '-', '12a']) {
        expect(fiyatCoz(metin), isNull, reason: metin);
      }
    });

    test('sonlu olmayan değer null (G-201: 400 haneli sayı)', () {
      expect(fiyatCoz('9' * 400), isNull);
      expect(fiyatCoz('1000000'), 1e6);
    });
  });

  group('fiyatOndalikSayisi', () {
    test('ayırıcıdan sonraki hane sayısı', () {
      expect(fiyatOndalikSayisi('245'), 0);
      expect(fiyatOndalikSayisi('245,5'), 1);
      expect(fiyatOndalikSayisi(' 245.50 '), 2);
      expect(fiyatOndalikSayisi('0,125'), 3);
      expect(fiyatOndalikSayisi('12,'), 0);
    });
  });

  group('fiyatYaz', () {
    test('virgülle, gereksiz ",0" olmadan', () {
      expect(fiyatYaz(245.5), '245,5');
      expect(fiyatYaz(245), '245');
      expect(fiyatYaz(0.25), '0,25');
    });

    test('yazılan metin geri çözülünce aynı sayı', () {
      for (final fiyat in [0.0, 1.5, 245.5, 1234.75]) {
        expect(fiyatCoz(fiyatYaz(fiyat)), fiyat);
      }
    });

    test('bilimsel gösterim yok (UI-206)', () {
      expect(fiyatYaz(0.0000001), '0,0000001');
      expect(fiyatYaz(1e6), '1000000');
      expect(fiyatYaz(1e21), '1000000000000000000000');
      expect(fiyatYaz(0.1 + 0.2), '0,30000000000000004');
      expect(fiyatYaz(-0.0), '0');
    });
  });

  group('sicaklikCoz', () {
    test('yalnız rakamlar', () {
      expect(sicaklikCoz('220'), 220);
      expect(sicaklikCoz(' 180 '), 180);
      expect(sicaklikCoz(''), isNull);
      expect(sicaklikCoz('22.5'), isNull);
      expect(sicaklikCoz('-10'), isNull);
      expect(sicaklikCoz('99999999999999999999999'), isNull);
    });
  });
}
