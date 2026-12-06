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
//   3. Aşağıdaki testler v1 → v2 göçünü kendiliğinden kapsar. Veri dönüştüren
//      göçler için dosyanın sonundaki örneğe göre veri bütünlüğü testi eklenir.
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/veri/veritabani.dart';

import 'generated/schema.dart';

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

  // Veri bütünlüğü testi örneği (v2 geldiğinde, veri dönüştüren göçler için):
  //
  //   import 'generated/schema_v1.dart' as v1;
  //   import 'generated/schema_v2.dart' as v2;
  //
  //   test('v1 → v2 göçü pigment verisini korur', () async {
  //     await dogrulayici.testWithDataIntegrity(
  //       oldVersion: 1,
  //       newVersion: 2,
  //       createOld: v1.DatabaseAtV1.new,
  //       createNew: v2.DatabaseAtV2.new,
  //       openTestedDatabase: Veritabani.new,
  //       createItems: (toplu, eskiDb) {
  //         toplu.insertAll(eskiDb.pigment, [/* v1 satırları */]);
  //       },
  //       validateItems: (yeniDb) async {
  //         expect(await yeniDb.select(yeniDb.pigment).get(), [/* beklenen */]);
  //       },
  //     );
  //   });
}
