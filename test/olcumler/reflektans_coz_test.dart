import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/features/renk_bul/veri/renk_bul.dart';
import 'package:renk_recetesi/features/olcumler/veri/olcum.dart';
import 'package:renk_recetesi/features/olcumler/olcum_formu.dart';
import 'package:renk_recetesi/core/l10n/metinler.dart';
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
      final c = reflektansCoz(
        _yuzde.map((v) => _tr(v / 100)).join('\n'),
        yuzde: false,
      );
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
        for (var i = 0; i < 26; i++) '${390 + 15 * i};20',
      ].join('\n'))
          .reflektans!;
      expect((r.baslangicNm, r.adimNm), (390, 15));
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
      expect(hata(metin, bas: 400, adim: 16), isNull);
    });

    test('eksi ve çok büyük değer', () {
      expect(hata(['-1', ...List.filled(30, '20')].join('\n')),
          ReflektansHatasi.sinirDisi);
      expect(hata(['900', ...List.filled(30, '20')].join('\n')),
          ReflektansHatasi.sinirDisi);
    });
  });

  group('koyu numune: yüzde mi oran mı tahmin edilmez', () {
    final siyah = List.filled(31, '0,8').join('\n');

    test('işaretsizse sorulur; %, seçim ya da cihaz L*a*b*\'ı karar verir', () {
      expect(reflektansCoz(siyah).hata, ReflektansHatasi.birimBelirsiz);
      for (final c in [
        reflektansCoz(siyah.replaceAll('8', '8%')),
        reflektansCoz(siyah, yuzde: true),
        reflektansCoz(siyah, cihazLab: const Lab(7, 0, 0)),
      ]) {
        expect(c.yuzdeydi, isTrue);
        expect(c.reflektans!.lab().l, closeTo(7.2, 0.1));
      }
      expect(
        reflektansCoz(siyah, cihazLab: const Lab(92, 0, 0)).yuzdeydi,
        isFalse,
      );
    });

    test('görünür bölgeyi kapsamayan veri renge çevrilmez', () {
      final c = reflektansCoz(
        List.filled(20, '45,5').join('\n'),
        baslangicNm: 500,
        adimNm: 10,
      );
      expect(c.hata, ReflektansHatasi.sinirDisi);
    });

    test('metindeki dalga boyları elle yazılan aralıktan önceliklidir', () {
      final c = reflektansCoz(
        [for (var n = 400; n <= 700; n += 10) '$n\t45,5'].join('\n'),
        baslangicNm: 400,
        adimNm: 20,
      );
      expect(c.reflektans!.adimNm, 10);
      expect(c.aralikMetinden, isTrue);
    });
  });

  group('form', () {
    CihazOlcum kayitli() => CihazOlcum(
          id: 'o1',
          receteId: 'r1',
          gecerli: true,
          lab: const Lab(69, 0, 0),
          reflektans: Reflektans(
            baslangicNm: 360,
            adimNm: 10,
            degerler: List.filled(35, 0.4),
          ),
          olusturmaZamani: DateTime.utc(2026),
          guncellemeZamani: DateTime.utc(2026),
        );

    test('kayıtlı veride bir değer düzeltilince aralık ve birim korunur', () {
      final f = OlcumFormu(olcum: kayitli());
      addTearDown(f.dispose);
      f.dalgaBoyu.text = f.dalgaBoyu.text.replaceFirst('0,4', '0,5');
      final r = f.cozum!.reflektans!;
      expect((r.baslangicNm, r.adimNm), (360, 10));
      expect(r.degerler.first, 0.5);
    });

    test('başka veri yapıştırılınca eski aralık ve birim bırakılır', () {
      final f = OlcumFormu(olcum: kayitli());
      addTearDown(f.dispose);
      f.dalgaBoyu.text = List.filled(31, '45,5').join('\n');
      final r = f.cozum!.reflektans!;
      expect((r.baslangicNm, r.adimNm), (400, 10));
      expect(r.degerler.first, closeTo(0.455, 1e-12));
    });

    test('yalnız yoğunluk ve boş ölçüm nedenini söyler', () {
      final f = OlcumFormu();
      addTearDown(f.dispose);
      expect(f.dogrula(zorunlu: true), f.lOdak);
      expect(f.labHatasi(LabBileseni.l), Metinler.olcumDegeriYok);
      f.yogunluk.text = '0,6';
      f.dogrula();
      expect(f.labHatasi(LabBileseni.l), Metinler.yalnizYogunluk);
      f
        ..l.text = '40'
        ..a.text = '1'
        ..b.text = '2'
        ..tekrar.text = '0';
      expect(f.dogrula(), f.tekrarOdak);
    });
  });
}
