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

  /// Veritabanı düzeyi kurallar (v4, B-206). Depo (`normallestir`) aynı
  /// kuralları zaten uygular; bunlar CSV, senkronizasyon ya da elle
  /// düzeltmeyle gelebilecek bozuk satıra karşı ikinci savunmadır. Değerler
  /// `GirdiSinirlari` ve `sabit_listeler.dart` ile aynıdır (testle korunur);
  /// değişirse yeni şema sürümü ve göç gerekir. Şema dökümünde düz metin
  /// kalsın diye sabit yazılır. Kod: 1–20 karakter, yalnız `A-Z 0-9 . _ -`
  /// (trim + büyük harf, B4).
  @override
  List<String> get customConstraints => const [
        """CHECK (length(kod) BETWEEN 1 AND 20 AND kod NOT GLOB '*[^A-Z0-9._-]*')""",
        'CHECK (length(ad) BETWEEN 1 AND 80 AND ad = trim(ad))',
        "CHECK (renk_ailesi IN ('beyaz', 'siyah', 'gri', 'kirmizi', "
            "'turuncu', 'sari', 'yesil', 'mavi', 'mor', 'pembe', "
            "'kahverengi', 'bej', 'seffaf', 'diger'))",
        "CHECK (tip IN ('toz', 'masterbatch', 'pasta', 'boya'))",
        'CHECK (tedarikci IS NULL OR (length(tedarikci) BETWEEN 1 AND 80 '
            'AND tedarikci = trim(tedarikci)))',
        'CHECK (kg_fiyati IS NULL OR kg_fiyati BETWEEN 0 AND 1000000)',
        'CHECK (isi_dayanimi_c IS NULL OR isi_dayanimi_c BETWEEN 0 AND 500)',
        'CHECK (notlar IS NULL OR (length(notlar) BETWEEN 1 AND 2000 AND notlar = trim(notlar)))',
      ];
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

  /// Veritabanı düzeyi kurallar (v4, B-206; bkz. `PigmentTablosu`).
  @override
  List<String> get customConstraints => const [
        """CHECK (length(kod) BETWEEN 1 AND 20 AND kod NOT GLOB '*[^A-Z0-9._-]*')""",
        'CHECK (length(ad) BETWEEN 1 AND 80 AND ad = trim(ad))',
        "CHECK (tip IN ('tpr', 'pvc_mikrolayt', 'pvc_airblow', 'tpu', 'diger'))",
        'CHECK (notlar IS NULL OR (length(notlar) BETWEEN 1 AND 2000 AND notlar = trim(notlar)))',
      ];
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

  /// Ana fotoğrafın kimliği (`fotograf.id`), fotoğraf yoksa boş.
  ///
  /// Yabancı anahtar YOKTUR: SQLite var olan sütuna kısıt ekleyemez, tabloyu
  /// yeniden kurmak (recete_kalem buna bağlı) bu adımda gereksiz risk
  /// (KARARLAR K3 şema v3). Geçerlilik `FotografDeposu`'nda korunur: yalnız
  /// o depo yazar; fotoğraf aynı reçeteye ait ve arşivsizdir, ana fotoğraf
  /// arşivlenemez, fotoğraf silinmez (B5). `ReceteDeposu` bu sütuna yazmaz.
  TextColumn get anaFotografId => text().nullable()();

  /// Cihazla ölçülen L\*a\*b\* (Faz 1). Şimdilik hep boş (B2).
  RealColumn get cihazL => real().nullable()();

  RealColumn get cihazA => real().nullable()();

  RealColumn get cihazB => real().nullable()();

  DateTimeColumn get olusturmaZamani => dateTime()();

  DateTimeColumn get guncellemeZamani => dateTime()();

  /// Parti miktarı: reçetenin yazıldığı baz malzeme miktarı, kg (K6, şema
  /// v5). Doluysa her kalemde giriş miktarı + birimi doludur; boşsa hiçbirinde
  /// (depo kuralı, TASARIM 14.1).
  RealColumn get partiMiktariKg => real().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  /// Veritabanı düzeyi kurallar (v4, B-206; bkz. `PigmentTablosu`).
  /// Cihaz L\*a\*b\* aralıkları B12 ile aynıdır. Parti (v5): 0 < x ≤ 10000
  /// kg (`GirdiSinirlari.partiMiktariEnCokKg`), en çok 3 ondalık
  /// (`ondalikUygunMu` ile aynı tolerans).
  @override
  List<String> get customConstraints => const [
        """CHECK (length(kod) BETWEEN 1 AND 20 AND kod NOT GLOB '*[^A-Z0-9._-]*')""",
        'CHECK (length(renk_adi) BETWEEN 1 AND 80 AND renk_adi = trim(renk_adi))',
        'CHECK (numune_kalinligi_mm IS NULL OR '
            '(numune_kalinligi_mm > 0 AND numune_kalinligi_mm <= 50))',
        'CHECK (musteri IS NULL OR (length(musteri) BETWEEN 1 AND 80 '
            'AND musteri = trim(musteri)))',
        'CHECK (notlar IS NULL OR (length(notlar) BETWEEN 1 AND 2000 AND notlar = trim(notlar)))',
        'CHECK (cihaz_l IS NULL OR cihaz_l BETWEEN 0 AND 100)',
        'CHECK (cihaz_a IS NULL OR cihaz_a BETWEEN -128 AND 127)',
        'CHECK (cihaz_b IS NULL OR cihaz_b BETWEEN -128 AND 127)',
        'CHECK (parti_miktari_kg IS NULL OR (parti_miktari_kg > 0 AND '
            'parti_miktari_kg <= 10000 AND abs(parti_miktari_kg * 1000 - '
            'round(parti_miktari_kg * 1000)) < 0.000001))',
      ];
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

  /// Kullanıcının yazdığı miktar, [girisBirimi] cinsinden (K6, şema v5).
  /// Yalnız partili reçetede dolu; `oran_phr` ondan yuvarlanmadan hesaplanır.
  RealColumn get girisMiktari => real().nullable()();

  /// Giriş birimi (`g`, `kg`, `mg`); [girisMiktari] ile birlikte dolu.
  TextColumn get girisBirimi => textEnum<MiktarBirimi>().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
        {receteId, pigmentId},
      ];

  /// Veritabanı düzeyi kurallar (v4, B-206): oran en çok 1000 phr
  /// (`GirdiSinirlari.oranPhrEnCok`), sıra 0'dan başlar. v5 (K6): giriş
  /// miktarı > 0, birim listede (`MiktarBirimi` adları), ikisi birlikte.
  @override
  List<String> get customConstraints => const [
        'CHECK (oran_phr <= 1000)',
        'CHECK (sira >= 0)',
        'CHECK (giris_miktari IS NULL OR giris_miktari > 0)',
        "CHECK (giris_birimi IS NULL OR giris_birimi IN ('g', 'kg', 'mg'))",
        'CHECK ((giris_miktari IS NULL) = (giris_birimi IS NULL))',
      ];
}

/// `fotograf` tablosu: reçetenin bir numune fotoğrafı ve ondan ölçülen
/// Foto L\*a\*b\* (KARARLAR B2, B12, B13, K3 şema v3).
///
/// Baytlar ayrı [FotografDosyaTablosu]'ndadır; liste sorguları hafif kalır.
/// Cihaz ölçümü burada YOKTUR (`recete.cihaz_*`, Faz 1).
@DataClassName('FotografSatiri')
@TableIndex(name: 'fotograf_recete_id', columns: {#receteId})
class FotografTablosu extends Table {
  @override
  String get tableName => 'fotograf';

  TextColumn get id => text()();

  /// Yabancı anahtar `customConstraint` ile (bkz. `ReceteTablosu`).
  TextColumn get receteId => text().customConstraint(
        'NOT NULL REFERENCES recete (id) ON DELETE RESTRICT',
      )();

  /// EXIF çekim tarihi (EXIF silinmeden okunur); yoksa kayıt zamanı. UTC.
  DateTimeColumn get cekimTarihi => dateTime()();

  /// Numune bölgesi: sol üst köşe ve boyut, döndürülmüş fotoğrafa göre
  /// 0–1 arası oran (B13). Kutu fotoğrafın içinde kalır (depoda denetlenir).
  // ignore: recursive_getters
  RealColumn get bolgeX => real().check(bolgeX.isBetweenValues(0, 1))();

  // ignore: recursive_getters
  RealColumn get bolgeY => real().check(bolgeY.isBetweenValues(0, 1))();

  RealColumn get bolgeGen => real()
      // ignore: recursive_getters
      .check(bolgeGen.isBiggerThanValue(0) & bolgeGen.isSmallerOrEqualValue(1))();

  RealColumn get bolgeYuk => real()
      // ignore: recursive_getters
      .check(bolgeYuk.isBiggerThanValue(0) & bolgeYuk.isSmallerOrEqualValue(1))();

  /// Sürümlü JSON (B13): `{"v":1,"yontem":"yok"}`,
  /// `{"v":1,"yontem":"beyaz_zemin"|"gri_zemin","zemin":{"x","y","rgb"}}`
  /// ya da `{"v":1,"yontem":"referans","beyaz":{...},"gri":{...}}`
  /// (`DuzeltmeBilgisi`).
  TextColumn get duzeltmeBilgisi => text()();

  /// Bölgenin düzeltilmemiş ortalama rengi (sRGB, 0–1). Referans kartı
  /// hedefleri değişirse Foto L\*a\*b\* yeniden hesaplanabilsin diye.
  // ignore: recursive_getters
  RealColumn get hamR => real().check(hamR.isBetweenValues(0, 1))();

  // ignore: recursive_getters
  RealColumn get hamG => real().check(hamG.isBetweenValues(0, 1))();

  // ignore: recursive_getters
  RealColumn get hamB => real().check(hamB.isBetweenValues(0, 1))();

  /// Düzeltilmiş Foto L\*a\*b\* (B12 aralıkları).
  // ignore: recursive_getters
  RealColumn get fotoL => real().check(fotoL.isBetweenValues(0, 100))();

  // ignore: recursive_getters
  RealColumn get fotoA => real().check(fotoA.isBetweenValues(-128, 127))();

  // ignore: recursive_getters
  RealColumn get fotoB => real().check(fotoB.isBetweenValues(-128, 127))();

  BoolColumn get arsivlendi => boolean().withDefault(const Constant(false))();

  DateTimeColumn get olusturmaZamani => dateTime()();

  DateTimeColumn get guncellemeZamani => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// `fotograf_dosya` tablosu: işlenmiş fotoğrafın baytları (B13). Her
/// fotoğrafın tek dosyası vardır.
@DataClassName('FotografDosyaSatiri')
class FotografDosyaTablosu extends Table {
  @override
  String get tableName => 'fotograf_dosya';

  TextColumn get id => text()();

  /// Yabancı anahtar ve benzersizlik `customConstraint` ile.
  TextColumn get fotografId => text().customConstraint(
        'NOT NULL UNIQUE REFERENCES fotograf (id) ON DELETE RESTRICT',
      )();

  /// JPEG baytları (EXIF'siz, uzun kenar en çok 1600 px).
  BlobColumn get bayt => blob()();

  // ignore: recursive_getters
  IntColumn get genislik => integer().check(genislik.isBiggerThanValue(0))();

  // ignore: recursive_getters
  IntColumn get yukseklik => integer().check(yukseklik.isBiggerThanValue(0))();

  // ignore: recursive_getters
  TextColumn get mime => text().check(mime.isIn(const ['image/jpeg']))();

  DateTimeColumn get olusturmaZamani => dateTime()();

  DateTimeColumn get guncellemeZamani => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Varsayılan baz malzemeler (B9). Yalnız veritabanı ilk oluşturulurken eklenir.
const List<(String kod, String ad, BazMalzemeTipi tip)>
    varsayilanBazMalzemeler = [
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
    FotografTablosu,
    FotografDosyaTablosu,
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
  int get schemaVersion => 5;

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
          //
          // Yabancı anahtarlar işlem DIŞINDA kapatılır (işlem içinde PRAGMA
          // etkisizdir): v4 adımı tabloları yeniden kurar (B-206). Bağlar
          // işlem sonunda denetlenir; `beforeOpen` yeniden açar.
          await customStatement('PRAGMA foreign_keys = OFF');
          await transaction(() async {
            for (var surum = from; surum < to; surum++) {
              await _gocAdimi(surum);
            }
            final kopuk = await customSelect('PRAGMA foreign_key_check').get();
            if (kopuk.isNotEmpty) {
              throw StateError(
                'Göç sonrası ${kopuk.length} kopuk yabancı anahtar var: '
                '${kopuk.first.data}',
              );
            }
          });
        },
        beforeOpen: (details) async {
          // SQLite yabancı anahtarları varsayılan olarak kapalıdır (A5).
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );

  /// `eskiSurum` → `eskiSurum + 1` göçü. Yeni sürümde buraya bir `case`
  /// eklenir (ör. `case 5:` v5 → v6).
  ///
  /// Her adım o sürümün SABİT biçimini kurar: `createTable` tablonun GÜNCEL
  /// tanımını kurduğu için bütün adımlar ham SQL kullanır (şema dökümleriyle
  /// birebir; göç testleri v1 → vN ve v2 → vN'yi denetler). Yalnız en son
  /// adım güncel tanımı kullanabilir; yeni sürüm eklenince o da sabit SQL'e
  /// çevrilir.
  Future<void> _gocAdimi(int eskiSurum) async {
    switch (eskiSurum) {
      case 1:
        // v1 → v2: yalnız reçete tabloları eklenir (K2), v2 biçimiyle.
        await customStatement(_v2ReceteSql);
        await customStatement(_v2ReceteKalemSql);
      case 2:
        // v2 → v3: fotoğraf tabloları eklenir (K3). Eski tablolar değişmez.
        await customStatement(_v3FotografSql);
        await customStatement(_v3FotografDizinSql);
        await customStatement(_v3FotografDosyaSql);
      case 3:
        // v3 → v4: pigment, baz_malzeme, recete, recete_kalem tablolarına
        // veritabanı düzeyi CHECK'ler (B-206). SQLite var olan tabloya CHECK
        // ekleyemez: tablolar yeniden kurulur (SQLite "12 adımlı ALTER":
        // yeni tablo, kopyala, eskiyi sil, yeniden adlandır). Yabancı
        // anahtarlar `onUpgrade`'de işlem dışında kapatılır; bağlar sonda
        // `foreign_key_check` ile denetlenir. Dizin ve tetikleyici yoktur
        // (UNIQUE dizinleri tabloyla kurulur; `fotograf_recete_id`
        // fotograf tablosundadır ve değişmez).
        await _v4Goc();
      case 4:
        // v4 → v5: miktarla reçete girişi (K6). `recete.parti_miktari_kg`,
        // `recete_kalem.giris_miktari` ve `giris_birimi` CHECK'leriyle
        // eklenir. Tablo düzeyi CHECK (birim ile miktar birlikte) ADD
        // COLUMN ile eklenemediği için iki tablo v4'teki gibi yeniden
        // kurulur; eski satırlarda yeni alanlar NULL kalır (davranış
        // değişmez).
        await _v5Goc();
      default:
        throw StateError(
          'Tanımsız şema göçü: v$eskiSurum → v${eskiSurum + 1}',
        );
    }
  }

  /// v3 → v4 adımı (B-206). Ön düzeltmelerden sonra kurala uymayan satır
  /// kalırsa kopyalama CHECK hatasıyla durur; işlem geri alınır ve
  /// veritabanı v3'te aynen kalır (veri kaybı yok, uygulama açılmaz).
  Future<void> _v4Goc() async {
    final fk = await customSelect('PRAGMA foreign_keys').getSingle();
    if (fk.data.values.single != 0) {
      throw StateError('v4 göçü yabancı anahtarlar kapalıyken çalışmalı.');
    }
    for (final sql in _v4OnDuzeltmeSql) {
      await customStatement(sql);
    }
    for (final (tablo, sql, sutunlar) in _v4Tablolar) {
      await customStatement(sql);
      try {
        await customStatement(
          'INSERT INTO "${tablo}_v4" ($sutunlar) SELECT $sutunlar FROM "$tablo"',
        );
      } catch (hata) {
        throw StateError(
          'v4 göçü: "$tablo" tablosunda yeni kurallara uymayan eski satır '
          'var; veritabanı v3\'te bırakıldı. $hata',
        );
      }
      await customStatement('DROP TABLE "$tablo"');
      await customStatement('ALTER TABLE "${tablo}_v4" RENAME TO "$tablo"');
    }
  }

  /// v4 → v5 adımı (K6). Eski satırlar yeni CHECK'lere zaten uyar (yeni
  /// alanlar NULL); yine de kopyalama başarısız olursa işlem geri alınır ve
  /// veritabanı v4'te kalır.
  Future<void> _v5Goc() async {
    final fk = await customSelect('PRAGMA foreign_keys').getSingle();
    if (fk.data.values.single != 0) {
      throw StateError('v5 göçü yabancı anahtarlar kapalıyken çalışmalı.');
    }
    for (final (tablo, sql, sutunlar) in _v5Tablolar) {
      await customStatement(sql);
      try {
        await customStatement(
          'INSERT INTO "${tablo}_v5" ($sutunlar) SELECT $sutunlar FROM "$tablo"',
        );
      } catch (hata) {
        throw StateError(
          'v5 göçü: "$tablo" tablosu kopyalanamadı; veritabanı v4\'te '
          'bırakıldı. $hata',
        );
      }
      await customStatement('DROP TABLE "$tablo"');
      await customStatement('ALTER TABLE "${tablo}_v5" RENAME TO "$tablo"');
    }
  }

  /// v2'deki `recete` tablosu (drift_schemas/drift_schema_v2.json).
  static const String _v2ReceteSql = 'CREATE TABLE IF NOT EXISTS "recete" ('
      '"id" TEXT NOT NULL, "kod" TEXT NOT NULL UNIQUE, '
      '"renk_adi" TEXT NOT NULL, "renk_ailesi" TEXT NOT NULL '
      """CHECK("renk_ailesi" IN ('beyaz', 'siyah', 'gri', 'kirmizi', """
      """'turuncu', 'sari', 'yesil', 'mavi', 'mor', 'pembe', 'kahverengi', """
      """'bej', 'seffaf', 'diger')), """
      '"baz_malzeme_id" TEXT NOT NULL REFERENCES baz_malzeme (id) '
      'ON DELETE RESTRICT, "numune_kalinligi_mm" REAL NULL, '
      """"durum" TEXT NOT NULL DEFAULT 'deneme' """
      """CHECK("durum" IN ('onayli', 'deneme', 'iptal')), """
      '"musteri" TEXT NULL, "tarih" TEXT NULL, "notlar" TEXT NULL, '
      '"arsivlendi" INTEGER NOT NULL DEFAULT 0 '
      'CHECK ("arsivlendi" IN (0, 1)), "ana_fotograf_id" TEXT NULL, '
      '"cihaz_l" REAL NULL, "cihaz_a" REAL NULL, "cihaz_b" REAL NULL, '
      '"olusturma_zamani" TEXT NOT NULL, "guncelleme_zamani" TEXT NOT NULL, '
      'PRIMARY KEY ("id"))';

  /// v2'deki `recete_kalem` tablosu (drift_schemas/drift_schema_v2.json).
  static const String _v2ReceteKalemSql =
      'CREATE TABLE IF NOT EXISTS "recete_kalem" ('
      '"id" TEXT NOT NULL, "recete_id" TEXT NOT NULL REFERENCES recete (id) '
      'ON DELETE RESTRICT, "pigment_id" TEXT NOT NULL REFERENCES pigment (id) '
      'ON DELETE RESTRICT, "oran_phr" REAL NOT NULL CHECK("oran_phr" > 0.0), '
      '"sira" INTEGER NOT NULL, "olusturma_zamani" TEXT NOT NULL, '
      '"guncelleme_zamani" TEXT NOT NULL, PRIMARY KEY ("id"), '
      'UNIQUE ("recete_id", "pigment_id"))';

  /// v3'teki `fotograf` tablosu (drift_schemas/drift_schema_v3.json).
  static const String _v3FotografSql =
      'CREATE TABLE IF NOT EXISTS "fotograf" ("id" TEXT NOT NULL, '
      '"recete_id" TEXT NOT NULL REFERENCES recete (id) ON DELETE RESTRICT, '
      '"cekim_tarihi" TEXT NOT NULL, '
      '"bolge_x" REAL NOT NULL CHECK("bolge_x" BETWEEN 0.0 AND 1.0), '
      '"bolge_y" REAL NOT NULL CHECK("bolge_y" BETWEEN 0.0 AND 1.0), '
      '"bolge_gen" REAL NOT NULL CHECK("bolge_gen" > 0.0 AND "bolge_gen" <= 1.0), '
      '"bolge_yuk" REAL NOT NULL CHECK("bolge_yuk" > 0.0 AND "bolge_yuk" <= 1.0), '
      '"duzeltme_bilgisi" TEXT NOT NULL, '
      '"ham_r" REAL NOT NULL CHECK("ham_r" BETWEEN 0.0 AND 1.0), '
      '"ham_g" REAL NOT NULL CHECK("ham_g" BETWEEN 0.0 AND 1.0), '
      '"ham_b" REAL NOT NULL CHECK("ham_b" BETWEEN 0.0 AND 1.0), '
      '"foto_l" REAL NOT NULL CHECK("foto_l" BETWEEN 0.0 AND 100.0), '
      '"foto_a" REAL NOT NULL CHECK("foto_a" BETWEEN -128.0 AND 127.0), '
      '"foto_b" REAL NOT NULL CHECK("foto_b" BETWEEN -128.0 AND 127.0), '
      '"arsivlendi" INTEGER NOT NULL DEFAULT 0 CHECK ("arsivlendi" IN (0, '
      '1)), "olusturma_zamani" TEXT NOT NULL, '
      '"guncelleme_zamani" TEXT NOT NULL, PRIMARY KEY ("id"))';

  /// v3'teki `fotograf_recete_id` dizini.
  static const String _v3FotografDizinSql =
      'CREATE INDEX IF NOT EXISTS fotograf_recete_id ON fotograf (recete_id)';

  /// v3'teki `fotograf_dosya` tablosu (drift_schemas/drift_schema_v3.json).
  static const String _v3FotografDosyaSql =
      'CREATE TABLE IF NOT EXISTS "fotograf_dosya" ("id" TEXT NOT NULL, '
      '"fotograf_id" TEXT NOT NULL UNIQUE REFERENCES fotograf (id) ON DELETE RESTRICT, '
      '"bayt" BLOB NOT NULL, '
      '"genislik" INTEGER NOT NULL CHECK("genislik" > 0), '
      '"yukseklik" INTEGER NOT NULL CHECK("yukseklik" > 0), '
      """"mime" TEXT NOT NULL CHECK("mime" IN ('image/jpeg')), """
      '"olusturma_zamani" TEXT NOT NULL, '
      '"guncelleme_zamani" TEXT NOT NULL, PRIMARY KEY ("id"))';

  /// v4'teki `pigment` tablosu, geçici `pigment_v4` adıyla
  /// (drift_schemas/drift_schema_v4.json).
  static const String _v4PigmentSql =
      'CREATE TABLE "pigment_v4" ("id" TEXT NOT NULL, '
      '"kod" TEXT NOT NULL UNIQUE, "ad" TEXT NOT NULL, '
      '"renk_ailesi" TEXT NOT NULL, "tip" TEXT NOT NULL, '
      '"tedarikci" TEXT NULL, "kg_fiyati" REAL NULL, '
      '"stokta" INTEGER NOT NULL DEFAULT 1 CHECK ("stokta" IN (0, '
      '1)), "isi_dayanimi_c" INTEGER NULL, "notlar" TEXT NULL, '
      '"arsivlendi" INTEGER NOT NULL DEFAULT 0 CHECK ("arsivlendi" IN (0, '
      '1)), "olusturma_zamani" TEXT NOT NULL, '
      '"guncelleme_zamani" TEXT NOT NULL, PRIMARY KEY ("id"), '
      """CHECK (length(kod) BETWEEN 1 AND 20 AND kod NOT GLOB '*[^A-Z0-9._-]*'), """
      'CHECK (length(ad) BETWEEN 1 AND 80 AND ad = trim(ad)), '
      """CHECK (renk_ailesi IN ('beyaz', 'siyah', 'gri', 'kirmizi', """
      """'turuncu', 'sari', 'yesil', 'mavi', 'mor', 'pembe', """
      """'kahverengi', 'bej', 'seffaf', 'diger')), """
      """CHECK (tip IN ('toz', 'masterbatch', 'pasta', 'boya')), """
      'CHECK (tedarikci IS NULL OR (length(tedarikci) BETWEEN 1 AND 80 AND tedarikci = trim(tedarikci))), '
      'CHECK (kg_fiyati IS NULL OR kg_fiyati BETWEEN 0 AND 1000000), '
      'CHECK (isi_dayanimi_c IS NULL OR isi_dayanimi_c BETWEEN 0 AND 500), '
      'CHECK (notlar IS NULL OR (length(notlar) BETWEEN 1 AND 2000 AND notlar = trim(notlar))))';

  /// v4'teki `baz_malzeme` tablosu, geçici `baz_malzeme_v4` adıyla
  /// (drift_schemas/drift_schema_v4.json).
  static const String _v4BazMalzemeSql =
      'CREATE TABLE "baz_malzeme_v4" ("id" TEXT NOT NULL, '
      '"kod" TEXT NOT NULL UNIQUE, "ad" TEXT NOT NULL, '
      '"tip" TEXT NOT NULL, "notlar" TEXT NULL, '
      '"arsivlendi" INTEGER NOT NULL DEFAULT 0 CHECK ("arsivlendi" IN (0, '
      '1)), "olusturma_zamani" TEXT NOT NULL, '
      '"guncelleme_zamani" TEXT NOT NULL, PRIMARY KEY ("id"), '
      """CHECK (length(kod) BETWEEN 1 AND 20 AND kod NOT GLOB '*[^A-Z0-9._-]*'), """
      'CHECK (length(ad) BETWEEN 1 AND 80 AND ad = trim(ad)), '
      """CHECK (tip IN ('tpr', 'pvc_mikrolayt', 'pvc_airblow', 'tpu', """
      """'diger')), """
      'CHECK (notlar IS NULL OR (length(notlar) BETWEEN 1 AND 2000 AND notlar = trim(notlar))))';

  /// v4'teki `recete` tablosu, geçici `recete_v4` adıyla
  /// (drift_schemas/drift_schema_v4.json).
  static const String _v4ReceteSql =
      'CREATE TABLE "recete_v4" ("id" TEXT NOT NULL, '
      '"kod" TEXT NOT NULL UNIQUE, "renk_adi" TEXT NOT NULL, '
      """"renk_ailesi" TEXT NOT NULL CHECK("renk_ailesi" IN ('beyaz', """
      """'siyah', 'gri', 'kirmizi', 'turuncu', 'sari', 'yesil', """
      """'mavi', 'mor', 'pembe', 'kahverengi', 'bej', 'seffaf', """
      """'diger')), """
      '"baz_malzeme_id" TEXT NOT NULL REFERENCES baz_malzeme (id) ON DELETE RESTRICT, '
      '"numune_kalinligi_mm" REAL NULL, '
      """"durum" TEXT NOT NULL DEFAULT 'deneme' CHECK("durum" IN ('onayli', """
      """'deneme', 'iptal')), "musteri" TEXT NULL, "tarih" TEXT NULL, """
      '"notlar" TEXT NULL, '
      '"arsivlendi" INTEGER NOT NULL DEFAULT 0 CHECK ("arsivlendi" IN (0, '
      '1)), "ana_fotograf_id" TEXT NULL, "cihaz_l" REAL NULL, '
      '"cihaz_a" REAL NULL, "cihaz_b" REAL NULL, '
      '"olusturma_zamani" TEXT NOT NULL, '
      '"guncelleme_zamani" TEXT NOT NULL, PRIMARY KEY ("id"), '
      """CHECK (length(kod) BETWEEN 1 AND 20 AND kod NOT GLOB '*[^A-Z0-9._-]*'), """
      'CHECK (length(renk_adi) BETWEEN 1 AND 80 AND renk_adi = trim(renk_adi)), '
      'CHECK (numune_kalinligi_mm IS NULL OR (numune_kalinligi_mm > 0 AND numune_kalinligi_mm <= 50)), '
      'CHECK (musteri IS NULL OR (length(musteri) BETWEEN 1 AND 80 AND musteri = trim(musteri))), '
      'CHECK (notlar IS NULL OR (length(notlar) BETWEEN 1 AND 2000 AND notlar = trim(notlar))), '
      'CHECK (cihaz_l IS NULL OR cihaz_l BETWEEN 0 AND 100), '
      'CHECK (cihaz_a IS NULL OR cihaz_a BETWEEN -128 AND 127), '
      'CHECK (cihaz_b IS NULL OR cihaz_b BETWEEN -128 AND 127))';

  /// v4'teki `recete_kalem` tablosu, geçici `recete_kalem_v4` adıyla
  /// (drift_schemas/drift_schema_v4.json).
  static const String _v4ReceteKalemSql =
      'CREATE TABLE "recete_kalem_v4" ("id" TEXT NOT NULL, '
      '"recete_id" TEXT NOT NULL REFERENCES recete (id) ON DELETE RESTRICT, '
      '"pigment_id" TEXT NOT NULL REFERENCES pigment (id) ON DELETE RESTRICT, '
      '"oran_phr" REAL NOT NULL CHECK("oran_phr" > 0.0), '
      '"sira" INTEGER NOT NULL, "olusturma_zamani" TEXT NOT NULL, '
      '"guncelleme_zamani" TEXT NOT NULL, PRIMARY KEY ("id"), '
      'UNIQUE ("recete_id", "pigment_id"), CHECK (oran_phr <= 1000), '
      'CHECK (sira >= 0))';

  /// v4 göçünden önce eski satırları yeni kurallara uyduran güvenli
  /// düzeltmeler (B-206). Depo her zaman normalleştirdiği için gerçek veride
  /// bunlar hiçbir şeyi değiştirmez; yalnız elle ya da başka yoldan girmiş
  /// satırlar içindir. Kurallar:
  /// - kod: kenar boşlukları silinir, büyük harfe çevrilir;
  /// - zorunlu metin: kenar boşlukları silinir;
  /// - isteğe bağlı metin: kenar boşlukları silinir, boşsa `NULL`;
  /// - sabit liste: küçük harf + kırpma; renk ailesi ve baz tipi listede
  ///   yoksa `diger`;
  /// - isteğe bağlı sayı (kg fiyatı, ısı, numune kalınlığı, cihaz L\*a\*b\*)
  ///   sınır dışındaysa `NULL`.
  /// Bunlardan sonra hâlâ kurala uymayan satır (boş ad, çok uzun metin,
  /// geçersiz karakterli kod, kod çakışması, listede olmayan pigment tipi,
  /// 1000 phr üstü oran, negatif sıra) göçü durdurur.
  static const List<String> _v4OnDuzeltmeSql = [
    'UPDATE pigment SET kod = upper(trim(kod)), ad = trim(ad), '
        "renk_ailesi = CASE WHEN lower(trim(renk_ailesi)) IN ("
        "'beyaz', 'siyah', 'gri', 'kirmizi', 'turuncu', 'sari', "
        "'yesil', 'mavi', 'mor', 'pembe', 'kahverengi', 'bej', "
        "'seffaf', 'diger') "
        "THEN lower(trim(renk_ailesi)) ELSE 'diger' END, "
        'tip = lower(trim(tip)), '
        "tedarikci = nullif(trim(tedarikci), ''), "
        'kg_fiyati = CASE WHEN kg_fiyati BETWEEN 0 AND 1000000 '
        'THEN kg_fiyati END, '
        'isi_dayanimi_c = CASE WHEN isi_dayanimi_c BETWEEN 0 AND 500 '
        'THEN isi_dayanimi_c END, '
        "notlar = nullif(trim(notlar), '')",
    'UPDATE baz_malzeme SET kod = upper(trim(kod)), ad = trim(ad), '
        "tip = CASE WHEN lower(trim(tip)) IN ('tpr', 'pvc_mikrolayt', "
        "'pvc_airblow', 'tpu', 'diger') THEN lower(trim(tip)) "
        "ELSE 'diger' END, "
        "notlar = nullif(trim(notlar), '')",
    'UPDATE recete SET kod = upper(trim(kod)), renk_adi = trim(renk_adi), '
        'numune_kalinligi_mm = CASE WHEN numune_kalinligi_mm > 0 '
        'AND numune_kalinligi_mm <= 50 THEN numune_kalinligi_mm END, '
        "musteri = nullif(trim(musteri), ''), "
        "notlar = nullif(trim(notlar), ''), "
        'cihaz_l = CASE WHEN cihaz_l BETWEEN 0 AND 100 THEN cihaz_l END, '
        'cihaz_a = CASE WHEN cihaz_a BETWEEN -128 AND 127 THEN cihaz_a END, '
        'cihaz_b = CASE WHEN cihaz_b BETWEEN -128 AND 127 THEN cihaz_b END',
  ];

  /// v4'te yeniden kurulan tablolar ve sütunları (eski ve yeni sütunlar
  /// aynıdır; yalnız CHECK'ler eklenir).
  static const List<(String tablo, String sql, String sutunlar)> _v4Tablolar = [
    (
      'pigment',
      _v4PigmentSql,
      'id, kod, ad, renk_ailesi, tip, tedarikci, kg_fiyati, stokta, '
          'isi_dayanimi_c, notlar, arsivlendi, olusturma_zamani, '
          'guncelleme_zamani',
    ),
    (
      'baz_malzeme',
      _v4BazMalzemeSql,
      'id, kod, ad, tip, notlar, arsivlendi, olusturma_zamani, '
          'guncelleme_zamani',
    ),
    (
      'recete',
      _v4ReceteSql,
      'id, kod, renk_adi, renk_ailesi, baz_malzeme_id, numune_kalinligi_mm, '
          'durum, musteri, tarih, notlar, arsivlendi, ana_fotograf_id, '
          'cihaz_l, cihaz_a, cihaz_b, olusturma_zamani, guncelleme_zamani',
    ),
    (
      'recete_kalem',
      _v4ReceteKalemSql,
      'id, recete_id, pigment_id, oran_phr, sira, olusturma_zamani, '
          'guncelleme_zamani',
    ),
  ];

  /// v5'teki `recete` tablosu, geçici `recete_v5` adıyla
  /// (drift_schemas/drift_schema_v5.json).
  static const String _v5ReceteSql =
      'CREATE TABLE "recete_v5" ("id" TEXT NOT NULL, '
      '"kod" TEXT NOT NULL UNIQUE, "renk_adi" TEXT NOT NULL, '
      """"renk_ailesi" TEXT NOT NULL CHECK("renk_ailesi" IN ('beyaz', """
      """'siyah', 'gri', 'kirmizi', 'turuncu', 'sari', 'yesil', 'mavi', """
      """'mor', 'pembe', 'kahverengi', 'bej', 'seffaf', 'diger')), """
      '"baz_malzeme_id" TEXT NOT NULL REFERENCES baz_malzeme (id) ON DELETE RESTRICT, '
      '"numune_kalinligi_mm" REAL NULL, '
      """"durum" TEXT NOT NULL DEFAULT 'deneme' CHECK("durum" IN ('onayli', """
      """'deneme', 'iptal')), "musteri" TEXT NULL, "tarih" TEXT NULL, """
      '"notlar" TEXT NULL, '
      '"arsivlendi" INTEGER NOT NULL DEFAULT 0 CHECK ("arsivlendi" IN (0, '
      '1)), "ana_fotograf_id" TEXT NULL, "cihaz_l" REAL NULL, '
      '"cihaz_a" REAL NULL, "cihaz_b" REAL NULL, '
      '"olusturma_zamani" TEXT NOT NULL, '
      '"guncelleme_zamani" TEXT NOT NULL, "parti_miktari_kg" REAL NULL, '
      'PRIMARY KEY ("id"), '
      """CHECK (length(kod) BETWEEN 1 AND 20 AND kod NOT GLOB '*[^A-Z0-9._-]*'), """
      'CHECK (length(renk_adi) BETWEEN 1 AND 80 AND renk_adi = trim(renk_adi)), '
      'CHECK (numune_kalinligi_mm IS NULL OR (numune_kalinligi_mm > 0 AND numune_kalinligi_mm <= 50)), '
      'CHECK (musteri IS NULL OR (length(musteri) BETWEEN 1 AND 80 AND musteri = trim(musteri))), '
      'CHECK (notlar IS NULL OR (length(notlar) BETWEEN 1 AND 2000 AND notlar = trim(notlar))), '
      'CHECK (cihaz_l IS NULL OR cihaz_l BETWEEN 0 AND 100), '
      'CHECK (cihaz_a IS NULL OR cihaz_a BETWEEN -128 AND 127), '
      'CHECK (cihaz_b IS NULL OR cihaz_b BETWEEN -128 AND 127), '
      'CHECK (parti_miktari_kg IS NULL OR (parti_miktari_kg > 0 AND parti_miktari_kg <= 10000 AND abs(parti_miktari_kg * 1000 - round(parti_miktari_kg * 1000)) < 0.000001)))';

  /// v5'teki `recete_kalem` tablosu, geçici `recete_kalem_v5` adıyla
  /// (drift_schemas/drift_schema_v5.json).
  static const String _v5ReceteKalemSql =
      'CREATE TABLE "recete_kalem_v5" ("id" TEXT NOT NULL, '
      '"recete_id" TEXT NOT NULL REFERENCES recete (id) ON DELETE RESTRICT, '
      '"pigment_id" TEXT NOT NULL REFERENCES pigment (id) ON DELETE RESTRICT, '
      '"oran_phr" REAL NOT NULL CHECK("oran_phr" > 0.0), '
      '"sira" INTEGER NOT NULL, "olusturma_zamani" TEXT NOT NULL, '
      '"guncelleme_zamani" TEXT NOT NULL, "giris_miktari" REAL NULL, '
      '"giris_birimi" TEXT NULL, PRIMARY KEY ("id"), '
      'UNIQUE ("recete_id", "pigment_id"), CHECK (oran_phr <= 1000), '
      'CHECK (sira >= 0), '
      'CHECK (giris_miktari IS NULL OR giris_miktari > 0), '
      """CHECK (giris_birimi IS NULL OR giris_birimi IN ('g', 'kg', """
      """'mg')), CHECK ((giris_miktari IS NULL) = (giris_birimi IS NULL)))""";

  /// v5'te yeniden kurulan tablolar ve eski (v4) sütunları; yeni sütunlar
  /// (`parti_miktari_kg`, `giris_miktari`, `giris_birimi`) NULL kalır.
  static const List<(String tablo, String sql, String sutunlar)> _v5Tablolar = [
    (
      'recete',
      _v5ReceteSql,
      'id, kod, renk_adi, renk_ailesi, baz_malzeme_id, numune_kalinligi_mm, '
          'durum, musteri, tarih, notlar, arsivlendi, ana_fotograf_id, '
          'cihaz_l, cihaz_a, cihaz_b, olusturma_zamani, guncelleme_zamani',
    ),
    (
      'recete_kalem',
      _v5ReceteKalemSql,
      'id, recete_id, pigment_id, oran_phr, sira, olusturma_zamani, '
          'guncelleme_zamani',
    ),
  ];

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
