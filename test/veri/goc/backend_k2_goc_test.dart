// Backend tester turu: v1 → v2 göçünün veritabanı düzeyi (K2 şema v2).
// Rapor: docs/test-raporlari/backend-k2-sema-2026-12-06.md.
// `generated/` CI'da üretilir (bkz. goc_test.dart).
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/core/veri/veritabani.dart';
import 'package:renk_recetesi/features/pigmentler/veri/drift_pigment_deposu.dart';
import 'package:renk_recetesi/features/receteler/veri/drift_recete_deposu.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';

import 'generated/schema.dart';

const _zaman = '2026-12-06T09:00:00.000Z';

void main() {
  late SchemaVerifier dogrulayici;

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    dogrulayici = SchemaVerifier(GeneratedHelper());
  });

  Future<Veritabani> v1denAc() async {
    final sema = await dogrulayici.schemaAt(1);
    addTearDown(sema.close);
    final ham = sema.rawDatabase;
    ham.execute(
      'INSERT INTO pigment (id, kod, ad, renk_ailesi, tip, stokta, '
      'arsivlendi, olusturma_zamani, guncelleme_zamani) VALUES '
      "('p1', 'P001', 'Mavi', 'mavi', 'toz', 1, 0, '$_zaman', '$_zaman'), "
      "('p2', 'P002', 'Eski', 'beyaz', 'toz', 0, 1, '$_zaman', '$_zaman')",
    );
    ham.execute(
      'INSERT INTO baz_malzeme (id, kod, ad, tip, arsivlendi, '
      'olusturma_zamani, guncelleme_zamani) VALUES '
      "('b1', 'TPR', 'TPR', 'tpr', 0, '$_zaman', '$_zaman')",
    );
    final db = Veritabani(sema.newConnection());
    addTearDown(db.close);
    return db;
  }

  test('v1 → güncel sürüm sonrası user_version güncel, yabancı anahtarlar açık ve sağlam',
      () async {
    final db = await v1denAc();
    final surum = await db.customSelect('PRAGMA user_version').getSingle();
    expect(surum.data.values.single, db.schemaVersion);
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
    // Göçten sonra kısıtlar gerçekten işler.
    await expectLater(
      db.customStatement(
        'INSERT INTO recete_kalem (id, recete_id, pigment_id, oran_phr, sira, '
        "olusturma_zamani, guncelleme_zamani) VALUES ('k1', 'yok', 'p1', 1, "
        "0, '$_zaman', '$_zaman')",
      ),
      throwsA(anything),
    );
  });

  test(
      'v1 → v2 sonrası depo eski veriyle çalışır; arşivli eski pigment '
      'yeni kalem olamaz', () async {
    final db = await v1denAc();
    final receteler = DriftReceteDeposu(db);
    final d = await receteler.ekle(
      ReceteGirdisi(
        kod: 'r001',
        renkAdi: 'Lacivert',
        renkAilesi: RenkAilesi.mavi,
        bazMalzemeId: 'b1',
        kalemler: [ReceteKalemGirdisi(pigmentId: 'p1', oranPhr: 1.5)],
      ),
    );
    expect(d.recete.kod, 'R001');
    expect(d.kalemler.single.pigment.kod, 'P001');
    expect(d.yapilabilir, isTrue);
    await expectLater(
      receteler.ekle(
        ReceteGirdisi(
          kod: 'R002',
          renkAdi: 'Beyaz',
          renkAilesi: RenkAilesi.beyaz,
          bazMalzemeId: 'b1',
          kalemler: [ReceteKalemGirdisi(pigmentId: 'p2', oranPhr: 1)],
        ),
      ),
      throwsA(isA<GecersizVeriHatasi>()),
    );
    // Eski pigment satırları göçte değişmedi.
    final eski = (await DriftPigmentDeposu(db).getir('p2'))!;
    expect(eski.stokta, isFalse);
    expect(eski.arsivlendi, isTrue);
    expect(eski.guncellemeZamani, DateTime.parse(_zaman));
  });
}
