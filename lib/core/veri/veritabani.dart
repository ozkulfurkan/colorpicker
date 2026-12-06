import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'package:renk_recetesi/core/veri/kimlik.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/veri/zaman.dart';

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

/// `recete` tablosu (şartname "Veri modeli", KARARLAR B1, B2, B4, B5, B8, v2).
///
/// `foto_*` sütunu yoktur: reçetenin fotoğraf L\*a\*b\* değeri
/// [anaFotografId] ile seçilen fotoğraftan okunur (B2). `cihaz_*` sütunlarına
/// Faz 1'e kadar hiçbir kod yazmaz (testle korunur).
@DataClassName('ReceteSatiri')
class ReceteTablosu extends Table {
  @override
  String get tableName => 'recete';

  TextColumn get id => text()();

  /// Benzersiz kod, trim + büyük harf (B4). Arşivliler dahil benzersiz.
  TextColumn get kod => text().unique()();

  TextColumn get renkAdi => text()();

  /// CHECK listesi enum adlarıyla aynıdır (testle korunur). Liste şema
  /// dökümüne düz metin olarak girsin diye burada açıkça yazılır (B-206);
  /// enum'a değer eklenirse yeni şema sürümü ve göç gerekir.
  TextColumn get renkAilesi => textEnum<RenkAilesi>().check(
        // Drift CHECK deseni: sütun kendi getter'ına başvurur.
        // ignore: recursive_getters
        renkAilesi.isIn(const [
          'beyaz',
          'siyah',
          'gri',
          'kirmizi',
          'turuncu',
          'sari',
          'yesil',
          'mavi',
          'mor',
          'pembe',
          'kahverengi',
          'bej',
          'seffaf',
          'diger',
        ]),
      )();

  // Yabancı anahtar `customConstraint` ile yazılır: drift_dev'in analizörü
  // bu SDK sürümünde `.references(Tablo, #id)` sınıf adını çözemiyor
  // ("This parameter should be a simple class name") ve kısıtı sessizce
  // atlıyor. ON DELETE RESTRICT (B5).
  TextColumn get bazMalzemeId => text().customConstraint(
        'NOT NULL REFERENCES baz_malzeme (id) ON DELETE RESTRICT',
      )();

  RealColumn get numuneKalinligiMm => real().nullable()();

  /// CHECK listesi enum adlarıyla aynıdır (testle korunur, B-206).
  TextColumn get durum => textEnum<ReceteDurumu>()
      // ignore: recursive_getters
      .check(durum.isIn(const ['onayli', 'deneme', 'iptal']))
      .withDefault(const Constant('deneme'))();

  TextColumn get musteri => text().nullable()();

  /// Reçete günü: UTC gece yarısı.
  DateTimeColumn get tarih => dateTime().nullable()();

  TextColumn get notlar => text().nullable()();

  BoolColumn get arsivlendi => boolean().withDefault(const Constant(false))();

  /// Ana fotoğrafın kimliği. `fotograf` tablosu K3'te gelir; yabancı anahtar
  /// o zaman eklenir.
  TextColumn get anaFotografId => text().nullable()();

  /// Cihazla ölçülen L\*a\*b\* (Faz 1). Şimdilik hep boş (B2).
  RealColumn get cihazL => real().nullable()();

  RealColumn get cihazA => real().nullable()();

  RealColumn get cihazB => real().nullable()();

  DateTimeColumn get olusturmaZamani => dateTime()();

  DateTimeColumn get guncellemeZamani => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// `recete_kalem` tablosu: reçetedeki bir pigment ve oranı (B5, B6, v2).
@DataClassName('ReceteKalemSatiri')
class ReceteKalemTablosu extends Table {
  @override
  String get tableName => 'recete_kalem';

  TextColumn get id => text()();

  /// Yabancı anahtarlar `customConstraint` ile (bkz. `ReceteTablosu`).
  TextColumn get receteId => text().customConstraint(
        'NOT NULL REFERENCES recete (id) ON DELETE RESTRICT',
      )();

  TextColumn get pigmentId => text().customConstraint(
        'NOT NULL REFERENCES pigment (id) ON DELETE RESTRICT',
      )();

  /// 100 birim baz malzemeye eklenen pigment miktarı; sıfırdan büyük (B6).
  // ignore: recursive_getters
  RealColumn get oranPhr => real().check(oranPhr.isBiggerThanValue(0))();

  /// Reçetedeki görünüm sırası (0'dan başlar).
  IntColumn get sira => integer()();

  DateTimeColumn get olusturmaZamani => dateTime()();

  DateTimeColumn get guncellemeZamani => dateTime()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
        {receteId, pigmentId},
      ];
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
@DriftDatabase(
  tables: [
    PigmentTablosu,
    BazMalzemeTablosu,
    ReceteTablosu,
    ReceteKalemTablosu,
  ],
)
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
  int get schemaVersion => 2;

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
          // Adım adım göç: her sürüm artışı ayrı bir adımdır. Bütün adımlar
          // tek işlemdedir: biri başarısız olursa önceki adımlar da geri
          // alınır, veritabanı eski sürümünde aynen kalır.
          await transaction(() async {
            for (var surum = from; surum < to; surum++) {
              await _gocAdimi(m, surum);
            }
          });
        },
        beforeOpen: (details) async {
          // SQLite yabancı anahtarları varsayılan olarak kapalıdır (A5).
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );

  /// `eskiSurum` → `eskiSurum + 1` göçü. Yeni sürümde buraya bir `case`
  /// eklenir (ör. `case 2:` v2 → v3).
  ///
  /// Dikkat: `createTable` tablonun GÜNCEL tanımını kurar. `recete` veya
  /// `recete_kalem` ileride değişirse `case 1:` v2 hâlini sabit SQL ile
  /// kuracak şekilde yeniden yazılmalı (göç testleri v1 → vN'yi denetler).
  Future<void> _gocAdimi(Migrator m, int eskiSurum) async {
    switch (eskiSurum) {
      case 1:
        // v1 → v2: yalnız reçete tabloları eklenir (K2).
        await m.createTable(receteTablosu);
        await m.createTable(receteKalemTablosu);
      default:
        throw StateError(
          'Tanımsız şema göçü: v$eskiSurum → v${eskiSurum + 1}',
        );
    }
  }

  /// Varsayılan baz malzemeleri tek bir işlemde (transaction) ekler (B-204).
  /// İlk kurulum yarıda kesilmişse var olan kodlar atlanır; açılış kilitlenmez.
  Future<void> _bazMalzemeleriTohumla() async {
    final simdi = milisaniyeyeKirp(DateTime.now());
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
