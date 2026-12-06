// Depo sözleşme testi: aynı senaryolar hem Drift deposunda hem de widget
// testlerinde kullanılan bellekteki sahte depoda koşar. Sahte depo gerçek
// depodan saparsa ekran testleri yanlış güven verir (rapor B-209).

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/veri/kimlik.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/core/veri/veritabani.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme_deposu.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/drift_baz_malzeme_deposu.dart';
import 'package:renk_recetesi/features/pigmentler/veri/drift_pigment_deposu.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment_deposu.dart';

import '../yardimcilar/bellek_baz_malzeme_deposu.dart';
import '../yardimcilar/bellek_pigment_deposu.dart';

PigmentGirdisi _pGirdi(String kod, {String ad = 'Pigment'}) => PigmentGirdisi(
      kod: kod,
      ad: ad,
      renkAilesi: RenkAilesi.mavi,
      tip: PigmentTipi.toz,
    );

BazMalzemeGirdisi _bGirdi(String kod, {String ad = 'Baz'}) =>
    BazMalzemeGirdisi(kod: kod, ad: ad, tip: BazMalzemeTipi.diger);

bool _koduSirali(List<String> kodlar) {
  for (var i = 1; i < kodlar.length; i++) {
    if (kodlar[i - 1].compareTo(kodlar[i]) > 0) return false;
  }
  return true;
}

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  Veritabani? acikDb;

  Future<void> kapat() async {
    await acikDb?.close();
    acikDb = null;
  }

  final pigmentUygulamalari = <String, PigmentDeposu Function()>{
    'Drift': () {
      final db = Veritabani(NativeDatabase.memory());
      acikDb = db;
      return DriftPigmentDeposu(db);
    },
    'Bellek': () => BellekPigmentDeposu(),
  };

  pigmentUygulamalari.forEach((ad, kur) {
    group('PigmentDeposu sözleşmesi ($ad)', () {
      late PigmentDeposu depo;

      setUp(() {
        depo = kur();
      });

      tearDown(kapat);

      test('ekle: kod/ad kırpılır, kod büyük harf, UUID kimlik', () async {
        final p = await depo.ekle(_pGirdi('  p001 ', ad: '  Mavi  '));
        expect(p.kod, 'P001');
        expect(p.ad, 'Mavi');
        expect(p.arsivlendi, isFalse);
        expect(p.stokta, isTrue);
        expect(uuidV4Deseni.hasMatch(p.id), isTrue);
        expect((await depo.getir(p.id))!.kod, 'P001');
      });

      test('aynı kod (büyük/küçük, boşluk) ikinci kez eklenemez', () async {
        await depo.ekle(_pGirdi('P001'));
        await expectLater(
          depo.ekle(_pGirdi(' p001')),
          throwsA(isA<KodZatenVarHatasi>()),
        );
        expect(await depo.listele(arsivlilerDahil: true), hasLength(1));
      });

      test('boş kod / boş ad GecersizVeriHatasi', () async {
        await expectLater(
          depo.ekle(_pGirdi(' ')),
          throwsA(isA<GecersizVeriHatasi>()),
        );
        await expectLater(
          depo.ekle(_pGirdi('P001', ad: ' ')),
          throwsA(isA<GecersizVeriHatasi>()),
        );
        expect(await depo.listele(arsivlilerDahil: true), isEmpty);
      });

      test('liste koda göre sıralı; arşivliler varsayılan olarak gizli',
          () async {
        await depo.ekle(_pGirdi('P003'));
        final b = await depo.ekle(_pGirdi('P001'));
        await depo.ekle(_pGirdi('P002'));
        await depo.arsivle(b.id);

        expect((await depo.listele()).map((p) => p.kod), ['P002', 'P003']);
        final hepsi = await depo.listele(arsivlilerDahil: true);
        expect(hepsi.map((p) => p.kod), ['P001', 'P002', 'P003']);

        await depo.arsivdenCikar(b.id);
        expect(await depo.listele(), hasLength(3));
      });

      test('güncelle arşiv durumunu korur; başka kaydın kodu alınamaz',
          () async {
        final a = await depo.ekle(_pGirdi('P001'));
        await depo.ekle(_pGirdi('P002'));
        await depo.arsivle(a.id);

        final g = await depo.guncelle(a.id, _pGirdi('p001', ad: 'Yeni'));
        expect(g.arsivlendi, isTrue);
        expect(g.ad, 'Yeni');
        await expectLater(
          depo.guncelle(a.id, _pGirdi('P002')),
          throwsA(isA<KodZatenVarHatasi>()),
        );
      });

      test('olmayan kimlik: getir null, diğerleri KayitBulunamadiHatasi',
          () async {
        final kimlik = yeniKimlik();
        expect(await depo.getir(kimlik), isNull);
        await expectLater(
          depo.arsivle(kimlik),
          throwsA(isA<KayitBulunamadiHatasi>()),
        );
        await expectLater(
          depo.arsivdenCikar(kimlik),
          throwsA(isA<KayitBulunamadiHatasi>()),
        );
        await expectLater(
          depo.stokDegistir(kimlik, stokta: false),
          throwsA(isA<KayitBulunamadiHatasi>()),
        );
        await expectLater(
          depo.guncelle(kimlik, _pGirdi('P009')),
          throwsA(isA<KayitBulunamadiHatasi>()),
        );
      });

      test('stokDegistir kalıcı', () async {
        final p = await depo.ekle(_pGirdi('P001'));
        await depo.stokDegistir(p.id, stokta: false);
        expect((await depo.getir(p.id))!.stokta, isFalse);
      });

      test('izle ilk olarak mevcut listeyi yayar', () async {
        await depo.ekle(_pGirdi('P001'));
        final ilk = await depo.izle().first;
        expect(ilk.map((p) => p.kod), ['P001']);
      });
    });
  });

  final bazUygulamalari = <String, BazMalzemeDeposu Function()>{
    'Drift': () {
      final db = Veritabani(NativeDatabase.memory());
      acikDb = db;
      return DriftBazMalzemeDeposu(db);
    },
    'Bellek': () => BellekBazMalzemeDeposu(),
  };

  bazUygulamalari.forEach((ad, kur) {
    group('BazMalzemeDeposu sözleşmesi ($ad)', () {
      late BazMalzemeDeposu depo;

      setUp(() {
        depo = kur();
      });

      tearDown(kapat);

      // Drift deposunda 5 tohum vardır; senaryolar göreli yazılmıştır.

      test('ekle: kod normalleşir, not kırpılır, aynı kod reddedilir',
          () async {
        final once = (await depo.listele(arsivlilerDahil: true)).length;
        final b = await depo.ekle(
          BazMalzemeGirdisi(
            kod: ' eva ',
            ad: ' EVA ',
            tip: BazMalzemeTipi.diger,
            notlar: '  ',
          ),
        );
        expect(b.kod, 'EVA');
        expect(b.ad, 'EVA');
        expect(b.notlar, isNull);
        expect(uuidV4Deseni.hasMatch(b.id), isTrue);
        await expectLater(
          depo.ekle(_bGirdi('Eva')),
          throwsA(isA<KodZatenVarHatasi>()),
        );
        expect(await depo.listele(arsivlilerDahil: true), hasLength(once + 1));
      });

      test('liste koda göre sıralı; arşivli gizli, arşivden çıkar geri getirir',
          () async {
        await depo.ekle(_bGirdi('ZZZ'));
        final a = await depo.ekle(_bGirdi('AAA'));
        await depo.arsivle(a.id);

        final etkin = (await depo.listele()).map((b) => b.kod).toList();
        expect(etkin, isNot(contains('AAA')));
        expect(_koduSirali(etkin), isTrue, reason: '$etkin');

        final hepsi =
            (await depo.listele(arsivlilerDahil: true)).map((b) => b.kod);
        expect(hepsi, contains('AAA'));
        expect(_koduSirali(hepsi.toList()), isTrue);

        await depo.arsivdenCikar(a.id);
        expect((await depo.listele()).map((b) => b.kod), contains('AAA'));
      });

      test('güncelle arşiv durumunu korur', () async {
        final a = await depo.ekle(_bGirdi('EVA'));
        await depo.arsivle(a.id);
        final g = await depo.guncelle(a.id, _bGirdi('eva', ad: 'EVA köpük'));
        expect(g.arsivlendi, isTrue);
        expect(g.ad, 'EVA köpük');
      });

      test('olmayan kimlik: getir null, diğerleri KayitBulunamadiHatasi',
          () async {
        final kimlik = yeniKimlik();
        expect(await depo.getir(kimlik), isNull);
        await expectLater(
          depo.arsivle(kimlik),
          throwsA(isA<KayitBulunamadiHatasi>()),
        );
        await expectLater(
          depo.guncelle(kimlik, _bGirdi('YOK')),
          throwsA(isA<KayitBulunamadiHatasi>()),
        );
      });
    });
  });
}
