// Fotoğraf deposu testleri (K3; KARARLAR B2, B5, B12, B13, K3 şema v3).
// İlk grup sözleşmedir: aynı senaryolar Drift deposunda ve widget
// testlerinin sahte deposunda (BellekFotografDeposu) koşar.

import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'package:renk_recetesi/core/foto/fotograf_hazirlama.dart';
import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/core/veri/kimlik.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/core/veri/veritabani.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/drift_baz_malzeme_deposu.dart';
import 'package:renk_recetesi/features/fotograflar/veri/drift_fotograf_deposu.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf_deposu.dart';
import 'package:renk_recetesi/features/receteler/veri/drift_recete_deposu.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';
import 'package:renk_recetesi/features/receteler/veri/recete_deposu.dart';

import '../yardimcilar/bellek_baz_malzeme_deposu.dart';
import '../yardimcilar/bellek_fotograf_deposu.dart';
import '../yardimcilar/bellek_pigment_deposu.dart';
import '../yardimcilar/bellek_recete_deposu.dart';

final DateTime _simdi = DateTime.utc(2026, 12, 6, 9);

/// Gerçek (üretilmiş) JPEG'ler: depo meta verisiz, SOF boyutu bildirilenle
/// aynı JPEG ister (G-402). Boyut geçersizse 16 × 16 JPEG verilir (ret
/// nedeni boyut denetimi olur).
final Map<(int, int), Uint8List> _jpegler = {};
Uint8List _gercekJpeg(int w, int h) {
  final gecerli = w > 0 && h > 0 && w <= 1600 && h <= 1600;
  final (gw, gh) = gecerli ? (w, h) : (16, 16);
  return _jpegler.putIfAbsent(
      (gw, gh), () => img.encodeJpg(img.Image(width: gw, height: gh)));
}

final Uint8List _jpeg = _gercekJpeg(1600, 1200);

HazirFotograf _dosya({
  Uint8List? bayt,
  int genislik = 1600,
  int yukseklik = 1200,
  DateTime? cekim,
}) =>
    HazirFotograf(
      bayt: bayt ?? _gercekJpeg(genislik, yukseklik),
      genislik: genislik,
      yukseklik: yukseklik,
      cekimTarihi: cekim ?? DateTime.utc(2026, 12, 1, 10),
      cekimTarihiExiften: true,
    );

const _referansli = ReferansliDuzeltme(
  beyaz: ReferansNoktasi(x: 0.1, y: 0.2, rgb: Srgb(0.9, 0.91, 0.92)),
  gri: ReferansNoktasi(x: 0.15, y: 0.2, rgb: Srgb(0.45, 0.46, 0.47)),
);

FotografGirdisi _girdi(
  String receteId, {
  HazirFotograf? dosya,
  NumuneBolgesi bolge =
      const NumuneBolgesi(x: 0.4, y: 0.4, gen: 0.2, yuk: 0.25),
  DuzeltmeBilgisi duzeltme = const Duzeltmesiz(),
  Srgb ham = const Srgb(0.2, 0.3, 0.6),
  Lab lab = const Lab(42.1, 3.2, -28),
  bool anaYap = false,
}) =>
    FotografGirdisi(
      receteId: receteId,
      dosya: dosya ?? _dosya(),
      bolge: bolge,
      duzeltme: duzeltme,
      hamOrtalama: ham,
      fotoLab: lab,
      anaYap: anaYap,
    );

class _Ortam {
  _Ortam(this.receteler, this.fotograflar, this.db, this.bazId);

  final ReceteDeposu receteler;
  final FotografDeposu fotograflar;
  final Veritabani? db;

  /// Reçeteler için kullanılabilir bir baz malzeme kimliği.
  final Future<String> Function() bazId;
}

Future<String> _recete(ReceteDeposu depo, String kod,
    {required String bazId}) async {
  final r = await depo.ekle(ReceteGirdisi(
    kod: kod,
    renkAdi: 'Lacivert',
    renkAilesi: RenkAilesi.mavi,
    bazMalzemeId: bazId,
    durum: ReceteDurumu.deneme,
    kalemler: const [],
  ));
  return r.recete.id;
}

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  final uygulamalar = <String, _Ortam Function()>{
    'Drift': () {
      final db = Veritabani(NativeDatabase.memory());
      return _Ortam(
        DriftReceteDeposu(db, saat: () => _simdi),
        DriftFotografDeposu(db, saat: () => _simdi),
        db,
        () async => (await DriftBazMalzemeDeposu(db).listele()).first.id,
      );
    },
    'Bellek': () {
      final pigmentler = BellekPigmentDeposu();
      final bazlar = BellekBazMalzemeDeposu();
      final receteler = BellekReceteDeposu(
        pigmentler: pigmentler,
        bazlar: bazlar,
        saat: () => _simdi,
      );
      return _Ortam(
        receteler,
        BellekFotografDeposu(receteler: receteler, saat: () => _simdi),
        null,
        () async => (await bazlar.ekle(BazMalzemeGirdisi(
          kod: 'TPR',
          ad: 'TPR',
          tip: BazMalzemeTipi.tpr,
        )))
            .id,
      );
    },
  };

  uygulamalar.forEach((ad, kur) {
    group('FotografDeposu sözleşmesi ($ad)', () {
      late _Ortam o;
      late FotografDeposu depo;
      late String r1;
      late String r2;

      setUp(() async {
        o = kur();
        depo = o.fotograflar;
        final bazId = await o.bazId();
        r1 = await _recete(o.receteler, 'R001', bazId: bazId);
        r2 = await _recete(o.receteler, 'R002', bazId: bazId);
      });

      tearDown(() async => o.db?.close());

      test('ekle: ilk fotoğraf kendiliğinden ana, değerler aynen döner',
          () async {
        final f = await depo.ekle(_girdi(r1, duzeltme: _referansli));
        expect(uuidV4Deseni.hasMatch(f.id), isTrue);
        expect(f.receteId, r1);
        expect(f.ana, isTrue);
        expect(f.arsivlendi, isFalse);
        expect(f.cekimTarihi, DateTime.utc(2026, 12, 1, 10));
        expect(f.cekimTarihi.isUtc, isTrue);
        expect(
            f.bolge, const NumuneBolgesi(x: 0.4, y: 0.4, gen: 0.2, yuk: 0.25));
        expect(f.duzeltme, _referansli);
        expect(f.duzeltmesiz, isFalse);
        expect(f.hamOrtalama, const Srgb(0.2, 0.3, 0.6));
        expect(f.fotoLab, const Lab(42.1, 3.2, -28));
        expect(f.olusturmaZamani, _simdi);
        expect(await depo.baytGetir(f.id), _jpeg);
        if (o.db != null) {
          final r = await o.receteler.getir(r1);
          expect(r!.recete.anaFotografId, f.id);
        }
      });

      test(
          'anaFotoLablariniIzle: reçete → ana fotoğrafın Foto L*a*b*; '
          'ana değişince güncellenir', () async {
        expect(await depo.anaFotoLablariniIzle().first, isEmpty);
        await depo.ekle(_girdi(r1, lab: const Lab(40, 1, -20)));
        final f2 = await depo.ekle(_girdi(r1, lab: const Lab(60, -5, 10)));
        await depo.ekle(_girdi(r2, lab: const Lab(30, 2, 3)));
        expect(await depo.anaFotoLablariniIzle().first, {
          r1: const Lab(40, 1, -20),
          r2: const Lab(30, 2, 3),
        });
        await depo.anaYap(f2.id);
        expect(
          (await depo.anaFotoLablariniIzle().first)[r1],
          const Lab(60, -5, 10),
        );
      });

      test(
          'anaFotolariIzle: reçete → ana fotoğraf kimliği, Foto L*a*b* ve '
          'düzeltme; ana değişince güncellenir', () async {
        expect(await depo.anaFotolariIzle().first, isEmpty);
        final f1 = await depo.ekle(_girdi(r1, lab: const Lab(40, 1, -20)));
        final f2 = await depo.ekle(
            _girdi(r1, lab: const Lab(60, -5, 10), duzeltme: _referansli));
        final f3 = await depo.ekle(_girdi(r2, lab: const Lab(30, 2, 3)));
        expect(await depo.anaFotolariIzle().first, {
          r1: AnaFotoOzeti(
              fotografId: f1.id,
              fotoLab: const Lab(40, 1, -20),
              duzeltme: const Duzeltmesiz()),
          r2: AnaFotoOzeti(
              fotografId: f3.id,
              fotoLab: const Lab(30, 2, 3),
              duzeltme: const Duzeltmesiz()),
        });
        await depo.anaYap(f2.id);
        expect(
          (await depo.anaFotolariIzle().first)[r1],
          AnaFotoOzeti(
              fotografId: f2.id,
              fotoLab: const Lab(60, -5, 10),
              duzeltme: _referansli),
        );
      });

      test('ikinci fotoğraf ana olmaz; anaYap ile ana olur', () async {
        final f1 = await depo.ekle(_girdi(r1));
        final f2 = await depo.ekle(_girdi(r1));
        expect(f2.ana, isFalse);
        final f3 = await depo.ekle(_girdi(r1, anaYap: true));
        expect(f3.ana, isTrue);
        final liste = await depo.receteFotograflariniIzle(r1).first;
        expect(liste.where((f) => f.ana).map((f) => f.id), [f3.id]);
        expect(liste.first.id, f3.id);
        expect(liste.map((f) => f.id).toSet(), {f1.id, f2.id, f3.id});
      });

      test(
          'liste: ana ilk, sonra çekim tarihi yeniden eskiye; '
          'başka reçete ve arşivli görünmez', () async {
        final eski = await depo
            .ekle(_girdi(r1, dosya: _dosya(cekim: DateTime.utc(2025, 1, 1))));
        final yeni = await depo
            .ekle(_girdi(r1, dosya: _dosya(cekim: DateTime.utc(2026, 6, 1))));
        final orta = await depo
            .ekle(_girdi(r1, dosya: _dosya(cekim: DateTime.utc(2026, 1, 1))));
        await depo.ekle(_girdi(r2));
        expect(
          (await depo.receteFotograflariniIzle(r1).first).map((f) => f.id),
          [eski.id, yeni.id, orta.id],
        );
        await depo.arsivle(orta.id);
        expect(
          (await depo.receteFotograflariniIzle(r1).first).map((f) => f.id),
          [eski.id, yeni.id],
        );
        expect(await depo.receteFotograflariniIzle('yok').first, isEmpty);
      });

      test('izleme: ekleme, ana değişimi ve arşiv yeni liste yayar', () async {
        final yayinlar = <List<String>>[];
        final abonelik = depo.receteFotograflariniIzle(r1).listen((l) =>
            yayinlar.add([
              for (final f in l) '${f.ana ? '*' : ''}${f.cekimTarihi.year}'
            ]));
        addTearDown(abonelik.cancel);
        await pumpEventQueue();
        final a = await depo
            .ekle(_girdi(r1, dosya: _dosya(cekim: DateTime.utc(2024))));
        await pumpEventQueue();
        final b = await depo
            .ekle(_girdi(r1, dosya: _dosya(cekim: DateTime.utc(2025))));
        await pumpEventQueue();
        await depo.anaYap(b.id);
        await pumpEventQueue();
        await depo.arsivle(a.id);
        await pumpEventQueue();
        expect(yayinlar, [
          <String>[],
          ['*2024'],
          ['*2024', '2025'],
          ['*2025', '2024'],
          ['*2025'],
        ]);
      });

      test('tekIzle: arşivli fotoğrafı da verir; yoksa null', () async {
        await depo.ekle(_girdi(r1));
        final f = await depo.ekle(_girdi(r1));
        await depo.arsivle(f.id);
        final tek = await depo.tekIzle(f.id).first;
        expect(tek!.arsivlendi, isTrue);
        expect(tek.ana, isFalse);
        expect(await depo.tekIzle('yok').first, isNull);
        expect(await depo.baytGetir('yok'), isNull);
      });

      test('ana fotoğraf arşivlenemez; ana olmayan arşivlenir ve geri alınır',
          () async {
        final ana = await depo.ekle(_girdi(r1));
        final diger = await depo.ekle(_girdi(r1));
        await expectLater(
          depo.arsivle(ana.id),
          throwsA(isA<AnaFotografArsivlenemezHatasi>()),
        );
        await depo.arsivle(diger.id);
        expect((await depo.tekIzle(diger.id).first)!.arsivlendi, isTrue);
        await depo.arsivdenCikar(diger.id);
        expect((await depo.tekIzle(diger.id).first)!.arsivlendi, isFalse);
        // Ana başka fotoğrafa geçince eskisi arşivlenebilir.
        await depo.anaYap(diger.id);
        await depo.arsivle(ana.id);
        final liste = await depo.receteFotograflariniIzle(r1).first;
        expect(liste.map((f) => f.id), [diger.id]);
        expect(liste.single.ana, isTrue);
      });

      test('arşivli fotoğraf ana yapılamaz; zaten ana ise değişiklik yok',
          () async {
        final ana = await depo.ekle(_girdi(r1));
        final diger = await depo.ekle(_girdi(r1));
        await depo.arsivle(diger.id);
        await expectLater(
          depo.anaYap(diger.id),
          throwsA(isA<ArsivliFotografHatasi>()),
        );
        await depo.anaYap(ana.id);
        expect((await depo.tekIzle(ana.id).first)!.ana, isTrue);
      });

      test('bilinmeyen fotoğraf: anaYap / arsivle / arsivdenCikar hata',
          () async {
        for (final islem in [
          depo.anaYap,
          depo.arsivle,
          depo.arsivdenCikar,
        ]) {
          await expectLater(
            islem('yok'),
            throwsA(isA<KayitBulunamadiHatasi>()),
          );
        }
      });

      test('bilinmeyen reçeteye eklenmez; arşivli reçeteye eklenir', () async {
        await expectLater(
          depo.ekle(_girdi('yok')),
          throwsA(isA<KayitBulunamadiHatasi>()),
        );
        await o.receteler.arsivle(r2);
        final f = await depo.ekle(_girdi(r2));
        expect(f.ana, isTrue);
      });

      test('her reçetenin ana fotoğrafı ayrıdır', () async {
        final a = await depo.ekle(_girdi(r1));
        final b = await depo.ekle(_girdi(r2));
        expect(a.ana, isTrue);
        expect(b.ana, isTrue);
        await depo.ekle(_girdi(r2, anaYap: true));
        expect((await depo.tekIzle(a.id).first)!.ana, isTrue);
        expect((await depo.tekIzle(b.id).first)!.ana, isFalse);
      });

      group('girdi denetimi (GecersizVeriHatasi, hiçbir şey yazılmaz)', () {
        final gecersizler = <String, FotografGirdisi Function(String)>{
          'bölge dışarı taşıyor': (r) => _girdi(r,
              bolge: const NumuneBolgesi(x: 0.9, y: 0.1, gen: 0.2, yuk: 0.1)),
          'bölge boyutu 0': (r) => _girdi(r,
              bolge: const NumuneBolgesi(x: 0.1, y: 0.1, gen: 0, yuk: 0.1)),
          'bölge negatif': (r) => _girdi(r,
              bolge: const NumuneBolgesi(x: -0.1, y: 0.1, gen: 0.1, yuk: 0.1)),
          'bölge NaN': (r) => _girdi(r,
              bolge: const NumuneBolgesi(
                  x: double.nan, y: 0.1, gen: 0.1, yuk: 0.1)),
          'L* 100 üstü': (r) => _girdi(r, lab: const Lab(100.01, 0, 0)),
          'a* −128 altı': (r) => _girdi(r, lab: const Lab(50, -128.5, 0)),
          'b* 127 üstü': (r) => _girdi(r, lab: const Lab(50, 0, 127.5)),
          'L* sonsuz': (r) => _girdi(r, lab: const Lab(double.infinity, 0, 0)),
          'ham renk 1 üstü': (r) => _girdi(r, ham: const Srgb(1.2, 0, 0)),
          'referans noktası dışarıda': (r) => _girdi(r,
              duzeltme: const ReferansliDuzeltme(
                beyaz:
                    ReferansNoktasi(x: 1.5, y: 0.2, rgb: Srgb(0.9, 0.9, 0.9)),
                gri: ReferansNoktasi(x: 0.1, y: 0.2, rgb: Srgb(0.4, 0.4, 0.4)),
              )),
          'referans rengi negatif': (r) => _girdi(r,
              duzeltme: const ReferansliDuzeltme(
                beyaz:
                    ReferansNoktasi(x: 0.5, y: 0.2, rgb: Srgb(0.9, 0.9, 0.9)),
                gri: ReferansNoktasi(x: 0.1, y: 0.2, rgb: Srgb(-0.1, 0.4, 0.4)),
              )),
          'zemin noktası dışarıda': (r) => _girdi(r,
              duzeltme: const ZeminDuzeltmesi(
                tur: ZeminTuru.gri,
                zemin:
                    ReferansNoktasi(x: 0.5, y: -0.1, rgb: Srgb(0.4, 0.4, 0.4)),
              )),
          'bayt boş': (r) => _girdi(r, dosya: _dosya(bayt: Uint8List(0))),
          'JPEG değil': (r) => _girdi(r,
              dosya: _dosya(bayt: Uint8List.fromList([0x89, 0x50, 0x4E]))),
          'bayt 5 MB üstü': (r) => _girdi(r,
              dosya: _dosya(
                  bayt: Uint8List(FotografSinirlari.kayitBaytEnCok + 1)
                    ..setAll(0, [0xFF, 0xD8, 0xFF]))),
          'genişlik 1600 üstü': (r) => _girdi(r, dosya: _dosya(genislik: 1601)),
          'yükseklik 0': (r) => _girdi(r, dosya: _dosya(yukseklik: 0)),
          'çekim tarihi gelecekte': (r) => _girdi(r,
              dosya: _dosya(cekim: _simdi.add(const Duration(days: 2)))),
          'çekim tarihi 1990 öncesi': (r) =>
              _girdi(r, dosya: _dosya(cekim: DateTime.utc(1989, 12, 31))),
        };
        gecersizler.forEach((neden, girdi) {
          test(neden, () async {
            await expectLater(
              depo.ekle(girdi(r1)),
              throwsA(isA<GecersizVeriHatasi>()),
            );
            expect(await depo.receteFotograflariniIzle(r1).first, isEmpty);
          });
        });

        test('sınır değerler kabul edilir', () async {
          final f = await depo.ekle(_girdi(
            r1,
            bolge: const NumuneBolgesi(x: 0.75, y: 0, gen: 0.25, yuk: 1),
            lab: const Lab(100, -128, 127),
            ham: const Srgb(0, 1, 1),
            dosya: _dosya(
              genislik: 1600,
              yukseklik: 1600,
              cekim: _simdi.add(const Duration(hours: 23)),
            ),
          ));
          expect(f.fotoLab, const Lab(100, -128, 127));
        });
      });
    });
  });

  group('Drift deposuna özel', () {
    late Veritabani db;
    late DriftFotografDeposu depo;
    late DriftReceteDeposu receteler;
    late String r1;

    setUp(() async {
      db = Veritabani(NativeDatabase.memory());
      receteler = DriftReceteDeposu(db, saat: () => _simdi);
      depo = DriftFotografDeposu(db, saat: () => _simdi);
      final bazId = (await DriftBazMalzemeDeposu(db).listele()).first.id;
      r1 = await _recete(receteler, 'R001', bazId: bazId);
    });

    tearDown(() => db.close());

    test('fotoğraf ve dosya satırı tek işlemde yazılır; düzeltme JSON v1',
        () async {
      final f = await depo.ekle(_girdi(r1, duzeltme: _referansli));
      final dosya = await (db.select(db.fotografDosyaTablosu)
            ..where((t) => t.fotografId.equals(f.id)))
          .getSingle();
      expect(dosya.mime, 'image/jpeg');
      expect(dosya.genislik, 1600);
      expect(dosya.yukseklik, 1200);
      final satir = await (db.select(db.fotografTablosu)
            ..where((t) => t.id.equals(f.id)))
          .getSingle();
      expect(
        satir.duzeltmeBilgisi,
        '{"v":1,"yontem":"referans",'
        '"beyaz":{"x":0.1,"y":0.2,"rgb":[0.9,0.91,0.92]},'
        '"gri":{"x":0.15,"y":0.2,"rgb":[0.45,0.46,0.47]}}',
      );
      const zemin = ZeminDuzeltmesi(
        tur: ZeminTuru.beyaz,
        zemin: ReferansNoktasi(x: 0.05, y: 0.5, rgb: Srgb(0.8, 0.8, 0.78)),
      );
      final f3 = await depo.ekle(_girdi(r1, duzeltme: zemin));
      expect(f3.duzeltme, zemin);
      final satir3 = await (db.select(db.fotografTablosu)
            ..where((t) => t.id.equals(f3.id)))
          .getSingle();
      expect(
        satir3.duzeltmeBilgisi,
        '{"v":1,"yontem":"beyaz_zemin",'
        '"zemin":{"x":0.05,"y":0.5,"rgb":[0.8,0.8,0.78]}}',
      );
      final f2 = await depo.ekle(_girdi(r1));
      final satir2 = await (db.select(db.fotografTablosu)
            ..where((t) => t.id.equals(f2.id)))
          .getSingle();
      expect(satir2.duzeltmeBilgisi, '{"v":1,"yontem":"yok"}');
    });

    test('dosya yazımı başarısızsa fotoğraf satırı da geri alınır', () async {
      // Dosya tablosunu bozan tetikleyici: ekleme hata verir.
      await db.customStatement(
        'CREATE TRIGGER bozuk BEFORE INSERT ON fotograf_dosya '
        "BEGIN SELECT RAISE(ABORT, 'test'); END",
      );
      await expectLater(depo.ekle(_girdi(r1)), throwsA(anything));
      expect(await db.select(db.fotografTablosu).get(), isEmpty);
      expect((await receteler.getir(r1))!.recete.anaFotografId, isNull);
    });

    test(
        'ana fotoğraf yazılınca reçetenin güncelleme zamanı ilerler; '
        'cihaz alanlarına yazılmaz (B2)', () async {
      var saat = _simdi;
      final depo2 = DriftFotografDeposu(db, saat: () => saat);
      saat = _simdi.add(const Duration(minutes: 5));
      final f = await depo2.ekle(_girdi(r1));
      final r = await (db.select(db.receteTablosu)
            ..where((t) => t.id.equals(r1)))
          .getSingle();
      expect(r.anaFotografId, f.id);
      expect(r.guncellemeZamani.toUtc(), saat);
      expect(r.cihazL, isNull);
      expect(r.cihazA, isNull);
      expect(r.cihazB, isNull);
    });

    test('reçete güncellemesi ana fotoğrafa dokunmaz', () async {
      final f = await depo.ekle(_girdi(r1));
      final d = (await receteler.getir(r1))!;
      await receteler.guncelle(
        r1,
        ReceteGirdisi(
          kod: d.recete.kod,
          renkAdi: 'Yeni ad',
          renkAilesi: d.recete.renkAilesi,
          bazMalzemeId: d.recete.bazMalzemeId,
          durum: d.recete.durum,
          kalemler: const [],
        ),
      );
      expect((await receteler.getir(r1))!.recete.anaFotografId, f.id);
    });

    test(
        'veritabanı kısıtları: B12 dışı L*, bölge dışı ve bilinmeyen '
        'reçete reddedilir; fotoğrafı olan reçete silinemez', () async {
      await depo.ekle(_girdi(r1));
      const z = '2026-12-06T09:00:00.000Z';
      String sql({String recete = 'R', double l = 50, double x = 0.1}) =>
          'INSERT INTO fotograf (id, recete_id, cekim_tarihi, bolge_x, '
          'bolge_y, bolge_gen, bolge_yuk, duzeltme_bilgisi, ham_r, ham_g, '
          'ham_b, foto_l, foto_a, foto_b, olusturma_zamani, '
          "guncelleme_zamani) VALUES ('${yeniKimlik()}', '$recete', '$z', "
          "$x, 0.1, 0.1, 0.1, '{}', 0.5, 0.5, 0.5, $l, 0, 0, '$z', '$z')";
      await db.customStatement(sql(recete: r1));
      for (final hatali in [
        sql(recete: r1, l: -1),
        sql(recete: r1, x: 1.5),
        sql(recete: 'yok'),
      ]) {
        await expectLater(db.customStatement(hatali), throwsA(anything));
      }
      await expectLater(
        db.customStatement("DELETE FROM recete WHERE id = '$r1'"),
        throwsA(anything),
      );
      await expectLater(
        db.customStatement('DELETE FROM fotograf'),
        throwsA(anything),
      );
    });

    test('ikinci dosya satırı aynı fotoğrafa yazılamaz (UNIQUE)', () async {
      final f = await depo.ekle(_girdi(r1));
      await expectLater(
        db.into(db.fotografDosyaTablosu).insert(
              FotografDosyaTablosuCompanion.insert(
                id: yeniKimlik(),
                fotografId: f.id,
                bayt: _jpeg,
                genislik: 1,
                yukseklik: 1,
                mime: 'image/jpeg',
                olusturmaZamani: _simdi,
                guncellemeZamani: _simdi,
              ),
            ),
        throwsA(anything),
      );
    });

    test('liste sorgusu bayt okumaz (fotograf_dosya birleşmez)', () async {
      await depo.ekle(_girdi(r1));
      final liste = await depo.receteFotograflariniIzle(r1).first;
      expect(liste, hasLength(1));
      // Fotograf modelinde bayt alanı yok; dosya ayrı yöntemle gelir.
      expect(await depo.baytGetir(liste.single.id), _jpeg);
    });

    test('B2: uygulama kodu cihaz_* alanlarına yazmaz (kaynak taraması)', () {
      // Yalnız şema tanımı (veritabani.dart, üretilen .g.dart) cihaz
      // sütunlarını adıyla anar; başka kod `cihazL:` ya da `cihaz_l` yazmaz.
      final desen = RegExp(r'cihaz[LAB]\s*:|cihaz[LAB]\s*=|"cihaz_[lab]"');
      final ihlaller = <String>[];
      for (final dosya in Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))) {
        final ad = dosya.path.replaceAll('\\', '/');
        if (ad.endsWith('.g.dart') ||
            ad.endsWith('core/veri/veritabani.dart')) {
          continue;
        }
        if (desen.hasMatch(dosya.readAsStringSync())) ihlaller.add(ad);
      }
      expect(ihlaller, isEmpty);
    });
  });
}
