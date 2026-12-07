import 'dart:convert';
import 'dart:io' show ProcessInfo;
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

/// Bayt düzeyinde ZIP girdisi (G-601/G-602 testleri): [veri] olduğu gibi
/// (sıkıştırılmış ya da değil) yazılır; başlık alanları elle verilir.
typedef _HamGirdi = ({
  String ad,
  List<int> veri,
  int yontem,
  int bildirilen,
  int crc,
  int surum,
  int disOznitelik,
  int bayrak,
});

_HamGirdi _ham(
  String ad,
  List<int> veri, {
  int yontem = 0,
  int? bildirilen,
  int? crc,
  int surum = 20,
  int disOznitelik = 0,
  int bayrak = 0,
}) =>
    (
      ad: ad,
      veri: veri,
      yontem: yontem,
      bildirilen: bildirilen ?? veri.length,
      crc: crc ?? getCrc32(veri),
      surum: surum,
      disOznitelik: disOznitelik,
      bayrak: bayrak,
    );

/// Unix (3) ile yazılmış sembolik bağ: mod 0120777.
const int _unixSurum = (3 << 8) | 20;
const int _sembolikBag = 0xA1FF << 16;

Uint8List _hamZip(List<_HamGirdi> girdiler) {
  final yerel = BytesBuilder();
  final dizin = BytesBuilder();
  void u16(BytesBuilder b, int x) => b.add([x & 0xFF, (x >> 8) & 0xFF]);
  void u32(BytesBuilder b, int x) =>
      b.add([x & 0xFF, (x >> 8) & 0xFF, (x >> 16) & 0xFF, (x >> 24) & 0xFF]);
  for (final g in girdiler) {
    final ad = utf8.encode(g.ad);
    final konum = yerel.length;
    u32(yerel, 0x04034b50);
    u16(yerel, 20);
    u16(yerel, g.bayrak);
    u16(yerel, g.yontem);
    u16(yerel, 0);
    u16(yerel, 0x21);
    u32(yerel, g.crc);
    u32(yerel, g.veri.length);
    u32(yerel, g.bildirilen);
    u16(yerel, ad.length);
    u16(yerel, 0);
    yerel.add(ad);
    yerel.add(g.veri);

    u32(dizin, 0x02014b50);
    u16(dizin, g.surum);
    u16(dizin, 20);
    u16(dizin, g.bayrak);
    u16(dizin, g.yontem);
    u16(dizin, 0);
    u16(dizin, 0x21);
    u32(dizin, g.crc);
    u32(dizin, g.veri.length);
    u32(dizin, g.bildirilen);
    u16(dizin, ad.length);
    u16(dizin, 0);
    u16(dizin, 0);
    u16(dizin, 0);
    u16(dizin, 0);
    u32(dizin, g.disOznitelik);
    u32(dizin, konum);
    dizin.add(ad);
  }
  final dizinKonumu = yerel.length;
  final dizinBaytlari = dizin.takeBytes();
  final son = BytesBuilder()
    ..add(yerel.takeBytes())
    ..add(dizinBaytlari);
  u32(son, 0x06054b50);
  u16(son, 0);
  u16(son, 0);
  u16(son, girdiler.length);
  u16(son, girdiler.length);
  u32(son, dizinBaytlari.length);
  u32(son, dizinKonumu);
  u16(son, 0);
  return son.takeBytes();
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

  group('ön tarama (G-601, G-602)', () {
    test('1 GB bildiren sembolik bağlı ~1 MB ZIP açılmadan reddedilir', () {
      // Sıkıştırılmış veri ~1 MB; başlık 1 GB açılmış boyut bildirir.
      final zip = _hamZip([
        _ham('a.csv', _u('kod;ad\nP1;Titan')),
        _ham(
          'bag',
          Uint8List(1024 * 1024),
          yontem: 8,
          bildirilen: 1 << 30,
          crc: 0,
          surum: _unixSurum,
          disOznitelik: _sembolikBag,
        ),
      ]);
      expect(zip.length, greaterThan(1000 * 1000));
      final once = ProcessInfo.currentRss;
      expect(() => zipAc(zip), throwsA(isA<CsvOkumaHatasi>()));
      expect(
        ProcessInfo.currentRss - once,
        lessThan(200 * 1024 * 1024),
      );
    });

    test('küçük sembolik bağ da bütün arşivi reddettirir', () {
      final zip = _hamZip([
        _ham('a.csv', _u('kod')),
        _ham(
          'b.csv',
          _u('/etc/passwd'),
          surum: _unixSurum,
          disOznitelik: _sembolikBag,
        ),
      ]);
      expect(() => zipAc(zip), _hata(Metinler.zipOkunamadi));
      // Aynı mod Windows (0) sürümünde sembolik bağ sayılmaz.
      final windows = _hamZip([
        _ham('a.csv', _u('kod'), disOznitelik: _sembolikBag),
      ]);
      expect(zipAc(windows).single.bayt, isNotNull);
    });

    test('1000\'den çok girdi açılmadan reddedilir', () {
      final zip = _hamZip([
        for (var i = 0; i < AktarimSinirlari.zipGirdiEnCok + 1; i++)
          _ham('$i.txt', const []),
      ]);
      expect(() => zipAc(zip), _hata(Metinler.zipOkunamadi));
      final sinirda = _hamZip([
        for (var i = 0; i < AktarimSinirlari.zipGirdiEnCok - 1; i++)
          _ham('$i.txt', const []),
        _ham('a.csv', _u('kod')),
      ]);
      expect(zipAc(sinirda), hasLength(1));
    });

    test('bildirilen toplam 50 MB\'ı aşarsa (CSV olmasa da) reddedilir', () {
      final zip = _hamZip([
        _ham('a.csv', _u('kod')),
        _ham('b.bin', const [], bildirilen: 51 * 1024 * 1024, crc: 0),
      ]);
      expect(() => zipAc(zip), _hata(Metinler.zipIcerikCokBuyuk));
    });

    test('şifreli girdi açılmaz, diğerleri okunur', () {
      final zip = _hamZip([
        _ham('gizli.csv', _u('xxxxxxxxxxxxkod'), bayrak: 1),
        _ham('acik.csv', _u('kod')),
      ]);
      expect(zipAc(zip).map((c) => c.ad), ['acik.csv']);
      expect(
        () => zipAc(_hamZip([_ham('gizli.csv', _u('kod;ad'), bayrak: 1)])),
        _hata(Metinler.zipOkunamadi),
      );
    });

    test('CRC tutmayan girdi okunmaz (verify)', () {
      final zip = _hamZip([
        _ham('bozuk.csv', _u('kod;ad'), crc: 12345),
        _ham('saglam.csv', _u('kod')),
      ]);
      final csvler = zipAc(zip);
      expect(csvler.first.bayt, isNull);
      expect(csvler.first.hata, Metinler.csvOkunamadi);
      expect(utf8.decode(csvler.last.bayt!), 'kod');
    });
  });
}
