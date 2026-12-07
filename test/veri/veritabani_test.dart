import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/veri/kimlik.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/core/veri/veritabani.dart';

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  test('Şema sürümü 5 (K6: miktarla reçete girişi)', () async {
    final db = Veritabani(NativeDatabase.memory());
    addTearDown(db.close);
    expect(db.schemaVersion, 5);
  });

  test('İlk açılışta tam 5 varsayılan baz malzeme eklenir (B9)', () async {
    final db = Veritabani(NativeDatabase.memory());
    addTearDown(db.close);

    final satirlar = await db.select(db.bazMalzemeTablosu).get();
    expect(satirlar, hasLength(5));
    expect(
      satirlar.map((s) => s.kod).toSet(),
      {'TPR', 'PVC-MIK', 'PVC-AIR', 'TPU', 'DIGER'},
    );
    final pvcMik = satirlar.singleWhere((s) => s.kod == 'PVC-MIK');
    expect(pvcMik.ad, 'PVC Mikrolayt');
    expect(pvcMik.tip, BazMalzemeTipi.pvc_mikrolayt);
    for (final satir in satirlar) {
      expect(uuidV4Deseni.hasMatch(satir.id), isTrue);
      expect(satir.arsivlendi, isFalse);
    }
  });

  test('İkinci açılışta baz malzemeler yeniden eklenmez (yine 5)', () async {
    final klasor = Directory.systemTemp.createTempSync('renk_recetesi_');
    addTearDown(() => klasor.deleteSync(recursive: true));
    final dosya = File('${klasor.path}/deneme.sqlite');

    final ilk = Veritabani(NativeDatabase(dosya));
    expect(await ilk.select(ilk.bazMalzemeTablosu).get(), hasLength(5));
    await ilk.close();

    final ikinci = Veritabani(NativeDatabase(dosya));
    expect(await ikinci.select(ikinci.bazMalzemeTablosu).get(), hasLength(5));
    await ikinci.close();
  });

  test('Yabancı anahtarlar açık (PRAGMA foreign_keys = 1) (A5)', () async {
    final db = Veritabani(NativeDatabase.memory());
    addTearDown(db.close);

    final satir = await db.customSelect('PRAGMA foreign_keys').getSingle();
    expect(satir.read<int>('foreign_keys'), 1);
  });

  test('Tarihler ISO metin ve UTC olarak saklanır (B11)', () async {
    final db = Veritabani(NativeDatabase.memory());
    addTearDown(db.close);

    final satir = await db
        .customSelect('SELECT olusturma_zamani AS z FROM baz_malzeme LIMIT 1')
        .getSingle();
    final metin = satir.read<String>('z');
    expect(DateTime.tryParse(metin), isNotNull);
    expect(metin, contains('T'));
    expect(metin, endsWith('Z'));
  });

  test('Tablo ve sütun adları Türkçe snake_case', () async {
    final db = Veritabani(NativeDatabase.memory());
    addTearDown(db.close);

    Future<Set<String>> sutunlar(String tablo) async {
      final satirlar =
          await db.customSelect('PRAGMA table_info($tablo)').get();
      return satirlar.map((s) => s.read<String>('name')).toSet();
    }

    expect(await sutunlar('pigment'), {
      'id',
      'kod',
      'ad',
      'renk_ailesi',
      'tip',
      'tedarikci',
      'kg_fiyati',
      'stokta',
      'isi_dayanimi_c',
      'notlar',
      'arsivlendi',
      'olusturma_zamani',
      'guncelleme_zamani',
    });
    expect(await sutunlar('baz_malzeme'), {
      'id',
      'kod',
      'ad',
      'tip',
      'notlar',
      'arsivlendi',
      'olusturma_zamani',
      'guncelleme_zamani',
    });
    expect(await sutunlar('recete'), {
      'id',
      'kod',
      'renk_adi',
      'renk_ailesi',
      'baz_malzeme_id',
      'numune_kalinligi_mm',
      'durum',
      'musteri',
      'tarih',
      'notlar',
      'arsivlendi',
      'ana_fotograf_id',
      'cihaz_l',
      'cihaz_a',
      'cihaz_b',
      'olusturma_zamani',
      'guncelleme_zamani',
      'parti_miktari_kg',
    });
    expect(await sutunlar('recete_kalem'), {
      'id',
      'recete_id',
      'pigment_id',
      'oran_phr',
      'sira',
      'olusturma_zamani',
      'guncelleme_zamani',
      'giris_miktari',
      'giris_birimi',
    });
  });

  test('Veritabanı kod sütununda UNIQUE kısıtı var; ihlal Türkçe hataya döner',
      () async {
    final db = Veritabani(NativeDatabase.memory());
    addTearDown(db.close);
    final simdi = DateTime.now().toUtc();

    Future<void> ekle() => db.into(db.pigmentTablosu).insert(
          PigmentTablosuCompanion.insert(
            id: yeniKimlik(),
            kod: 'P001',
            ad: 'Deneme',
            renkAilesi: RenkAilesi.beyaz,
            tip: PigmentTipi.toz,
            olusturmaZamani: simdi,
            guncellemeZamani: simdi,
          ),
        );

    await ekle();
    await expectLater(
      benzersizKodIle('pigment', 'P001', ekle),
      throwsA(
        isA<KodZatenVarHatasi>().having((h) => h.kod, 'kod', 'P001'),
      ),
    );
  });

  test('Sabit listeler veritabanında ASCII anahtarla saklanır (B8)', () async {
    final db = Veritabani(NativeDatabase.memory());
    addTearDown(db.close);

    final satir = await db
        .customSelect("SELECT tip FROM baz_malzeme WHERE kod = 'PVC-AIR'")
        .getSingle();
    expect(satir.read<String>('tip'), 'pvc_airblow');
  });
}
