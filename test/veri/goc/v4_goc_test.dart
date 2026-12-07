// v3 → v4 göçü (B-206): eski tablolar CHECK'lerle yeniden kurulur.
// Veri korunur, kurallara uymayan eski satır önce normalleştirilir; yine de
// uymayan satır varsa göç tümüyle geri alınır (veritabanı v3'te kalır).
// `generated/` CI'da üretilir (bkz. goc_test.dart).
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/veri/veritabani.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/drift_baz_malzeme_deposu.dart';
import 'package:renk_recetesi/features/pigmentler/veri/drift_pigment_deposu.dart';
import 'package:renk_recetesi/features/receteler/veri/drift_recete_deposu.dart';

import 'generated/schema.dart';
import 'generated/schema_v1.dart' as v1;
import 'generated/schema_v2.dart' as v2;
import 'generated/schema_v3.dart' as v3;
import 'generated/schema_v4.dart' as v4;

const _secenekler = ValidationOptions(validateDropped: true);
const _zaman = '2026-12-06T09:00:00.000Z';

void main() {
  late SchemaVerifier dogrulayici;

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    dogrulayici = SchemaVerifier(GeneratedHelper());
  });

  // Ortak eski satırlar (her sürümde aynı sütunlar).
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

  Future<void> v4Dogrula(v4.DatabaseAtV4 yeniDb,
      {bool receteVar = true}) async {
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
      receteVar ? [receteJson] : isEmpty,
    );
    expect(
      (await yeniDb.select(yeniDb.receteKalem).get()).map((k) => k.toJson()),
      receteVar ? [kalemJson] : isEmpty,
    );
  }

  test('v1 → v4 göçü pigment ve baz malzeme verisini korur', () async {
    await dogrulayici.testWithDataIntegrity(
      oldVersion: 1,
      newVersion: 4,
      createOld: v1.DatabaseAtV1.new,
      createNew: v4.DatabaseAtV4.new,
      openTestedDatabase: Veritabani.new,
      options: _secenekler,
      createItems: (toplu, eskiDb) {
        toplu
          ..insert(eskiDb.pigment, v1.PigmentData.fromJson(pigmentJson))
          ..insert(eskiDb.bazMalzeme, v1.BazMalzemeData.fromJson(bazJson));
      },
      validateItems: (yeniDb) => v4Dogrula(yeniDb, receteVar: false),
    );
  });

  test('v2 → v4 göçü reçete, kalem, pigment ve baz verisini korur', () async {
    await dogrulayici.testWithDataIntegrity(
      oldVersion: 2,
      newVersion: 4,
      createOld: v2.DatabaseAtV2.new,
      createNew: v4.DatabaseAtV4.new,
      openTestedDatabase: Veritabani.new,
      options: _secenekler,
      createItems: (toplu, eskiDb) {
        toplu
          ..insert(eskiDb.pigment, v2.PigmentData.fromJson(pigmentJson))
          ..insert(eskiDb.bazMalzeme, v2.BazMalzemeData.fromJson(bazJson))
          ..insert(eskiDb.recete, v2.ReceteData.fromJson(receteJson))
          ..insert(eskiDb.receteKalem, v2.ReceteKalemData.fromJson(kalemJson));
      },
      validateItems: v4Dogrula,
    );
  });

  test('v3 → v4 göçü fotoğraflar dahil bütün veriyi korur', () async {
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
    await dogrulayici.testWithDataIntegrity(
      oldVersion: 3,
      newVersion: 4,
      createOld: v3.DatabaseAtV3.new,
      createNew: v4.DatabaseAtV4.new,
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
      validateItems: (yeniDb) async {
        expect(
          (await yeniDb.select(yeniDb.pigment).get()).map((p) => p.toJson()),
          [pigmentJson],
        );
        expect(
          (await yeniDb.select(yeniDb.recete).get()).map((r) => r.toJson()),
          [
            {...receteJson, 'anaFotografId': 'f1'},
          ],
        );
        expect(
          (await yeniDb.select(yeniDb.receteKalem).get())
              .map((k) => k.toJson()),
          [kalemJson],
        );
        expect(
          (await yeniDb.select(yeniDb.fotograf).get()).map((f) => f.toJson()),
          [fotografJson],
        );
      },
    );
  });

  /// v3 veritabanına (CHECK'siz eski tablolar) ham satırlar yazar.
  Future<InitializedSchema> v3Sema(List<String> sqller) async {
    final sema = await dogrulayici.schemaAt(3);
    addTearDown(sema.close);
    for (final sql in sqller) {
      sema.rawDatabase.execute(sql);
    }
    return sema;
  }

  String pigmentSql(
    String id,
    String kod, {
    String ad = 'Ad',
    String renkAilesi = 'beyaz',
    String tip = 'toz',
    String tedarikci = 'NULL',
    String kgFiyati = 'NULL',
    String isi = 'NULL',
    String notlar = 'NULL',
  }) =>
      'INSERT INTO pigment (id, kod, ad, renk_ailesi, tip, tedarikci, '
      'kg_fiyati, isi_dayanimi_c, notlar, olusturma_zamani, '
      "guncelleme_zamani) VALUES ('$id', '$kod', '$ad', '$renkAilesi', "
      "'$tip', $tedarikci, $kgFiyati, $isi, $notlar, '$_zaman', '$_zaman')";

  test(
      'v3 → v4: kurala uymayan eski satırlar göçten önce normalleştirilir, '
      'depo okur', () async {
    final sema = await v3Sema([
      pigmentSql(
        'p1',
        ' p001 ',
        ad: '  Mavi  ',
        renkAilesi: ' MAVI ',
        tip: 'Toz',
        tedarikci: "'   '",
        kgFiyati: '-5',
        isi: '900',
        notlar: "'  not  '",
      ),
      pigmentSql('p2', 'P002', renkAilesi: 'turkuaz', kgFiyati: '12.5'),
      'INSERT INTO baz_malzeme (id, kod, ad, tip, notlar, olusturma_zamani, '
          "guncelleme_zamani) VALUES ('b1', 'tpr', ' TPR ', 'TPR', '', "
          "'$_zaman', '$_zaman'), ('b2', 'EVA', 'EVA', 'eva', NULL, "
          "'$_zaman', '$_zaman')",
      'INSERT INTO recete (id, kod, renk_adi, renk_ailesi, baz_malzeme_id, '
          'numune_kalinligi_mm, musteri, notlar, cihaz_l, olusturma_zamani, '
          "guncelleme_zamani) VALUES ('r1', 'r001', ' Lacivert ', 'mavi', "
          "'b1', 0, '  ', ' n ', 150, '$_zaman', '$_zaman')",
    ]);
    final db = Veritabani(sema.newConnection());
    addTearDown(db.close);

    final pigmentler = await DriftPigmentDeposu(db).listele();
    expect(pigmentler.map((p) => p.kod), ['P001', 'P002']);
    final p1 = pigmentler.first;
    expect(p1.ad, 'Mavi');
    expect(p1.renkAilesi, RenkAilesi.mavi);
    expect(p1.tip, PigmentTipi.toz);
    expect(p1.tedarikci, isNull);
    expect(p1.kgFiyati, isNull);
    expect(p1.isiDayanimiC, isNull);
    expect(p1.notlar, 'not');
    // Düzeltme güncelleme zamanını değiştirmez (kullanıcı düzenlemesi değil).
    expect(p1.guncellemeZamani, DateTime.parse(_zaman));
    final p2 = pigmentler.last;
    expect(p2.renkAilesi, RenkAilesi.diger);
    expect(p2.kgFiyati, 12.5);

    final bazlar = await DriftBazMalzemeDeposu(db).listele();
    final tpr = bazlar.singleWhere((b) => b.id == 'b1');
    expect((
      tpr.kod,
      tpr.ad,
      tpr.tip,
      tpr.notlar
    ), (
      'TPR',
      'TPR',
      BazMalzemeTipi.tpr,
      null,
    ));
    expect(bazlar.singleWhere((b) => b.id == 'b2').tip, BazMalzemeTipi.diger);

    final r = (await DriftReceteDeposu(db).getir('r1'))!.recete;
    expect(r.kod, 'R001');
    expect(r.renkAdi, 'Lacivert');
    expect(r.numuneKalinligiMm, isNull);
    expect(r.musteri, isNull);
    expect(r.notlar, 'n');
    final cihaz = await db
        .customSelect("SELECT cihaz_l FROM recete WHERE id = 'r1'")
        .getSingle();
    expect(cihaz.data['cihaz_l'], isNull);
  });

  test(
      'v3 → v4: düzeltilemeyen satır göçü durdurur, veritabanı v3 ve veri '
      'aynen kalır', () async {
    final sema = await v3Sema([
      pigmentSql('p1', 'P001'),
      // Boş ad ve listede olmayan pigment tipi düzeltilemez.
      pigmentSql('p2', 'P002', ad: '   ', tip: 'kalem'),
    ]);
    final db = Veritabani(sema.newConnection());
    await expectLater(
      db.customSelect('SELECT 1').get(),
      throwsA(
        predicate(
          (Object? h) => '$h'.contains('v4 göçü') && '$h'.contains('pigment'),
        ),
      ),
    );
    try {
      await db.close();
    } catch (_) {
      // Açılış başarısız olduğu için kapanış hatası önemsiz.
    }

    final ham = sema.rawDatabase;
    expect(ham.userVersion, 3);
    final satirlar = ham.select('SELECT id, ad, tip FROM pigment ORDER BY id');
    expect(
      satirlar.map((s) => [s['id'], s['ad'], s['tip']]),
      [
        ['p1', 'Ad', 'toz'],
        ['p2', '   ', 'kalem'],
      ],
    );
    // Geçici tablo kalmadı, eski tablo eski biçiminde (CHECK'siz).
    final tablolar = ham
        .select("SELECT name, sql FROM sqlite_master WHERE type = 'table'")
        .map((s) => s['name'] as String)
        .toList();
    expect(tablolar.where((t) => t.endsWith('_v4')), isEmpty);
    final pigmentSemasi = ham
        .select("SELECT sql FROM sqlite_master WHERE name = 'pigment'")
        .single['sql'] as String;
    expect(pigmentSemasi, isNot(contains('GLOB')));
  });

  test(
      'v3 → v4 (ve v5) sonrası yabancı anahtarlar açık ve sağlam; RESTRICT ve '
      'CHECK çalışır', () async {
    final sema = await v3Sema([
      pigmentSql('p1', 'P001'),
      'INSERT INTO baz_malzeme (id, kod, ad, tip, olusturma_zamani, '
          "guncelleme_zamani) VALUES ('b1', 'TPR', 'TPR', 'tpr', '$_zaman', "
          "'$_zaman')",
      'INSERT INTO recete (id, kod, renk_adi, renk_ailesi, baz_malzeme_id, '
          "olusturma_zamani, guncelleme_zamani) VALUES ('r1', 'R001', "
          "'Lacivert', 'mavi', 'b1', '$_zaman', '$_zaman')",
      'INSERT INTO recete_kalem (id, recete_id, pigment_id, oran_phr, sira, '
          "olusturma_zamani, guncelleme_zamani) VALUES ('k1', 'r1', 'p1', 1, "
          "0, '$_zaman', '$_zaman')",
      'INSERT INTO fotograf (id, recete_id, cekim_tarihi, bolge_x, bolge_y, '
          'bolge_gen, bolge_yuk, duzeltme_bilgisi, ham_r, ham_g, ham_b, '
          'foto_l, foto_a, foto_b, olusturma_zamani, guncelleme_zamani) '
          "VALUES ('f1', 'r1', '$_zaman', 0.1, 0.1, 0.2, 0.2, "
          "'{\"v\":1,\"yontem\":\"yok\"}', 0.5, 0.5, 0.5, 50, 0, 0, "
          "'$_zaman', '$_zaman')",
    ]);
    final db = Veritabani(sema.newConnection());
    addTearDown(db.close);

    final surum = await db.customSelect('PRAGMA user_version').getSingle();
    expect(surum.data.values.single, 5);
    final fk = await db.customSelect('PRAGMA foreign_keys').getSingle();
    expect(fk.data.values.single, 1);
    expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
    expect(
      (await db.customSelect('PRAGMA integrity_check').getSingle())
          .data
          .values
          .single,
      'ok',
    );

    // Yeniden kurulan tablolara bağlar hâlâ çalışır (RESTRICT).
    for (final sql in [
      "DELETE FROM pigment WHERE id = 'p1'",
      "DELETE FROM baz_malzeme WHERE id = 'b1'",
      "DELETE FROM recete WHERE id = 'r1'",
      "UPDATE recete_kalem SET pigment_id = 'yok' WHERE id = 'k1'",
      "UPDATE fotograf SET recete_id = 'yok' WHERE id = 'f1'",
    ]) {
      await expectLater(db.customStatement(sql), throwsA(anything),
          reason: sql);
    }
    // Yeni CHECK'ler çalışır.
    await expectLater(
      db.customStatement("UPDATE pigment SET tip = 'kalem' WHERE id = 'p1'"),
      throwsA(anything),
    );
    await expectLater(
      db.customStatement("UPDATE baz_malzeme SET kod = 'tpr' WHERE id = 'b1'"),
      throwsA(anything),
    );
  });
}
