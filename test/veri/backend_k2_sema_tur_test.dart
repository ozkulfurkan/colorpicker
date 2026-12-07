// Backend tester turu: K2 şema v2 (commit 0614610) — reçete tabloları,
// ReceteDeposu, recete_hesaplari. Rapor:
// docs/test-raporlari/backend-k2-sema-2026-12-06.md. `skip:` olan testler
// bulgu kimliğini (B-3xx) taşır; bulgu düzeltilince açılır.

import 'dart:io';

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
import 'package:renk_recetesi/features/receteler/veri/drift_recete_deposu.dart';
import 'package:renk_recetesi/features/receteler/veri/miktar_hesaplari.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';
import 'package:renk_recetesi/features/receteler/veri/recete_deposu.dart';
import 'package:renk_recetesi/features/receteler/veri/recete_hesaplari.dart';

import '../yardimcilar/bellek_baz_malzeme_deposu.dart';
import '../yardimcilar/bellek_pigment_deposu.dart';
import '../yardimcilar/bellek_recete_deposu.dart';

DateTime _simdi = DateTime.utc(2026, 12, 6, 9);

class _Ortam {
  _Ortam(this.pigmentler, this.bazlar, this.receteler, this.db);

  final PigmentDeposu pigmentler;
  final BazMalzemeDeposu bazlar;
  final ReceteDeposu receteler;
  final Veritabani? db;
}

ReceteGirdisi _girdi(
  String kod,
  String bazId, {
  List<ReceteKalemGirdisi> kalemler = const [],
  String renkAdi = 'Lacivert',
  DateTime? tarih,
}) =>
    ReceteGirdisi(
      kod: kod,
      renkAdi: renkAdi,
      renkAilesi: RenkAilesi.mavi,
      bazMalzemeId: bazId,
      tarih: tarih,
      kalemler: kalemler,
    );

ReceteKalemGirdisi _k(Pigment p, double phr) =>
    ReceteKalemGirdisi(pigmentId: p.id, oranPhr: phr);

Future<Pigment> _pigment(PigmentDeposu depo, String kod) => depo.ekle(
      PigmentGirdisi(
        kod: kod,
        ad: 'Pigment $kod',
        renkAilesi: RenkAilesi.mavi,
        tip: PigmentTipi.toz,
      ),
    );

Future<BazMalzeme> _baz(BazMalzemeDeposu depo, String kod) => depo.ekle(
      BazMalzemeGirdisi(kod: kod, ad: 'Baz $kod', tip: BazMalzemeTipi.diger),
    );

Pigment _sahtePigment(String id, {bool stokta = true, bool arsiv = false}) =>
    Pigment(
      id: id,
      kod: id.toUpperCase(),
      ad: id,
      renkAilesi: RenkAilesi.mavi,
      tip: PigmentTipi.toz,
      tedarikci: null,
      kgFiyati: null,
      stokta: stokta,
      isiDayanimiC: null,
      notlar: null,
      arsivlendi: arsiv,
      olusturmaZamani: DateTime.utc(2026),
      guncellemeZamani: DateTime.utc(2026),
    );

ReceteKalemi _kalem(Pigment p, double phr, [int sira = 0]) =>
    ReceteKalemi(id: 'k-${p.id}', pigment: p, oranPhr: phr, sira: sira);

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  final uygulamalar = <String, _Ortam Function()>{
    'Drift': () {
      final db = Veritabani(NativeDatabase.memory());
      return _Ortam(
        DriftPigmentDeposu(db, saat: () => _simdi),
        DriftBazMalzemeDeposu(db, saat: () => _simdi),
        DriftReceteDeposu(db, saat: () => _simdi),
        db,
      );
    },
    'Bellek': () {
      final pigmentler = BellekPigmentDeposu();
      final bazlar = BellekBazMalzemeDeposu();
      return _Ortam(
        pigmentler,
        bazlar,
        BellekReceteDeposu(
          pigmentler: pigmentler,
          bazlar: bazlar,
          saat: () => _simdi,
        ),
        null,
      );
    },
  };

  uygulamalar.forEach((ad, kur) {
    group('K2 tur: sözleşme eşliği ($ad)', () {
      late _Ortam o;
      late BazMalzeme baz;
      late Pigment mavi;
      late Pigment beyaz;

      setUp(() async {
        _simdi = DateTime.utc(2026, 12, 6, 9);
        o = kur();
        baz = await _baz(o.bazlar, 'BZ');
        mavi = await _pigment(o.pigmentler, 'P001');
        beyaz = await _pigment(o.pigmentler, 'P002');
      });

      tearDown(() async => o.db?.close());

      test(
          'Çıkarılan arşivli pigment sonraki düzenlemede yeniden eklenemez '
          '(B5)', () async {
        final d = await o.receteler.ekle(
          _girdi('R001', baz.id, kalemler: [_k(mavi, 1), _k(beyaz, 2)]),
        );
        await o.pigmentler.arsivle(mavi.id);
        // Reçetede zaten olan arşivli pigment kalır, oranı değişebilir.
        final kalan = await o.receteler.guncelle(
          d.recete.id,
          _girdi('R001', baz.id, kalemler: [_k(beyaz, 2), _k(mavi, 3)]),
        );
        expect(kalan.kalemler.map((k) => k.pigment.kod), ['P002', 'P001']);
        expect(kalan.kalemler.last.oranPhr, 3);
        expect(kalan.kalemler.last.pigment.arsivlendi, isTrue);
        expect(kalan.yapilabilir, isFalse);

        // Kaldırılınca artık "eski kalem" değildir.
        await o.receteler.guncelle(
          d.recete.id,
          _girdi('R001', baz.id, kalemler: [_k(beyaz, 2)]),
        );
        await expectLater(
          o.receteler.guncelle(
            d.recete.id,
            _girdi('R001', baz.id, kalemler: [_k(beyaz, 2), _k(mavi, 1)]),
          ),
          throwsA(isA<GecersizVeriHatasi>()),
        );
      });

      test(
          'Arşivli pigment başka reçeteye eklenemez (yalnız kendi reçetesinde '
          'kalır)', () async {
        await o.receteler.ekle(_girdi('R001', baz.id, kalemler: [_k(mavi, 1)]));
        final ikinci = await o.receteler.ekle(_girdi('R002', baz.id));
        await o.pigmentler.arsivle(mavi.id);
        await expectLater(
          o.receteler.guncelle(
            ikinci.recete.id,
            _girdi('R002', baz.id, kalemler: [_k(mavi, 1)]),
          ),
          throwsA(isA<GecersizVeriHatasi>()),
        );
      });

      test('Arşivli baz: başka baza geçilip geri dönülemez', () async {
        final diger = await _baz(o.bazlar, 'BZ2');
        final d = await o.receteler.ekle(_girdi('R001', baz.id));
        await o.bazlar.arsivle(baz.id);
        // Seçili arşivli baz kalabilir.
        await o.receteler.guncelle(d.recete.id, _girdi('R001', baz.id));
        await o.receteler.guncelle(d.recete.id, _girdi('R001', diger.id));
        await expectLater(
          o.receteler.guncelle(d.recete.id, _girdi('R001', baz.id)),
          throwsA(isA<GecersizVeriHatasi>()),
        );
      });

      test(
          'Arşivli reçete düzenlenince arşivde kalır, oluşturma zamanı '
          'değişmez', () async {
        final d = await o.receteler.ekle(_girdi('R001', baz.id));
        await o.receteler.arsivle(d.recete.id);
        _simdi = _simdi.add(const Duration(minutes: 5));
        final son = await o.receteler.guncelle(
          d.recete.id,
          _girdi('R001', baz.id, renkAdi: 'Yeni'),
        );
        expect(son.recete.arsivlendi, isTrue);
        expect(son.recete.olusturmaZamani, DateTime.utc(2026, 12, 6, 9));
        expect(son.recete.guncellemeZamani, DateTime.utc(2026, 12, 6, 9, 5));
        expect(await o.receteler.izle().first, isEmpty);
        expect(await o.receteler.arsivIzle().first, hasLength(1));
      });

      test('Kalem sırası yer değiştirince kimlikler korunur, sıra 0..n-1',
          () async {
        final d = await o.receteler.ekle(
          _girdi('R001', baz.id, kalemler: [_k(mavi, 1), _k(beyaz, 2)]),
        );
        final idler = {for (final k in d.kalemler) k.pigment.id: k.id};
        final son = await o.receteler.guncelle(
          d.recete.id,
          _girdi('R001', baz.id, kalemler: [_k(beyaz, 2), _k(mavi, 1)]),
        );
        expect(son.kalemler.map((k) => k.pigment.id), [beyaz.id, mavi.id]);
        expect(son.kalemler.map((k) => k.sira), [0, 1]);
        expect(
            son.kalemler.map((k) => k.id), [idler[beyaz.id], idler[mavi.id]]);
      });

      test('Tüm kalemler kaldırılınca reçete boş kalır ve yapılamaz', () async {
        final d = await o.receteler.ekle(
          _girdi('R001', baz.id, kalemler: [_k(mavi, 1)]),
        );
        expect(d.yapilabilir, isTrue);
        final son =
            await o.receteler.guncelle(d.recete.id, _girdi('R001', baz.id));
        expect(son.kalemler, isEmpty);
        expect(son.toplamPhr, 0);
        expect(son.pigmentSayisi, 0);
        expect(son.yapilabilir, isFalse);
      });

      test('Bilinmeyen pigment kimliği GecersizVeriHatasi, kayıt yapılmaz',
          () async {
        await expectLater(
          o.receteler.ekle(
            _girdi(
              'R001',
              baz.id,
              kalemler: [
                _k(mavi, 1),
                ReceteKalemGirdisi(pigmentId: yeniKimlik(), oranPhr: 1),
              ],
            ),
          ),
          throwsA(isA<GecersizVeriHatasi>()),
        );
        await expectLater(
          o.receteler.ekle(_girdi('R002', yeniKimlik())),
          throwsA(isA<GecersizVeriHatasi>()),
        );
        expect(await o.receteler.izle().first, isEmpty);
      });

      test(
          'Yerel saatle gece yarısına yakın tarih aynı günün UTC gece '
          'yarısı olur', () async {
        final d = await o.receteler.ekle(
          _girdi(
            'R001',
            baz.id,
            tarih: DateTime(2026, 12, 6, 23, 59, 59, 999, 999),
          ),
        );
        expect(d.recete.tarih, DateTime.utc(2026, 12, 6));
        expect(d.recete.tarih!.isUtc, isTrue);
      });

      test('Mikrosaniyeli yerel saat: zamanlar UTC ve milisaniyeye kırpılır',
          () async {
        _simdi = DateTime(2026, 12, 6, 12, 0, 0, 123, 456);
        final d = await o.receteler.ekle(_girdi('R001', baz.id));
        expect(d.recete.olusturmaZamani.isUtc, isTrue);
        expect(d.recete.olusturmaZamani.microsecond, 0);
        expect(d.recete.olusturmaZamani.millisecond, 123);
        expect(
          d.recete.olusturmaZamani.millisecondsSinceEpoch,
          DateTime(2026, 12, 6, 12, 0, 0, 123).millisecondsSinceEpoch,
        );
      });

      test(
        'B-301: guncelle önce kaydı arar; olmayan kimlik + geçersiz girdi '
        'KayitBulunamadiHatasi',
        () async {
          await expectLater(
            o.receteler.guncelle(yeniKimlik(), _girdi('', baz.id)),
            throwsA(isA<KayitBulunamadiHatasi>()),
          );
        },
      );

      test(
          'B-304: izle ve arsivIzle pigment stoğu, pigment arşivi ve baz adı '
          'değişince yeniden yayılır', () async {
        await o.receteler.ekle(
          _girdi('R001', baz.id, kalemler: [_k(mavi, 1)]),
        );
        final arsivdeki = await o.receteler.ekle(
          _girdi('R002', baz.id, kalemler: [_k(beyaz, 1)]),
        );
        await o.receteler.arsivle(arsivdeki.recete.id);

        final etkin = expectLater(
          o.receteler.izle().map(
                (l) => '${l.single.bazMalzeme.ad}/'
                    '${l.single.kalemler.single.pigment.stokta}/'
                    '${l.single.kalemler.single.pigment.arsivlendi}',
              ),
          emitsThrough('Yeni ad/false/true'),
        );
        final arsiv = expectLater(
          o.receteler.arsivIzle().map((l) => l.single.yapilabilir),
          emitsInOrder([true, emitsThrough(false)]),
        );
        await Future<void>.delayed(const Duration(milliseconds: 50));
        await o.pigmentler.stokDegistir(mavi.id, stokta: false);
        await o.pigmentler.stokDegistir(beyaz.id, stokta: false);
        await o.pigmentler.arsivle(mavi.id);
        await o.bazlar.guncelle(
          baz.id,
          BazMalzemeGirdisi(
            kod: 'BZ',
            ad: 'Yeni ad',
            tip: BazMalzemeTipi.diger,
          ),
        );
        await etkin;
        await arsiv;
      });
    });
  });

  group('K2 tur: veritabanı düzeyi', () {
    late Veritabani db;
    late DriftPigmentDeposu pigmentler;
    late DriftBazMalzemeDeposu bazlar;
    late DriftReceteDeposu receteler;
    late BazMalzeme baz;
    late Pigment mavi;

    setUp(() async {
      _simdi = DateTime.utc(2026, 12, 6, 9);
      db = Veritabani(NativeDatabase.memory());
      pigmentler = DriftPigmentDeposu(db, saat: () => _simdi);
      bazlar = DriftBazMalzemeDeposu(db, saat: () => _simdi);
      receteler = DriftReceteDeposu(db, saat: () => _simdi);
      baz = await _baz(bazlar, 'BZ');
      mavi = await _pigment(pigmentler, 'P001');
    });

    tearDown(() => db.close());

    test('Yabancı anahtarlar şemada: hedef tablo ve ON DELETE RESTRICT',
        () async {
      Future<Set<String>> fk(String tablo) async {
        final satirlar =
            await db.customSelect('PRAGMA foreign_key_list($tablo)').get();
        return {
          for (final s in satirlar)
            '${s.read<String>('from')}->${s.read<String>('table')}.'
                '${s.read<String>('to')}:${s.read<String>('on_delete')}',
        };
      }

      expect(await fk('recete'), {'baz_malzeme_id->baz_malzeme.id:RESTRICT'});
      expect(await fk('recete_kalem'), {
        'recete_id->recete.id:RESTRICT',
        'pigment_id->pigment.id:RESTRICT',
      });
      // K1 tablolarında yabancı anahtar yok.
      expect(await fk('pigment'), isEmpty);
    });

    test(
        'RESTRICT: kullanılan pigment ve baz silinemez; olmayan reçeteye '
        'kalem yazılamaz', () async {
      await receteler.ekle(_girdi('R001', baz.id, kalemler: [_k(mavi, 1)]));
      await expectLater(
        db.customStatement('DELETE FROM pigment WHERE id = ?', [mavi.id]),
        throwsA(anything),
      );
      await expectLater(
        db.customStatement('DELETE FROM baz_malzeme WHERE id = ?', [baz.id]),
        throwsA(anything),
      );
      await expectLater(
        db.customStatement(
          'INSERT INTO recete_kalem (id, recete_id, pigment_id, oran_phr, '
          'sira, olusturma_zamani, guncelleme_zamani) VALUES '
          "(?, 'yok', ?, 1, 0, '2026-12-06T09:00:00.000Z', "
          "'2026-12-06T09:00:00.000Z')",
          [yeniKimlik(), mavi.id],
        ),
        throwsA(anything),
      );
      expect(
        await db.customSelect('PRAGMA foreign_key_check').get(),
        isEmpty,
      );
    });

    test(
        'NOT NULL: recete.kod, renk_adi, renk_ailesi, baz_malzeme_id; '
        'kalem oran ve sira', () async {
      final bilgi = await db.customSelect('PRAGMA table_info(recete)').get();
      final zorunlu = {
        for (final s in bilgi)
          if (s.read<int>('notnull') == 1) s.read<String>('name'),
      };
      expect(
        zorunlu,
        containsAll([
          'id',
          'kod',
          'renk_adi',
          'renk_ailesi',
          'baz_malzeme_id',
          'durum',
          'arsivlendi',
          'olusturma_zamani',
          'guncelleme_zamani',
        ]),
      );
      for (final istege in [
        'numune_kalinligi_mm',
        'musteri',
        'tarih',
        'notlar',
        'ana_fotograf_id',
        'cihaz_l',
        'cihaz_a',
        'cihaz_b',
      ]) {
        expect(zorunlu.contains(istege), isFalse, reason: istege);
      }
      final kalem =
          await db.customSelect('PRAGMA table_info(recete_kalem)').get();
      expect(
        {
          for (final s in kalem)
            if (s.read<int>('notnull') == 1) s.read<String>('name'),
        },
        {
          'id',
          'recete_id',
          'pigment_id',
          'oran_phr',
          'sira',
          'olusturma_zamani',
          'guncelleme_zamani',
        },
      );
    });

    test(
        'Hata eşleme: reçete birincil anahtar çakışması kod ya da kalem '
        'tekrarı sayılmaz (B-205)', () async {
      final d = await receteler.ekle(_girdi('R001', baz.id));
      Object? hata;
      try {
        await db.customStatement(
          'INSERT INTO recete (id, kod, renk_adi, renk_ailesi, '
          'baz_malzeme_id, olusturma_zamani, guncelleme_zamani) VALUES '
          "(?, 'R999', 'x', 'mavi', ?, '2026-12-06T09:00:00.000Z', "
          "'2026-12-06T09:00:00.000Z')",
          [d.recete.id, baz.id],
        );
      } catch (e) {
        hata = e;
      }
      expect(hata, isNotNull);
      expect(benzersizlikSutunlari(hata!), {'recete.id'});
      expect(benzersizlikIhlaliMi(hata, sutun: 'recete.kod'), isFalse);
      expect(
        benzersizlikIhlaliMi(hata, sutun: 'recete_kalem.pigment_id'),
        isFalse,
      );
    });

    test('Eşzamanlı aynı kodla iki ekleme: biri başarılı, diğeri KodZatenVar',
        () async {
      final sonuclar = await Future.wait([
        receteler.ekle(_girdi('R001', baz.id)).then((_) => 'ok',
            onError: (
              Object e,
            ) =>
                e.runtimeType.toString()),
        receteler.ekle(_girdi('r001', baz.id)).then((_) => 'ok',
            onError: (
              Object e,
            ) =>
                e.runtimeType.toString()),
      ]);
      expect(sonuclar..sort(), ['KodZatenVarHatasi', 'ok']);
    });

    test('Aynı dosyaya iki bağlantı: reçete kodu çakışması KodZatenVar',
        () async {
      final klasor = Directory.systemTemp.createTempSync('renk_k2_');
      addTearDown(() => klasor.deleteSync(recursive: true));
      final dosya = File('${klasor.path}/iki.sqlite');
      final birinci = Veritabani(NativeDatabase(dosya));
      addTearDown(birinci.close);
      final ikinci = Veritabani(NativeDatabase(dosya));
      addTearDown(ikinci.close);
      final b = await _baz(DriftBazMalzemeDeposu(birinci), 'BZ');
      await DriftReceteDeposu(birinci).ekle(_girdi('R001', b.id));
      await expectLater(
        DriftReceteDeposu(ikinci).ekle(_girdi('r001', b.id)),
        throwsA(isA<KodZatenVarHatasi>()),
      );
    });

    test('Zamanlar milisaniyeye kırpılır; SQL ORDER BY kronolojik (B-207)',
        () async {
      // .000900 → .000 ; .001 ; .010500 → .010
      final zamanlar = [
        DateTime.utc(2026, 12, 6, 9, 0, 0, 0, 900),
        DateTime.utc(2026, 12, 6, 9, 0, 0, 1),
        DateTime.utc(2026, 12, 6, 9, 0, 0, 10, 500),
      ];
      for (final (i, z) in zamanlar.indexed) {
        _simdi = z;
        await receteler.ekle(
          _girdi('R00$i', baz.id, kalemler: [_k(mavi, 1)]),
        );
      }
      final satirlar = await db
          .customSelect(
            'SELECT kod, guncelleme_zamani AS g FROM recete '
            'ORDER BY guncelleme_zamani DESC',
          )
          .get();
      expect(satirlar.map((s) => s.read<String>('kod')), [
        'R002',
        'R001',
        'R000',
      ]);
      expect(satirlar.map((s) => s.read<String>('g')), [
        '2026-12-06T09:00:00.010Z',
        '2026-12-06T09:00:00.001Z',
        '2026-12-06T09:00:00.000Z',
      ]);
      final kalemZamanlari = await db
          .customSelect('SELECT olusturma_zamani AS z FROM recete_kalem')
          .get();
      for (final s in kalemZamanlari) {
        expect(
          RegExp(r'^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d\.\d{3}Z$')
              .hasMatch(s.read<String>('z')),
          isTrue,
          reason: s.read<String>('z'),
        );
      }
      final tarih = await receteler.ekle(
        _girdi('R009', baz.id, tarih: DateTime.utc(2026, 1, 2, 15)),
      );
      final ham = await db
          .customSelect("SELECT tarih FROM recete WHERE kod = 'R009'")
          .getSingle();
      expect(ham.read<String>('tarih'), '2026-01-02T00:00:00.000Z');
      expect(tarih.recete.tarih, DateTime.utc(2026, 1, 2));
    });

    test(
        'izle: baz malzeme adı değişince ve pigment arşivlenince yeniden '
        'yayılır', () async {
      await receteler.ekle(_girdi('R001', baz.id, kalemler: [_k(mavi, 1)]));
      final beklenen = expectLater(
        receteler.izle().map(
              (l) => '${l.single.bazMalzeme.ad}/${l.single.yapilabilir}',
            ),
        emitsThrough('Yeni ad/false'),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await bazlar.guncelle(
        baz.id,
        BazMalzemeGirdisi(kod: 'BZ', ad: 'Yeni ad', tip: BazMalzemeTipi.diger),
      );
      await pigmentler.arsivle(mavi.id);
      await beklenen;
    });

    test('arsivIzle: pigment stoğu değişince arşivdeki reçete de güncellenir',
        () async {
      final d = await receteler.ekle(
        _girdi('R001', baz.id, kalemler: [_k(mavi, 1)]),
      );
      await receteler.arsivle(d.recete.id);
      final beklenen = expectLater(
        receteler.arsivIzle().map((l) => l.single.yapilabilir),
        emitsInOrder([true, false]),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await pigmentler.stokDegistir(mavi.id, stokta: false);
      await beklenen;
    });

    test('Başarısız güncelleme: kalan kalemin oranı ve sırası da geri alınır',
        () async {
      final ikinci = await _pigment(pigmentler, 'P002');
      final ucuncu = await _pigment(pigmentler, 'P003');
      final d = await receteler.ekle(
        _girdi('R001', baz.id, kalemler: [_k(mavi, 1), _k(ikinci, 2)]),
      );
      await db.customStatement(
        'CREATE TRIGGER kalem_hatasi BEFORE INSERT ON recete_kalem '
        "WHEN NEW.oran_phr = 7 BEGIN SELECT RAISE(ABORT, 'test'); END",
      );
      await expectLater(
        receteler.guncelle(
          d.recete.id,
          _girdi(
            'R002',
            baz.id,
            kalemler: [_k(ikinci, 5), _k(mavi, 1), _k(ucuncu, 7)],
          ),
        ),
        throwsA(anything),
      );
      final son = (await receteler.getir(d.recete.id))!;
      expect(son.recete.kod, 'R001');
      expect(
        son.kalemler.map((k) => '${k.pigment.kod}:${k.oranPhr}:${k.sira}'),
        ['P001:1.0:0', 'P002:2.0:1'],
      );
    });
  });

  group('K2 tur: hesaplar (B5, B7)', () {
    test('Toplam phr, pigment sayısı ve yapılabilir sınırları', () {
      final a = _sahtePigment('a');
      final b = _sahtePigment('b', stokta: false);
      final c = _sahtePigment('c', arsiv: true);
      expect(toplamPhrHesapla([_kalem(a, 0.001)]), closeTo(0.001, 1e-12));
      expect(
        toplamPhrHesapla([_kalem(a, 0.1), _kalem(b, 0.2)]),
        closeTo(0.3, 1e-12),
      );
      expect(pigmentSayisiHesapla([_kalem(a, 1), _kalem(b, 1)]), 2);
      expect(yapilabilirMi([_kalem(a, 1)]), isTrue);
      expect(yapilabilirMi([_kalem(a, 1), _kalem(b, 1)]), isFalse);
      expect(yapilabilirMi([_kalem(c, 1)]), isFalse);
      expect(yapilabilirMi(const []), isFalse);
    });

    test('Gram: en küçük ve en büyük oranlarla (K6 gösterimi 14.2)', () {
      // 0,001 phr × 100 g = 0,001 g → uygun birim mg: "1 mg".
      final kucuk = uygunMiktar(gramHesapla(0.001, 100) / 1000);
      expect(miktarYaz(kucuk.miktar, kucuk.birim), '1 mg');
      // 1000 phr × 1.000.000 g = 10.000.000 g; ondalık doğru.
      expect(gramHesapla(1000, 1000000), 10000000);
      expect(ondalikYaz(gramHesapla(1000, 1000000), 2), '10000000');
      expect(ondalikYaz(0.0149, 2), '0,01');
      expect(ondalikYaz(0.015, 2), '0,02');
      expect(ondalikYaz(double.nan, 2), '–');
    });

    test(
      'B-302: yarım kuruş yukarı yuvarlanır (0,5 phr × 201 g = 1,005 g)',
      () {
        expect(ondalikYaz(gramHesapla(0.5, 201), 2), '1,01');
        expect(ondalikYaz(gramHesapla(2.5, 107), 2), '2,68'); // 2,675 g
      },
    );

    test(
      'B-303: negatif ya da sonsuz baz gramı geçersiz; negatif değer işaretsiz '
      'yazılmaz',
      () {
        expect(ondalikYaz(-0.5, 2), '-0,5');
        expect(() => gramHesapla(1, -100), throwsA(anything));
      },
    );
  });
}
