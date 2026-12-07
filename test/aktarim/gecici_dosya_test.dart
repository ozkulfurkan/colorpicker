import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/features/aktarim/gecici/gecici_dosya.dart';

void main() {
  test('geçici dosya iş sırasında var, sonra silinir (G-605)', () async {
    late String yol;
    final sonuc = await geciciDosyaIle(
      'rapor.csv',
      Uint8List.fromList([1, 2, 3]),
      (y) async {
        yol = y;
        expect(File(y).readAsBytesSync(), [1, 2, 3]);
        expect(y, endsWith('rapor.csv'));
        return 7;
      },
    );
    expect(sonuc, 7);
    expect(File(yol).existsSync(), isFalse);
    expect(File(yol).parent.existsSync(), isFalse);
  });

  test('iş hata atsa da geçici dosya silinir', () async {
    late String yol;
    await expectLater(
      geciciDosyaIle('a.zip', Uint8List(1), (y) async {
        yol = y;
        throw StateError('paylaşım hatası');
      }),
      throwsStateError,
    );
    expect(File(yol).existsSync(), isFalse);
  });
}
