// Veritabanı düzeyi kurallar (şema v4, B-206). Depo aynı kuralları zaten
// uygular; burada ham SQL ile depoyu atlayan bozuk satırın reddedildiği ve
// sınırların `GirdiSinirlari` / `sabit_listeler.dart` ile aynı olduğu
// denetlenir.
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/veri/girdi_sinirlari.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/veri/veritabani.dart';

const _zaman = '2026-12-06T09:00:00.000Z';

void main() {
  late Veritabani db;
  var sayac = 0;

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  setUp(() async {
    db = Veritabani(NativeDatabase.memory());
    sayac = 0;
    // Bir reçete (r1) ve bir pigment (p1): reçete ve kalem denemeleri için.
    await db.customStatement(
      'INSERT INTO pigment (id, kod, ad, renk_ailesi, tip, olusturma_zamani, '
      "guncelleme_zamani) VALUES ('p1', 'P1', 'Mavi', 'mavi', 'toz', "
      "'$_zaman', '$_zaman')",
    );
    await db.customStatement(
      'INSERT INTO recete (id, kod, renk_adi, renk_ailesi, baz_malzeme_id, '
      "olusturma_zamani, guncelleme_zamani) VALUES ('r1', 'R1', 'Lacivert', "
      "'mavi', (SELECT id FROM baz_malzeme WHERE kod = 'TPR'), '$_zaman', "
      "'$_zaman')",
    );
  });

  tearDown(() => db.close());

  /// Varsayılan değerleri geçerli bir pigment satırı ekler; [degisen]
  /// sütunları değiştirir.
  Future<void> pigment(Map<String, Object?> degisen) {
    final satir = <String, Object?>{
      'id': 'px${sayac++}',
      'kod': 'PX$sayac',
      'ad': 'Ad',
      'renk_ailesi': 'beyaz',
      'tip': 'toz',
      'olusturma_zamani': _zaman,
      'guncelleme_zamani': _zaman,
      ...degisen,
    };
    return db.customStatement(
      'INSERT INTO pigment (${satir.keys.join(', ')}) VALUES '
      '(${List.filled(satir.length, '?').join(', ')})',
      satir.values.toList(),
    );
  }

  Future<void> baz(Map<String, Object?> degisen) {
    final satir = <String, Object?>{
      'id': 'bx${sayac++}',
      'kod': 'BX$sayac',
      'ad': 'Ad',
      'tip': 'tpr',
      'olusturma_zamani': _zaman,
      'guncelleme_zamani': _zaman,
      ...degisen,
    };
    return db.customStatement(
      'INSERT INTO baz_malzeme (${satir.keys.join(', ')}) VALUES '
      '(${List.filled(satir.length, '?').join(', ')})',
      satir.values.toList(),
    );
  }

  Future<void> recete(Map<String, Object?> degisen) async {
    final bazId = (await db
            .customSelect("SELECT id FROM baz_malzeme WHERE kod = 'TPR'")
            .getSingle())
        .read<String>('id');
    final satir = <String, Object?>{
      'id': 'rx${sayac++}',
      'kod': 'RX$sayac',
      'renk_adi': 'Renk',
      'renk_ailesi': 'mavi',
      'baz_malzeme_id': bazId,
      'olusturma_zamani': _zaman,
      'guncelleme_zamani': _zaman,
      ...degisen,
    };
    await db.customStatement(
      'INSERT INTO recete (${satir.keys.join(', ')}) VALUES '
      '(${List.filled(satir.length, '?').join(', ')})',
      satir.values.toList(),
    );
  }

  Future<void> kalem(Map<String, Object?> degisen) {
    final satir = <String, Object?>{
      'id': 'kx${sayac++}',
      'recete_id': 'r1',
      'pigment_id': 'p1',
      'oran_phr': 1.0,
      'sira': 0,
      'olusturma_zamani': _zaman,
      'guncelleme_zamani': _zaman,
      ...degisen,
    };
    return db.customStatement(
      'INSERT INTO recete_kalem (${satir.keys.join(', ')}) VALUES '
      '(${List.filled(satir.length, '?').join(', ')})',
      satir.values.toList(),
    );
  }

  final enUzunKod = 'A' * GirdiSinirlari.kodEnCok;
  final cokUzunKod = 'A' * (GirdiSinirlari.kodEnCok + 1);

  group('pigment', () {
    test('Sınırdaki geçerli değerler kabul edilir', () async {
      await pigment({
        'kod': enUzunKod,
        'ad': 'ş' * GirdiSinirlari.adEnCok,
        'tedarikci': 'T' * GirdiSinirlari.tedarikciEnCok,
        'kg_fiyati': GirdiSinirlari.kgFiyatiEnCok,
        'isi_dayanimi_c': GirdiSinirlari.isiEnCok,
        'notlar': 'n\n' * (GirdiSinirlari.notlarEnCok ~/ 2 - 1) + 'n',
      });
      await pigment({
        'kod': 'A-1_B.2',
        'kg_fiyati': 0,
        'isi_dayanimi_c': GirdiSinirlari.isiEnAz,
      });
      for (final aile in RenkAilesi.values) {
        for (final tip in PigmentTipi.values) {
          await pigment({'renk_ailesi': aile.name, 'tip': tip.name});
        }
      }
    });

    for (final (ad, degisen) in <(String, Map<String, Object?>)>[
      ('küçük harfli kod', {'kod': 'p001'}),
      ('boşluklu kod', {'kod': ' P001'}),
      ('Türkçe harfli kod', {'kod': 'PŞ1'}),
      ('boş kod', {'kod': ''}),
      ('çok uzun kod', {'kod': cokUzunKod}),
      ('boş ad', {'ad': ''}),
      ('yalnız boşluk ad', {'ad': '   '}),
      ('kırpılmamış ad', {'ad': ' Ad'}),
      ('çok uzun ad', {'ad': 'a' * (GirdiSinirlari.adEnCok + 1)}),
      ('listede olmayan renk ailesi', {'renk_ailesi': 'turkuaz'}),
      ('büyük harfli renk ailesi', {'renk_ailesi': 'Beyaz'}),
      ('listede olmayan tip', {'tip': 'kalem'}),
      ('boş tedarikçi', {'tedarikci': ''}),
      ('çok uzun tedarikçi', {'tedarikci': 't' * 81}),
      ('negatif kg fiyatı', {'kg_fiyati': -0.01}),
      ('sınır üstü kg fiyatı', {'kg_fiyati': GirdiSinirlari.kgFiyatiEnCok + 1}),
      ('metin kg fiyatı', {'kg_fiyati': 'pahalı'}),
      ('negatif ısı', {'isi_dayanimi_c': GirdiSinirlari.isiEnAz - 1}),
      ('sınır üstü ısı', {'isi_dayanimi_c': GirdiSinirlari.isiEnCok + 1}),
      ('boş not', {'notlar': ''}),
      ('çok uzun not', {'notlar': 'n' * (GirdiSinirlari.notlarEnCok + 1)}),
    ]) {
      test('$ad reddedilir', () async {
        await expectLater(pigment(degisen), throwsA(anything));
        final n = await db
            .customSelect('SELECT COUNT(*) AS n FROM pigment')
            .getSingle();
        expect(n.read<int>('n'), 1);
      });
    }
  });

  group('baz_malzeme', () {
    test('Her tip ve sınırdaki değerler kabul edilir', () async {
      // Eski yerel veritabanında TR Light yoktur (K9).
      for (final tip in BazMalzemeTipi.values
          .where((t) => t != BazMalzemeTipi.tr_light)) {
        await baz({'tip': tip.name});
      }
      await baz({
        'kod': enUzunKod,
        'ad': 'a' * GirdiSinirlari.adEnCok,
        'notlar': 'n' * GirdiSinirlari.notlarEnCok,
      });
    });

    for (final (ad, degisen) in <(String, Map<String, Object?>)>[
      ('küçük harfli kod', {'kod': 'tpr2'}),
      ('çok uzun kod', {'kod': cokUzunKod}),
      ('boş ad', {'ad': ' '}),
      ('listede olmayan tip', {'tip': 'eva'}),
      ('boş not', {'notlar': ''}),
    ]) {
      test('$ad reddedilir', () async {
        await expectLater(baz(degisen), throwsA(anything));
      });
    }
  });

  group('recete', () {
    test('Sınırdaki geçerli değerler kabul edilir', () async {
      await recete({
        'kod': enUzunKod,
        'renk_adi': 'r' * GirdiSinirlari.renkAdiEnCok,
        'musteri': 'm' * GirdiSinirlari.musteriEnCok,
        'numune_kalinligi_mm': GirdiSinirlari.numuneKalinligiEnCok,
        'notlar': 'n' * GirdiSinirlari.notlarEnCok,
      });
      await recete({'numune_kalinligi_mm': 0.01});
    });

    for (final (ad, degisen) in <(String, Map<String, Object?>)>[
      ('küçük harfli kod', {'kod': 'r9'}),
      ('boş renk adı', {'renk_adi': ''}),
      ('kırpılmamış renk adı', {'renk_adi': 'Mavi '}),
      ('çok uzun renk adı', {'renk_adi': 'r' * 81}),
      ('sıfır numune kalınlığı', {'numune_kalinligi_mm': 0}),
      ('sınır üstü numune kalınlığı', {'numune_kalinligi_mm': 50.01}),
      ('boş müşteri', {'musteri': ''}),
      ('çok uzun müşteri', {'musteri': 'm' * 81}),
      ('boş not', {'notlar': ''}),
      ('aralık dışı cihaz L*', {'cihaz_l': 100.5}),
      ('aralık dışı cihaz a*', {'cihaz_a': -129}),
      ('aralık dışı cihaz b*', {'cihaz_b': 128}),
    ]) {
      test('$ad reddedilir', () async {
        await expectLater(recete(degisen), throwsA(anything));
      });
    }
  });

  group('recete_kalem', () {
    test('En çok oran ve sıra 0 kabul edilir', () async {
      await kalem({'oran_phr': GirdiSinirlari.oranPhrEnCok, 'sira': 0});
    });

    test('Sınır üstü oran ve negatif sıra reddedilir', () async {
      await expectLater(
        kalem({'oran_phr': GirdiSinirlari.oranPhrEnCok + 0.001}),
        throwsA(anything),
      );
      await expectLater(kalem({'sira': -1}), throwsA(anything));
    });
  });

  group('v5 miktar alanları (K6)', () {
    test('Sınırdaki parti miktarları kabul edilir', () async {
      await recete({'parti_miktari_kg': GirdiSinirlari.partiMiktariEnCokKg});
      await recete({'parti_miktari_kg': 0.001});
      await recete({'parti_miktari_kg': 350.125});
      await recete({'parti_miktari_kg': null});
    });

    for (final (ad, deger) in [
      ('sıfır parti', 0.0),
      ('negatif parti', -1.0),
      ('10000 üstü parti', GirdiSinirlari.partiMiktariEnCokKg + 0.001),
      ('4 ondalıklı parti', 1.2345),
    ]) {
      test('$ad reddedilir', () async {
        await expectLater(
          recete({'parti_miktari_kg': deger}),
          throwsA(anything),
        );
      });
    }

    for (final birim in MiktarBirimi.values) {
      test('Birim ${birim.name} miktarla kabul edilir', () async {
        await kalem({'giris_miktari': 0.001, 'giris_birimi': birim.name});
      });
    }

    for (final (ad, degisen) in [
      ('birimsiz miktar', <String, Object?>{'giris_miktari': 5.0}),
      ('miktarsız birim', <String, Object?>{'giris_birimi': 'g'}),
      (
        'sıfır miktar',
        <String, Object?>{
          'giris_miktari': 0.0,
          'giris_birimi': 'g',
        }
      ),
      (
        'listede olmayan birim',
        <String, Object?>{
          'giris_miktari': 5.0,
          'giris_birimi': 'ton',
        }
      ),
    ]) {
      test('$ad reddedilir', () async {
        await expectLater(kalem(degisen), throwsA(anything));
      });
    }

    test('CHECK değerleri GirdiSinirlari ve MiktarBirimi ile aynı', () async {
      final sql = (await db
              .customSelect(
                "SELECT group_concat(sql, ' ') AS s FROM sqlite_master "
                "WHERE name IN ('recete', 'recete_kalem')",
              )
              .getSingle())
          .read<String>('s');
      expect(
        sql,
        contains(
          'parti_miktari_kg <= '
          '${GirdiSinirlari.partiMiktariEnCokKg.toInt()}',
        ),
      );
      expect(
        sql,
        contains("giris_birimi IN "
            "(${MiktarBirimi.values.map((b) => "'${b.name}'").join(', ')})"),
      );
      expect(GirdiSinirlari.miktarOndalikEnCok, 3);
      expect(sql, contains('parti_miktari_kg * 1000'));
    });
  });
}
