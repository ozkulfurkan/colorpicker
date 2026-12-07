// v4 → v5 göçü (K6, TASARIM 14.1): `recete.parti_miktari_kg`,
// `recete_kalem.giris_miktari` ve `giris_birimi` eklenir. Eski veri aynen
// korunur, yeni alanlar NULL kalır. `generated/` CI'da üretilir (bkz.
// goc_test.dart).
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/veri/veritabani.dart';
import 'package:renk_recetesi/features/receteler/veri/drift_recete_deposu.dart';

import 'generated/schema.dart';
import 'generated/schema_v1.dart' as v1;
import 'generated/schema_v2.dart' as v2;
import 'generated/schema_v3.dart' as v3;
import 'generated/schema_v4.dart' as v4;
import 'generated/schema_v5.dart' as v5;

const _secenekler = ValidationOptions(validateDropped: true);
const _zaman = '2026-12-06T09:00:00.000Z';

void main() {
  late SchemaVerifier dogrulayici;

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    dogrulayici = SchemaVerifier(GeneratedHelper());
  });

  const pigmentJson = <String, Object?>{
    'id': 'p1',
    'kod': 'P001',
    'ad': 'Titan beyazı',
    'renkAilesi': 'beyaz',
    'tip': 'toz',
    'tedarikci': 'Tedarikçi',
    'kgFiyati': 125.5,
    'stokta': 0,
    'isiDayanimiC': 220,
    'notlar': 'Satır 1\nSatır 2',
    'arsivlendi': 1,
    'olusturmaZamani': _zaman,
    'guncellemeZamani': _zaman,
  };
  const bazJson = <String, Object?>{
    'id': 'b1',
    'kod': 'PVC-MIK',
    'ad': 'PVC Mikrolayt',
    'tip': 'pvc_mikrolayt',
    'notlar': null,
    'arsivlendi': 0,
    'olusturmaZamani': _zaman,
    'guncellemeZamani': _zaman,
  };
  const receteJson = <String, Object?>{
    'id': 'r1',
    'kod': 'R001',
    'renkAdi': 'Lacivert',
    'renkAilesi': 'mavi',
    'bazMalzemeId': 'b1',
    'numuneKalinligiMm': 3.5,
    'durum': 'onayli',
    'musteri': 'Müşteri',
    'tarih': _zaman,
    'notlar': 'Not',
    'arsivlendi': 0,
    'anaFotografId': null,
    'cihazL': null,
    'cihazA': null,
    'cihazB': null,
    'olusturmaZamani': _zaman,
    'guncellemeZamani': _zaman,
  };
  const kalemJson = <String, Object?>{
    'id': 'k1',
    'receteId': 'r1',
    'pigmentId': 'p1',
    'oranPhr': 1.25,
    'sira': 0,
    'olusturmaZamani': _zaman,
    'guncellemeZamani': _zaman,
  };
  const fotografJson = <String, Object?>{
    'id': 'f1',
    'receteId': 'r1',
    'cekimTarihi': _zaman,
    'bolgeX': 0.1,
    'bolgeY': 0.2,
    'bolgeGen': 0.3,
    'bolgeYuk': 0.4,
    'duzeltmeBilgisi': '{"v":1,"yontem":"yok"}',
    'hamR': 0.5,
    'hamG': 0.5,
    'hamB': 0.5,
    'fotoL': 50.0,
    'fotoA': 1.0,
    'fotoB': -1.0,
    'arsivlendi': 0,
    'olusturmaZamani': _zaman,
    'guncellemeZamani': _zaman,
  };

  Future<void> v5Dogrula(
    v5.DatabaseAtV5 yeniDb, {
    bool receteVar = true,
    bool fotografVar = false,
  }) async {
    expect(
      (await yeniDb.select(yeniDb.pigment).get()).map((p) => p.toJson()),
      [pigmentJson],
    );
    expect(
      (await yeniDb.select(yeniDb.bazMalzeme).get()).map((b) => b.toJson()),
      [bazJson],
    );
    expect(
      (await yeniDb.select(yeniDb.recete).get()).map((r) => r.toJson()),
      receteVar
          ? [
              {
                ...receteJson,
                if (fotografVar) 'anaFotografId': 'f1',
                'partiMiktariKg': null,
              },
            ]
          : isEmpty,
    );
    expect(
      (await yeniDb.select(yeniDb.receteKalem).get()).map((k) => k.toJson()),
      receteVar
          ? [
              {...kalemJson, 'girisMiktari': null, 'girisBirimi': null},
            ]
          : isEmpty,
    );
    expect(
      (await yeniDb.select(yeniDb.fotograf).get()).map((f) => f.toJson()),
      fotografVar ? [fotografJson] : isEmpty,
    );
  }

  test('v1 → v5 göçü pigment ve baz malzeme verisini korur', () async {
    await dogrulayici.testWithDataIntegrity(
      oldVersion: 1,
      newVersion: 5,
      createOld: v1.DatabaseAtV1.new,
      createNew: v5.DatabaseAtV5.new,
      openTestedDatabase: Veritabani.new,
      options: _secenekler,
      createItems: (toplu, eskiDb) {
        toplu
          ..insert(eskiDb.pigment, v1.PigmentData.fromJson(pigmentJson))
          ..insert(eskiDb.bazMalzeme, v1.BazMalzemeData.fromJson(bazJson));
      },
      validateItems: (yeniDb) => v5Dogrula(yeniDb, receteVar: false),
    );
  });

  test('v2 → v5 göçü reçete ve kalemi korur, yeni alanlar NULL', () async {
    await dogrulayici.testWithDataIntegrity(
      oldVersion: 2,
      newVersion: 5,
      createOld: v2.DatabaseAtV2.new,
      createNew: v5.DatabaseAtV5.new,
      openTestedDatabase: Veritabani.new,
      options: _secenekler,
      createItems: (toplu, eskiDb) {
        toplu
          ..insert(eskiDb.pigment, v2.PigmentData.fromJson(pigmentJson))
          ..insert(eskiDb.bazMalzeme, v2.BazMalzemeData.fromJson(bazJson))
          ..insert(eskiDb.recete, v2.ReceteData.fromJson(receteJson))
          ..insert(eskiDb.receteKalem, v2.ReceteKalemData.fromJson(kalemJson));
      },
      validateItems: v5Dogrula,
    );
  });

  test('v3 → v5 göçü fotoğraflar dahil bütün veriyi korur', () async {
    await dogrulayici.testWithDataIntegrity(
      oldVersion: 3,
      newVersion: 5,
      createOld: v3.DatabaseAtV3.new,
      createNew: v5.DatabaseAtV5.new,
      openTestedDatabase: Veritabani.new,
      options: _secenekler,
      createItems: (toplu, eskiDb) {
        toplu
          ..insert(eskiDb.pigment, v3.PigmentData.fromJson(pigmentJson))
          ..insert(eskiDb.bazMalzeme, v3.BazMalzemeData.fromJson(bazJson))
          ..insert(
            eskiDb.recete,
            v3.ReceteData.fromJson({...receteJson, 'anaFotografId': 'f1'}),
          )
          ..insert(eskiDb.receteKalem, v3.ReceteKalemData.fromJson(kalemJson))
          ..insert(eskiDb.fotograf, v3.FotografData.fromJson(fotografJson));
      },
      validateItems: (yeniDb) => v5Dogrula(yeniDb, fotografVar: true),
    );
  });

  test('v4 → v5 göçü fotoğraflar dahil bütün veriyi korur', () async {
    await dogrulayici.testWithDataIntegrity(
      oldVersion: 4,
      newVersion: 5,
      createOld: v4.DatabaseAtV4.new,
      createNew: v5.DatabaseAtV5.new,
      openTestedDatabase: Veritabani.new,
      options: _secenekler,
      createItems: (toplu, eskiDb) {
        toplu
          ..insert(eskiDb.pigment, v4.PigmentData.fromJson(pigmentJson))
          ..insert(eskiDb.bazMalzeme, v4.BazMalzemeData.fromJson(bazJson))
          ..insert(
            eskiDb.recete,
            v4.ReceteData.fromJson({...receteJson, 'anaFotografId': 'f1'}),
          )
          ..insert(eskiDb.receteKalem, v4.ReceteKalemData.fromJson(kalemJson))
          ..insert(eskiDb.fotograf, v4.FotografData.fromJson(fotografJson));
      },
      validateItems: (yeniDb) => v5Dogrula(yeniDb, fotografVar: true),
    );
  });

  test(
      'v4 → v5 sonrası bağlar ve yeni CHECKler çalışır, depo eski reçeteyi '
      'partisiz okur', () async {
    final sema = await dogrulayici.schemaAt(4);
    addTearDown(sema.close);
    for (final sql in [
      'INSERT INTO pigment (id, kod, ad, renk_ailesi, tip, olusturma_zamani, '
          "guncelleme_zamani) VALUES ('p1', 'P001', 'Mavi', 'mavi', 'toz', "
          "'$_zaman', '$_zaman')",
      'INSERT INTO baz_malzeme (id, kod, ad, tip, olusturma_zamani, '
          "guncelleme_zamani) VALUES ('b1', 'TPR', 'TPR', 'tpr', '$_zaman', "
          "'$_zaman')",
      'INSERT INTO recete (id, kod, renk_adi, renk_ailesi, baz_malzeme_id, '
          "olusturma_zamani, guncelleme_zamani) VALUES ('r1', 'R001', "
          "'Lacivert', 'mavi', 'b1', '$_zaman', '$_zaman')",
      'INSERT INTO recete_kalem (id, recete_id, pigment_id, oran_phr, sira, '
          "olusturma_zamani, guncelleme_zamani) VALUES ('k1', 'r1', 'p1', "
          "1.5, 0, '$_zaman', '$_zaman')",
      'INSERT INTO fotograf (id, recete_id, cekim_tarihi, bolge_x, bolge_y, '
          'bolge_gen, bolge_yuk, duzeltme_bilgisi, ham_r, ham_g, ham_b, '
          'foto_l, foto_a, foto_b, olusturma_zamani, guncelleme_zamani) '
          "VALUES ('f1', 'r1', '$_zaman', 0.1, 0.1, 0.2, 0.2, "
          "'{\"v\":1,\"yontem\":\"yok\"}', 0.5, 0.5, 0.5, 50, 0, 0, "
          "'$_zaman', '$_zaman')",
    ]) {
      sema.rawDatabase.execute(sql);
    }
    final db = Veritabani(sema.newConnection());
    addTearDown(db.close);

    final surum = await db.customSelect('PRAGMA user_version').getSingle();
    expect(surum.data.values.single, 5);
    expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
    final tablolar = await db
        .customSelect("SELECT name FROM sqlite_master WHERE name LIKE '%_v5'")
        .get();
    expect(tablolar, isEmpty);

    final detay = (await DriftReceteDeposu(db).getir('r1'))!;
    expect(detay.recete.partiMiktariKg, isNull);
    expect(detay.kalemler.single.oranPhr, 1.5);
    expect(detay.kalemler.single.girisMiktari, isNull);
    expect(detay.kalemler.single.girisBirimi, isNull);

    for (final sql in [
      "DELETE FROM recete WHERE id = 'r1'",
      "UPDATE fotograf SET recete_id = 'yok' WHERE id = 'f1'",
      "UPDATE recete_kalem SET recete_id = 'yok' WHERE id = 'k1'",
      "UPDATE recete SET parti_miktari_kg = 0 WHERE id = 'r1'",
      "UPDATE recete SET parti_miktari_kg = 10000.5 WHERE id = 'r1'",
      "UPDATE recete SET parti_miktari_kg = 1.2345 WHERE id = 'r1'",
      "UPDATE recete_kalem SET giris_miktari = 5 WHERE id = 'k1'",
      "UPDATE recete_kalem SET giris_birimi = 'g' WHERE id = 'k1'",
      "UPDATE recete_kalem SET giris_miktari = 5, giris_birimi = 'ton' "
          "WHERE id = 'k1'",
      "UPDATE recete_kalem SET giris_miktari = 0, giris_birimi = 'g' "
          "WHERE id = 'k1'",
    ]) {
      await expectLater(db.customStatement(sql), throwsA(anything),
          reason: sql);
    }
    await db.customStatement(
      "UPDATE recete SET parti_miktari_kg = 350.125 WHERE id = 'r1'",
    );
    await db.customStatement(
      "UPDATE recete_kalem SET giris_miktari = 5.25, giris_birimi = 'kg' "
      "WHERE id = 'k1'",
    );
  });
}
