import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/veri/girdi_sinirlari.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/features/aktarim/veri/aktarim_bicimi.dart';

void main() {
  test('başlık anahtarı: trim, Türkçe harf, büyük/küçük harf, boşluk', () {
    expect(baslikAnahtari(' Renk_Adı '), 'renk_adi');
    expect(baslikAnahtari('KG FİYATI'), 'kg_fiyati');
    expect(baslikAnahtari('﻿kod'), 'kod');
    expect(baslikAnahtari('isı-dayanımı-c'), 'isi_dayanimi_c');
  });

  test('tür tanıma başlıktan', () {
    expect(turuTani({'kod', 'ad', 'renk_ailesi', 'tip'}), DosyaTuru.pigmentler);
    expect(turuTani({'kod', 'ad', 'tip'}), DosyaTuru.bazMalzemeler);
    expect(turuTani({'kod', 'renk_adi', 'baz_kod'}), DosyaTuru.receteler);
    expect(
      turuTani({'recete_kod', 'pigment_kod', 'oran_phr'}),
      DosyaTuru.recetePigmentleri,
    );
    expect(turuTani({'a', 'b'}), isNull);
    expect(turuTani({'kod', 'ad'}), isNull);
  });

  group('sayiOku', () {
    Okunan<double> oku(String h, {bool virgul = true}) => sayiOku(
          h,
          virgul: virgul,
          zorunlu: true,
          ondalikEnCok: 3,
          alt: 0,
          ust: GirdiSinirlari.oranPhrEnCok,
          altHaric: true,
          ornek: '1,25',
        );

    test('virgül dosyası', () {
      expect(oku('1,25').deger, 1.25);
      expect(oku(' 12 ').deger, 12);
      expect(oku('1,2500').deger, 1.25); // sondaki sıfırlar sayılmaz
      expect(oku('1.25').hata, Metinler.csvOndalikVirgul);
      expect(oku('1.250').hata, Metinler.csvOndalikVirgul);
      expect(oku('abc').hata, Metinler.csvSayiDegil('1,25'));
      expect(oku('1 250').hata, Metinler.csvSayiDegil('1,25'));
      expect(oku('').hata, Metinler.csvBos);
      expect(oku('0').hata, Metinler.csvSifirdanBuyuk);
      expect(oku('-1').hata, Metinler.csvSifirdanBuyuk);
      expect(oku('1000,5').hata, Metinler.csvAralik('0', '1000'));
      expect(oku('1,2345').hata, Metinler.csvOndalikSayisi(3));
    });

    test('-0 alt sınırı 0 olan alanda 0.0 olur (B-K5-02)', () {
      for (final h in ['-0', '-0,0', '+0']) {
        final o = sayiOku(h,
            virgul: true,
            zorunlu: true,
            ondalikEnCok: 2,
            alt: 0,
            ust: 10,
            ornek: '1');
        expect(o.hata, isNull);
        expect(o.deger, 0.0);
        expect(o.deger!.isNegative, isFalse, reason: h);
      }
      // Sıfırdan büyük olması gereken alanda yine reddedilir.
      expect(oku('-0').hata, Metinler.csvSifirdanBuyuk);
    });

    test('nokta dosyası', () {
      expect(oku('1.25', virgul: false).deger, 1.25);
      expect(oku('1,25', virgul: false).hata, Metinler.csvOndalikNokta);
      expect(oku('x', virgul: false).hata, Metinler.csvSayiDegil('1.25'));
    });

    test('isteğe bağlı boş → null', () {
      final o = sayiOku('',
          virgul: true,
          zorunlu: false,
          ondalikEnCok: 2,
          alt: 0,
          ust: 1,
          ornek: '1');
      expect(o.deger, isNull);
      expect(o.hata, isNull);
    });
  });

  test('tamSayiOku', () {
    Okunan<int> oku(String h) =>
        tamSayiOku(h, virgul: true, alt: 0, ust: 500, ornek: '220');
    expect(oku('220').deger, 220);
    expect(oku('220,0').deger, 220);
    expect(oku('220,5').hata, Metinler.csvTamSayi);
    expect(oku('501').hata, Metinler.csvAralik('0', '500'));
    expect(oku('').deger, isNull);
    expect(oku('yüksek').hata, Metinler.csvSayiDegil('220'));
  });

  test('evetHayirOku', () {
    for (final e in ['evet', 'EVET', 'e', '1', 'true', 'True']) {
      expect(evetHayirOku(e, varsayilan: false).deger, isTrue, reason: e);
    }
    for (final h in ['hayır', 'HAYIR', 'hayir', 'h', '0', 'false']) {
      expect(evetHayirOku(h, varsayilan: true).deger, isFalse, reason: h);
    }
    expect(evetHayirOku('', varsayilan: true).deger, isTrue);
    expect(evetHayirOku('belki', varsayilan: true).hata, Metinler.csvEvetHayir);
  });

  test('listeOku: Türkçe ad, ASCII anahtar, duyarsız; liste enum\'dan', () {
    Okunan<RenkAilesi> aile(String h) => listeOku(
          h,
          RenkAilesi.values,
          Metinler.renkAilesiAdi,
          zorunlu: true,
        );
    expect(aile('Kırmızı').deger, RenkAilesi.kirmizi);
    expect(aile('KIRMIZI').deger, RenkAilesi.kirmizi);
    expect(aile('kirmizi').deger, RenkAilesi.kirmizi);
    expect(aile('Şeffaf').deger, RenkAilesi.seffaf);
    expect(aile('').hata, Metinler.csvBos);
    expect(
      aile('Lacivert').hata,
      Metinler.csvGecersizDeger(
        'Lacivert',
        RenkAilesi.values.map(Metinler.renkAilesiAdi).join(', '),
      ),
    );
    Okunan<BazMalzemeTipi> baz(String h) => listeOku(
          h,
          BazMalzemeTipi.values,
          Metinler.bazMalzemeTipiAdi,
          zorunlu: true,
        );
    expect(baz('PVC Mikrolayt').deger, BazMalzemeTipi.pvc_mikrolayt);
    expect(baz('pvc_airblow').deger, BazMalzemeTipi.pvc_airblow);
    final durum = listeOku(
      '',
      ReceteDurumu.values,
      Metinler.receteDurumuAdi,
      zorunlu: false,
      varsayilan: ReceteDurumu.deneme,
    );
    expect(durum.deger, ReceteDurumu.deneme);
    expect(
      listeOku('onaylı', ReceteDurumu.values, Metinler.receteDurumuAdi,
              zorunlu: false)
          .deger,
      ReceteDurumu.onayli,
    );
  });

  test('tarihOku', () {
    final simdi = DateTime(2026, 12, 7);
    expect(
        tarihOku('07.12.2026', simdi: simdi).deger, DateTime.utc(2026, 12, 7));
    expect(tarihOku('7.1.2026', simdi: simdi).deger, DateTime.utc(2026, 1, 7));
    expect(
        tarihOku('2026-12-07', simdi: simdi).deger, DateTime.utc(2026, 12, 7));
    expect(tarihOku('', simdi: simdi).deger, isNull);
    expect(tarihOku('31.02.2026', simdi: simdi).hata, Metinler.csvTarihBicim);
    expect(tarihOku('12/07/2026', simdi: simdi).hata, Metinler.csvTarihBicim);
    expect(tarihOku('01.01.1999', simdi: simdi).hata,
        Metinler.csvTarihAralik(2031));
    expect(tarihOku('01.01.2032', simdi: simdi).hata,
        Metinler.csvTarihAralik(2031));
  });

  test('kodOku: formla aynı kural', () {
    expect(kodOku(' p-ğ1 ').deger, 'P-G1');
    expect(kodOku('').hata, Metinler.csvBos);
    expect(kodOku('A B').hata, Metinler.csvKodKarakter);
    expect(kodOku('A' * 21).hata, Metinler.csvCokUzun(20));
    expect(kodOku("'-ABC").deger, '-ABC'); // formül koruması kalkar
  });

  test('metinOku: kırp, temizle, uzunluk, formül koruması', () {
    expect(metinOku('  Titan  ', zorunlu: true, enCok: 80).deger, 'Titan');
    expect(metinOku('   ', zorunlu: true, enCok: 80).hata, Metinler.csvBos);
    expect(metinOku('', zorunlu: false, enCok: 80).deger, isNull);
    expect(metinOku('a​b', zorunlu: true, enCok: 80).deger, 'ab');
    expect(metinOku('x' * 81, zorunlu: true, enCok: 80).hata,
        Metinler.csvCokUzun(80));
    expect(metinOku("'=1+1", zorunlu: true, enCok: 80).deger, '=1+1');
    expect(
      metinOku('a\nb', zorunlu: false, enCok: 80, satirli: true).deger,
      'a\nb',
    );
  });

  test('yazıcılar', () {
    expect(sayiYaz(125.5, 2), '125,5');
    expect(sayiYaz(1.25, 3), '1,25');
    expect(sayiYaz(1000000, 2), '1000000');
    expect(sayiYaz(null, 2), '');
    expect(tarihYaz(DateTime.utc(2026, 1, 7)), '07.01.2026');
    expect(tarihYaz(null), '');
    expect(evetHayirYaz(true), 'evet');
    expect(evetHayirYaz(false), 'hayır');
  });
}
