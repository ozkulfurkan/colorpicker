// K2 güvenlik turu (docs/test-raporlari/guvenlik-k2-2026-12-06.md).
//
// Geçen testler bugünkü güvenli davranışı korur: reçete alanlarında SQL
// enjeksiyonu yok, sayı sınırları (phr, kalınlık) NaN/sonsuz/aşırı değeri
// depo katmanında reddeder, uzunluk sınırları uygulanır, kötü kimlik hiçbir
// kaydı etkilemez. `skip` ile işaretli testler açık bulguların (G-3xx)
// beklenen davranışıdır; düzeltme gelince `skip` kaldırılır.
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/veri/girdi_sinirlari.dart';
import 'package:renk_recetesi/core/veri/kimlik.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/core/veri/veritabani.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/drift_baz_malzeme_deposu.dart';
import 'package:renk_recetesi/features/pigmentler/veri/drift_pigment_deposu.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';
import 'package:renk_recetesi/features/receteler/veri/drift_recete_deposu.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';

const List<String> _enjeksiyonlar = [
  "x'); DROP TABLE recete;--",
  "' OR '1'='1",
  '"; DELETE FROM recete_kalem; --',
  '%',
  '_',
  r'\',
];

void main() {
  late Veritabani db;
  late DriftPigmentDeposu pigmentDeposu;
  late DriftBazMalzemeDeposu bazDeposu;
  late DriftReceteDeposu receteDeposu;
  late String bazId;
  late Pigment pigment;

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  setUp(() async {
    db = Veritabani(NativeDatabase.memory());
    final simdi = DateTime.utc(2026, 12, 6, 9);
    pigmentDeposu = DriftPigmentDeposu(db, saat: () => simdi);
    bazDeposu = DriftBazMalzemeDeposu(db, saat: () => simdi);
    receteDeposu = DriftReceteDeposu(db, saat: () => simdi);
    bazId = (await bazDeposu.listele()).first.id;
    pigment = await pigmentDeposu.ekle(
      PigmentGirdisi(
        kod: 'P1',
        ad: 'Mavi',
        renkAilesi: RenkAilesi.mavi,
        tip: PigmentTipi.toz,
      ),
    );
  });

  tearDown(() => db.close());

  ReceteGirdisi girdi({
    String kod = 'R1',
    String renkAdi = 'Lacivert',
    String? musteri,
    String? notlar,
    double? numune,
    DateTime? tarih,
    List<ReceteKalemGirdisi>? kalemler,
  }) =>
      ReceteGirdisi(
        kod: kod,
        renkAdi: renkAdi,
        renkAilesi: RenkAilesi.mavi,
        bazMalzemeId: bazId,
        numuneKalinligiMm: numune,
        musteri: musteri,
        notlar: notlar,
        tarih: tarih,
        kalemler: kalemler ??
            [ReceteKalemGirdisi(pigmentId: pigment.id, oranPhr: 1.5)],
      );

  group('SQL enjeksiyonu (reçete)', () {
    test('Reçete metin alanları olduğu gibi saklanır, tablolar bozulmaz',
        () async {
      var sira = 0;
      for (final metin in _enjeksiyonlar) {
        sira++;
        final detay = await receteDeposu.ekle(
          girdi(kod: 'R$sira', renkAdi: metin, musteri: metin, notlar: metin),
        );
        expect(detay.recete.renkAdi, metin);
        expect(detay.recete.musteri, metin);
        expect(detay.recete.notlar, metin);
        expect(detay.kalemler, hasLength(1));
      }
      final liste = await receteDeposu.izle().first;
      expect(liste, hasLength(_enjeksiyonlar.length));
      expect(liste.every((d) => d.kalemler.length == 1), isTrue);
    });

    test('Kötü kimlikle istekler hiçbir kaydı etkilemez', () async {
      await receteDeposu.ekle(girdi());
      for (final id in [..._enjeksiyonlar, '', '../', '%00']) {
        expect(await receteDeposu.getir(id), isNull);
        await expectLater(
          receteDeposu.arsivle(id),
          throwsA(isA<KayitBulunamadiHatasi>()),
        );
        await expectLater(
          receteDeposu.guncelle(id, girdi(kod: 'R2')),
          throwsA(isA<KayitBulunamadiHatasi>()),
        );
      }
      final liste = await receteDeposu.izle().first;
      expect(liste.single.recete.kod, 'R1');
      expect(liste.single.recete.arsivlendi, isFalse);
    });

    test('Kalemde kötü pigment kimliği reddedilir, kayıt oluşmaz', () async {
      for (final id in _enjeksiyonlar) {
        await expectLater(
          receteDeposu.ekle(
            girdi(kalemler: [ReceteKalemGirdisi(pigmentId: id, oranPhr: 1)]),
          ),
          throwsA(isA<GecersizVeriHatasi>()),
        );
      }
      expect(await receteDeposu.izle().first, isEmpty);
    });

    test('Kötü baz malzeme kimliği reddedilir', () async {
      await expectLater(
        receteDeposu.ekle(
          ReceteGirdisi(
            kod: 'R1',
            renkAdi: 'X',
            renkAilesi: RenkAilesi.mavi,
            bazMalzemeId: "' OR '1'='1",
          ),
        ),
        throwsA(isA<GecersizVeriHatasi>()),
      );
    });
  });

  group('Sayı sınırları depo katmanında', () {
    for (final oran in [
      double.nan,
      double.infinity,
      double.negativeInfinity,
      0.0,
      -1.0,
      GirdiSinirlari.oranPhrEnCok + 0.001,
      1e308,
    ]) {
      test('oran_phr $oran reddedilir', () async {
        await expectLater(
          receteDeposu.ekle(
            girdi(
              kalemler: [
                ReceteKalemGirdisi(pigmentId: pigment.id, oranPhr: oran),
              ],
            ),
          ),
          throwsA(isA<GecersizVeriHatasi>()),
        );
      });
    }

    for (final mm in [
      double.nan,
      double.infinity,
      0.0,
      -0.5,
      GirdiSinirlari.numuneKalinligiEnCok + 0.01,
    ]) {
      test('numune kalınlığı $mm reddedilir', () async {
        await expectLater(
          receteDeposu.ekle(girdi(numune: mm)),
          throwsA(isA<GecersizVeriHatasi>()),
        );
      });
    }

    test('Sınırdaki değerler kabul edilir', () async {
      final d = await receteDeposu.ekle(
        girdi(
          numune: GirdiSinirlari.numuneKalinligiEnCok,
          kalemler: [
            ReceteKalemGirdisi(
              pigmentId: pigment.id,
              oranPhr: GirdiSinirlari.oranPhrEnCok,
            ),
          ],
        ),
      );
      expect(d.toplamPhr, GirdiSinirlari.oranPhrEnCok);
      expect(d.toplamPhr.isFinite, isTrue);
    });

    test('Güncellemede de NaN oran reddedilir, eski kalemler kalır', () async {
      final d = await receteDeposu.ekle(girdi());
      await expectLater(
        receteDeposu.guncelle(
          d.recete.id,
          girdi(
            kalemler: [
              ReceteKalemGirdisi(pigmentId: pigment.id, oranPhr: double.nan),
            ],
          ),
        ),
        throwsA(isA<GecersizVeriHatasi>()),
      );
      final sonra = await receteDeposu.getir(d.recete.id);
      expect(sonra!.kalemler.single.oranPhr, 1.5);
    });
  });

  group('Uzunluk ve kod sınırları (reçete)', () {
    test('Renk adı, müşteri ve notlar sınırı aşınca reddedilir', () async {
      for (final g in [
        girdi(renkAdi: 'a' * (GirdiSinirlari.renkAdiEnCok + 1)),
        girdi(musteri: 'a' * (GirdiSinirlari.musteriEnCok + 1)),
        girdi(notlar: 'a' * (GirdiSinirlari.notlarEnCok + 1)),
        girdi(kod: 'A' * (GirdiSinirlari.kodEnCok + 1)),
      ]) {
        await expectLater(
          receteDeposu.ekle(g),
          throwsA(isA<GecersizVeriHatasi>()),
        );
      }
      expect(await receteDeposu.izle().first, isEmpty);
    });

    test('Kodda görünmez ve yön karakterleri reddedilir', () async {
      for (final kod in ['R1\u200B', 'R\u202E1', 'R1\u0000', 'R 1']) {
        await expectLater(
          receteDeposu.ekle(girdi(kod: kod)),
          throwsA(isA<GecersizVeriHatasi>()),
        );
      }
    });

    test(
      'G-301: Yalnız görünmez karakterden oluşan renk adı reddedilir',
      () async {
        for (final ad in ['\u200B', '\u2060', '\uFEFF', '\u202E']) {
          await expectLater(
            receteDeposu.ekle(girdi(renkAdi: ad)),
            throwsA(isA<GecersizVeriHatasi>()),
          );
        }
      },
      skip: 'G-301: metin alanlarında görünmez/yön karakteri temizlenmiyor',
    );

    test(
      'G-301: Renk adı ve müşteriden denetim ve yön karakterleri temizlenir',
      () async {
        final d = await receteDeposu.ekle(
          girdi(renkAdi: 'Lac\u202Evert\u0007', musteri: 'Fir\u200Bma'),
        );
        expect(d.recete.renkAdi, 'Lacvert');
        expect(d.recete.musteri, 'Firma');
      },
      skip: 'G-301: metin alanlarında görünmez/yön karakteri temizlenmiyor',
    );
  });

  group('Kalem sayısı ve tarih', () {
    test(
      'Çok sayıda bilinmeyen kalem ham SQLite hatası değil '
      'GecersizVeriHatasi verir',
      () async {
        final kalemler = [
          for (var i = 0; i < 40000; i++)
            ReceteKalemGirdisi(pigmentId: yeniKimlik(), oranPhr: 1),
        ];
        await expectLater(
          receteDeposu.ekle(girdi(kalemler: kalemler)),
          throwsA(isA<GecersizVeriHatasi>()),
        );
      },
    );

    test(
      'G-303: Aralık dışı tarih reddedilir',
      () async {
        for (final tarih in [DateTime.utc(-1), DateTime.utc(10000)]) {
          await expectLater(
            receteDeposu.ekle(girdi(tarih: tarih)),
            throwsA(isA<GecersizVeriHatasi>()),
          );
        }
      },
      // Form 2000..(bu yıl + 5) arasını seçtirir; depo denetlemiyor.
      skip: 'G-303: tarihte depo katmanında aralık denetimi yok',
    );
  });
}
