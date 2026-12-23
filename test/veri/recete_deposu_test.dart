// Reçete deposu testleri (K2; KARARLAR v2 şeması, B2, B5, B6, B-205,
// B-206, B-207). İlk grup sözleşmedir: aynı senaryolar Drift deposunda ve
// widget testlerinin sahte deposunda (BellekReceteDeposu) koşar.

import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/veri/kimlik.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/core/veri/veritabani.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme_deposu.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/drift_baz_malzeme_deposu.dart';
import 'package:renk_recetesi/features/pigmentler/veri/drift_pigment_deposu.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment_deposu.dart';
import 'package:renk_recetesi/features/receteler/veri/drift_recete_deposu.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';
import 'package:renk_recetesi/features/receteler/veri/recete_deposu.dart';
import 'package:renk_recetesi/features/receteler/veri/recete_deposu_provider.dart';

import '../yardimcilar/bellek_baz_malzeme_deposu.dart';
import '../yardimcilar/bellek_pigment_deposu.dart';
import '../yardimcilar/bellek_recete_deposu.dart';
import '../yardimcilar/drift_depolari.dart';

/// Bir uygulamanın üç deposu (pigment, baz, reçete) ve saati.
class _Ortam {
  _Ortam(this.pigmentler, this.bazlar, this.receteler, this.db);

  final PigmentDeposu pigmentler;
  final BazMalzemeDeposu bazlar;
  final ReceteDeposu receteler;

  /// Yalnız Drift ortamında.
  final Veritabani? db;
}

DateTime _simdi = DateTime.utc(2026, 12, 6, 9);

ReceteGirdisi _girdi(
  String kod,
  String bazId, {
  List<ReceteKalemGirdisi> kalemler = const [],
  String renkAdi = 'Lacivert',
  RenkAilesi renkAilesi = RenkAilesi.mavi,
  double? numune,
  ReceteDurumu durum = ReceteDurumu.deneme,
  String? musteri,
  DateTime? tarih,
  String? notlar,
}) =>
    ReceteGirdisi(
      kod: kod,
      renkAdi: renkAdi,
      renkAilesi: renkAilesi,
      bazMalzemeId: bazId,
      numuneKalinligiMm: numune,
      durum: durum,
      musteri: musteri,
      tarih: tarih,
      notlar: notlar,
      kalemler: kalemler,
    );

ReceteKalemGirdisi _k(Pigment p, double phr) =>
    ReceteKalemGirdisi(pigmentId: p.id, oranPhr: phr);

Future<Pigment> _pigment(
  PigmentDeposu depo,
  String kod, {
  bool stokta = true,
}) =>
    depo.ekle(
      PigmentGirdisi(
        kod: kod,
        ad: 'Pigment $kod',
        renkAilesi: RenkAilesi.mavi,
        tip: PigmentTipi.toz,
        stokta: stokta,
      ),
    );

Future<BazMalzeme> _baz(BazMalzemeDeposu depo, String kod) => depo.ekle(
      BazMalzemeGirdisi(kod: kod, ad: 'Baz $kod', tip: BazMalzemeTipi.diger),
    );

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  final uygulamalar = <String, _Ortam Function()>{
    'Drift': () {
      final db = Veritabani(NativeDatabase.memory());
      return _Ortam(
        DriftPigmentDeposu(db, saat: () => _simdi),
        DriftBazMalzemeDeposu(db, saat: () => _simdi),
        DriftReceteDeposu(db, saat: () => _simdi),
        db,
      );
    },
    'Bellek': () {
      final pigmentler = BellekPigmentDeposu();
      final bazlar = BellekBazMalzemeDeposu();
      return _Ortam(
        pigmentler,
        bazlar,
        BellekReceteDeposu(
          pigmentler: pigmentler,
          bazlar: bazlar,
          saat: () => _simdi,
        ),
        null,
      );
    },
  };

  uygulamalar.forEach((ad, kur) {
    group('ReceteDeposu sözleşmesi ($ad)', () {
      late _Ortam o;
      late BazMalzeme baz;
      late Pigment mavi;
      late Pigment beyaz;

      setUp(() async {
        _simdi = DateTime.utc(2026, 12, 6, 9);
        o = kur();
        baz = await _baz(o.bazlar, 'BZ');
        mavi = await _pigment(o.pigmentler, 'P001');
        beyaz = await _pigment(o.pigmentler, 'P002');
      });

      tearDown(() async => o.db?.close());

      test('aynı kimlikle yeniden ekle yinelenmez; B-211 çakışma', () async {
        final id = yeniKimlik();
        final d = await o.receteler
            .ekle(_girdi('R001', baz.id, kalemler: [_k(mavi, 1)]), id: id);
        expect(d.recete.id, id);
        expect(
          (await o.receteler.ekle(_girdi('R001', baz.id), id: id)).recete.id,
          id,
        );
        expect(await o.receteler.izle().first, hasLength(1));

        final eskiZaman = d.recete.guncellemeZamani;
        _simdi = _simdi.add(const Duration(seconds: 1));
        await o.receteler.arsivle(id);
        await expectLater(
          o.receteler.guncelle(id, _girdi('R001', baz.id, renkAdi: 'Yeni'),
              beklenen: eskiZaman),
          throwsA(isA<CakismaHatasi>()),
        );
        final guncel = (await o.receteler.getir(id))!;
        expect(guncel.recete.renkAdi, isNot('Yeni'));
        final sonra = await o.receteler.guncelle(
            id, _girdi('R001', baz.id, renkAdi: 'Yeni'),
            beklenen: guncel.recete.guncellemeZamani);
        expect(sonra.recete.renkAdi, 'Yeni');
      });

      test('ekle: alanlar normalleşir, kalemler sırayla döner', () async {
        final d = await o.receteler.ekle(
          _girdi(
            ' r001 ',
            baz.id,
            renkAdi: '  Lacivert  ',
            musteri: '   ',
            notlar: ' not ',
            numune: 3,
            tarih: DateTime.utc(2026, 12, 6, 15, 30),
            kalemler: [_k(mavi, 2.5), _k(beyaz, 0.25)],
          ),
        );
        final r = d.recete;
        expect(r.kod, 'R001');
        expect(r.renkAdi, 'Lacivert');
        expect(r.musteri, isNull);
        expect(r.notlar, 'not');
        expect(r.numuneKalinligiMm, 3);
        expect(r.durum, ReceteDurumu.deneme);
        expect(r.tarih, DateTime.utc(2026, 12, 6));
        expect(r.arsivlendi, isFalse);
        expect(r.anaFotografId, isNull);
        expect(uuidV4Deseni.hasMatch(r.id), isTrue);
        expect(r.olusturmaZamani, _simdi);
        expect(r.guncellemeZamani, _simdi);
        expect(d.bazMalzeme.id, baz.id);
        expect(d.kalemler.map((k) => k.pigment.kod), ['P001', 'P002']);
        expect(d.kalemler.map((k) => k.sira), [0, 1]);
        expect(d.toplamPhr, 2.75);
        expect(d.pigmentSayisi, 2);
        expect(d.yapilabilir, isTrue);

        final tekrar = (await o.receteler.getir(r.id))!;
        expect(tekrar.kalemler.map((k) => k.oranPhr), [2.5, 0.25]);
      });

      test('boş reçete kaydedilir: toplam 0, pigment 0, yapılamaz', () async {
        final d = await o.receteler.ekle(_girdi('R001', baz.id));
        expect(d.kalemler, isEmpty);
        expect(d.toplamPhr, 0);
        expect(d.pigmentSayisi, 0);
        expect(d.yapilabilir, isFalse);
      });

      test('aynı kod (arşivliler dahil) ikinci kez eklenemez', () async {
        final d = await o.receteler.ekle(_girdi('R001', baz.id));
        await o.receteler.arsivle(d.recete.id);
        await expectLater(
          o.receteler.ekle(_girdi(' r001', baz.id)),
          throwsA(isA<KodZatenVarHatasi>()),
        );
      });

      test('aynı pigment iki kez KalemTekrarHatasi, kayıt yapılmaz', () async {
        await expectLater(
          o.receteler.ekle(
            _girdi('R001', baz.id, kalemler: [_k(mavi, 1), _k(mavi, 2)]),
          ),
          throwsA(
            isA<KalemTekrarHatasi>()
                .having((h) => h.pigmentKod, 'pigmentKod', 'P001'),
          ),
        );
        expect(await o.receteler.izle().first, isEmpty);
      });

      test('geçersiz değerler GecersizVeriHatasi', () async {
        final gecersizler = [
          _girdi('', baz.id),
          _girdi('R 1', baz.id),
          _girdi('R1', baz.id, renkAdi: '  '),
          _girdi('R1', baz.id, renkAdi: 'a' * 81),
          _girdi('R1', baz.id, musteri: 'a' * 81),
          _girdi('R1', baz.id, notlar: 'a' * 2001),
          _girdi('R1', baz.id, numune: 0),
          _girdi('R1', baz.id, numune: -1),
          _girdi('R1', baz.id, numune: 50.01),
          _girdi('R1', baz.id, numune: double.nan),
          _girdi('R1', baz.id, numune: double.infinity),
          _girdi('R1', baz.id, kalemler: [_k(mavi, 0)]),
          _girdi('R1', baz.id, kalemler: [_k(mavi, -0.5)]),
          _girdi('R1', baz.id, kalemler: [_k(mavi, 1000.001)]),
          _girdi('R1', baz.id, kalemler: [_k(mavi, double.nan)]),
          _girdi('R1', baz.id, kalemler: [_k(mavi, double.infinity)]),
          _girdi(
            'R1',
            baz.id,
            kalemler: [ReceteKalemGirdisi(pigmentId: 'yok', oranPhr: 1)],
          ),
          _girdi('R1', 'olmayan-baz'),
        ];
        for (final g in gecersizler) {
          await expectLater(
            o.receteler.ekle(g),
            throwsA(isA<GecersizVeriHatasi>()),
            reason: '${g.kod} ${g.renkAdi.length} ${g.numuneKalinligiMm}',
          );
        }
        expect(await o.receteler.izle().first, isEmpty);
      });

      test('sınır değerleri kabul edilir', () async {
        final d = await o.receteler.ekle(
          _girdi(
            'R1',
            baz.id,
            renkAdi: 'a' * 80,
            musteri: 'm' * 80,
            notlar: 'n' * 2000,
            numune: 50,
            kalemler: [_k(mavi, 1000), _k(beyaz, 0.001)],
          ),
        );
        expect(d.kalemler.map((k) => k.oranPhr), [1000, 0.001]);
      });

      test('arşivli pigment yeni kalem olamaz; reçetede zaten varsa kalır',
          () async {
        final d = await o.receteler.ekle(
          _girdi('R001', baz.id, kalemler: [_k(mavi, 1)]),
        );
        await o.pigmentler.arsivle(mavi.id);
        await o.pigmentler.arsivle(beyaz.id);

        await expectLater(
          o.receteler.ekle(_girdi('R002', baz.id, kalemler: [_k(mavi, 1)])),
          throwsA(isA<GecersizVeriHatasi>()),
        );
        await expectLater(
          o.receteler.guncelle(
            d.recete.id,
            _girdi('R001', baz.id, kalemler: [_k(mavi, 1), _k(beyaz, 1)]),
          ),
          throwsA(isA<GecersizVeriHatasi>()),
        );

        final g = await o.receteler.guncelle(
          d.recete.id,
          _girdi('R001', baz.id, kalemler: [_k(mavi, 3)]),
        );
        expect(g.kalemler.single.oranPhr, 3);
        expect(g.kalemler.single.pigment.arsivlendi, isTrue);
        expect(g.yapilabilir, isFalse);
      });

      test('arşivli baz yeni reçetede seçilemez; seçili olan kalabilir',
          () async {
        final d = await o.receteler.ekle(_girdi('R001', baz.id));
        await o.bazlar.arsivle(baz.id);
        await expectLater(
          o.receteler.ekle(_girdi('R002', baz.id)),
          throwsA(isA<GecersizVeriHatasi>()),
        );
        final g = await o.receteler.guncelle(
          d.recete.id,
          _girdi('R001', baz.id, renkAdi: 'Yeni ad'),
        );
        expect(g.recete.renkAdi, 'Yeni ad');

        final diger = await _baz(o.bazlar, 'BZ2');
        await o.bazlar.arsivle(diger.id);
        await expectLater(
          o.receteler.guncelle(d.recete.id, _girdi('R001', diger.id)),
          throwsA(isA<GecersizVeriHatasi>()),
        );
      });

      test('güncelle: kalemler değişir, aynı pigmentin kalem kimliği kalır',
          () async {
        final d = await o.receteler.ekle(
          _girdi('R001', baz.id, kalemler: [_k(mavi, 1), _k(beyaz, 2)]),
        );
        final maviKalemId = d.kalemler.first.id;
        final ucuncu = await _pigment(o.pigmentler, 'P003');
        _simdi = _simdi.add(const Duration(minutes: 5));

        final g = await o.receteler.guncelle(
          d.recete.id,
          _girdi(
            'r001',
            baz.id,
            durum: ReceteDurumu.onayli,
            kalemler: [_k(ucuncu, 0.5), _k(mavi, 1.5)],
          ),
        );
        expect(g.kalemler.map((k) => k.pigment.kod), ['P003', 'P001']);
        expect(g.kalemler.map((k) => k.sira), [0, 1]);
        expect(g.kalemler.map((k) => k.oranPhr), [0.5, 1.5]);
        expect(g.kalemler[1].id, maviKalemId);
        expect(g.recete.durum, ReceteDurumu.onayli);
        expect(g.recete.olusturmaZamani, d.recete.olusturmaZamani);
        expect(g.recete.guncellemeZamani, _simdi);

        final bos = await o.receteler.guncelle(
          d.recete.id,
          _girdi('R001', baz.id),
        );
        expect(bos.kalemler, isEmpty);
      });

      test('güncelle: başka reçetenin kodu alınamaz, kalemler değişmez',
          () async {
        await o.receteler.ekle(_girdi('R001', baz.id));
        final d = await o.receteler.ekle(
          _girdi('R002', baz.id, kalemler: [_k(mavi, 1)]),
        );
        await expectLater(
          o.receteler.guncelle(d.recete.id, _girdi('R001', baz.id)),
          throwsA(isA<KodZatenVarHatasi>()),
        );
        expect((await o.receteler.getir(d.recete.id))!.kalemler, hasLength(1));
      });

      test('olmayan kimlik: getir null, diğerleri KayitBulunamadiHatasi',
          () async {
        await o.receteler.ekle(_girdi('R001', baz.id));
        final yok = yeniKimlik();
        expect(await o.receteler.getir(yok), isNull);
        // B-210 dersi: kod çakışsa da önce kayıt aranır.
        await expectLater(
          o.receteler.guncelle(yok, _girdi('R001', baz.id)),
          throwsA(isA<KayitBulunamadiHatasi>()),
        );
        await expectLater(
          o.receteler.arsivle(yok),
          throwsA(isA<KayitBulunamadiHatasi>()),
        );
        await expectLater(
          o.receteler.arsivdenCikar(yok),
          throwsA(isA<KayitBulunamadiHatasi>()),
        );
      });

      test('izle koda göre sıralı, arşivliler arsivIzle\'de', () async {
        final b = await o.receteler.ekle(_girdi('R002', baz.id));
        await o.receteler.ekle(_girdi('R001', baz.id));
        await o.receteler.ekle(_girdi('A100', baz.id));
        expect(
          (await o.receteler.izle().first).map((d) => d.recete.kod),
          ['A100', 'R001', 'R002'],
        );
        await o.receteler.arsivle(b.recete.id);
        expect(
          (await o.receteler.izle().first).map((d) => d.recete.kod),
          ['A100', 'R001'],
        );
        final arsiv = await o.receteler.arsivIzle().first;
        expect(arsiv.single.recete.kod, 'R002');
        expect(arsiv.single.recete.arsivlendi, isTrue);
        await o.receteler.arsivdenCikar(b.recete.id);
        expect(await o.receteler.arsivIzle().first, isEmpty);
      });

      test('tekIzle: kaydı yayar; stok, arşiv ve güncellemede yeniden yayar',
          () async {
        expect(await o.receteler.tekIzle(yeniKimlik()).first, isNull);
        final d = await o.receteler.ekle(
          _girdi('R001', baz.id, kalemler: [_k(mavi, 1)]),
        );
        final degerler = <ReceteDetayi?>[];
        final abonelik = o.receteler.tekIzle(d.recete.id).listen(degerler.add);
        Future<void> bekle(bool Function(ReceteDetayi? son) kosul) async {
          for (var i = 0; i < 200; i++) {
            if (degerler.isNotEmpty && kosul(degerler.last)) return;
            await Future<void>.delayed(const Duration(milliseconds: 5));
          }
          fail('beklenen değer yayılmadı: ${degerler.length}');
        }

        await bekle((s) => s?.yapilabilir == true);
        await o.pigmentler.stokDegistir(mavi.id, stokta: false);
        await bekle((s) => s?.yapilabilir == false);
        await o.receteler.arsivle(d.recete.id);
        await bekle((s) => s?.recete.arsivlendi == true);
        await o.receteler.arsivdenCikar(d.recete.id);
        await bekle((s) => s?.recete.arsivlendi == false);
        await o.receteler.guncelle(
          d.recete.id,
          _girdi('R001', baz.id, kalemler: [_k(mavi, 1), _k(beyaz, 2)]),
        );
        await bekle((s) => s?.kalemler.length == 2);
        await abonelik.cancel();
      });

      test('yapılabilir: stokta olmayan pigment reçeteyi yapılamaz yapar',
          () async {
        final yok = await _pigment(o.pigmentler, 'P009', stokta: false);
        final d = await o.receteler.ekle(
          _girdi('R001', baz.id, kalemler: [_k(mavi, 1), _k(yok, 1)]),
        );
        expect(d.yapilabilir, isFalse);
        await o.pigmentler.stokDegistir(yok.id, stokta: true);
        expect((await o.receteler.getir(d.recete.id))!.yapilabilir, isTrue);
      });

      test('zamanlar UTC ve milisaniyeye kırpılır (B-207)', () async {
        _simdi = DateTime(2026, 12, 6, 12, 30, 0, 123, 456);
        final d = await o.receteler.ekle(_girdi('R001', baz.id));
        final beklenen = DateTime(2026, 12, 6, 12, 30, 0, 123).toUtc();
        expect(d.recete.olusturmaZamani.isUtc, isTrue);
        expect(d.recete.olusturmaZamani, beklenen);
      });

      test('partili reçete: parti, miktar ve birim saklanır; phr kesin (K6)',
          () async {
        final d = await o.receteler.ekle(
          ReceteGirdisi(
            kod: 'R001',
            renkAdi: 'Lacivert',
            renkAilesi: RenkAilesi.mavi,
            bazMalzemeId: baz.id,
            partiMiktariKg: 350,
            kalemler: [
              ReceteKalemGirdisi.miktarla(
                pigmentId: mavi.id,
                miktar: 1.2,
                birim: MiktarBirimi.kg,
                partiKg: 350,
              ),
              ReceteKalemGirdisi.miktarla(
                pigmentId: beyaz.id,
                miktar: 800,
                birim: MiktarBirimi.mg,
                partiKg: 350,
              ),
            ],
          ),
        );
        expect(d.recete.partiMiktariKg, 350);
        expect(d.kalemler.map((k) => k.girisMiktari), [1.2, 800]);
        expect(
          d.kalemler.map((k) => k.girisBirimi),
          [MiktarBirimi.kg, MiktarBirimi.mg],
        );
        expect(d.kalemler.first.oranPhr, closeTo(0.342857142857, 1e-12));
        expect(d.kalemler.last.oranPhr, closeTo(0.000228571428571, 1e-15));

        // Parti kaldırılınca miktarlar da kalkar (phr ile reçete).
        final g = await o.receteler.guncelle(
          d.recete.id,
          _girdi('R001', baz.id, kalemler: [_k(mavi, 0.343)]),
        );
        expect(g.recete.partiMiktariKg, isNull);
        expect(g.kalemler.single.girisMiktari, isNull);
        expect(g.kalemler.single.girisBirimi, isNull);
        expect(g.kalemler.single.oranPhr, 0.343);
      });

      test('miktar tutarsızlığı MiktarTutarsizHatasi, kayıt yapılmaz (K6)',
          () async {
        ReceteGirdisi partili(List<ReceteKalemGirdisi> kalemler,
                {double? parti = 350}) =>
            ReceteGirdisi(
              kod: 'R001',
              renkAdi: 'Lacivert',
              renkAilesi: RenkAilesi.mavi,
              bazMalzemeId: baz.id,
              partiMiktariKg: parti,
              kalemler: kalemler,
            );
        final hatalilar = <String, ReceteGirdisi>{
          'partili, miktarsız kalem': partili([_k(mavi, 1)]),
          'partisiz, miktarlı kalem': partili(
            [
              ReceteKalemGirdisi(
                pigmentId: mavi.id,
                oranPhr: 1,
                girisMiktari: 3.5,
                girisBirimi: MiktarBirimi.kg,
              ),
            ],
            parti: null,
          ),
          'phr miktarla uyuşmuyor': partili([
            ReceteKalemGirdisi(
              pigmentId: mavi.id,
              oranPhr: 1.000001,
              girisMiktari: 3.5,
              girisBirimi: MiktarBirimi.kg,
            ),
          ]),
          'birimsiz miktar': partili([
            ReceteKalemGirdisi(
              pigmentId: mavi.id,
              oranPhr: 1,
              girisMiktari: 3.5,
            ),
          ]),
        };
        for (final MapEntry(key: ad, value: girdi) in hatalilar.entries) {
          await expectLater(
            o.receteler.ekle(girdi),
            throwsA(isA<MiktarTutarsizHatasi>()),
            reason: ad,
          );
        }
        // Göreli fark 1e-9'dan küçükse kabul edilir.
        await o.receteler.ekle(
          partili([
            ReceteKalemGirdisi(
              pigmentId: mavi.id,
              oranPhr: 1 * (1 + 1e-12),
              girisMiktari: 3.5,
              girisBirimi: MiktarBirimi.kg,
            ),
          ]),
        );
        expect((await o.receteler.izle().first).length, 1);
      });

      test('parti sınırları: 0, 10000 üstü ve 3 ondalıktan fazlası reddedilir',
          () async {
        for (final parti in [0.0, -1.0, 10000.001, 1.2345, double.nan]) {
          await expectLater(
            o.receteler.ekle(
              ReceteGirdisi(
                kod: 'R001',
                renkAdi: 'Lacivert',
                renkAilesi: RenkAilesi.mavi,
                bazMalzemeId: baz.id,
                partiMiktariKg: parti,
              ),
            ),
            throwsA(isA<GecersizVeriHatasi>()),
            reason: '$parti',
          );
        }
        final d = await o.receteler.ekle(
          ReceteGirdisi(
            kod: 'R001',
            renkAdi: 'Lacivert',
            renkAilesi: RenkAilesi.mavi,
            bazMalzemeId: baz.id,
            partiMiktariKg: 10000,
            kalemler: [
              ReceteKalemGirdisi.miktarla(
                pigmentId: mavi.id,
                miktar: 100000,
                birim: MiktarBirimi.kg,
                partiKg: 10000,
              ),
            ],
          ),
        );
        expect(d.kalemler.single.oranPhr, 1000);
      });

      test('sil metodu yok (B5)', () {
        expect(
          () => (o.receteler as dynamic).sil('x'),
          throwsNoSuchMethodError,
        );
      });
    });
  });

  group('DriftReceteDeposu (veritabanı düzeyi)', () {
    late Veritabani db;
    late DriftPigmentDeposu pigmentler;
    late DriftBazMalzemeDeposu bazlar;
    late DriftReceteDeposu receteler;
    late BazMalzeme baz;
    late Pigment mavi;

    setUp(() async {
      _simdi = DateTime.utc(2026, 12, 6, 9);
      db = Veritabani(NativeDatabase.memory());
      pigmentler = DriftPigmentDeposu(db, saat: () => _simdi);
      bazlar = DriftBazMalzemeDeposu(db, saat: () => _simdi);
      receteler = DriftReceteDeposu(db, saat: () => _simdi);
      baz = await _baz(bazlar, 'BZ');
      mavi = await _pigment(pigmentler, 'P001');
    });

    tearDown(() => db.close());

    Future<int> sayi(String tablo) async =>
        (await db.customSelect('SELECT COUNT(*) AS n FROM $tablo').getSingle())
            .read<int>('n');

    Future<void> hamKalem(String receteId, String pigmentId, double phr) =>
        db.customStatement(
          'INSERT INTO recete_kalem (id, recete_id, pigment_id, oran_phr, '
          'sira, olusturma_zamani, guncelleme_zamani) '
          'VALUES (?, ?, ?, ?, 0, ?, ?)',
          [
            yeniKimlik(),
            receteId,
            pigmentId,
            phr,
            '2026-12-06T09:00:00.000Z',
            '2026-12-06T09:00:00.000Z',
          ],
        );

    test('Varsayılan durum "deneme" veritabanında da var', () async {
      await db.customStatement(
        'INSERT INTO recete (id, kod, renk_adi, renk_ailesi, baz_malzeme_id, '
        'olusturma_zamani, guncelleme_zamani) VALUES (?, ?, ?, ?, ?, ?, ?)',
        [
          yeniKimlik(),
          'R001',
          'Lacivert',
          'mavi',
          baz.id,
          '2026-12-06T09:00:00.000Z',
          '2026-12-06T09:00:00.000Z',
        ],
      );
      final satir =
          await db.customSelect('SELECT durum FROM recete').getSingle();
      expect(satir.read<String>('durum'), 'deneme');
    });

    test('CHECK: oran_phr 0 ve negatif veritabanında reddedilir (B6)',
        () async {
      final d = await receteler.ekle(_girdi('R001', baz.id));
      for (final phr in [0.0, -1.0]) {
        await expectLater(
          hamKalem(d.recete.id, mavi.id, phr),
          throwsA(anything),
        );
      }
      expect(await sayi('recete_kalem'), 0);
    });

    test('CHECK: listede olmayan durum ve renk ailesi reddedilir (B-206)',
        () async {
      Future<void> ekle(String aile, String durum) => db.customStatement(
            'INSERT INTO recete (id, kod, renk_adi, renk_ailesi, '
            'baz_malzeme_id, durum, olusturma_zamani, guncelleme_zamani) '
            'VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
            [
              yeniKimlik(),
              'R${aile.length}${durum.length}',
              'X',
              aile,
              baz.id,
              durum,
              '2026-12-06T09:00:00.000Z',
              '2026-12-06T09:00:00.000Z',
            ],
          );
      await expectLater(ekle('mavi', 'taslak'), throwsA(anything));
      await expectLater(ekle('lacivert', 'deneme'), throwsA(anything));
      expect(await sayi('recete'), 0);
    });

    test('CHECK listeleri enum adlarıyla birebir (yeni değer göç ister)',
        () async {
      var i = 0;
      for (final aile in RenkAilesi.values) {
        for (final durum in ReceteDurumu.values) {
          final d = await receteler.ekle(
            _girdi('R${i++}', baz.id, renkAilesi: aile, durum: durum),
          );
          final geri = (await receteler.getir(d.recete.id))!.recete;
          expect(geri.renkAilesi, aile);
          expect(geri.durum, durum);
        }
      }
      // Şema dökümündeki CHECK metni de aynı listeyi taşır.
      final sema =
          File('drift_schemas/drift_schema_v2.json').readAsStringSync();
      for (final ad in [
        for (final a in RenkAilesi.values) a.name,
        for (final d in ReceteDurumu.values) d.name,
      ]) {
        expect(sema, contains("'$ad'"), reason: ad);
      }
    });

    test('UNIQUE(recete_id, pigment_id) KalemTekrar, kod değil (B-205)',
        () async {
      final d = await receteler.ekle(
        _girdi('R001', baz.id, kalemler: [_k(mavi, 1)]),
      );
      Object? hata;
      try {
        await hamKalem(d.recete.id, mavi.id, 2);
      } catch (h) {
        hata = h;
      }
      expect(hata, isNotNull);
      expect(
        benzersizlikSutunlari(hata!),
        {'recete_kalem.recete_id', 'recete_kalem.pigment_id'},
      );
      expect(benzersizlikIhlaliMi(hata, sutun: 'recete.kod'), isFalse);
      expect(
        benzersizlikIhlaliMi(hata, sutun: 'recete_kalem.pigment_id'),
        isTrue,
      );
      await expectLater(
        benzersizKodIle(
            'recete', 'R001', () => hamKalem(d.recete.id, mavi.id, 3)),
        throwsA(isNot(isA<KodZatenVarHatasi>())),
      );
    });

    test('Benzersizlik: kod çakışması tablo.sütun ile ayırt edilir (B-205)',
        () async {
      await receteler.ekle(_girdi('R001', baz.id));
      Object? hata;
      try {
        await db.customStatement(
          'INSERT INTO recete (id, kod, renk_adi, renk_ailesi, '
          'baz_malzeme_id, olusturma_zamani, guncelleme_zamani) '
          "VALUES ('x', 'R001', 'X', 'mavi', ?, 'a', 'a')",
          [baz.id],
        );
      } catch (h) {
        hata = h;
      }
      expect(benzersizlikSutunlari(hata!), {'recete.kod'});
      expect(benzersizlikIhlaliMi(hata, sutun: 'recete.kod'), isTrue);
      expect(benzersizlikIhlaliMi(hata, sutun: 'pigment.kod'), isFalse);
      expect(benzersizlikIhlaliMi(StateError('başka')), isFalse);
    });

    test(
        'Yabancı anahtar: kalemli pigment, reçeteli baz silinemez '
        '(ON DELETE RESTRICT)', () async {
      final d = await receteler.ekle(
        _girdi('R001', baz.id, kalemler: [_k(mavi, 1)]),
      );
      await expectLater(
        db.customStatement('DELETE FROM pigment WHERE id = ?', [mavi.id]),
        throwsA(anything),
      );
      await expectLater(
        db.customStatement('DELETE FROM baz_malzeme WHERE id = ?', [baz.id]),
        throwsA(anything),
      );
      await expectLater(
        db.customStatement('DELETE FROM recete WHERE id = ?', [d.recete.id]),
        throwsA(anything),
      );
      await expectLater(
        hamKalem(d.recete.id, 'olmayan-pigment', 1),
        throwsA(anything),
      );
      expect(await sayi('recete'), 1);
    });

    test('Başarısız kayıt yarım reçete bırakmaz (tek işlem)', () async {
      // Kalem eklenirken veritabanı hatası: reçete satırı da geri alınır.
      final ikinci = await _pigment(pigmentler, 'P002');
      await db.customStatement(
        'CREATE TRIGGER kalem_hatasi BEFORE INSERT ON recete_kalem '
        "WHEN NEW.oran_phr = 7 BEGIN SELECT RAISE(ABORT, 'test'); END",
      );
      await expectLater(
        receteler.ekle(
          _girdi('R001', baz.id, kalemler: [_k(mavi, 1), _k(ikinci, 7)]),
        ),
        throwsA(anything),
      );
      expect(await sayi('recete'), 0);
      expect(await sayi('recete_kalem'), 0);

      final d = await receteler.ekle(
        _girdi('R001', baz.id, kalemler: [_k(mavi, 1)]),
      );
      await expectLater(
        receteler.guncelle(
          d.recete.id,
          _girdi('R001', baz.id, renkAdi: 'Yeni', kalemler: [_k(ikinci, 7)]),
        ),
        throwsA(anything),
      );
      final son = (await receteler.getir(d.recete.id))!;
      expect(son.recete.renkAdi, 'Lacivert');
      expect(son.kalemler.single.pigment.id, mavi.id);
    });

    test('Değişmeyen kalemin zamanı değişmez, değişeninki ilerler', () async {
      final ikinci = await _pigment(pigmentler, 'P002');
      final d = await receteler.ekle(
        _girdi('R001', baz.id, kalemler: [_k(mavi, 1), _k(ikinci, 2)]),
      );
      _simdi = _simdi.add(const Duration(hours: 1));
      await receteler.guncelle(
        d.recete.id,
        _girdi('R001', baz.id, kalemler: [_k(mavi, 1), _k(ikinci, 5)]),
      );
      final satirlar = await db
          .customSelect(
            'SELECT oran_phr, guncelleme_zamani AS g FROM recete_kalem '
            'ORDER BY sira',
          )
          .get();
      expect(satirlar.map((s) => s.read<String>('g')), [
        '2026-12-06T09:00:00.000Z',
        '2026-12-06T10:00:00.000Z',
      ]);
    });

    test('izle: pigment stoğu değişince liste yeniden yayılır', () async {
      final d = await receteler.ekle(
        _girdi('R001', baz.id, kalemler: [_k(mavi, 1)]),
      );
      final akis = receteler.izle();
      final beklenen = expectLater(
        akis.map((l) => l.single.yapilabilir),
        emitsInOrder([true, false]),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await pigmentler.stokDegistir(mavi.id, stokta: false);
      await beklenen;
      expect((await receteler.getir(d.recete.id))!.yapilabilir, isFalse);
    });

    group('Foto / cihaz ayrımı (B2)', () {
      test('recete tablosunda foto_* sütunu yok; cihaz_* sütunları var',
          () async {
        final bilgi = await db.customSelect('PRAGMA table_info(recete)').get();
        final adlar = bilgi.map((s) => s.read<String>('name')).toSet();
        expect(adlar.where((a) => a.startsWith('foto_')), isEmpty);
        expect(adlar.containsAll(['cihaz_l', 'cihaz_a', 'cihaz_b']), isTrue);
        final kalem =
            await db.customSelect('PRAGMA table_info(recete_kalem)').get();
        for (final s in kalem) {
          final ad = s.read<String>('name');
          expect(ad.startsWith('foto_') || ad.startsWith('cihaz_'), isFalse);
        }
      });

      test(
          'Depo cihaz_l/a/b alanlarına yazmaz: eklemede boş, güncellemede '
          've arşivde dokunulmaz', () async {
        final d = await receteler.ekle(
          _girdi('R001', baz.id, kalemler: [_k(mavi, 1)]),
        );
        Future<List<Object?>> cihaz() async {
          final s = await db
              .customSelect('SELECT cihaz_l, cihaz_a, cihaz_b, '
                  'ana_fotograf_id FROM recete')
              .getSingle();
          return [
            s.data['cihaz_l'],
            s.data['cihaz_a'],
            s.data['cihaz_b'],
            s.data['ana_fotograf_id'],
          ];
        }

        expect(await cihaz(), [null, null, null, null]);
        // Faz 1'deki ölçümü taklit eder; depo bunları ezmemeli.
        await db.customStatement(
          "UPDATE recete SET cihaz_l = 50.5, cihaz_a = -3.25, cihaz_b = 12, "
          "ana_fotograf_id = 'f1'",
        );
        await receteler.guncelle(
          d.recete.id,
          _girdi('R001', baz.id, renkAdi: 'Yeni', kalemler: [_k(mavi, 2)]),
        );
        await receteler.arsivle(d.recete.id);
        await receteler.arsivdenCikar(d.recete.id);
        expect(await cihaz(), [50.5, -3.25, 12.0, 'f1']);
      });

      test('lib/ içinde cihaz_* alanlarına yalnız şema tanımı başvurur', () {
        final desen = RegExp(r'cihaz[LAB]\b|cihaz_[lab]\b');
        final izinli = {
          'lib/core/veri/veritabani.dart',
          'lib/core/veri/veritabani.g.dart',
        };
        final ihlaller = <String>[];
        for (final dosya in Directory('lib')
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.dart'))) {
          final yol = dosya.path.replaceAll(r'\', '/');
          if (izinli.contains(yol)) continue;
          if (desen.hasMatch(dosya.readAsStringSync())) ihlaller.add(yol);
        }
        expect(ihlaller, isEmpty);
      });
    });

    test('Sağlayıcı Drift deposunu verir, aynı veritabanını kullanır',
        () async {
      final kapsayici = ProviderContainer(
        overrides: driftDepoOverrides(db),
      );
      addTearDown(kapsayici.dispose);
      final depo = kapsayici.read(receteDeposuProvider);
      expect(depo, isA<DriftReceteDeposu>());
      await depo.ekle(_girdi('R001', baz.id));
      expect(await receteler.izle().first, hasLength(1));
    });
  });
}
