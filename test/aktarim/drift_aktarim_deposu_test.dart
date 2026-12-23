import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/foto/fotograf_hazirlama.dart';
import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/veri/veritabani.dart';
import 'package:renk_recetesi/features/aktarim/veri/aktarim_bicimi.dart';
import 'package:renk_recetesi/features/aktarim/veri/disa_aktarma.dart';
import 'package:renk_recetesi/features/aktarim/veri/drift_aktarim_deposu.dart';
import 'package:renk_recetesi/features/aktarim/veri/ice_aktarma.dart';
import 'package:renk_recetesi/features/aktarim/veri/zip.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/drift_baz_malzeme_deposu.dart';
import 'package:renk_recetesi/features/fotograflar/veri/drift_fotograf_deposu.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf.dart';
import 'package:renk_recetesi/features/pigmentler/veri/drift_pigment_deposu.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';
import 'package:renk_recetesi/features/receteler/veri/drift_recete_deposu.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';
import 'package:image/image.dart' as img;

final _simdi = DateTime(2026, 12, 7, 10);

SecilenDosya _d(String ad, String metin) =>
    SecilenDosya(ad, Uint8List.fromList(utf8.encode(metin)));

/// Tohum + her türden örnek veri: arşivli baz/pigment/reçete, arşivli
/// pigmenti kullanan reçete, ana fotoğraf, çok satırlı ve formül benzeri
/// metin.
Future<void> _ornekVeri(Veritabani db) async {
  final bazlar = DriftBazMalzemeDeposu(db);
  final pigmentler = DriftPigmentDeposu(db);
  final receteler = DriftReceteDeposu(db);
  final ozel = await bazlar.ekle(BazMalzemeGirdisi(
    kod: 'OZEL',
    ad: 'Özel karışım',
    tip: BazMalzemeTipi.diger,
    notlar: 'çok\nsatırlı; "not"',
  ));
  final tpr = (await bazlar.listele()).firstWhere((b) => b.kod == 'TPR');
  final p1 = await pigmentler.ekle(PigmentGirdisi(
    kod: 'P001',
    ad: 'Titan Beyazı',
    renkAilesi: RenkAilesi.beyaz,
    tip: PigmentTipi.toz,
    tedarikci: '=Acme',
    kgFiyati: 125.5,
    isiDayanimiC: 220,
    notlar: 'satır 1\nsatır 2',
  ));
  final p2 = await pigmentler.ekle(PigmentGirdisi(
    kod: '-KIRMIZI',
    ad: 'Kırmızı; özel',
    renkAilesi: RenkAilesi.kirmizi,
    tip: PigmentTipi.masterbatch,
    stokta: false,
  ));
  final p3 = await pigmentler.ekle(PigmentGirdisi(
    kod: 'P003',
    ad: 'Eski sarı',
    renkAilesi: RenkAilesi.sari,
    tip: PigmentTipi.pasta,
    kgFiyati: 0.01,
  ));
  final r1 = await receteler.ekle(ReceteGirdisi(
    kod: 'R001',
    renkAdi: 'Bej',
    renkAilesi: RenkAilesi.bej,
    bazMalzemeId: tpr.id,
    kalemler: [
      ReceteKalemGirdisi(pigmentId: p2.id, oranPhr: 0.125),
      ReceteKalemGirdisi(pigmentId: p1.id, oranPhr: 1.25),
      ReceteKalemGirdisi(pigmentId: p3.id, oranPhr: 1000),
    ],
  ));
  final r2 = await receteler.ekle(ReceteGirdisi(
    kod: 'R002',
    renkAdi: 'Gri "koyu"',
    renkAilesi: RenkAilesi.gri,
    bazMalzemeId: ozel.id,
    numuneKalinligiMm: 2.5,
    durum: ReceteDurumu.onayli,
    musteri: '@Müşteri A.Ş.',
    tarih: DateTime.utc(2026, 1, 31),
    notlar: 'not',
    kalemler: [ReceteKalemGirdisi(pigmentId: p1.id, oranPhr: 3)],
  ));
  await receteler.ekle(ReceteGirdisi(
    kod: 'R003',
    renkAdi: 'Boş',
    renkAilesi: RenkAilesi.diger,
    bazMalzemeId: tpr.id,
    durum: ReceteDurumu.iptal,
  ));
  await pigmentler.arsivle(p3.id);
  await bazlar.arsivle(ozel.id);
  await receteler.arsivle(r2.recete.id);
  await DriftFotografDeposu(db).ekle(FotografGirdisi(
    receteId: r1.recete.id,
    dosya: HazirFotograf(
      bayt: img.encodeJpg(img.Image(width: 16, height: 16)),
      genislik: 16,
      yukseklik: 16,
      cekimTarihi: DateTime.utc(2026, 12, 1),
      cekimTarihiExiften: true,
    ),
    bolge: const NumuneBolgesi(x: 0.4, y: 0.4, gen: 0.2, yuk: 0.2),
    duzeltme: const Duzeltmesiz(),
    hamOrtalama: const Srgb(0.2, 0.3, 0.6),
    fotoLab: const Lab(42.14, 3.2, -28),
  ));
}

/// Yedeği kodlarla karşılaştırılabilir metne çevirir (kimlik ve zaman yok).
Map<String, String> _csvler(YedekVerisi v) => {
      'p': utf8.decode(pigmentlerCsv(v.pigmentler)),
      'b': utf8.decode(bazMalzemelerCsv(v.bazlar)),
      'k': utf8.decode(recetePigmentleriCsv(v)),
      // Foto sütunları içe aktarılmaz; karşılaştırmada çıkarılır.
      'r': utf8.decode(recetelerCsv(YedekVerisi(
        bazlar: v.bazlar,
        receteler: v.receteler,
      ))),
    };

void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  late Veritabani db;
  late DriftAktarimDeposu depo;
  setUp(() {
    db = Veritabani(NativeDatabase.memory());
    depo = DriftAktarimDeposu(db, saat: () => _simdi);
  });
  tearDown(() => db.close());

  test('gidiş-dönüş: yedek ZIP boş veritabanına aynen geri yüklenir', () async {
    await _ornekVeri(db);
    final yedek = await depo.yedekVerisi();
    expect(yedek.anaFotoLablari.values.single.l, closeTo(42.14, 1e-9));
    final zip = yedekZipUret(yedek, _simdi);

    // ZIP içeriği: 4 CSV + OKU-BENI, foto 1 ondalık, cihaz yok.
    final dosyalar = zipAc(zip);
    expect(dosyalar.map((d) => d.ad), [
      'pigmentler.csv',
      'baz_malzemeler.csv',
      'receteler.csv',
      'recete_pigmentleri.csv',
      'olcumler.csv',
    ]);
    final receteMetni = utf8.decode(dosyalar[2].bayt!);
    expect(receteMetni, contains(';42,1;3,2;-28,0\r\n'));
    expect(receteMetni, isNot(contains('cihaz')));
    expect(receteMetni, contains('"Gri ""koyu"""'));
    expect(receteMetni, contains("'@Müşteri A.Ş."));
    expect(utf8.decode(dosyalar[0].bayt!), contains("'-KIRMIZI"));

    final db2 = Veritabani(NativeDatabase.memory());
    addTearDown(db2.close);
    final depo2 = DriftAktarimDeposu(db2, saat: () => _simdi);
    final veri = dosyalariOku([SecilenDosya('yedek.zip', zip)]);
    final on = dogrula(veri, await depo2.mevcutKayitlar(), simdi: _simdi);
    expect(on.hatalar, isEmpty);
    expect(on.fotoSutunlari, ['foto_l', 'foto_a', 'foto_b']);
    // Tohum bazları zaten var (B9), özel baz eklenir.
    expect(on.ozet[DosyaTuru.bazMalzemeler]!.zatenVar, 5);
    expect(on.ozet[DosyaTuru.bazMalzemeler]!.eklenecek, 1);

    final sonuc = await depo2.ekle(veri);
    expect(
      (sonuc.pigment, sonuc.baz, sonuc.recete, sonuc.kalem),
      (3, 1, 3, 4),
    );
    final geri = await depo2.yedekVerisi();
    expect(_csvler(geri), _csvler(yedek));
    expect(geri.anaFotoLablari, isEmpty, reason: 'fotoğraf yedekte yok');

    // Arşivdekiler arşivli geldi.
    expect(
      geri.pigmentler.where((p) => p.arsivlendi).map((p) => p.kod),
      ['P003'],
    );
    expect(
        geri.receteler.where((r) => r.arsivlendi).map((r) => r.kod), ['R002']);

    // Aynı dosya yeniden: hepsi atlanır, hiçbir şey eklenmez.
    final ikinci = await depo2.ekle(veri);
    expect(ikinci.toplam, 0);
  });

  test(
      'ekleme anında kurallar yeniden uygulanır (ön izlemeden sonra '
      'eklenen kod atlanır)', () async {
    final veri = dosyalariOku([
      _d('p.csv', 'kod;ad;renk_ailesi;tip\nP1;A;Beyaz;Toz\nP2;B;Beyaz;Toz'),
    ]);
    final on = dogrula(veri, await depo.mevcutKayitlar(), simdi: _simdi);
    expect(on.plan.pigmentler, hasLength(2));
    await DriftPigmentDeposu(db).ekle(PigmentGirdisi(
      kod: 'P1',
      ad: 'Başka sekme',
      renkAilesi: RenkAilesi.gri,
      tip: PigmentTipi.toz,
    ));
    final sonuc = await depo.ekle(veri);
    expect(sonuc.pigment, 1);
    final p1 = (await DriftPigmentDeposu(db).listele())
        .firstWhere((p) => p.kod == 'P1');
    expect(p1.ad, 'Başka sekme', reason: 'var olan kayda dokunulmaz');
  });

  test('ekleme hatası: tek işlem geri alınır, hiçbir kayıt yazılmaz', () async {
    await db.customStatement(
      'CREATE TRIGGER kalem_engel BEFORE INSERT ON recete_kalem '
      "BEGIN SELECT RAISE(ABORT, 'engel'); END",
    );
    final veri = dosyalariOku([
      _d('p.csv', 'kod;ad;renk_ailesi;tip\nP1;A;Beyaz;Toz'),
      _d('r.csv', 'kod;renk_adi;renk_ailesi;baz_kod\nR1;A;Beyaz;TPR'),
      _d('k.csv', 'recete_kod;pigment_kod;oran_phr\nR1;P1;1'),
    ]);
    await expectLater(depo.ekle(veri), throwsA(anything));
    final sayilar = await depo.sayilariIzle().first;
    expect((sayilar.pigment, sayilar.recete, sayilar.kalem), (0, 0, 0));
  });

  test('cihaz_* sütunu okunmaz, veritabanına hiç yazılmaz', () async {
    final veri = dosyalariOku([
      _d(
          'r.csv',
          'kod;renk_adi;renk_ailesi;baz_kod;cihaz_l;cihaz_a;cihaz_b\n'
              'R1;A;Beyaz;TPR;50;1;2'),
    ]);
    await depo.ekle(veri);
    final satir = await db.select(db.receteTablosu).getSingle();
    expect([satir.cihazL, satir.cihazA, satir.cihazB], [null, null, null]);
    expect(satir.anaFotografId, isNull);
  });

  test('sayilariIzle canlı', () async {
    final ilk = await depo.sayilariIzle().first;
    expect((ilk.pigment, ilk.baz, ilk.recete, ilk.kalem), (0, 5, 0, 0));
    await _ornekVeri(db);
    final son = await depo.sayilariIzle().first;
    expect((son.pigment, son.baz, son.recete, son.kalem), (3, 6, 3, 4));
  });

  test('başarım: 250 reçetelik yedek dışa ve içe aktarılır', () async {
    const pigmentSayisi = 60, receteSayisi = 250, kalemBasina = 4;
    final p = StringBuffer('kod;ad;renk_ailesi;tip;kg_fiyati\n');
    for (var i = 0; i < pigmentSayisi; i++) {
      p.writeln('P$i;Pigment $i;Beyaz;Toz;${i + 1},5');
    }
    final r = StringBuffer('kod;renk_adi;renk_ailesi;baz_kod;notlar\n');
    final k = StringBuffer('recete_kod;pigment_kod;oran_phr\n');
    for (var i = 0; i < receteSayisi; i++) {
      r.writeln('R$i;Renk $i;Gri;TPR;"not $i\nikinci satır"');
      for (var j = 0; j < kalemBasina; j++) {
        k.writeln('R$i;P${(i + j) % pigmentSayisi};${j + 1},125');
      }
    }
    final ilkVeri = dosyalariOku([
      _d('p.csv', '$p'),
      _d('r.csv', '$r'),
      _d('k.csv', '$k'),
    ]);
    await depo.ekle(ilkVeri);

    final sure = Stopwatch()..start();
    final zip = yedekZipUret(await depo.yedekVerisi(), _simdi);
    final disaAktarma = sure.elapsed;

    final db2 = Veritabani(NativeDatabase.memory());
    addTearDown(db2.close);
    final depo2 = DriftAktarimDeposu(db2, saat: () => _simdi);
    sure.reset();
    final veri = dosyalariOku([SecilenDosya('yedek.zip', zip)]);
    final on = dogrula(veri, await depo2.mevcutKayitlar(), simdi: _simdi);
    final onIzleme = sure.elapsed;
    sure.reset();
    final sonuc = await depo2.ekle(veri);
    final ekleme = sure.elapsed;

    expect(on.hatalar, isEmpty);
    expect(sonuc.recete, receteSayisi);
    expect(sonuc.kalem, receteSayisi * kalemBasina);
    expect(
        _csvler(await depo2.yedekVerisi()), _csvler(await depo.yedekVerisi()));
    // ignore: avoid_print
    print('K5 başarım (250 reçete, ${zip.length} bayt ZIP): dışa aktarma '
        '${disaAktarma.inMilliseconds} ms, okuma+ön izleme '
        '${onIzleme.inMilliseconds} ms, ekleme ${ekleme.inMilliseconds} ms');
    expect(
        disaAktarma + onIzleme + ekleme, lessThan(const Duration(seconds: 10)));
  });
}
