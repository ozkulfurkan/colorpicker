import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/veri/girdi_sinirlari.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/veri/veritabani.dart';
import 'package:renk_recetesi/features/aktarim/veri/aktarim_bicimi.dart';
import 'package:renk_recetesi/features/aktarim/veri/disa_aktarma.dart';
import 'package:renk_recetesi/features/aktarim/veri/drift_aktarim_deposu.dart';
import 'package:renk_recetesi/features/aktarim/veri/ice_aktarma.dart';
import 'package:renk_recetesi/features/aktarim/veri/zip.dart';
import 'package:renk_recetesi/features/pigmentler/veri/drift_pigment_deposu.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';
import 'package:renk_recetesi/features/receteler/veri/drift_recete_deposu.dart';
import 'package:renk_recetesi/features/receteler/veri/miktar_hesaplari.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';

// K6 (TASARIM 14.6): CSV'de parti miktarı, kalem miktarı ve birimi.

final _simdi = DateTime(2026, 12, 7, 10);

SecilenDosya _d(String ad, String metin) =>
    SecilenDosya(ad, Uint8List.fromList(utf8.encode(metin)));

const _pigmentler = 'kod;ad;renk_ailesi;tip\n'
    'P1;Beyaz;Beyaz;Toz\nP2;Mavi;Mavi;Toz\nP3;Siyah;Siyah;Toz';
const _receteBaslik = 'kod;renk_adi;renk_ailesi;baz_kod;parti_miktari_kg';

final _uygulama = MevcutKayitlar(
  bazlar: {'TPR': const MevcutKayit('b-tpr', arsivli: false)},
);

OnIzleme _on(String receteler, String kalemler) => dogrula(
      dosyalariOku([
        _d('pigmentler.csv', _pigmentler),
        _d('receteler.csv', receteler),
        _d('recete_pigmentleri.csv', kalemler),
      ]),
      _uygulama,
      simdi: _simdi,
    );

List<String> _hatalar(OnIzleme o) => [
      for (final r in o.hatalar) '${r.satir}:${r.sutun ?? '-'}:${r.neden}',
    ];

/// Yalnız kalem dosyasının hataları.
List<String> _kalemHatalari(OnIzleme o) => [
      for (final r in o.hatalar)
        if (r.tur == DosyaTuru.recetePigmentleri)
          '${r.satir}:${r.sutun ?? '-'}:${r.neden}',
    ];

PlanRecete _plan(OnIzleme o, String kod) =>
    o.plan.receteler.singleWhere((r) => r.girdi.kod == kod);

void main() {
  group('tür tanıma ve sütunlar', () {
    test('oran_phr sütunu olmayan (gramla) kalem dosyası tanınır', () {
      final v = dosyalariOku([
        _d('x.csv', 'recete_kod;pigment_kod;miktar;birim\nR1;P1;350;g'),
      ]);
      expect(v.dosyalar.single.tur, DosyaTuru.recetePigmentleri);
      expect(v.dosyalar.single.hata, isNull);
    });

    test('ne oran_phr ne miktar sütunu: "oran_phr sütunu yok"', () {
      final v = dosyalariOku([
        _d('x.csv', 'recete_kod;pigment_kod;birim\nR1;P1;g'),
      ]);
      expect(v.dosyalar.single.hata, Metinler.sutunYok('oran_phr'));
    });

    test('şablon başlıkları ve OKU-BENI paragrafı', () {
      final dosyalar = {for (final d in zipAc(sablonZipUret())) d.ad: d.bayt!};
      String ilkSatir(String ad) =>
          utf8.decode(dosyalar[ad]!).replaceFirst('﻿', '').split('\r\n').first;
      expect(ilkSatir('receteler.csv'), endsWith(';parti_miktari_kg'));
      expect(
        ilkSatir('recete_pigmentleri.csv'),
        'recete_kod;pigment_kod;oran_phr;miktar;birim',
      );
      final oku = okuBeniMetni();
      expect(oku, contains('parti_miktari_kg (ör. 350)'));
      expect(oku, contains('İkisi birden yazılırsa miktar geçerlidir.'));
    });

    test('birim eş anlamlıları; tanınmayan birim', () {
      expect(birimOku('g').deger, MiktarBirimi.g);
      expect(birimOku(' GR ').deger, MiktarBirimi.g);
      expect(birimOku('Gram').deger, MiktarBirimi.g);
      expect(birimOku('KG').deger, MiktarBirimi.kg);
      expect(birimOku('kilogram').deger, MiktarBirimi.kg);
      expect(birimOku('mg').deger, MiktarBirimi.mg);
      expect(birimOku('Miligram').deger, MiktarBirimi.mg);
      expect(birimOku('').deger, isNull);
      expect(birimOku('').hata, isNull);
      expect(
        birimOku('ton').hata,
        Metinler.csvGecersizDeger('ton', 'g, kg, mg'),
      );
    });
  });

  group('okuma kuralları', () {
    test('kural 1: partili + miktar → phr miktardan; oran_phr yok sayılır', () {
      final o = _on(
        '$_receteBaslik\nR1;Lacivert;Mavi;TPR;350',
        'recete_kod;pigment_kod;oran_phr;miktar;birim\n'
            'R1;P1;99;1,2;kg\nR1;P2;;350;gram\nR1;P3;;800;MG',
      );
      expect(o.hatalar, isEmpty);
      final p = _plan(o, 'R1');
      expect(p.girdi.partiMiktariKg, 350);
      expect(p.kalemler.map((k) => k.girisBirimi),
          [MiktarBirimi.kg, MiktarBirimi.g, MiktarBirimi.mg]);
      expect(p.kalemler.map((k) => k.girisMiktari), [1.2, 350, 800]);
      expect(p.kalemler[0].oranPhr, closeTo(1.2 / 350 * 100, 1e-12));
      expect(p.kalemler[1].oranPhr, closeTo(0.1, 1e-12));
      expect(p.kalemler[2].oranPhr, closeTo(0.0008 / 350 * 100, 1e-15));
    });

    test('kural 2: partili, miktar boş → miktar phr\'den uygun birimde', () {
      final o = _on(
        '$_receteBaslik\nR1;A;Mavi;TPR;350',
        'recete_kod;pigment_kod;oran_phr;miktar;birim\n'
            'R1;P1;0,125;;\nR1;P2;0,000123;;\nR1;P3;2;;',
      );
      expect(o.hatalar, isEmpty);
      final k = _plan(o, 'R1').kalemler;
      expect(k[0].oranPhr, 0.125);
      expect(k[0].girisBirimi, MiktarBirimi.g);
      expect(k[0].girisMiktari, closeTo(437.5, 1e-9));
      expect(k[1].oranPhr, 0.000123, reason: 'partilide 6 ondalık');
      expect(k[1].girisBirimi, MiktarBirimi.mg);
      expect(k[1].girisMiktari, closeTo(430.5, 1e-9));
      expect(k[2].girisBirimi, MiktarBirimi.kg);
      expect(k[2].girisMiktari, closeTo(7, 1e-12));
    });

    test('kural 3: partisiz reçetede miktar hatası; oran en çok 10 ondalık',
        () {
      final o = _on(
        '$_receteBaslik\nR1;A;Mavi;TPR;\nR2;B;Mavi;TPR;',
        'recete_kod;pigment_kod;oran_phr;miktar;birim\n'
            'R1;P1;1;350;g\nR2;P1;;;kg\nR2;P2;0,12345678901;;\nR2;P3;;;',
      );
      expect(
          _hatalar(o),
          containsAll([
            '2:miktar:${Metinler.csvPartiYok}',
            '3:birim:${Metinler.csvPartiYok}',
            '4:oran_phr:${Metinler.csvOndalikSayisi(10)}',
            '5:oran_phr:${Metinler.csvBos}',
          ]));
      expect(o.plan.receteler, isEmpty);
    });

    test('partisiz reçete phr ile aynen eklenir (miktarsız)', () {
      final o = _on(
        'kod;renk_adi;renk_ailesi;baz_kod\nR1;A;Mavi;TPR',
        'recete_kod;pigment_kod;oran_phr\nR1;P1;1,25',
      );
      expect(o.hatalar, isEmpty);
      final p = _plan(o, 'R1');
      expect(p.girdi.partiMiktariKg, isNull);
      expect(p.kalemler.single.oranPhr, 1.25);
      expect(p.kalemler.single.girisMiktari, isNull);
      expect(p.kalemler.single.girisBirimi, isNull);
    });

    test('kural 4 ve partili satır hataları', () {
      final o = _on(
        '$_receteBaslik\nR1;A;Mavi;TPR;350',
        'recete_kod;pigment_kod;oran_phr;miktar;birim\n'
            'R1;P1;;;\n' // 2: ne oran ne miktar
            'R1;P2;;350;\n' // 3: birim boş
            'R1;P3;;;g\n', // 4: miktar boş
      );
      expect(_kalemHatalari(o), [
        '2:oran_phr:${Metinler.csvOranYaDaMiktar}',
        '3:birim:${Metinler.csvBirimBos}',
        '4:miktar:${Metinler.csvBos}',
      ]);
      final o2 = _on(
        '$_receteBaslik\nR1;A;Mavi;TPR;350',
        'recete_kod;pigment_kod;oran_phr;miktar;birim\n'
            'R1;P1;;3500,001;kg\n' // 2: phr > 1000
            'R1;P2;;0;g\n' // 3: ≤ 0
            'R1;P3;;1,2345;g\n', // 4: 4 ondalık
      );
      expect(_kalemHatalari(o2), [
        '2:miktar:${Metinler.csvMiktarPartiIcinFazla('3500')}',
        '3:miktar:${Metinler.csvSifirdanBuyuk}',
        '4:miktar:${Metinler.csvOndalikSayisi(3)}',
      ]);
      final o3 = _on(
        '$_receteBaslik\nR1;A;Mavi;TPR;350',
        'recete_kod;pigment_kod;oran_phr;miktar;birim\n'
            'R1;P1;;3500;kg\nR1;P2;;5;litre',
      );
      // 3500 kg = parti × 10 (phr 1000) geçerlidir; yalnız reçetesi
      // hatalı olduğu için eklenmez.
      expect(_kalemHatalari(o3), [
        '2:-:${Metinler.csvReceteHatali(2)}',
        '3:birim:${Metinler.csvGecersizDeger('litre', 'g, kg, mg')}',
      ]);
    });

    test('parti hatalıysa reçete eklenmez, kalemleri csvReceteHatali', () {
      final o = _on(
        '$_receteBaslik\nR1;A;Mavi;TPR;0\nR2;B;Mavi;TPR;10000,5\n'
            'R3;C;Mavi;TPR;12,3456\nR4;D;Mavi;TPR;on',
        'recete_kod;pigment_kod;miktar;birim\n'
            'R1;P1;350;g\nR2;P1;350;g\nR3;P1;350;g\nR4;P1;350;g',
      );
      expect(_hatalar(o), [
        '2:parti_miktari_kg:${Metinler.csvSifirdanBuyuk}',
        '3:parti_miktari_kg:${Metinler.csvAralik('0', '10000')}',
        '4:parti_miktari_kg:${Metinler.csvOndalikSayisi(3)}',
        '5:parti_miktari_kg:${Metinler.csvSayiDegil('350')}',
        '2:-:${Metinler.csvReceteHatali(2)}',
        '3:-:${Metinler.csvReceteHatali(3)}',
        '4:-:${Metinler.csvReceteHatali(4)}',
        '5:-:${Metinler.csvReceteHatali(5)}',
      ]);
      expect(o.plan.receteler, isEmpty);
    });

    test('parti sınırları GirdiSinirlari ile aynı', () {
      final o = _on(
        '$_receteBaslik\n'
            'R1;A;Mavi;TPR;${GirdiSinirlari.partiMiktariEnCokKg.toInt()}\n'
            'R2;B;Mavi;TPR;0,001',
        'recete_kod;pigment_kod;miktar;birim\nR1;P1;1;g\nR2;P1;10;g',
      );
      expect(o.hatalar, isEmpty);
      expect(_plan(o, 'R2').kalemler.single.oranPhr, closeTo(1000, 1e-9));
    });
  });

  group('gidiş-dönüş (veritabanı)', () {
    setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

    test('partili ve partisiz reçeteler yedekten aynen geri yüklenir',
        () async {
      final db = Veritabani(NativeDatabase.memory());
      addTearDown(db.close);
      final depo = DriftAktarimDeposu(db, saat: () => _simdi);
      final pigmentler = DriftPigmentDeposu(db);
      final p1 = await pigmentler.ekle(PigmentGirdisi(
        kod: 'P1',
        ad: 'Beyaz',
        renkAilesi: RenkAilesi.beyaz,
        tip: PigmentTipi.toz,
      ));
      final p2 = await pigmentler.ekle(PigmentGirdisi(
        kod: 'P2',
        ad: 'Mavi',
        renkAilesi: RenkAilesi.mavi,
        tip: PigmentTipi.toz,
      ));
      final p3 = await pigmentler.ekle(PigmentGirdisi(
        kod: 'P3',
        ad: 'Siyah',
        renkAilesi: RenkAilesi.siyah,
        tip: PigmentTipi.toz,
      ));
      final tpr = await (db.select(db.bazMalzemeTablosu)
            ..where((b) => b.kod.equals('TPR')))
          .getSingle();
      final receteler = DriftReceteDeposu(db);
      await receteler.ekle(ReceteGirdisi(
        kod: 'R1',
        renkAdi: 'Phr ile',
        renkAilesi: RenkAilesi.mavi,
        bazMalzemeId: tpr.id,
        kalemler: [
          ReceteKalemGirdisi(pigmentId: p1.id, oranPhr: 1.25),
          ReceteKalemGirdisi(pigmentId: p2.id, oranPhr: 0.005),
        ],
      ));
      await receteler.ekle(ReceteGirdisi(
        kod: 'R2',
        renkAdi: 'Miktarla',
        renkAilesi: RenkAilesi.mavi,
        bazMalzemeId: tpr.id,
        partiMiktariKg: 350,
        kalemler: [
          ReceteKalemGirdisi.miktarla(
            pigmentId: p1.id,
            miktar: 1.2,
            birim: MiktarBirimi.kg,
            partiKg: 350,
          ),
          ReceteKalemGirdisi.miktarla(
            pigmentId: p2.id,
            miktar: 350,
            birim: MiktarBirimi.g,
            partiKg: 350,
          ),
          ReceteKalemGirdisi.miktarla(
            pigmentId: p3.id,
            miktar: 800,
            birim: MiktarBirimi.mg,
            partiKg: 350,
          ),
        ],
      ));

      final yedek = await depo.yedekVerisi();
      final zip = yedekZipUret(yedek, _simdi);
      final dosyalar = {for (final d in zipAc(zip)) d.ad: d.bayt!};
      final kalemMetni = utf8.decode(dosyalar['recete_pigmentleri.csv']!);
      expect(kalemMetni,
          contains('recete_kod;pigment_kod;oran_phr;miktar;birim\r\n'));
      expect(kalemMetni, contains('R1;P1;1,25;;\r\n'));
      expect(kalemMetni, contains('R1;P2;0,005;;\r\n'));
      expect(kalemMetni, contains('R2;P1;0,3428571429;1,2;kg\r\n'));
      expect(kalemMetni, contains('R2;P2;0,1;350;g\r\n'));
      expect(kalemMetni, contains('R2;P3;0,0002285714;800;mg\r\n'));
      final receteMetni = utf8.decode(dosyalar['receteler.csv']!);
      expect(receteMetni, contains('parti_miktari_kg;foto_l'));
      expect(receteMetni, contains(';hayır;350;;;\r\n'));
      expect(receteMetni, contains(';hayır;;;;\r\n'));

      final db2 = Veritabani(NativeDatabase.memory());
      addTearDown(db2.close);
      final depo2 = DriftAktarimDeposu(db2, saat: () => _simdi);
      // Pigmentler ve reçeteler boş veritabanına: tohum bazları var.
      final veri = dosyalariOku([SecilenDosya('yedek.zip', zip)]);
      final on = dogrula(veri, await depo2.mevcutKayitlar(), simdi: _simdi);
      expect(on.hatalar, isEmpty);
      final sonuc = await depo2.ekle(veri);
      expect((sonuc.recete, sonuc.kalem), (2, 5));

      final geri = await depo2.yedekVerisi();
      expect(
        utf8.decode(recetePigmentleriCsv(geri)),
        utf8.decode(recetePigmentleriCsv(yedek)),
      );
      expect(
        utf8.decode(recetelerCsv(geri)),
        utf8.decode(recetelerCsv(yedek)),
      );

      // phr miktardan kesin hesaplanmış: yuvarlanmış 10 ondalık değil.
      final r2 = geri.receteler.singleWhere((r) => r.kod == 'R2');
      expect(r2.partiMiktariKg, 350);
      final r2Kalemler = geri.kalemler
          .where((k) => k.receteId == r2.id)
          .toList()
        ..sort((a, b) => a.sira.compareTo(b.sira));
      expect(r2Kalemler.map((k) => k.girisMiktari), [1.2, 350, 800]);
      expect(r2Kalemler.map((k) => k.girisBirimi),
          [MiktarBirimi.kg, MiktarBirimi.g, MiktarBirimi.mg]);
      final once =
          yedek.kalemler.firstWhere((k) => k.girisBirimi == MiktarBirimi.kg);
      expect(r2Kalemler.first.oranPhr, once.oranPhr,
          reason: 'phr 10 ondalığa yuvarlanmadan miktardan');
      expect(once.oranPhr, closeTo(1.2 / 350 * 100, 1e-12));
      final r1 = geri.receteler.singleWhere((r) => r.kod == 'R1');
      expect(r1.partiMiktariKg, isNull);
      expect(
        geri.kalemler
            .where((k) => k.receteId == r1.id)
            .map((k) => (k.oranPhr, k.girisMiktari, k.girisBirimi)),
        [(1.25, null, null), (0.005, null, null)],
      );
    });
  });

  group('phr hassasiyeti (B1, B3)', () {
    setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

    test('oranPhrYaz: üssüz, en çok 10 ondalık, gereksiz sıfırsız, asla 0', () {
      expect(oranPhrYaz(1.25), '1,25');
      expect(oranPhrYaz(100), '100');
      expect(oranPhrYaz(1.2 / 350 * 100), '0,3428571429');
      expect(oranPhrYaz(1e-8), '0,00000001');
      expect(oranPhrYaz(2.857e-14), '0,0000000001');
      expect(oranPhrYaz(1e-7).contains('e'), isFalse);
    });

    test('partili ve partisiz oran_phr 10 ondalık kabul, 11 hata', () {
      final o = _on(
        '$_receteBaslik\nR1;A;Mavi;TPR;\nR2;B;Mavi;TPR;350',
        'recete_kod;pigment_kod;oran_phr;miktar;birim\n'
            'R1;P1;0,0002285714;;\nR2;P1;0,3428571429;;',
      );
      expect(o.hatalar, isEmpty);
      expect(_plan(o, 'R1').kalemler.single.oranPhr, 0.0002285714);
      expect(_plan(o, 'R2').kalemler.single.oranPhr, 0.3428571429);
      final h = _on(
        '$_receteBaslik\nR2;B;Mavi;TPR;350',
        'recete_kod;pigment_kod;oran_phr;miktar;birim\n'
            'R2;P1;0,34285714286;;',
      );
      expect(
          _kalemHatalari(h), ['2:oran_phr:${Metinler.csvOndalikSayisi(10)}']);
    });

    Future<(Veritabani, String, String, String)> kur() async {
      final db = Veritabani(NativeDatabase.memory());
      addTearDown(db.close);
      final pigmentler = DriftPigmentDeposu(db);
      final p1 = await pigmentler.ekle(PigmentGirdisi(
        kod: 'P1',
        ad: 'Beyaz',
        renkAilesi: RenkAilesi.beyaz,
        tip: PigmentTipi.toz,
      ));
      final p2 = await pigmentler.ekle(PigmentGirdisi(
        kod: 'P2',
        ad: 'Siyah',
        renkAilesi: RenkAilesi.siyah,
        tip: PigmentTipi.toz,
      ));
      final tpr = await (db.select(db.bazMalzemeTablosu)
            ..where((b) => b.kod.equals('TPR')))
          .getSingle();
      return (db, p1.id, p2.id, tpr.id);
    }

    Future<YedekVerisi> gidisDonus(Veritabani db) async {
      final yedek =
          await DriftAktarimDeposu(db, saat: () => _simdi).yedekVerisi();
      final zip = yedekZipUret(yedek, _simdi);
      final db2 = Veritabani(NativeDatabase.memory());
      addTearDown(db2.close);
      final depo2 = DriftAktarimDeposu(db2, saat: () => _simdi);
      final veri = dosyalariOku([SecilenDosya('yedek.zip', zip)]);
      final on = dogrula(veri, await depo2.mevcutKayitlar(), simdi: _simdi);
      expect(
          on.hatalar.map((r) => '${r.satir}:${r.sutun}:${r.neden}'), isEmpty);
      await depo2.ekle(veri);
      return depo2.yedekVerisi();
    }

    test('parti silinip kaydedilen reçete (kesin phr) yedekten geri yüklenir',
        () async {
      final (db, p1, p2, tpr) = await kur();
      // Parti silinince form kesin phr'yi korur: 800 mg @ 350 kg,
      // 1,2 kg @ 350 kg.
      final phr1 = phrHesapla(800, MiktarBirimi.mg, 350);
      final phr2 = phrHesapla(1.2, MiktarBirimi.kg, 350);
      await DriftReceteDeposu(db).ekle(ReceteGirdisi(
        kod: 'R1',
        renkAdi: 'Partisi silinmiş',
        renkAilesi: RenkAilesi.mavi,
        bazMalzemeId: tpr,
        kalemler: [
          ReceteKalemGirdisi(pigmentId: p1, oranPhr: phr1),
          ReceteKalemGirdisi(pigmentId: p2, oranPhr: phr2),
        ],
      ));
      final geri = await gidisDonus(db);
      final k = geri.kalemler.toList()
        ..sort((a, b) => a.sira.compareTo(b.sira));
      expect(k[0].oranPhr, closeTo(phr1, 5e-11));
      expect(k[1].oranPhr, closeTo(phr2, 5e-11));
      expect(k.map((x) => x.girisMiktari), [null, null]);
    });

    test('1e-7 mg uç durumu: miktar boş, phr 0 yazılmaz, geri yüklenir',
        () async {
      final (db, p1, p2, tpr) = await kur();
      await DriftReceteDeposu(db).ekle(ReceteGirdisi(
        kod: 'R1',
        renkAdi: 'Çok az',
        renkAilesi: RenkAilesi.mavi,
        bazMalzemeId: tpr,
        partiMiktariKg: 350,
        kalemler: [
          ReceteKalemGirdisi.miktarla(
            pigmentId: p1,
            miktar: 1e-7,
            birim: MiktarBirimi.mg,
            partiKg: 350,
          ),
          ReceteKalemGirdisi.miktarla(
            pigmentId: p2,
            miktar: 350,
            birim: MiktarBirimi.g,
            partiKg: 350,
          ),
        ],
      ));
      final yedek =
          await DriftAktarimDeposu(db, saat: () => _simdi).yedekVerisi();
      final metin = utf8.decode(recetePigmentleriCsv(yedek));
      expect(metin, contains('R1;P1;0,0000000001;;\r\n'));
      expect(metin, isNot(contains(';0;')));
      final geri = await gidisDonus(db);
      final k = geri.kalemler.toList()
        ..sort((a, b) => a.sira.compareTo(b.sira));
      expect(k[0].oranPhr, greaterThan(0));
      expect(k[0].girisBirimi, MiktarBirimi.mg);
      expect(k[1].girisMiktari, 350);
    });
  });
}
