// K1 güvenlik turu (docs/test-raporlari/guvenlik-k1-2026-12-06.md).
//
// Geçen testler bugünkü güvenli davranışı korur (parametreli sorgular,
// SQL enjeksiyonu yok) ve girdi sınırlarını (G-201..G-204) denetler.
// Bulgular düzeltildiği için `skip` kalmadı.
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
        // Kodda yalnız A-Z 0-9 - _ . izinli (G-204); enjeksiyon metni
        // serbest metin alanlarında denenir.
        final pigment = await pigmentDeposu.ekle(
          PigmentGirdisi(
            kod: 'K$sira',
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
        expect(pigment.kod, 'K$sira');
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
            kod: 'B$sira',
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

    test('Enjeksiyon ya da görünmez karakter içeren kod reddedilir (G-204)',
        () async {
      for (final kod in [
        // "_" kodda izinlidir; diğerleri reddedilmeli.
        ..._enjeksiyonlar.where((m) => m != '_').map((m) => 'K1$m'),
        'P001\u200B',
        'P\u202E001',
        'P 001',
        'P\t001',
      ]) {
        await expectLater(
          pigmentDeposu.ekle(
            PigmentGirdisi(
              kod: kod,
              ad: 'Siyah',
              renkAilesi: RenkAilesi.siyah,
              tip: PigmentTipi.toz,
            ),
          ),
          throwsA(isA<GecersizVeriHatasi>()),
          reason: kod,
        );
        await expectLater(
          bazDeposu.ekle(
            BazMalzemeGirdisi(kod: kod, ad: 'Baz', tip: BazMalzemeTipi.diger),
          ),
          throwsA(isA<GecersizVeriHatasi>()),
          reason: kod,
        );
      }
      expect(await pigmentDeposu.listele(arsivlilerDahil: true), isEmpty);
      expect(await bazDeposu.listele(arsivlilerDahil: true), hasLength(5));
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

  group('Sayısal ve uzunluk sınırları (G-201, G-202, G-203)', () {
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
    );

    test(
      'G-201: çok uzun rakam dizisi fiyat olarak kabul edilmez',
      () {
        final cozulen = fiyatCoz('9' * 400);
        expect(cozulen == null || cozulen.isFinite, isTrue);
      },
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
    );
  });
}
