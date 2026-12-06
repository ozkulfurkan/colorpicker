import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'package:renk_recetesi/core/veri/kimlik.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';

part 'veritabani.g.dart';

/// `pigment` tablosu (şartname "Veri modeli", KARARLAR B3, B4, B8, B10, B11).
@DataClassName('PigmentSatiri')
class PigmentTablosu extends Table {
  @override
  String get tableName => 'pigment';

  /// Metin UUID v4 (B3).
  TextColumn get id => text()();

  /// Benzersiz kod, trim + büyük harf (B4). Arşivliler dahil benzersiz.
  TextColumn get kod => text().unique()();

  TextColumn get ad => text()();

  TextColumn get renkAilesi => textEnum<RenkAilesi>()();

  TextColumn get tip => textEnum<PigmentTipi>()();

  TextColumn get tedarikci => text().nullable()();

  /// TL/kg (B11).
  RealColumn get kgFiyati => real().nullable()();

  BoolColumn get stokta => boolean().withDefault(const Constant(true))();

  IntColumn get isiDayanimiC => integer().nullable()();

  /// `not` SQL'de ayrılmış kelime olduğu için `notlar` (B10).
  TextColumn get notlar => text().nullable()();

  BoolColumn get arsivlendi => boolean().withDefault(const Constant(false))();

  /// ISO metin, UTC (B11).
  DateTimeColumn get olusturmaZamani => dateTime()();

  DateTimeColumn get guncellemeZamani => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// `baz_malzeme` tablosu (şartname "Veri modeli", KARARLAR B3, B4, B8, B9).
@DataClassName('BazMalzemeSatiri')
class BazMalzemeTablosu extends Table {
  @override
  String get tableName => 'baz_malzeme';

  TextColumn get id => text()();

  TextColumn get kod => text().unique()();

  TextColumn get ad => text()();

  TextColumn get tip => textEnum<BazMalzemeTipi>()();

  TextColumn get notlar => text().nullable()();

  BoolColumn get arsivlendi => boolean().withDefault(const Constant(false))();

  DateTimeColumn get olusturmaZamani => dateTime()();

  DateTimeColumn get guncellemeZamani => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Varsayılan baz malzemeler (B9). Yalnız veritabanı ilk oluşturulurken eklenir.
const List<(String kod, String ad, BazMalzemeTipi tip)> varsayilanBazMalzemeler =
    [
  ('TPR', 'TPR', BazMalzemeTipi.tpr),
  ('PVC-MIK', 'PVC Mikrolayt', BazMalzemeTipi.pvc_mikrolayt),
  ('PVC-AIR', 'PVC Airblow', BazMalzemeTipi.pvc_airblow),
  ('TPU', 'TPU', BazMalzemeTipi.tpu),
  ('DIGER', 'Diğer', BazMalzemeTipi.diger),
];

/// Uygulamanın yerel veritabanı (Drift). iOS'ta SQLite dosyası, web'de
/// sqlite3.wasm + drift_worker.js (IndexedDB/OPFS).
@DriftDatabase(tables: [PigmentTablosu, BazMalzemeTablosu])
class Veritabani extends _$Veritabani {
  /// [baglanti] verilmezse platformun varsayılan veritabanı açılır.
  /// Testlerde `NativeDatabase.memory()` verilir.
  Veritabani([QueryExecutor? baglanti])
      : super(baglanti ?? _varsayilanBaglanti());

  static QueryExecutor _varsayilanBaglanti() {
    return driftDatabase(
      name: 'renk_recetesi',
      web: DriftWebOptions(
        sqlite3Wasm: Uri.parse('sqlite3.wasm'),
        driftWorker: Uri.parse('drift_worker.js'),
      ),
    );
  }

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await _bazMalzemeleriTohumla();
        },
        onUpgrade: (m, from, to) async {
          // Sürüm düşürme desteklenmez (B-203): veritabanı uygulamanın daha
          // yeni bir sürümüyle (ör. web'de başka bir sekmede) yükseltilmiş.
          if (from > to) {
            throw StateError(
              'Veritabanı daha yeni bir uygulama sürümüne ait: '
              'v$from > v$to. Uygulamayı yenileyin.',
            );
          }
          // Adım adım göç: her sürüm artışı ayrı bir adımdır.
          for (var surum = from; surum < to; surum++) {
            await _gocAdimi(m, surum);
          }
        },
        beforeOpen: (details) async {
          // SQLite yabancı anahtarları varsayılan olarak kapalıdır (A5).
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );

  /// `eskiSurum` → `eskiSurum + 1` göçü. Yeni sürümde buraya bir `case`
  /// eklenir (ör. `case 1:` v1 → v2).
  Future<void> _gocAdimi(Migrator m, int eskiSurum) async {
    switch (eskiSurum) {
      default:
        throw StateError(
          'Tanımsız şema göçü: v$eskiSurum → v${eskiSurum + 1}',
        );
    }
  }

  /// Varsayılan baz malzemeleri tek bir işlemde (transaction) ekler (B-204).
  /// İlk kurulum yarıda kesilmişse var olan kodlar atlanır; açılış kilitlenmez.
  Future<void> _bazMalzemeleriTohumla() async {
    final simdi = DateTime.now().toUtc();
    await transaction(() async {
      await batch((toplu) {
        toplu.insertAll(
          bazMalzemeTablosu,
          [
            for (final (kod, ad, tip) in varsayilanBazMalzemeler)
              BazMalzemeTablosuCompanion.insert(
                id: yeniKimlik(),
                kod: kod,
                ad: ad,
                tip: tip,
                olusturmaZamani: simdi,
                guncellemeZamani: simdi,
              ),
          ],
          mode: InsertMode.insertOrIgnore,
        );
      });
    });
  }
}
