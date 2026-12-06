// K1 kapanışı backend test turu (docs/test-raporlari/backend-k1-2026-12-06.md).
//
// `skip:` verilen testler rapordaki açık bulguların BEKLENEN davranışını
// tarif eder; bulgu düzeltilince `skip` kaldırılır ve test yeşil olmalıdır.

import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/veri/kimlik.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/core/veri/veritabani.dart';
import 'package:renk_recetesi/core/veri/veritabani_provider.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme_deposu_provider.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/drift_baz_malzeme_deposu.dart';
import 'package:renk_recetesi/features/pigmentler/veri/drift_pigment_deposu.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment_deposu_provider.dart';

PigmentGirdisi _girdi(
  String kod, {
  String ad = 'Titan beyazı',
  RenkAilesi renkAilesi = RenkAilesi.beyaz,
  PigmentTipi tip = PigmentTipi.toz,
  double? kgFiyati,
  int? isiDayanimiC,
  bool stokta = true,
}) =>
    PigmentGirdisi(
      kod: kod,
      ad: ad,
      renkAilesi: renkAilesi,
      tip: tip,
      kgFiyati: kgFiyati,
      isiDayanimiC: isiDayanimiC,
      stokta: stokta,
    );

/// Gelecek tamamlanırsa `null`, hata verirse hatanın kendisi.
Future<Object?> _sonuc(Future<Object?> gelecek) async {
  try {
    await gelecek;
    return null;
  } catch (hata) {
    return hata;
  }
}

/// Göç altyapısını denemek için şema sürümü bir sonraki (göç adımı
/// TANIMLANMAMIŞ) sürüm olan veritabanı. v1'den açılınca v1 → v2 adımı
/// çalışır, v2 → v3 adımı hata verir; ikisi tek işlemde olduğu için v1
/// aynen kalmalı.
class _SonrakiSurum extends Veritabani {
  _SonrakiSurum([super.baglanti]);

  @override
  int get schemaVersion => super.schemaVersion + 1;
}

Future<int> _kullaniciSurumu(Veritabani db) async {
  final satir = await db.customSelect('PRAGMA user_version').getSingle();
  return satir.read<int>('user_version');
}

Future<int> _satirSayisi(Veritabani db, String tablo) async {
  final satir =
      await db.customSelect('SELECT COUNT(*) AS n FROM $tablo').getSingle();
  return satir.read<int>('n');
}

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  late Veritabani db;
  late DateTime simdi;
  late DriftPigmentDeposu pigmentler;
  late DriftBazMalzemeDeposu bazlar;

  setUp(() {
    db = Veritabani(NativeDatabase.memory());
    simdi = DateTime.utc(2026, 12, 6, 9);
    pigmentler = DriftPigmentDeposu(db, saat: () => simdi);
    bazlar = DriftBazMalzemeDeposu(db, saat: () => simdi);
  });

  tearDown(() => db.close());

  group('Şema dökümü ve göç altyapısı (A4)', () {
    test('drift_schemas dökümü gerçek veritabanıyla birebir uyuşur', () async {
      final dosya =
          File('drift_schemas/drift_schema_v${db.schemaVersion}.json');
      expect(
        dosya.existsSync(),
        isTrue,
        reason: 'Şema v${db.schemaVersion} için döküm depoda yok',
      );
      final json =
          jsonDecode(dosya.readAsStringSync()) as Map<String, dynamic>;
      final secenekler = json['options'] as Map<String, dynamic>;
      expect(secenekler['store_date_time_values_as_text'], isTrue);

      final tablolar = <String, List<Map<String, dynamic>>>{};
      for (final varlik
          in (json['entities'] as List).cast<Map<String, dynamic>>()) {
        if (varlik['type'] != 'table') continue;
        final veri = varlik['data'] as Map<String, dynamic>;
        tablolar[veri['name'] as String] =
            (veri['columns'] as List).cast<Map<String, dynamic>>();
      }

      final dbTablolari = await db
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'table' "
            "AND name NOT LIKE 'sqlite_%'",
          )
          .get();
      expect(
        dbTablolari.map((s) => s.read<String>('name')).toSet(),
        tablolar.keys.toSet(),
      );

      const sqlTipi = {
        'string': 'TEXT',
        'double': 'REAL',
        'int': 'INTEGER',
        'bool': 'INTEGER',
        'dateTime': 'TEXT',
        'blob': 'BLOB',
      };
      for (final MapEntry(key: tablo, value: sutunlar) in tablolar.entries) {
        final bilgi = await db.customSelect('PRAGMA table_info($tablo)').get();
        final gercek = {
          for (final s in bilgi)
            s.read<String>('name'): (
              s.read<String>('type'),
              s.read<int>('notnull') == 1,
            ),
        };
        final beklenen = {
          for (final c in sutunlar)
            c['name'] as String: (
              sqlTipi[c['moor_type']]!,
              !(c['nullable'] as bool),
            ),
        };
        expect(gercek, beklenen, reason: tablo);
      }
    });

    test('PRAGMA user_version şema sürümüne eşit', () async {
      expect(await _kullaniciSurumu(db), db.schemaVersion);
    });

    test('kod sütunlarında UNIQUE dizin var (B4)', () async {
      for (final tablo in ['pigment', 'baz_malzeme']) {
        final dizinler =
            await db.customSelect('PRAGMA index_list($tablo)').get();
        final benzersizSutunlar = <String>{};
        for (final dizin in dizinler) {
          if (dizin.read<int>('unique') != 1) continue;
          if (dizin.read<String>('origin') != 'u') continue;
          final ad = dizin.read<String>('name');
          final sutunlar =
              await db.customSelect("PRAGMA index_info('$ad')").get();
          benzersizSutunlar.addAll(sutunlar.map((s) => s.read<String>('name')));
        }
        expect(benzersizSutunlar, {'kod'}, reason: tablo);
      }
    });

    test('Tanımsız göç adımı sessiz geçmez; eski veri korunur', () async {
      final klasor = Directory.systemTemp.createTempSync('renk_goc_');
      addTearDown(() => klasor.deleteSync(recursive: true));
      final dosya = File('${klasor.path}/goc.sqlite');

      // v1 dosyası: güncel şemadan v2'de gelen reçete ve v3'te gelen
      // fotoğraf tabloları çıkarılır (v1 = yalnız pigment + baz_malzeme;
      // goc_test SchemaVerifier ile birebir denetler).
      final v1 = Veritabani(NativeDatabase(dosya));
      await DriftPigmentDeposu(v1).ekle(_girdi('P001'));
      await v1.customStatement('DROP TABLE fotograf_dosya');
      await v1.customStatement('DROP TABLE fotograf');
      await v1.customStatement('DROP TABLE recete_kalem');
      await v1.customStatement('DROP TABLE recete');
      await v1.customStatement('PRAGMA user_version = 1');
      expect(await _kullaniciSurumu(v1), 1);
      await v1.close();

      final v2 = _SonrakiSurum(NativeDatabase(dosya));
      await expectLater(
        v2.select(v2.pigmentTablosu).get(),
        throwsA(
          predicate((Object? h) => '$h'.contains('Tanımsız şema göçü')),
        ),
      );
      try {
        await v2.close();
      } catch (_) {
        // Açılış başarısız olduğu için kapanış hatası önemsiz.
      }

      // Başarısız göç tek işlemde geri alınır: dosya hâlâ v1, reçete
      // tabloları yarım kalmadı.
      final ham = Veritabani(
        NativeDatabase(
          dosya,
          setup: (vt) {
            expect(vt.userVersion, 1);
            final tablolar = vt
                .select("SELECT name FROM sqlite_master WHERE type = 'table' "
                    "AND (name LIKE 'recete%' OR name LIKE 'fotograf%')")
                .map((s) => s['name'])
                .toList();
            expect(tablolar, isEmpty);
          },
        ),
      );
      await ham.customSelect('SELECT 1').get();
      await ham.close();

      // Güncel kod v1 dosyasını v2'ye göçürür, veri kaybolmaz.
      final yeniden = Veritabani(NativeDatabase(dosya));
      addTearDown(yeniden.close);
      expect(await _kullaniciSurumu(yeniden), yeniden.schemaVersion);
      final liste = await DriftPigmentDeposu(yeniden).listele();
      expect(liste.map((p) => p.kod), ['P001']);
      expect(await _satirSayisi(yeniden, 'baz_malzeme'), 5);
    });

    test(
      'Daha yeni sürümlü veritabanı eski kodla açılmaz (sürüm düşürme)',
      () async {
        final klasor = Directory.systemTemp.createTempSync('renk_dusur_');
        addTearDown(() => klasor.deleteSync(recursive: true));
        final dosya = File('${klasor.path}/dusur.sqlite');

        final ilk = Veritabani(NativeDatabase(dosya));
        expect(await _satirSayisi(ilk, 'baz_malzeme'), 5);
        await ilk.customStatement(
          'PRAGMA user_version = ${ilk.schemaVersion + 1}',
        );
        await ilk.close();

        final eski = Veritabani(NativeDatabase(dosya));
        await expectLater(
          eski.select(eski.bazMalzemeTablosu).get(),
          throwsA(anything),
        );
        try {
          await eski.close();
        } catch (_) {
          // Açılış başarısız olduğu için kapanış hatası önemsiz.
        }
      },
    );

    test(
      'Yarım kalmış ilk kurulum (tohumların bir kısmı var) açılışı kilitlemez',
      () async {
        final yarim = Veritabani(
          NativeDatabase.memory(
            setup: (ham) {
              ham.execute(
                'CREATE TABLE "baz_malzeme" ("id" TEXT NOT NULL, '
                '"kod" TEXT NOT NULL UNIQUE, "ad" TEXT NOT NULL, '
                '"tip" TEXT NOT NULL, "notlar" TEXT NULL, '
                '"arsivlendi" INTEGER NOT NULL DEFAULT 0 '
                'CHECK ("arsivlendi" IN (0, 1)), '
                '"olusturma_zamani" TEXT NOT NULL, '
                '"guncelleme_zamani" TEXT NOT NULL, PRIMARY KEY ("id"))',
              );
              ham.execute(
                "INSERT INTO baz_malzeme (id, kod, ad, tip, olusturma_zamani, "
                "guncelleme_zamani) VALUES ('${yeniKimlik()}', 'TPR', 'TPR', "
                "'tpr', '2026-12-06T09:00:00.000Z', "
                "'2026-12-06T09:00:00.000Z')",
              );
            },
          ),
        );
        addTearDown(yarim.close);
        expect(await _satirSayisi(yarim, 'baz_malzeme'), 5);
      },
    );
  });

  group('Kod normalleştirme ve benzersizlik (B4)', () {
    test('kodNormallestir: boşluk/sekme/NBSP atılır, Türkçe harf ASCII, '
        'büyük harf', () {
      expect(kodNormallestir('  p001\t'), 'P001');
      expect(kodNormallestir(' pvc-mik\n'), 'PVC-MIK');
      // Dart toUpperCase yerelden bağımsız: "i" ve "ı" → "I".
      expect(kodNormallestir('pi01'), 'PI01');
      expect(kodNormallestir('pı01'), 'PI01');
      // B-201: Türkçe harfler ASCII karşılığına çevrilir.
      expect(kodNormallestir('çş01'), 'CS01');
      expect(kodNormallestir('Pİ01'), 'PI01');
    });

    test(
      '"Pİ01" ile "pi01" aynı kod sayılır (Türkçe klavye)',
      () async {
        await pigmentler.ekle(_girdi('pi01'));
        await expectLater(
          pigmentler.ekle(_girdi('Pİ01')),
          throwsA(isA<KodZatenVarHatasi>()),
        );
      },
    );

    test('Arşivli varsayılan baz malzemenin kodu yeniden alınamaz', () async {
      final tpr = (await bazlar.listele()).singleWhere((b) => b.kod == 'TPR');
      await bazlar.arsivle(tpr.id);
      await expectLater(
        bazlar.ekle(
          BazMalzemeGirdisi(kod: ' tpr', ad: 'Yeni TPR', tip: BazMalzemeTipi.tpr),
        ),
        throwsA(isA<KodZatenVarHatasi>()),
      );
    });

    test('Baz malzeme güncellemede başka kaydın kodu alınamaz', () async {
      final tpu = (await bazlar.listele()).singleWhere((b) => b.kod == 'TPU');
      await expectLater(
        bazlar.guncelle(
          tpu.id,
          BazMalzemeGirdisi(kod: 'tpr', ad: 'TPU', tip: BazMalzemeTipi.tpu),
        ),
        throwsA(isA<KodZatenVarHatasi>()),
      );
      expect((await bazlar.getir(tpu.id))!.kod, 'TPU');
    });

    test('Kaydın kendi kodunu küçük harfle yeniden yazmak çakışma sayılmaz',
        () async {
      final p = await pigmentler.ekle(_girdi('P001'));
      final g = await pigmentler.guncelle(p.id, _girdi(' p001 ', ad: 'Yeni'));
      expect(g.kod, 'P001');
      expect(g.ad, 'Yeni');
    });
  });

  group('Değer doğrulama ve sınırlar', () {
    test('kg fiyatı 0, çok küçük değerler ve üst sınır (1.000.000) kabul '
        'edilir, aynen okunur', () async {
      final sifir = await pigmentler.ekle(_girdi('P001', kgFiyati: 0));
      expect(sifir.kgFiyati, 0);
      final kucuk = await pigmentler.ekle(_girdi('P002', kgFiyati: 0.0001));
      expect(kucuk.kgFiyati, 0.0001);
      final buyuk = await pigmentler.ekle(_girdi('P003', kgFiyati: 1e6));
      expect(buyuk.kgFiyati, 1e6);
    });

    test('kg fiyatı 1.000.000 TL/kg üstünde reddedilir', () async {
      await expectLater(
        pigmentler.ekle(_girdi('P001', kgFiyati: 1e9)),
        throwsA(isA<GecersizVeriHatasi>()),
      );
      expect(await _satirSayisi(db, 'pigment'), 0);
    });

    test('kg fiyatı NaN reddedilir', () async {
      await expectLater(
        pigmentler.ekle(_girdi('P001', kgFiyati: double.nan)),
        throwsA(isA<GecersizVeriHatasi>()),
      );
      expect(await _satirSayisi(db, 'pigment'), 0);
    });

    test(
      'kg fiyatı sonsuz reddedilir',
      () async {
        await expectLater(
          pigmentler.ekle(_girdi('P001', kgFiyati: double.infinity)),
          throwsA(isA<GecersizVeriHatasi>()),
        );
      },
    );

    test('Tip ve ad kırpılır; boş isteğe bağlı alanlar null olur (baz)',
        () async {
      final b = await bazlar.ekle(
        BazMalzemeGirdisi(
          kod: 'eva',
          ad: '  EVA  ',
          tip: BazMalzemeTipi.diger,
          notlar: '   ',
        ),
      );
      expect(b.ad, 'EVA');
      expect(b.notlar, isNull);
      await expectLater(
        bazlar.ekle(
          BazMalzemeGirdisi(kod: '  ', ad: 'X', tip: BazMalzemeTipi.diger),
        ),
        throwsA(isA<GecersizVeriHatasi>()),
      );
    });

    test('stokta: false ile eklenen pigment stok dışı kaydedilir', () async {
      final p = await pigmentler.ekle(_girdi('P001', stokta: false));
      expect(p.stokta, isFalse);
      final ham = await db
          .customSelect("SELECT stokta FROM pigment WHERE kod = 'P001'")
          .getSingle();
      expect(ham.read<int>('stokta'), 0);
    });
  });

  group('Zaman damgaları (B3, B11)', () {
    test('Yerel saatle verilen zaman UTC "Z" ile saklanır ve UTC okunur',
        () async {
      final yerel = DateTime(2026, 12, 6, 12, 30);
      final depo = DriftPigmentDeposu(db, saat: () => yerel);
      final p = await depo.ekle(_girdi('P001'));
      expect(p.olusturmaZamani.isUtc, isTrue);
      expect(p.olusturmaZamani, yerel.toUtc());
      expect(p.guncellemeZamani.isUtc, isTrue);

      final ham = await db
          .customSelect(
            "SELECT olusturma_zamani AS o, guncelleme_zamani AS g "
            "FROM pigment WHERE kod = 'P001'",
          )
          .getSingle();
      expect(ham.read<String>('o'), endsWith('Z'));
      expect(ham.read<String>('g'), endsWith('Z'));
    });

    test('Zaman milisaniyeye kırpılır (B-207)', () async {
      simdi = DateTime.utc(2026, 12, 6, 9, 0, 0, 123, 456);
      final p = await pigmentler.ekle(_girdi('P001'));
      expect(
        (await pigmentler.getir(p.id))!.olusturmaZamani,
        DateTime.utc(2026, 12, 6, 9, 0, 0, 123),
      );
    });

    test('Baz malzeme güncellenince güncelleme zamanı ilerler',
        () async {
      final tpr = (await bazlar.listele()).singleWhere((b) => b.kod == 'TPR');
      simdi = simdi.add(const Duration(minutes: 5));
      final g = await bazlar.guncelle(
        tpr.id,
        BazMalzemeGirdisi(kod: 'TPR', ad: 'TPR', tip: BazMalzemeTipi.tpr),
      );
      expect(g.guncellemeZamani, simdi);
      expect(g.olusturmaZamani, tpr.olusturmaZamani);
      expect(g.olusturmaZamani.isUtc, isTrue);
    });

    test('Tohum zamanları UTC ve oluşturma = güncelleme', () async {
      for (final b in await bazlar.listele()) {
        expect(b.olusturmaZamani.isUtc, isTrue);
        expect(b.olusturmaZamani, b.guncellemeZamani);
        expect(uuidV4Deseni.hasMatch(b.id), isTrue);
      }
    });

    test(
      'Metin olarak saklanan zamanlar SQL ORDER BY ile kronolojik sıralanır',
      () async {
        // Kırpılmadan B ".123400Z" A ".123Z"den önce sıralanırdı ('4' < 'Z').
        simdi = DateTime.utc(2026, 12, 6, 9, 0, 0, 123);
        await pigmentler.ekle(_girdi('A'));
        simdi = DateTime.utc(2026, 12, 6, 9, 0, 0, 123, 400);
        await pigmentler.ekle(_girdi('B'));
        simdi = DateTime.utc(2026, 12, 6, 9, 0, 0, 124, 100);
        await pigmentler.ekle(_girdi('C'));
        final satirlar = await db
            .customSelect(
              'SELECT kod, olusturma_zamani AS z FROM pigment '
              'ORDER BY olusturma_zamani, kod',
            )
            .get();
        expect(satirlar.map((s) => s.read<String>('kod')), ['A', 'B', 'C']);
        // Kesir hanesi her zaman üç basamak: "…00.123Z".
        for (final s in satirlar) {
          expect(s.read<String>('z'), matches(RegExp(r'\.\d{3}Z$')));
        }
      },
    );
  });

  group('Arşiv, silme yok (B5)', () {
    test('Depolarda sil metodu yok', () {
      expect(() => (pigmentler as dynamic).sil('x'), throwsNoSuchMethodError);
      expect(() => (bazlar as dynamic).sil('x'), throwsNoSuchMethodError);
    });

    test('Arşivli pigment düzenlenince arşivde kalır; stok değişebilir',
        () async {
      final p = await pigmentler.ekle(_girdi('P001'));
      await pigmentler.arsivle(p.id);
      final g = await pigmentler.guncelle(p.id, _girdi('P001', ad: 'Yeni ad'));
      expect(g.arsivlendi, isTrue);
      await pigmentler.stokDegistir(p.id, stokta: false);
      final son = (await pigmentler.getir(p.id))!;
      expect(son.arsivlendi, isTrue);
      expect(son.stokta, isFalse);
    });

    test('Arşivle iki kez çağrılınca hata vermez, kayıt sayısı değişmez',
        () async {
      final p = await pigmentler.ekle(_girdi('P001'));
      await pigmentler.arsivle(p.id);
      await pigmentler.arsivle(p.id);
      await pigmentler.arsivdenCikar(p.id);
      await pigmentler.arsivdenCikar(p.id);
      expect(await _satirSayisi(db, 'pigment'), 1);
    });

    test('Tüm baz malzemeler arşivlenebilir; kayıtlar tabloda kalır', () async {
      for (final b in await bazlar.listele()) {
        await bazlar.arsivle(b.id);
      }
      expect(await bazlar.listele(), isEmpty);
      expect(await bazlar.listele(arsivlilerDahil: true), hasLength(5));
      expect(await _satirSayisi(db, 'baz_malzeme'), 5);
    });

    test('Baz malzeme: olmayan kimlik için KayitBulunamadiHatasi', () async {
      final kimlik = yeniKimlik();
      await expectLater(
        bazlar.arsivle(kimlik),
        throwsA(isA<KayitBulunamadiHatasi>()),
      );
      await expectLater(
        bazlar.arsivdenCikar(kimlik),
        throwsA(isA<KayitBulunamadiHatasi>()),
      );
      await expectLater(
        bazlar.guncelle(
          kimlik,
          BazMalzemeGirdisi(kod: 'YOK', ad: 'Yok', tip: BazMalzemeTipi.diger),
        ),
        throwsA(isA<KayitBulunamadiHatasi>()),
      );
      expect(await bazlar.getir(kimlik), isNull);
      expect(await _satirSayisi(db, 'baz_malzeme'), 5);
    });

    test('Pigment: arsivdenCikar olmayan kimlikte KayitBulunamadiHatasi',
        () async {
      await expectLater(
        pigmentler.arsivdenCikar(yeniKimlik()),
        throwsA(isA<KayitBulunamadiHatasi>()),
      );
    });
  });

  group('Hata eşleme', () {
    test('benzersizKodIle: başka hatalar aynen geçer', () async {
      await expectLater(
        benzersizKodIle('pigment', 'P001', () async => throw StateError('başka')),
        throwsA(isA<StateError>()),
      );
      await expectLater(
        benzersizKodIle(
          'pigment',
          'P001',
          () async => throw GecersizVeriHatasi('geçersiz'),
        ),
        throwsA(
          isA<GecersizVeriHatasi>().having((h) => h.mesaj, 'mesaj', 'geçersiz'),
        ),
      );
    });

    test('Veri hataları Türkçe mesaj taşır; toString mesajdır', () {
      final hata = KodZatenVarHatasi('P001');
      expect(hata.mesaj, contains('P001'));
      expect(hata.toString(), hata.mesaj);
      expect(KayitBulunamadiHatasi().mesaj, isNotEmpty);
      expect(hata, isA<VeriHatasi>());
    });

    test('Başarısız ekleme işlemi yarım kayıt bırakmaz', () async {
      await pigmentler.ekle(_girdi('P001'));
      await expectLater(
        pigmentler.ekle(_girdi('p001')),
        throwsA(isA<KodZatenVarHatasi>()),
      );
      expect(await _satirSayisi(db, 'pigment'), 1);
    });

    test(
      'Birincil anahtar (id) çakışması "kod zaten var" diye bildirilmez',
      () async {
        final kimlik = yeniKimlik();
        Future<void> ekle(String kod) => db.customStatement(
              'INSERT INTO pigment (id, kod, ad, renk_ailesi, tip, '
              'olusturma_zamani, guncelleme_zamani) VALUES (?, ?, ?, ?, ?, ?, ?)',
              [
                kimlik,
                kod,
                'Deneme',
                'beyaz',
                'toz',
                '2026-12-06T09:00:00.000Z',
                '2026-12-06T09:00:00.000Z',
              ],
            );
        await ekle('P001');
        await expectLater(
          benzersizKodIle('pigment', 'P002', () => ekle('P002')),
          throwsA(isNot(isA<KodZatenVarHatasi>())),
        );
      },
    );
  });

  group('Eşzamanlılık', () {
    test('Aynı kodla eşzamanlı iki ekleme: biri başarılı, biri KodZatenVar',
        () async {
      final sonuclar = await Future.wait([
        _sonuc(pigmentler.ekle(_girdi('P001'))),
        _sonuc(pigmentler.ekle(_girdi(' p001'))),
        _sonuc(pigmentler.ekle(_girdi('P001 '))),
      ]);
      expect(sonuclar.where((s) => s == null), hasLength(1));
      expect(sonuclar.whereType<KodZatenVarHatasi>(), hasLength(2));
      expect(await _satirSayisi(db, 'pigment'), 1);
    });

    test('Eşzamanlı stok değişiklikleri kaybolmaz (son yazan kazanır)',
        () async {
      final a = await pigmentler.ekle(_girdi('P001'));
      final b = await pigmentler.ekle(_girdi('P002'));
      await Future.wait([
        pigmentler.stokDegistir(a.id, stokta: false),
        pigmentler.stokDegistir(b.id, stokta: false),
        pigmentler.arsivle(b.id),
      ]);
      final aSon = (await pigmentler.getir(a.id))!;
      final bSon = (await pigmentler.getir(b.id))!;
      expect(aSon.stokta, isFalse);
      expect(bSon.stokta, isFalse);
      expect(bSon.arsivlendi, isTrue);
    });

    test('Aynı dosyaya iki bağlantı (iki sekme/izolat): kod çakışması yakalanır',
        () async {
      final klasor = Directory.systemTemp.createTempSync('renk_iki_');
      addTearDown(() => klasor.deleteSync(recursive: true));
      final dosya = File('${klasor.path}/iki.sqlite');

      final birinci = Veritabani(NativeDatabase(dosya));
      addTearDown(birinci.close);
      expect(await _satirSayisi(birinci, 'baz_malzeme'), 5);
      final ikinci = Veritabani(NativeDatabase(dosya));
      addTearDown(ikinci.close);
      // İkinci açılış tohumları tekrarlamaz.
      expect(await _satirSayisi(ikinci, 'baz_malzeme'), 5);

      await DriftPigmentDeposu(birinci).ekle(_girdi('P001'));
      await expectLater(
        DriftPigmentDeposu(ikinci).ekle(_girdi('p001')),
        throwsA(isA<KodZatenVarHatasi>()),
      );
      expect(await _satirSayisi(ikinci, 'pigment'), 1);
    });

    test('izle: stok değişikliği akışa yansır', () async {
      final p = await pigmentler.ekle(_girdi('P001'));
      final beklenti = expectLater(
        pigmentler.izle().map((l) => l.single.stokta),
        emitsThrough(false),
      );
      await pigmentler.stokDegistir(p.id, stokta: false);
      await beklenti;
    });

    test('izle: arşivlenen kayıt varsayılan akıştan düşer', () async {
      final p = await pigmentler.ekle(_girdi('P001'));
      final beklenti = expectLater(
        pigmentler.izle().map((l) => l.length),
        emitsThrough(0),
      );
      await pigmentler.arsivle(p.id);
      await beklenti;
    });
  });

  group('Sabit listeler (B8)', () {
    test('Enum anahtarları KARARLAR B8 ile birebir ve ASCII', () {
      expect(PigmentTipi.values.map((e) => e.name), [
        'toz',
        'masterbatch',
        'pasta',
        'boya',
      ]);
      expect(BazMalzemeTipi.values.map((e) => e.name), [
        'tpr',
        'pvc_mikrolayt',
        'pvc_airblow',
        'tpu',
        'diger',
      ]);
      expect(RenkAilesi.values.map((e) => e.name), [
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
      ]);
      final ascii = RegExp(r'^[a-z_]+$');
      for (final ad in [
        ...PigmentTipi.values.map((e) => e.name),
        ...BazMalzemeTipi.values.map((e) => e.name),
        ...RenkAilesi.values.map((e) => e.name),
      ]) {
        expect(ascii.hasMatch(ad), isTrue, reason: ad);
      }
    });

    test('Her renk ailesi ve pigment tipi veritabanına gidip aynen döner',
        () async {
      var i = 0;
      for (final aile in RenkAilesi.values) {
        final tip = PigmentTipi.values[i % PigmentTipi.values.length];
        final kod = 'P${(i++).toString().padLeft(3, '0')}';
        final p =
            await pigmentler.ekle(_girdi(kod, renkAilesi: aile, tip: tip));
        expect(p.renkAilesi, aile);
        expect(p.tip, tip);
        final ham = await db
            .customSelect(
              "SELECT renk_ailesi AS r, tip AS t FROM pigment WHERE kod = '$kod'",
            )
            .getSingle();
        expect(ham.read<String>('r'), aile.name);
        expect(ham.read<String>('t'), tip.name);
      }
    });

    test('Her baz malzeme tipi veritabanına gidip aynen döner', () async {
      var i = 0;
      for (final tip in BazMalzemeTipi.values) {
        final b = await bazlar.ekle(
          BazMalzemeGirdisi(kod: 'B${i++}', ad: 'Baz', tip: tip),
        );
        expect((await bazlar.getir(b.id))!.tip, tip);
      }
    });

    test(
      'Listede olmayan enum değeri veritabanı düzeyinde reddedilir',
      () async {
        await expectLater(
          db.customStatement(
            'INSERT INTO pigment (id, kod, ad, renk_ailesi, tip, '
            'olusturma_zamani, guncelleme_zamani) VALUES (?, ?, ?, ?, ?, ?, ?)',
            [
              yeniKimlik(),
              'P001',
              'Bozuk',
              'beyaz',
              'kalem',
              '2026-12-06T09:00:00.000Z',
              '2026-12-06T09:00:00.000Z',
            ],
          ),
          throwsA(anything),
        );
      },
      skip: 'B-206 (eski tablolar): pigment/baz_malzeme textEnum sütunlarında '
          'CHECK yok (recete/recete_kalem v2 ile var); tek bozuk satır '
          '(ileride CSV/senkronizasyon) bütün listeyi düşürür',
    );
  });

  group('Foto / cihaz ayrımı (B2) — K1 kapsamı', () {
    test('K1 tablolarında foto_* / cihaz_* / L*a*b* sütunu yok', () async {
      for (final tablo in ['pigment', 'baz_malzeme']) {
        final bilgi = await db.customSelect('PRAGMA table_info($tablo)').get();
        for (final s in bilgi) {
          final ad = s.read<String>('name');
          expect(ad.startsWith('foto_'), isFalse, reason: '$tablo.$ad');
          expect(ad.startsWith('cihaz_'), isFalse, reason: '$tablo.$ad');
        }
      }
    });
  });

  group('Sağlayıcılar', () {
    test('Depo sağlayıcıları Drift uygulamasını verir, aynı veritabanını paylaşır',
        () async {
      final kapsayici = ProviderContainer(
        overrides: [veritabaniProvider.overrideWithValue(db)],
      );
      addTearDown(kapsayici.dispose);

      final pDepo = kapsayici.read(pigmentDeposuProvider);
      final bDepo = kapsayici.read(bazMalzemeDeposuProvider);
      expect(pDepo, isA<DriftPigmentDeposu>());
      expect(bDepo, isA<DriftBazMalzemeDeposu>());

      await pDepo.ekle(_girdi('P001'));
      expect(await pigmentler.listele(), hasLength(1));
      expect(identical(kapsayici.read(pigmentDeposuProvider), pDepo), isTrue);
    });
  });
}
