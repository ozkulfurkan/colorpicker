// Drift göç testleri (A4, B-208).
//
// `generated/` klasörü depoda değildir (`.g.dart` kuralı gibi); CI,
// `drift_schemas/` altındaki dökümlerden üretir:
//
//   dart run drift_dev schema generate --data-classes --companions \
//     drift_schemas/ test/veri/goc/generated/
//
// Yeni şema sürümü (ör. v2) eklenince:
//   1. `Veritabani.schemaVersion` artırılır, `_gocAdimi` içine `case 1:` yazılır.
//   2. Yeni döküm `drift_schemas/drift_schema_v2.json` depoya eklenir
//      (`dart run drift_dev schema dump lib/core/veri/veritabani.dart drift_schemas/`).
//   3. Aşağıdaki testler her eski sürümden en yeniye göçü kendiliğinden
//      kapsar. Veri dönüştüren göçler için dosyanın sonundaki v1 → v2 testine
//      benzer bir veri bütünlüğü testi eklenir.
import 'package:drift/drift.dart' show Variable, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/veri/veritabani.dart';

import 'generated/schema.dart';
import 'generated/schema_v1.dart' as v1;
import 'generated/schema_v2.dart' as v2;
import 'generated/schema_v3.dart' as v3;

/// Göç sonrası şemada fazladan tablo, dizin veya tetikleyici kalmasın.
const _secenekler = ValidationOptions(validateDropped: true);

void main() {
  late SchemaVerifier dogrulayici;

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    dogrulayici = SchemaVerifier(GeneratedHelper());
  });

  /// Depodaki dökümlerin sürümleri, artan sırada (ör. `[1]`, `[1, 2]`).
  const surumler = GeneratedHelper.versions;
  final enYeni = surumler.last;

  test('Dökümler v1den boşluksuz gider, en yenisi kodun şema sürümüdür',
      () async {
    expect(surumler, [for (var v = 1; v <= surumler.length; v++) v]);

    final db = Veritabani(NativeDatabase.memory());
    addTearDown(db.close);
    expect(
      enYeni,
      db.schemaVersion,
      reason: 'drift_schemas/drift_schema_v${db.schemaVersion}.json eksik',
    );
  });

  test('Boş veritabanında kodun kurduğu şema v$enYeni dökümüyle birebir aynı',
      () async {
    final db = Veritabani(NativeDatabase.memory());
    addTearDown(db.close);

    // onCreate (createAll + tohumlar) çalışır, sonuç dökümle karşılaştırılır.
    await dogrulayici.migrateAndValidate(db, enYeni, options: _secenekler);
  });

  test('v$enYeni dökümündeki veritabanı göçsüz açılır, şema değişmez',
      () async {
    final sema = await dogrulayici.schemaAt(enYeni);
    addTearDown(sema.close);
    final db = Veritabani(sema.newConnection());
    addTearDown(db.close);

    await dogrulayici.migrateAndValidate(db, enYeni, options: _secenekler);
  });

  // Her eski sürümden en yeni sürüme göç (v1 tek başınayken test üretilmez).
  for (final eski in surumler.where((v) => v < enYeni)) {
    test('v$eski → v$enYeni göçü şemayı v$enYeni dökümüne getirir', () async {
      final sema = await dogrulayici.schemaAt(eski);
      addTearDown(sema.close);
      final db = Veritabani(sema.newConnection());
      addTearDown(db.close);

      await dogrulayici.migrateAndValidate(db, enYeni, options: _secenekler);
    });
  }

  // v1 → v2 yalnız `recete` ve `recete_kalem` tablolarını ekler (K2); eski
  // pigment ve baz malzeme satırları aynen kalmalı.
  test('v1 → v2 göçü pigment ve baz malzeme verisini korur', () async {
    const zaman = '2026-12-06T09:00:00.000Z';
    final pigmentSatiri = v1.PigmentData(
      id: '3f2b8c1e-9a4d-4e2f-8b1a-0c5d7e9f1a2b',
      kod: 'P001',
      ad: 'Titan beyazı',
      renkAilesi: 'beyaz',
      tip: 'toz',
      tedarikci: 'Tedarikçi',
      kgFiyati: 125.5,
      stokta: 0,
      isiDayanimiC: 220,
      notlar: 'Not',
      arsivlendi: 1,
      olusturmaZamani: zaman,
      guncellemeZamani: zaman,
    );
    final bazSatiri = v1.BazMalzemeData(
      id: '6a1b2c3d-4e5f-4a6b-9c7d-8e9f0a1b2c3d',
      kod: 'TPR',
      ad: 'TPR',
      tip: 'tpr',
      notlar: null,
      arsivlendi: 0,
      olusturmaZamani: zaman,
      guncellemeZamani: zaman,
    );

    await dogrulayici.testWithDataIntegrity(
      oldVersion: 1,
      newVersion: 2,
      createOld: v1.DatabaseAtV1.new,
      createNew: v2.DatabaseAtV2.new,
      openTestedDatabase: Veritabani.new,
      options: _secenekler,
      createItems: (toplu, eskiDb) {
        toplu.insert(eskiDb.pigment, pigmentSatiri);
        toplu.insert(eskiDb.bazMalzeme, bazSatiri);
      },
      validateItems: (yeniDb) async {
        final pigmentler = await yeniDb.select(yeniDb.pigment).get();
        expect(pigmentler.map((p) => p.toJson()), [pigmentSatiri.toJson()]);
        final bazlar = await yeniDb.select(yeniDb.bazMalzeme).get();
        // Göç tohum eklemez (B9: yalnız onCreate).
        expect(bazlar.map((b) => b.toJson()), [bazSatiri.toJson()]);
        expect(await yeniDb.select(yeniDb.recete).get(), isEmpty);
        expect(await yeniDb.select(yeniDb.receteKalem).get(), isEmpty);
      },
    );
  });

  test('v1 → v2 göçünden sonra reçete eski pigmentle kaydedilir', () async {
    final sema = await dogrulayici.schemaAt(1);
    addTearDown(sema.close);
    const zaman = '2026-12-06T09:00:00.000Z';
    sema.rawDatabase.execute(
      'INSERT INTO pigment (id, kod, ad, renk_ailesi, tip, olusturma_zamani, '
      "guncelleme_zamani) VALUES ('p1', 'P001', 'Mavi', 'mavi', 'toz', "
      "'$zaman', '$zaman')",
    );
    sema.rawDatabase.execute(
      'INSERT INTO baz_malzeme (id, kod, ad, tip, olusturma_zamani, '
      "guncelleme_zamani) VALUES ('b1', 'TPR', 'TPR', 'tpr', '$zaman', "
      "'$zaman')",
    );
    final db = Veritabani(sema.newConnection());
    addTearDown(db.close);

    await db.customStatement(
      'INSERT INTO recete (id, kod, renk_adi, renk_ailesi, baz_malzeme_id, '
      "olusturma_zamani, guncelleme_zamani) VALUES ('r1', 'R001', 'Lacivert', "
      "'mavi', 'b1', '$zaman', '$zaman')",
    );
    await db.customStatement(
      'INSERT INTO recete_kalem (id, recete_id, pigment_id, oran_phr, sira, '
      "olusturma_zamani, guncelleme_zamani) VALUES ('k1', 'r1', 'p1', 1.5, 0, "
      "'$zaman', '$zaman')",
    );
    final satir = await db
        .customSelect('SELECT durum, oran_phr FROM recete, recete_kalem')
        .getSingle();
    expect(satir.read<String>('durum'), 'deneme');
    expect(satir.read<double>('oran_phr'), 1.5);
  });

  // v1 → v2 adımı artık v2'nin SABİT biçimini kurar (güncel tanımı değil);
  // ara sürüme göç v2 dökümüyle birebir olmalı (yukarıdaki veri testi de
  // v2'de doğrular). v1 → v3 tam yolda veri korunur.
  test('v1 → v3 göçü pigment ve baz malzeme verisini korur', () async {
    const zaman = '2026-12-06T09:00:00.000Z';
    final pigmentSatiri = v1.PigmentData(
      id: '3f2b8c1e-9a4d-4e2f-8b1a-0c5d7e9f1a2b',
      kod: 'P001',
      ad: 'Titan beyazı',
      renkAilesi: 'beyaz',
      tip: 'toz',
      stokta: 1,
      arsivlendi: 0,
      olusturmaZamani: zaman,
      guncellemeZamani: zaman,
    );
    await dogrulayici.testWithDataIntegrity(
      oldVersion: 1,
      newVersion: 3,
      createOld: v1.DatabaseAtV1.new,
      createNew: v3.DatabaseAtV3.new,
      openTestedDatabase: Veritabani.new,
      options: _secenekler,
      createItems: (toplu, eskiDb) {
        toplu.insert(eskiDb.pigment, pigmentSatiri);
      },
      validateItems: (yeniDb) async {
        final pigmentler = await yeniDb.select(yeniDb.pigment).get();
        expect(pigmentler.map((p) => p.toJson()), [pigmentSatiri.toJson()]);
        expect(await yeniDb.select(yeniDb.bazMalzeme).get(), isEmpty);
        expect(await yeniDb.select(yeniDb.recete).get(), isEmpty);
        expect(await yeniDb.select(yeniDb.fotograf).get(), isEmpty);
        expect(await yeniDb.select(yeniDb.fotografDosya).get(), isEmpty);
      },
    );
  });

  // v2 → v3 yalnız `fotograf` ve `fotograf_dosya` tablolarını ekler (K3);
  // reçete (ana_fotograf_id dahil), kalem, pigment ve baz satırları aynen
  // kalmalı.
  test('v2 → v3 göçü reçete, kalem, pigment ve baz verisini korur', () async {
    const zaman = '2026-12-06T09:00:00.000Z';
    const pigmentSatiri = v2.PigmentData(
      id: 'p1',
      kod: 'P001',
      ad: 'Mavi',
      renkAilesi: 'mavi',
      tip: 'toz',
      kgFiyati: 10.5,
      stokta: 1,
      arsivlendi: 0,
      olusturmaZamani: zaman,
      guncellemeZamani: zaman,
    );
    const bazSatiri = v2.BazMalzemeData(
      id: 'b1',
      kod: 'TPR',
      ad: 'TPR',
      tip: 'tpr',
      arsivlendi: 0,
      olusturmaZamani: zaman,
      guncellemeZamani: zaman,
    );
    const receteSatiri = v2.ReceteData(
      id: 'r1',
      kod: 'R001',
      renkAdi: 'Lacivert',
      renkAilesi: 'mavi',
      bazMalzemeId: 'b1',
      numuneKalinligiMm: 2.5,
      durum: 'onayli',
      musteri: 'Müşteri',
      tarih: '2026-12-06T00:00:00.000Z',
      notlar: 'Not',
      arsivlendi: 1,
      olusturmaZamani: zaman,
      guncellemeZamani: zaman,
    );
    const kalemSatiri = v2.ReceteKalemData(
      id: 'k1',
      receteId: 'r1',
      pigmentId: 'p1',
      oranPhr: 1.25,
      sira: 0,
      olusturmaZamani: zaman,
      guncellemeZamani: zaman,
    );

    await dogrulayici.testWithDataIntegrity(
      oldVersion: 2,
      newVersion: 3,
      createOld: v2.DatabaseAtV2.new,
      createNew: v3.DatabaseAtV3.new,
      openTestedDatabase: Veritabani.new,
      options: _secenekler,
      createItems: (toplu, eskiDb) {
        toplu.insert(eskiDb.pigment, pigmentSatiri);
        toplu.insert(eskiDb.bazMalzeme, bazSatiri);
        toplu.insert(eskiDb.recete, receteSatiri);
        toplu.insert(eskiDb.receteKalem, kalemSatiri);
      },
      validateItems: (yeniDb) async {
        expect(
          (await yeniDb.select(yeniDb.pigment).get()).map((p) => p.toJson()),
          [pigmentSatiri.toJson()],
        );
        expect(
          (await yeniDb.select(yeniDb.bazMalzeme).get())
              .map((b) => b.toJson()),
          [bazSatiri.toJson()],
        );
        expect(
          (await yeniDb.select(yeniDb.recete).get()).map((r) => r.toJson()),
          [receteSatiri.toJson()],
        );
        expect(
          (await yeniDb.select(yeniDb.receteKalem).get())
              .map((k) => k.toJson()),
          [kalemSatiri.toJson()],
        );
        expect(await yeniDb.select(yeniDb.fotograf).get(), isEmpty);
        expect(await yeniDb.select(yeniDb.fotografDosya).get(), isEmpty);
      },
    );
  });

  test('v2 → v3 göçünden sonra eski reçeteye fotoğraf eklenir, kısıtlar çalışır',
      () async {
    final sema = await dogrulayici.schemaAt(2);
    addTearDown(sema.close);
    const zaman = '2026-12-06T09:00:00.000Z';
    sema.rawDatabase
      ..execute(
        'INSERT INTO baz_malzeme (id, kod, ad, tip, olusturma_zamani, '
        "guncelleme_zamani) VALUES ('b1', 'TPR', 'TPR', 'tpr', '$zaman', "
        "'$zaman')",
      )
      ..execute(
        'INSERT INTO recete (id, kod, renk_adi, renk_ailesi, baz_malzeme_id, '
        "olusturma_zamani, guncelleme_zamani) VALUES ('r1', 'R001', "
        "'Lacivert', 'mavi', 'b1', '$zaman', '$zaman')",
      );
    final db = Veritabani(sema.newConnection());
    addTearDown(db.close);

    String fotografSql(String id, {String receteId = 'r1', double l = 50}) =>
        'INSERT INTO fotograf (id, recete_id, cekim_tarihi, bolge_x, bolge_y, '
        'bolge_gen, bolge_yuk, duzeltme_bilgisi, ham_r, ham_g, ham_b, foto_l, '
        "foto_a, foto_b, olusturma_zamani, guncelleme_zamani) VALUES ('$id', "
        "'$receteId', '$zaman', 0.1, 0.1, 0.2, 0.2, '{\"v\":1,\"yontem\":\"yok\"}', "
        "0.5, 0.5, 0.5, $l, 0, 0, '$zaman', '$zaman')";

    await db.customStatement(fotografSql('f1'));
    final satir = await db
        .customSelect('SELECT arsivlendi FROM fotograf WHERE id = ?',
            variables: [Variable.withString('f1')])
        .getSingle();
    expect(satir.read<int>('arsivlendi'), 0);

    // Bilinmeyen reçete (yabancı anahtar) ve B12 dışı L* reddedilir.
    await expectLater(
      db.customStatement(fotografSql('f2', receteId: 'yok')),
      throwsA(anything),
    );
    await expectLater(
      db.customStatement(fotografSql('f3', l: 100.5)),
      throwsA(anything),
    );
    // Fotoğrafı olan reçete silinemez (RESTRICT).
    await expectLater(
      db.customStatement("DELETE FROM recete WHERE id = 'r1'"),
      throwsA(anything),
    );
  });
}
