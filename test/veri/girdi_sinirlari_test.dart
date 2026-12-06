// Girdi sınırları (K1 kapanışı: B-201, B-202, B-213, G-201..G-204).
// Asıl denetim depo katmanında; burada hem saf işlevler hem Drift depoları.
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/veri/girdi_sinirlari.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/core/veri/veritabani.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/drift_baz_malzeme_deposu.dart';
import 'package:renk_recetesi/features/pigmentler/veri/drift_pigment_deposu.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';

PigmentGirdisi _pigment({
  String kod = 'P001',
  String ad = 'Titan beyazı',
  String? tedarikci,
  double? kgFiyati,
  int? isiDayanimiC,
  String? notlar,
}) =>
    PigmentGirdisi(
      kod: kod,
      ad: ad,
      renkAilesi: RenkAilesi.beyaz,
      tip: PigmentTipi.toz,
      tedarikci: tedarikci,
      kgFiyati: kgFiyati,
      isiDayanimiC: isiDayanimiC,
      notlar: notlar,
    );

Matcher _mesajli(String mesaj) =>
    throwsA(isA<GecersizVeriHatasi>().having((h) => h.mesaj, 'mesaj', mesaj));

void main() {
  group('kodNormallestir (B-201)', () {
    test('Türkçe harfler ASCII karşılığına, sonra büyük harf', () {
      expect(kodNormallestir('ıiİ'), 'III');
      expect(kodNormallestir('şŞğĞüÜöÖçÇ'), 'SSGGUUOOCC');
      expect(kodNormallestir('  pş-01 '), 'PS-01');
      expect(kodNormallestir('Pİ01'), kodNormallestir('pi01'));
      expect(kodNormallestir('Pİ01'), kodNormallestir('PI01'));
    });
  });

  group('kodDenetle', () {
    test('izinli: A-Z 0-9 - _ . ve 1–20 karakter', () {
      for (final kod in ['P001', 'PVC-MIK', 'A_B.C', '-', 'A' * 20]) {
        expect(kodDenetle(kod), isNull, reason: kod);
      }
    });

    test('boş, uzun ve izinsiz karakterli kod reddedilir', () {
      expect(kodDenetle(''), Metinler.kodBos);
      expect(
        kodDenetle('A' * 21),
        Metinler.enCokKarakter(Metinler.kod, GirdiSinirlari.kodEnCok),
      );
      for (final kod in ['P 001', 'P/001', 'P​001', 'É1', 'p001']) {
        expect(kodDenetle(kod), Metinler.kodGecersiz, reason: kod);
      }
    });
  });

  group('Sayı denetimleri', () {
    test('kg fiyatı: 0–1.000.000, sonlu', () {
      for (final fiyat in [null, 0.0, 0.001, 245.5, 1e6]) {
        expect(kgFiyatiDenetle(fiyat), isNull, reason: '$fiyat');
      }
      expect(kgFiyatiDenetle(-0.01), Metinler.kgFiyatiGecersiz);
      for (final fiyat in [1e6 + 0.01, double.infinity, double.nan]) {
        expect(kgFiyatiDenetle(fiyat), Metinler.kgFiyatiSinirDisi);
      }
    });

    test('ısı dayanımı: 0–500 °C', () {
      for (final isi in [null, 0, 220, 500]) {
        expect(isiDayanimiDenetle(isi), isNull, reason: '$isi');
      }
      for (final isi in [-1, 501, 999999]) {
        expect(isiDayanimiDenetle(isi), Metinler.isiDayanimiSinirDisi);
      }
    });
  });

  group('Drift depoları', () {
    late Veritabani db;
    late DriftPigmentDeposu pigmentler;
    late DriftBazMalzemeDeposu bazlar;

    setUpAll(() {
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    });

    setUp(() {
      db = Veritabani(NativeDatabase.memory());
      final simdi = DateTime.utc(2026, 12, 6, 9);
      pigmentler = DriftPigmentDeposu(db, saat: () => simdi);
      bazlar = DriftBazMalzemeDeposu(db, saat: () => simdi);
    });

    tearDown(() => db.close());

    test('Türkçe harfli kod ASCII olarak saklanır; aynı kod çakışır', () async {
      final p = await pigmentler.ekle(_pigment(kod: ' çam-ı1 '));
      expect(p.kod, 'CAM-I1');
      await expectLater(
        pigmentler.ekle(_pigment(kod: 'CAM-İ1')),
        throwsA(isA<KodZatenVarHatasi>()),
      );
      final b = await bazlar.ekle(
        BazMalzemeGirdisi(kod: 'köpük', ad: 'Köpük', tip: BazMalzemeTipi.diger),
      );
      expect(b.kod, 'KOPUK');
    });

    test('İç boşluklu ya da 20 karakterden uzun kod reddedilir', () async {
      await expectLater(
        pigmentler.ekle(_pigment(kod: 'P 001')),
        _mesajli(Metinler.kodGecersiz),
      );
      await expectLater(
        pigmentler.ekle(_pigment(kod: 'A' * 21)),
        _mesajli(Metinler.enCokKarakter(Metinler.kod, 20)),
      );
      final p = await pigmentler.ekle(_pigment(kod: 'A' * 20));
      await expectLater(
        pigmentler.guncelle(p.id, _pigment(kod: 'A B')),
        _mesajli(Metinler.kodGecersiz),
      );
      expect((await pigmentler.getir(p.id))!.kod, 'A' * 20);
    });

    test('Metin uzunlukları: sınırda kabul, bir fazlası ret (pigment)',
        () async {
      final p = await pigmentler.ekle(
        _pigment(
          ad: 'a' * 80,
          tedarikci: 't' * 80,
          notlar: 'n' * 2000,
        ),
      );
      expect(p.ad, hasLength(80));
      expect(p.notlar, hasLength(2000));

      await expectLater(
        pigmentler.ekle(_pigment(kod: 'P002', ad: 'a' * 81)),
        _mesajli(Metinler.enCokKarakter(Metinler.ad, 80)),
      );
      await expectLater(
        pigmentler.ekle(_pigment(kod: 'P002', tedarikci: 't' * 81)),
        _mesajli(Metinler.enCokKarakter(Metinler.tedarikci, 80)),
      );
      await expectLater(
        pigmentler.ekle(_pigment(kod: 'P002', notlar: 'n' * 2001)),
        _mesajli(Metinler.enCokKarakter(Metinler.notlar, 2000)),
      );
      // Uzunluk kırpılmış metne bakar.
      final kirpilan = await pigmentler.ekle(
        _pigment(kod: 'P003', ad: '  ${'a' * 80}  '),
      );
      expect(kirpilan.ad, hasLength(80));
    });

    test('Metin uzunlukları (baz malzeme)', () async {
      await expectLater(
        bazlar.ekle(
          BazMalzemeGirdisi(
            kod: 'EVA',
            ad: 'a' * 81,
            tip: BazMalzemeTipi.diger,
          ),
        ),
        _mesajli(Metinler.enCokKarakter(Metinler.ad, 80)),
      );
      await expectLater(
        bazlar.ekle(
          BazMalzemeGirdisi(
            kod: 'EVA',
            ad: 'EVA',
            tip: BazMalzemeTipi.diger,
            notlar: 'n' * 2001,
          ),
        ),
        _mesajli(Metinler.enCokKarakter(Metinler.notlar, 2000)),
      );
      final b = await bazlar.ekle(
        BazMalzemeGirdisi(
          kod: 'EVA',
          ad: 'a' * 80,
          tip: BazMalzemeTipi.diger,
          notlar: 'n' * 2000,
        ),
      );
      expect(b.notlar, hasLength(2000));
    });

    test('kg fiyatı sınırları depo katmanında', () async {
      final ust = await pigmentler.ekle(_pigment(kgFiyati: 1e6));
      expect(ust.kgFiyati, 1e6);
      for (final fiyat in [
        1e6 + 0.01,
        double.infinity,
        double.negativeInfinity,
        double.nan,
        -1.0,
      ]) {
        await expectLater(
          pigmentler.ekle(_pigment(kod: 'P002', kgFiyati: fiyat)),
          throwsA(isA<GecersizVeriHatasi>()),
          reason: '$fiyat',
        );
      }
      await expectLater(
        pigmentler.guncelle(ust.id, _pigment(kgFiyati: 2e6)),
        _mesajli(Metinler.kgFiyatiSinirDisi),
      );
      expect((await pigmentler.getir(ust.id))!.kgFiyati, 1e6);
    });

    test('ısı dayanımı 0–500 °C depo katmanında', () async {
      final sifir = await pigmentler.ekle(_pigment(isiDayanimiC: 0));
      expect(sifir.isiDayanimiC, 0);
      final ust = await pigmentler.ekle(_pigment(kod: 'P002', isiDayanimiC: 500));
      expect(ust.isiDayanimiC, 500);
      for (final isi in [-1, 501]) {
        await expectLater(
          pigmentler.ekle(_pigment(kod: 'P003', isiDayanimiC: isi)),
          _mesajli(Metinler.isiDayanimiSinirDisi),
          reason: '$isi',
        );
      }
    });
  });
}
