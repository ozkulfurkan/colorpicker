import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/veri/kimlik.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/core/veri/veritabani.dart';
import 'package:renk_recetesi/features/pigmentler/veri/drift_pigment_deposu.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';

PigmentGirdisi _girdi(String kod, {String ad = 'Titan beyazı'}) =>
    PigmentGirdisi(
      kod: kod,
      ad: ad,
      renkAilesi: RenkAilesi.beyaz,
      tip: PigmentTipi.toz,
    );

void main() {
  late Veritabani db;
  late DateTime simdi;
  late DriftPigmentDeposu depo;

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  setUp(() {
    db = Veritabani(NativeDatabase.memory());
    simdi = DateTime.utc(2026, 12, 6, 9);
    depo = DriftPigmentDeposu(db, saat: () => simdi);
  });

  tearDown(() => db.close());

  test('Ekle: kod normalleşir, UUID ve zamanlar atanır', () async {
    final pigment = await depo.ekle(
      PigmentGirdisi(
        kod: '  p001 ',
        ad: ' Titan beyazı ',
        renkAilesi: RenkAilesi.beyaz,
        tip: PigmentTipi.masterbatch,
        tedarikci: '  ',
        kgFiyati: 125.5,
        isiDayanimiC: 220,
        notlar: 'Deneme notu',
      ),
    );

    expect(pigment.kod, 'P001');
    expect(pigment.ad, 'Titan beyazı');
    expect(pigment.tip, PigmentTipi.masterbatch);
    expect(pigment.tedarikci, isNull);
    expect(pigment.kgFiyati, 125.5);
    expect(pigment.isiDayanimiC, 220);
    expect(pigment.notlar, 'Deneme notu');
    expect(pigment.stokta, isTrue);
    expect(pigment.arsivlendi, isFalse);
    expect(uuidV4Deseni.hasMatch(pigment.id), isTrue);
    expect(pigment.olusturmaZamani, simdi);
    expect(pigment.guncellemeZamani, simdi);
    expect(pigment.olusturmaZamani.isUtc, isTrue);
  });

  test('Aynı kod ikinci kez eklenemez: "p001 " ile "P001" çakışır (B4)',
      () async {
    await depo.ekle(_girdi('P001'));

    await expectLater(
      depo.ekle(_girdi('p001 ', ad: 'Başka')),
      throwsA(
        isA<KodZatenVarHatasi>()
            .having((h) => h.kod, 'kod', 'P001')
            .having((h) => h.mesaj, 'mesaj', contains('P001')),
      ),
    );
    expect(await depo.listele(arsivlilerDahil: true), hasLength(1));
  });

  test('Arşivli kaydın kodu da yeniden kullanılamaz (B4)', () async {
    final pigment = await depo.ekle(_girdi('P001'));
    await depo.arsivle(pigment.id);

    await expectLater(
      depo.ekle(_girdi('P001')),
      throwsA(isA<KodZatenVarHatasi>()),
    );
  });

  test('Boş kod, boş ad ve negatif kg fiyatı reddedilir', () async {
    await expectLater(
      depo.ekle(_girdi('   ')),
      throwsA(isA<GecersizVeriHatasi>()),
    );
    await expectLater(
      depo.ekle(_girdi('P001', ad: ' ')),
      throwsA(isA<GecersizVeriHatasi>()),
    );
    await expectLater(
      depo.ekle(
        PigmentGirdisi(
          kod: 'P002',
          ad: 'Siyah',
          renkAilesi: RenkAilesi.siyah,
          tip: PigmentTipi.toz,
          kgFiyati: -1,
        ),
      ),
      throwsA(isA<GecersizVeriHatasi>()),
    );
    expect(await depo.listele(arsivlilerDahil: true), isEmpty);
  });

  test('Liste koda göre sıralıdır', () async {
    await depo.ekle(_girdi('P003'));
    await depo.ekle(_girdi('P001'));
    await depo.ekle(_girdi('P002'));

    final liste = await depo.listele();
    expect(liste.map((p) => p.kod), ['P001', 'P002', 'P003']);
  });

  test('Arşivle: listede gizlenir, kayıt silinmez; arşivden çıkar geri getirir',
      () async {
    final a = await depo.ekle(_girdi('P001'));
    await depo.ekle(_girdi('P002'));

    await depo.arsivle(a.id);
    expect((await depo.listele()).map((p) => p.kod), ['P002']);
    final hepsi = await depo.listele(arsivlilerDahil: true);
    expect(hepsi, hasLength(2));
    expect(hepsi.firstWhere((p) => p.id == a.id).arsivlendi, isTrue);

    await depo.arsivdenCikar(a.id);
    expect((await depo.listele()).map((p) => p.kod), ['P001', 'P002']);
  });

  test('Stok değiştir kalıcıdır', () async {
    final pigment = await depo.ekle(_girdi('P001'));

    await depo.stokDegistir(pigment.id, stokta: false);
    expect((await depo.getir(pigment.id))!.stokta, isFalse);

    await depo.stokDegistir(pigment.id, stokta: true);
    expect((await depo.getir(pigment.id))!.stokta, isTrue);
  });

  test('Her değişiklikte güncelleme zamanı ilerler, oluşturma zamanı kalır',
      () async {
    final ilk = simdi;
    final pigment = await depo.ekle(_girdi('P001'));

    simdi = simdi.add(const Duration(minutes: 1));
    final guncel = await depo.guncelle(
      pigment.id,
      _girdi('p001', ad: 'Titan beyazı R-960'),
    );
    expect(guncel.ad, 'Titan beyazı R-960');
    expect(guncel.olusturmaZamani, ilk);
    expect(guncel.guncellemeZamani, simdi);

    simdi = simdi.add(const Duration(minutes: 1));
    await depo.stokDegistir(pigment.id, stokta: false);
    expect((await depo.getir(pigment.id))!.guncellemeZamani, simdi);

    simdi = simdi.add(const Duration(minutes: 1));
    await depo.arsivle(pigment.id);
    final arsivli = (await depo.getir(pigment.id))!;
    expect(arsivli.guncellemeZamani, simdi);
    expect(arsivli.olusturmaZamani, ilk);
  });

  test('Güncellemede başka kaydın kodu alınamaz', () async {
    await depo.ekle(_girdi('P001'));
    final b = await depo.ekle(_girdi('P002'));

    await expectLater(
      depo.guncelle(b.id, _girdi(' p001')),
      throwsA(isA<KodZatenVarHatasi>()),
    );
    expect((await depo.getir(b.id))!.kod, 'P002');
  });

  test('Olmayan kayıt için KayitBulunamadiHatasi', () async {
    final kimlik = yeniKimlik();
    await expectLater(
      depo.arsivle(kimlik),
      throwsA(isA<KayitBulunamadiHatasi>()),
    );
    await expectLater(
      depo.stokDegistir(kimlik, stokta: false),
      throwsA(isA<KayitBulunamadiHatasi>()),
    );
    await expectLater(
      depo.guncelle(kimlik, _girdi('P009')),
      throwsA(isA<KayitBulunamadiHatasi>()),
    );
    expect(await depo.getir(kimlik), isNull);
  });

  test('İzle: ekleme sonrası yeni liste yayılır', () async {
    final beklenti = expectLater(
      depo.izle().map((liste) => liste.map((p) => p.kod).toList()),
      emitsThrough(['P001']),
    );
    await depo.ekle(_girdi('P001'));
    await beklenti;
  });
}
