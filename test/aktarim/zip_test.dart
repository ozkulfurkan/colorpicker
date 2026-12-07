import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/features/aktarim/veri/csv.dart';
import 'package:renk_recetesi/features/aktarim/veri/zip.dart';

Uint8List _u(String s) => Uint8List.fromList(utf8.encode(s));

Uint8List _zip(Map<String, List<int>> dosyalar) {
  final a = Archive();
  dosyalar.forEach((ad, b) => a.add(ArchiveFile.bytes(ad, b)));
  return ZipEncoder().encodeBytes(a);
}

/// [zip]'teki bütün girdilerin bildirilen açılmış boyutunu [boyut] yapar
/// (yerel başlık + merkezi dizin): yalan söyleyen başlık.
Uint8List _boyutuDegistir(Uint8List zip, int boyut) {
  final b = Uint8List.fromList(zip);
  final v = ByteData.sublistView(b);
  for (var i = 0; i + 4 <= b.length; i++) {
    final imza = v.getUint32(i, Endian.little);
    if (imza == 0x04034b50) v.setUint32(i + 22, boyut, Endian.little);
    if (imza == 0x02014b50) v.setUint32(i + 24, boyut, Endian.little);
  }
  return b;
}

Matcher _hata(String neden) =>
    throwsA(isA<CsvOkumaHatasi>().having((h) => h.neden, 'neden', neden));

void main() {
  test('yaz → oku: kökteki CSV\'ler sırayla döner', () {
    final zip = zipYaz([
      ('pigmentler.csv', _u('kod;ad')),
      ('OKU-BENI.txt', _u('bilgi')),
      ('receteler.csv', _u('kod;renk_adi')),
    ]);
    expect(zipMi(zip), isTrue);
    final csvler = zipAc(zip);
    expect(csvler.map((c) => c.ad), ['pigmentler.csv', 'receteler.csv']);
    expect(utf8.decode(csvler.first.bayt!), 'kod;ad');
  });

  test('klasör, yol geçişi, gizli ve CSV olmayan girdiler yok sayılır', () {
    final zip = _zip({
      'alt/pigmentler.csv': _u('x'),
      '../kacak.csv': _u('x'),
      '..\\kacak2.csv': _u('x'),
      '__MACOSX/._a.csv': _u('x'),
      '.gizli.csv': _u('x'),
      'resim.png': _u('x'),
      'RECETELER.CSV': _u('kod'),
    });
    expect(zipAc(zip).map((c) => c.ad), ['RECETELER.CSV']);
  });

  test('içinde CSV yoksa ya da bozuksa zipOkunamadi', () {
    expect(() => zipAc(_zip({'a.txt': _u('x')})), _hata(Metinler.zipOkunamadi));
    expect(
      () => zipAc(Uint8List.fromList([0x50, 0x4B, 0x03, 0x04, 1, 2, 3])),
      _hata(Metinler.zipOkunamadi),
    );
    expect(zipMi(_u('kod;ad')), isFalse);
  });

  test('ZIP 20 MB sınırı', () {
    final b = Uint8List(AktarimSinirlari.zipBaytEnCok + 1)
      ..setAll(0, [0x50, 0x4B, 0x03, 0x04]);
    expect(() => zipAc(b), _hata(Metinler.zipCokBuyuk));
  });

  test('5 MB\'tan büyük CSV o girdide hata, diğerleri okunur', () {
    final zip = _zip({
      'buyuk.csv': Uint8List(AktarimSinirlari.csvBaytEnCok + 1),
      'kucuk.csv': _u('kod'),
    });
    final csvler = zipAc(zip);
    expect(csvler.first.hata, Metinler.aktarimDosyaCokBuyuk);
    expect(csvler.last.bayt, isNotNull);
  });

  test('açılmış toplam 50 MB sınırı (zip bombası)', () {
    final dort = Uint8List(4 * 1024 * 1024);
    final zip = _zip({
      for (var i = 0; i < 13; i++) 'p$i.csv': dort,
    });
    // Sıkıştırılmış hâli küçük; açılmış 52 MB.
    expect(zip.length, lessThan(1024 * 1024));
    expect(() => zipAc(zip), _hata(Metinler.zipIcerikCokBuyuk));
  });

  test('bildirilen boyutu yalan söyleyen girdi açılmaz', () {
    final zip = _boyutuDegistir(
      _zip({'bomba.csv': Uint8List(3 * 1024 * 1024)}),
      100,
    );
    final csvler = zipAc(zip);
    expect(csvler.single.bayt, isNull);
    expect(csvler.single.hata, isNotNull);
  });
}
