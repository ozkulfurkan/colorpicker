// K1 güvenlik turu (docs/test-raporlari/guvenlik-k1-2026-12-06.md).
//
// Geçen testler bugünkü güvenli davranışı korur (parametreli sorgular,
// SQL enjeksiyonu yok). `skip` ile işaretli testler rapordaki açık
// bulguların beklenen davranışıdır; düzeltme yapılınca `skip` kaldırılır.
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/core/veri/veritabani.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/drift_baz_malzeme_deposu.dart';
import 'package:renk_recetesi/features/pigmentler/sayi_bicimi.dart';
import 'package:renk_recetesi/features/pigmentler/veri/drift_pigment_deposu.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';

const List<String> _enjeksiyonlar = [
  "x'); DROP TABLE pigment;--",
  "' OR '1'='1",
  '"; DELETE FROM baz_malzeme; --',
  '%',
  '_',
  r'\',
];

void main() {
  late Veritabani db;
  late DriftPigmentDeposu pigmentDeposu;
  late DriftBazMalzemeDeposu bazDeposu;

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  setUp(() {
    db = Veritabani(NativeDatabase.memory());
    final simdi = DateTime.utc(2026, 12, 6, 9);
    pigmentDeposu = DriftPigmentDeposu(db, saat: () => simdi);
    bazDeposu = DriftBazMalzemeDeposu(db, saat: () => simdi);
  });

  tearDown(() => db.close());

  group('SQL enjeksiyonu', () {
    test('Pigment metin alanları olduğu gibi saklanır, tablolar bozulmaz',
        () async {
      var sira = 0;
      for (final metin in _enjeksiyonlar) {
        sira++;
        final pigment = await pigmentDeposu.ekle(
          PigmentGirdisi(
            kod: 'K$sira$metin',
            ad: metin,
            renkAilesi: RenkAilesi.diger,
            tip: PigmentTipi.toz,
            tedarikci: metin,
            notlar: metin,
          ),
        );
        expect(pigment.ad, metin);
        expect(pigment.tedarikci, metin);
        expect(pigment.notlar, metin);
        expect(pigment.kod, kodNormallestir('K$sira$metin'));
      }

      expect(
        await pigmentDeposu.listele(arsivlilerDahil: true),
        hasLength(_enjeksiyonlar.length),
      );
      // Tohum baz malzemeleri (B9) yerinde.
      expect(await bazDeposu.listele(arsivlilerDahil: true), hasLength(5));
    });

    test('Baz malzeme metin alanları olduğu gibi saklanır', () async {
      var sira = 0;
      for (final metin in _enjeksiyonlar) {
        sira++;
        final baz = await bazDeposu.ekle(
          BazMalzemeGirdisi(
            kod: 'B$sira$metin',
            ad: metin,
            tip: BazMalzemeTipi.diger,
            notlar: metin,
          ),
        );
        expect(baz.ad, metin);
        expect(baz.notlar, metin);
      }
      expect(
        await bazDeposu.listele(arsivlilerDahil: true),
        hasLength(5 + _enjeksiyonlar.length),
      );
    });

    test('Yol parametresinden gelen kötü kimlik hiçbir kaydı etkilemez',
        () async {
      final pigment = await pigmentDeposu.ekle(
        PigmentGirdisi(
          kod: 'P001',
          ad: 'Titan beyazı',
          renkAilesi: RenkAilesi.beyaz,
          tip: PigmentTipi.toz,
        ),
      );

      for (final kimlik in [..._enjeksiyonlar, "${pigment.id}' OR '1'='1"]) {
        expect(await pigmentDeposu.getir(kimlik), isNull, reason: kimlik);
        await expectLater(
          pigmentDeposu.arsivle(kimlik),
          throwsA(isA<KayitBulunamadiHatasi>()),
          reason: kimlik,
        );
        await expectLater(
          bazDeposu.arsivle(kimlik),
          throwsA(isA<KayitBulunamadiHatasi>()),
          reason: kimlik,
        );
      }

      final sonra = (await pigmentDeposu.getir(pigment.id))!;
      expect(sonra.arsivlendi, isFalse);
      expect(await bazDeposu.listele(), hasLength(5));
    });
  });

  group('Sayısal sınırlar (açık bulgular)', () {
    test(
      'G-201: sonsuz kg fiyatı depo katmanında reddedilir',
      () async {
        await expectLater(
          pigmentDeposu.ekle(
            PigmentGirdisi(
              kod: 'P001',
              ad: 'Siyah',
              renkAilesi: RenkAilesi.siyah,
              tip: PigmentTipi.toz,
              kgFiyati: double.infinity,
            ),
          ),
          throwsA(isA<GecersizVeriHatasi>()),
        );
      },
      skip: 'G-201 açık: normallestir() yalnız NaN ve eksiyi reddediyor',
    );

    test(
      'G-201: çok uzun rakam dizisi fiyat olarak kabul edilmez',
      () {
        final cozulen = fiyatCoz('9' * 400);
        expect(cozulen == null || cozulen.isFinite, isTrue);
      },
      skip: "G-201 açık: fiyatCoz('9' * 400) sonsuz döndürüyor",
    );

    test(
      'G-202: ısı dayanımı makul aralık dışında reddedilir',
      () async {
        await expectLater(
          pigmentDeposu.ekle(
            PigmentGirdisi(
              kod: 'P001',
              ad: 'Siyah',
              renkAilesi: RenkAilesi.siyah,
              tip: PigmentTipi.toz,
              isiDayanimiC: 999999,
            ),
          ),
          throwsA(isA<GecersizVeriHatasi>()),
        );
      },
      skip: 'G-202 açık: isiDayanimiC için aralık denetimi yok',
    );

    test(
      'G-203: çok uzun metin depo katmanında reddedilir',
      () async {
        await expectLater(
          bazDeposu.ekle(
            BazMalzemeGirdisi(
              kod: 'B001',
              ad: 'a' * 100000,
              tip: BazMalzemeTipi.diger,
            ),
          ),
          throwsA(isA<GecersizVeriHatasi>()),
        );
      },
      skip: 'G-203 açık: metin alanlarında uzunluk sınırı yok',
    );
  });
}
