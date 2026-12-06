import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/veri/kimlik.dart';

void main() {
  test('yeniKimlik UUID v4 biçiminde üretir', () {
    for (var i = 0; i < 200; i++) {
      final kimlik = yeniKimlik();
      expect(kimlik, hasLength(36));
      expect(uuidV4Deseni.hasMatch(kimlik), isTrue, reason: kimlik);
    }
  });

  test('yeniKimlik her çağrıda farklı değer verir', () {
    final kimlikler = {for (var i = 0; i < 1000; i++) yeniKimlik()};
    expect(kimlikler, hasLength(1000));
  });

  test('uuidV4Deseni geçersiz değerleri reddeder', () {
    expect(uuidV4Deseni.hasMatch(''), isFalse);
    // Sürüm 1 (v4 değil).
    expect(
      uuidV4Deseni.hasMatch('3f2b8c1e-9a4d-1e2f-8b1a-0c5d7e9f1a2b'),
      isFalse,
    );
    // Varyant hatalı.
    expect(
      uuidV4Deseni.hasMatch('3f2b8c1e-9a4d-4e2f-cb1a-0c5d7e9f1a2b'),
      isFalse,
    );
  });
}
