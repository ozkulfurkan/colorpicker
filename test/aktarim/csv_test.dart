import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/features/aktarim/veri/csv.dart';
import 'package:renk_recetesi/features/aktarim/veri/windows1254.dart';

Uint8List _u(String s) => Uint8List.fromList(utf8.encode(s));

void main() {
  group('csvOku', () {
    test('noktalı virgül, CRLF, BOM; boş satır atlanır, numara ilerler', () {
      final t = csvOku(Uint8List.fromList([
        0xEF, 0xBB, 0xBF, //
        ...utf8.encode('kod;ad\r\nP1;Titan\r\n;\r\n\r\nP2;Kırmızı\r\n'),
      ]));
      expect(t.ayirici, ';');
      expect(t.ondalikVirgul, isTrue);
      expect(t.baslik, ['kod', 'ad']);
      expect(t.satirlar.map((s) => s.satirNo), [2, 5]);
      expect(t.satirlar.last.hucreler, ['P2', 'Kırmızı']);
    });

    test('virgül ve sekme ayırıcı başlıktan tanınır', () {
      expect(csvOku(_u('kod,ad\nP1,A')).ayirici, ',');
      expect(csvOku(_u('kod,ad\nP1,A')).ondalikVirgul, isFalse);
      expect(csvOku(_u('kod\tad\nP1\tA')).ayirici, '\t');
      // Başlıkta `;` varsa veri satırındaki `,` ayırıcı sayılmaz.
      final t = csvOku(_u('kod;ad\nP1;1,25'));
      expect(t.satirlar.single.hucreler, ['P1', '1,25']);
    });

    test('tırnaklı alan: ayırıcı, "" ve çok satırlı hücre', () {
      final t = csvOku(
        _u('kod;notlar;x\r\nP1;"a;b ""c""\r\nikinci satır";son\r\nP2;d;e'),
      );
      expect(t.satirlar[0].hucreler, ['P1', 'a;b "c"\nikinci satır', 'son']);
      // Çok satırlı hücre Excel'de tek satırdır.
      expect(t.satirlar[1].satirNo, 3);
    });

    test('yalnız LF ve yalnız CR satır sonları', () {
      expect(csvOku(_u('a;b\nx;y\n')).satirlar.single.hucreler, ['x', 'y']);
      expect(csvOku(_u('a;b\rx;y')).satirlar.single.hucreler, ['x', 'y']);
    });

    test('BOM yoksa UTF-8; geçersiz UTF-8 ise Windows-1254', () {
      expect(csvOku(_u('ad\nŞeffaf')).satirlar.single.hucreler, ['Şeffaf']);
      // "ad\nŞİĞışğ" Windows-1254 baytları.
      final t = csvOku(Uint8List.fromList(
          [0x61, 0x64, 0x0A, 0xDE, 0xDD, 0xD0, 0xFD, 0xFE, 0xF0, 0x80]));
      expect(t.satirlar.single.hucreler.single, 'ŞİĞışğ€');
    });

    test('bozuk dosyalar CsvOkumaHatasi', () {
      void hata(Uint8List b, String neden) => expect(
            () => csvOku(b),
            throwsA(
                isA<CsvOkumaHatasi>().having((h) => h.neden, 'neden', neden)),
          );
      hata(_u(''), Metinler.csvOkunamadi);
      hata(_u('\n\n'), Metinler.csvOkunamadi);
      hata(_u('kod;ad\nP1;"kapanmayan'), Metinler.csvOkunamadi);
      hata(Uint8List.fromList([0x61, 0x00, 0x62]), Metinler.csvOkunamadi);
      hata(Uint8List.fromList([0xFF, 0xFE, 0x61, 0x00]), Metinler.csvOkunamadi);
      hata(
        Uint8List.fromList([0xEF, 0xBB, 0xBF, 0xC3, 0x28]),
        Metinler.csvOkunamadi,
      );
      hata(
        Uint8List(AktarimSinirlari.csvBaytEnCok + 1),
        Metinler.aktarimDosyaCokBuyuk,
      );
    });

    test('satır sınırı: 20.000 geçer, 20.001 hata', () {
      String dosya(int n) =>
          'kod\n${List.generate(n, (i) => 'P$i').join('\n')}';
      expect(csvOku(_u(dosya(20000))).satirlar, hasLength(20000));
      expect(
        () => csvOku(_u(dosya(20001))),
        throwsA(isA<CsvOkumaHatasi>()
            .having((h) => h.neden, 'neden', Metinler.satirCokFazla)),
      );
    });
  });

  group('csvYaz', () {
    test('BOM, ;, CRLF, tırnaklama; okununca aynı hücreler', () {
      final satirlar = [
        ['kod', 'notlar'],
        ['P1', 'a;b "c"\nd'],
        ['P2', ''],
      ];
      final b = csvYaz(satirlar);
      expect(b.sublist(0, 3), [0xEF, 0xBB, 0xBF]);
      final metin = utf8.decode(b.sublist(3));
      expect(metin, 'kod;notlar\r\nP1;"a;b ""c""\nd"\r\nP2;\r\n');
      final t = csvOku(b);
      expect([t.baslik, ...t.satirlar.map((s) => s.hucreler)], satirlar);
    });
  });

  group('formül koruması', () {
    test('tehlikeli başlangıca \' eklenir ve geri alınır', () {
      for (final m in ['=1+1', '+90', '-ABC', '@SUM(A1)', '\tx', '\rx']) {
        expect(formulKoru(m), "'$m");
        expect(formulKorumasiniKaldir(formulKoru(m)), m);
      }
      expect(formulKoru('Titan'), 'Titan');
      expect(formulKoru(''), '');
      // Yalnız bu karakterlerden biri izliyorsa ' atılır.
      expect(formulKorumasiniKaldir("'abc"), "'abc");
      expect(formulKorumasiniKaldir("'"), "'");
    });

    test('zaten korumalı görünen metin gidiş-dönüşte bozulmaz (G-603)', () {
      for (final m in ["'=x", "'-madde", "'+1", "''=x"]) {
        expect(formulKoru(m), "'$m");
        expect(formulKorumasiniKaldir(formulKoru(m)), m);
      }
      // `'` sonrası tehlikesiz karakter: dokunulmaz.
      expect(formulKoru("'abc"), "'abc");
    });
  });

  test('windows1254Coz ASCII ve tanımsız bayt', () {
    expect(windows1254Coz([0x41, 0x81, 0xE7]), 'A�ç');
  });
}
