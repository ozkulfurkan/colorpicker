import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/features/olcumler/veri/reflektans_coz.dart';

/// 31 uydurma değer (%).
final _yuzde = [for (var i = 0; i < 31; i++) 10 + i * 2.5];

String _tr(double v) => v.toString().replaceAll('.', ',');

void main() {
  void beklenen(ReflektansCozumu c, {int bas = 400, int adim = 10}) {
    expect(c.hata, isNull, reason: '${c.hata} ${c.ayrinti}');
    expect(c.reflektans!.baslangicNm, bas);
    expect(c.reflektans!.adimNm, adim);
    expect(c.reflektans!.degerler, hasLength(31));
    expect(c.reflektans!.degerler.first, closeTo(0.10, 1e-12));
    expect(c.reflektans!.degerler.last, closeTo(0.85, 1e-12));
  }

  group('yalnız değerler', () {
    test('Excel sütunu, Türkçe ondalık, yüzde', () {
      final c = reflektansCoz(_yuzde.map(_tr).join('\r\n'));
      beklenen(c);
      expect(c.yuzdeydi, isTrue);
    });

    test('Excel satırı (sekme)', () {
      beklenen(reflektansCoz(_yuzde.map(_tr).join('\t')));
    });

    test('noktalı virgüllü ve boşluklu', () {
      beklenen(reflektansCoz(_yuzde.map(_tr).join('; ')));
      beklenen(reflektansCoz(_yuzde.map(_tr).join('  ')));
    });

    test('virgülle ayrılmış, noktalı ondalık', () {
      beklenen(reflektansCoz(_yuzde.join(',')));
      beklenen(reflektansCoz(_yuzde.join(', ')));
    });

    test('0–1 oranı', () {
      final c = reflektansCoz(_yuzde.map((v) => _tr(v / 100)).join('\n'));
      beklenen(c);
      expect(c.yuzdeydi, isFalse);
    });

    test('% işareti küçük değerleri de yüzde yapar', () {
      final c = reflektansCoz(
        [for (var i = 0; i < 31; i++) '%${_tr(1 + i / 100)}'].join('\n'),
      );
      expect(c.yuzdeydi, isTrue);
      expect(c.reflektans!.degerler.first, closeTo(0.01, 1e-12));
    });

    for (final (sayi, bas, adim) in const [
      (16, 400, 20),
      (31, 400, 10),
      (36, 380, 10),
      (39, 360, 10),
      (43, 360, 10),
      (61, 400, 5),
      (81, 380, 5),
    ]) {
      test('$sayi değer → $bas nm, $adim nm adım', () {
        final r = reflektansCoz(List.filled(sayi, '45,5').join('\n'));
        expect(r.reflektans!.baslangicNm, bas);
        expect(r.reflektans!.adimNm, adim);
      });
    }
  });

  group('dalga boylarıyla birlikte', () {
    final nm = [for (var i = 0; i < 31; i++) 400 + 10 * i];

    test('iki sütun, başlıklı', () {
      beklenen(reflektansCoz([
        'Dalga boyu\tReflektans',
        for (var i = 0; i < 31; i++) '${nm[i]}\t${_tr(_yuzde[i])}',
      ].join('\n')));
    });

    test('iki satır', () {
      beklenen(reflektansCoz(
        '${nm.join(';')}\n${_yuzde.map(_tr).join(';')}',
      ));
    });

    test('"400nm" ve "R400" başlıkları', () {
      beklenen(reflektansCoz([
        for (var i = 0; i < 31; i++) '${nm[i]}nm;${_tr(_yuzde[i])}',
      ].join('\n')));
      beklenen(reflektansCoz(
        '${nm.map((n) => 'R$n').join(';')}\n${_yuzde.map(_tr).join(';')}',
      ));
      beklenen(reflektansCoz([
        for (var i = 0; i < 31; i++) '${nm[i]} nm ${_tr(_yuzde[i])}',
      ].join('\n')));
    });

    test('yaygın olmayan aralık dalga boyundan okunur', () {
      final r = reflektansCoz([
        for (var i = 0; i < 12; i++) '${410 + 25 * i};20',
      ].join('\n'))
          .reflektans!;
      expect((r.baslangicNm, r.adimNm), (410, 25));
    });
  });

  group('okunamayanlar', () {
    ReflektansHatasi? hata(String s, {int? bas, int? adim}) =>
        reflektansCoz(s, baslangicNm: bas, adimNm: adim).hata;

    test('boş, sayı yok', () {
      expect(hata('  \n'), ReflektansHatasi.bos);
      expect(hata('Dalga boyu'), ReflektansHatasi.bos);
    });

    test('bozuk parça söylenir', () {
      final c = reflektansCoz('12,5\n13,1x\n14');
      expect(c.hata, ReflektansHatasi.sayiDegil);
      expect(c.ayrinti, '13,1x');
    });

    test('virgül hem ondalık hem ayırıcı', () {
      expect(hata(List.filled(31, '0,12').join(',')),
          ReflektansHatasi.virgulBelirsiz);
    });

    test('az değer', () => expect(hata('1\n2\n3'), ReflektansHatasi.azDeger));

    test('aralık sorulur, verilince okunur', () {
      final metin = List.filled(20, '30').join('\n');
      expect(hata(metin), ReflektansHatasi.aralikBilinmiyor);
      expect(hata(metin, bas: 400, adim: 15), isNull);
    });

    test('eksi ve çok büyük değer', () {
      expect(hata(['-1', ...List.filled(30, '20')].join('\n')),
          ReflektansHatasi.sinirDisi);
      expect(hata(['900', ...List.filled(30, '20')].join('\n')),
          ReflektansHatasi.sinirDisi);
    });
  });
}
