// Backend tester turu: K2 kapanış (reçete listesi, formu, detayı). Rapor:
// docs/test-raporlari/backend-k2-2026-12-06.md. `skip:` olan testler açık
// bulgunun (B-4xx) BEKLENEN davranışıdır; bulgu düzeltilince açılır.

import 'dart:math';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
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
import 'package:renk_recetesi/features/receteler/recete_suzgeci.dart';
import 'package:renk_recetesi/features/receteler/veri/drift_recete_deposu.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';
import 'package:renk_recetesi/features/receteler/veri/recete_deposu.dart';
import 'package:renk_recetesi/features/receteler/veri/recete_hesaplari.dart';

import '../yardimcilar/bellek_baz_malzeme_deposu.dart';
import '../yardimcilar/bellek_pigment_deposu.dart';
import '../yardimcilar/bellek_recete_deposu.dart';

final DateTime _simdi = DateTime.utc(2026, 12, 6, 9);

class _Ortam {
  _Ortam(this.pigmentler, this.bazlar, this.receteler, this.db);

  final PigmentDeposu pigmentler;
  final BazMalzemeDeposu bazlar;
  final ReceteDeposu receteler;
  final Veritabani? db;
}

ReceteGirdisi _girdi(
  String kod,
  String bazId, {
  List<ReceteKalemGirdisi> kalemler = const [],
}) =>
    ReceteGirdisi(
      kod: kod,
      renkAdi: 'Lacivert',
      renkAilesi: RenkAilesi.mavi,
      bazMalzemeId: bazId,
      kalemler: kalemler,
    );

ReceteKalemGirdisi _k(Pigment p, double phr) =>
    ReceteKalemGirdisi(pigmentId: p.id, oranPhr: phr);

Future<Pigment> _pigment(PigmentDeposu depo, String kod) => depo.ekle(
      PigmentGirdisi(
        kod: kod,
        ad: 'Pigment $kod',
        renkAilesi: RenkAilesi.mavi,
        tip: PigmentTipi.toz,
      ),
    );

Future<BazMalzeme> _baz(BazMalzemeDeposu depo, String kod) => depo.ekle(
      BazMalzemeGirdisi(kod: kod, ad: 'Baz $kod', tip: BazMalzemeTipi.diger),
    );

Pigment _sahtePigment(String id, {bool stokta = true, bool arsiv = false}) =>
    Pigment(
      id: id,
      kod: id.toUpperCase(),
      ad: id,
      renkAilesi: RenkAilesi.mavi,
      tip: PigmentTipi.toz,
      tedarikci: null,
      kgFiyati: null,
      stokta: stokta,
      isiDayanimiC: null,
      notlar: null,
      arsivlendi: arsiv,
      olusturmaZamani: DateTime.utc(2026),
      guncellemeZamani: DateTime.utc(2026),
    );

List<ReceteKalemi> _kalemler(List<double> phrler) => [
      for (final (i, phr) in phrler.indexed)
        ReceteKalemi(
          id: 'k$i',
          pigment: _sahtePigment('p$i'),
          oranPhr: phr,
          sira: i,
        ),
    ];

/// Kesin (tamsayı) hesapla beklenen gram metni. [birim7] gramın 1e-7
/// katıdır (phr 3 ondalık × baz 2 ondalık / 100).
String _kesinGramYaz(BigInt birim7) {
  if (birim7 > BigInt.zero && birim7 < BigInt.from(100000)) {
    return Metinler.gramCokAz;
  }
  final kurus = (birim7 + BigInt.from(50000)) ~/ BigInt.from(100000);
  final tam = kurus ~/ BigInt.from(100);
  final ondalik = (kurus % BigInt.from(100)).toString().padLeft(2, '0');
  return '$tam,$ondalik g';
}

ReceteDetayi _ozet(String kod, {String renkAdi = 'Mavi', String? musteri}) {
  final baz = ornekBazMalzeme(kod: 'TPR');
  return ReceteDetayi(
    recete: Recete(
      id: 'id-$kod',
      kod: kod,
      renkAdi: renkAdi,
      renkAilesi: RenkAilesi.mavi,
      bazMalzemeId: baz.id,
      numuneKalinligiMm: null,
      durum: ReceteDurumu.deneme,
      musteri: musteri,
      tarih: null,
      notlar: null,
      arsivlendi: false,
      anaFotografId: null,
      olusturmaZamani: _simdi,
      guncellemeZamani: _simdi,
    ),
    bazMalzeme: baz,
    kalemler: const [],
  );
}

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
    group('K2 kapanış: sözleşme eşliği ($ad)', () {
      late _Ortam o;
      late BazMalzeme baz;
      late Pigment mavi;
      late Pigment beyaz;

      setUp(() async {
        o = kur();
        baz = await _baz(o.bazlar, 'BZ');
        mavi = await _pigment(o.pigmentler, 'P001');
        beyaz = await _pigment(o.pigmentler, 'P002');
      });

      tearDown(() async => o.db?.close());

      test('tekIzle: arşivdeki reçeteyi de yayar; arşivden çıkınca güncel',
          () async {
        final d = await o.receteler.ekle(
          _girdi('R001', baz.id, kalemler: [_k(mavi, 1)]),
        );
        await o.receteler.arsivle(d.recete.id);
        final degerler = <bool?>[];
        final abonelik = o.receteler
            .tekIzle(d.recete.id)
            .listen((x) => degerler.add(x?.recete.arsivlendi));
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(degerler.last, isTrue);
        await o.receteler.arsivdenCikar(d.recete.id);
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(degerler.last, isFalse);
        await abonelik.cancel();
      });

      test(
          'tekIzle: başka reçetenin değişmesi değeri bozmaz; kalem sırası '
          'değişince yeni sıra yayılır', () async {
        final d = await o.receteler.ekle(
          _girdi('R001', baz.id, kalemler: [_k(mavi, 1), _k(beyaz, 2)]),
        );
        final diger = await o.receteler.ekle(_girdi('R002', baz.id));
        final degerler = <String>[];
        final abonelik = o.receteler.tekIzle(d.recete.id).listen(
              (x) => degerler.add(
                '${x!.recete.kod}:'
                '${x.kalemler.map((k) => k.pigment.kod).join(',')}',
              ),
            );
        await Future<void>.delayed(const Duration(milliseconds: 50));
        await o.receteler.arsivle(diger.recete.id);
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(degerler, everyElement('R001:P001,P002'));
        await o.receteler.guncelle(
          d.recete.id,
          _girdi('R001', baz.id, kalemler: [_k(beyaz, 2), _k(mavi, 1)]),
        );
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(degerler.last, 'R001:P002,P001');
        await abonelik.cancel();
      });

      test('tekIzle: olmayan kimlik null yayar', () async {
        expect(await o.receteler.tekIzle(yeniKimlik()).first, isNull);
      });

      test(
          'Arşivli pigment yeni kalem: ArsivliPigmentHatasi (pigment koduyla), '
          'kayıt yapılmaz', () async {
        await o.pigmentler.arsivle(mavi.id);
        await expectLater(
          o.receteler.ekle(_girdi('R001', baz.id, kalemler: [_k(mavi, 1)])),
          throwsA(
            isA<ArsivliPigmentHatasi>()
                .having((h) => h.pigmentKod, 'pigmentKod', 'P001'),
          ),
        );
        expect(await o.receteler.izle().first, isEmpty);

        final d = await o.receteler.ekle(
          _girdi('R002', baz.id, kalemler: [_k(beyaz, 1)]),
        );
        await expectLater(
          o.receteler.guncelle(
            d.recete.id,
            _girdi('R002', baz.id, kalemler: [_k(beyaz, 5), _k(mavi, 1)]),
          ),
          throwsA(isA<ArsivliPigmentHatasi>()),
        );
        final sonra = (await o.receteler.getir(d.recete.id))!;
        expect(sonra.kalemler.single.oranPhr, 1, reason: 'işlem geri alınır');
      });

      test('KalemTekrarHatasi pigment kodunu taşır', () async {
        await expectLater(
          o.receteler.ekle(
            _girdi('R001', baz.id, kalemler: [_k(mavi, 1), _k(mavi, 2)]),
          ),
          throwsA(
            isA<KalemTekrarHatasi>()
                .having((h) => h.pigmentKod, 'pigmentKod', 'P001'),
          ),
        );
      });

      test(
          'guncelle: olmayan kimlik + arşivli/bilinmeyen pigment yine '
          'KayitBulunamadiHatasi (B-301 kapanışı)', () async {
        await o.pigmentler.arsivle(mavi.id);
        await expectLater(
          o.receteler.guncelle(
            yeniKimlik(),
            _girdi('R001', baz.id, kalemler: [_k(mavi, 1)]),
          ),
          throwsA(isA<KayitBulunamadiHatasi>()),
        );
        await expectLater(
          o.receteler.guncelle(
            yeniKimlik(),
            _girdi('R001', yeniKimlik()),
          ),
          throwsA(isA<KayitBulunamadiHatasi>()),
        );
      });
    });
  });

  group('K2 kapanış: baz malzeme miktarı (bazMiktariCoz)', () {
    test('kabul edilen yazımlar', () {
      expect(bazMiktariCoz('  250 ').gram, 250);
      expect(bazMiktariCoz('1.').gram, 1);
      expect(bazMiktariCoz(',5').gram, 0.5);
      expect(bazMiktariCoz('1.000').gram, 1, reason: 'binlik ayırıcı yok');
      expect(bazMiktariCoz('0,0001').gram, 0.0001);
      expect(bazMiktariCoz('1000000').gram, 1000000);
    });

    test('reddedilen yazımlar ve mesajları', () {
      for (final metin in ['abc', '1e3', '1 000', '1,000.5', ',', '.', '--1']) {
        expect(bazMiktariCoz(metin).hata, Metinler.miktarGecersiz,
            reason: metin);
        expect(bazMiktariCoz(metin).gram, isNull, reason: metin);
      }
      for (final metin in ['0', '-0', '0,000', '-5']) {
        expect(bazMiktariCoz(metin).hata, Metinler.miktarSifirdanBuyuk,
            reason: metin);
      }
      expect(bazMiktariCoz('1000000,01').hata, Metinler.miktarCokBuyuk);
    });

    test(
      'B-404: çok uzun rakam dizisi (sonsuza taşan) "çok büyük" mesajı alır',
      () {
        expect(bazMiktariCoz('9' * 400).hata, Metinler.miktarCokBuyuk);
      },
      skip: 'B-404: double.tryParse sonsuz döndürür, "Geçerli bir miktar '
          'girin" yazılır (bilgi düzeyi)',
    );
  });

  group('K2 kapanış: gram (B7) ve toplamlar', () {
    test('"< 0,01 g" eşiği B7: 0 < gram < 0,01', () {
      expect(gramYaz(gramHesapla(0.001, 1000)), '0,01 g'); // tam 0,01
      expect(gramYaz(gramHesapla(0.001, 999.99)), Metinler.gramCokAz);
      expect(gramYaz(0.0099999999), Metinler.gramCokAz);
      expect(gramYaz(0.01), '0,01 g');
      expect(gramYaz(0), '0,00 g');
      expect(gramYaz(1e-12), Metinler.gramCokAz);
    });

    test('tek satır gramı kesin ondalık hesapla aynı (rastgele 20.000 örnek)',
        () {
      final r = Random(7);
      for (var i = 0; i < 20000; i++) {
        final phrBin = 1 + r.nextInt(1000000); // 0,001..1000 phr
        final bazYuz = 1 + r.nextInt(100000000); // 0,01..1.000.000 g
        final gram = gramHesapla(phrBin / 1000, bazYuz / 100);
        expect(
          gramYaz(gram),
          _kesinGramYaz(BigInt.from(phrBin) * BigInt.from(bazYuz)),
          reason: 'phr=${phrBin / 1000} baz=${bazYuz / 100}',
        );
      }
    });

    test('toplam phr gösterimi kayan nokta artığı göstermez (B-308)', () {
      expect(phrYaz(toplamPhrHesapla(_kalemler([0.1, 0.2]))), '0,3');
      expect(phrYaz(toplamPhrHesapla(_kalemler(List.filled(10, 0.1)))), '1');
      expect(phrYaz(toplamPhrHesapla(_kalemler([999.999, 0.001]))), '1000');
      expect(phrYaz(toplamPhrHesapla(const [])), '0');
    });

    test('boş reçete: toplam gram 0, eksik pigment yok', () {
      expect(toplamGramHesapla(const [], 1000), 0);
      expect(eksikPigmentler(const []), isEmpty);
    });

    test(
      'B-401: toplam gram yarım kuruşta kesin hesapla aynı yuvarlanır '
      '(16,753 + 73,872 phr × 193,44 g = 175,305 g)',
      () {
        final kalemler = _kalemler([16.753, 73.872]);
        expect(gramYaz(toplamGramHesapla(kalemler, 193.44)), '175,31 g');
        final bes = _kalemler([455.245, 3.808, 71.983, 1.056, 94.428]);
        // 9476,115 g; toplam karışım 10988,615 g
        expect(gramYaz(toplamGramHesapla(bes, 1512.5)), '9476,12 g');
        expect(
          gramYaz(1512.5 + toplamGramHesapla(bes, 1512.5)),
          '10988,62 g',
        );
      },
      skip: 'B-401: kayan nokta toplamı 175,30499999999998 olur, satırın '
          'B-302 düzeltmesi toplamda işlemez ("175,30 g")',
    );
  });

  group('K2 kapanış: arama (recete_suzgeci)', () {
    final liste = [
      _ozet('SIYAH-01', renkAdi: 'Gece'),
      _ozet('PI01', renkAdi: 'Pembe'),
      _ozet('R003', renkAdi: 'Kırmızı', musteri: 'Işık Ayakkabı'),
    ];
    List<String> kodlar(String arama) => [
          for (final d in receteleriSuz(liste, ReceteSuzgeci(arama: arama)))
            d.recete.kod,
        ];

    test('büyük harfle yazılan kod bulunur; alanlar ayrı ayrı aranır', () {
      expect(kodlar('SIYAH'), ['SIYAH-01']);
      expect(kodlar('PI01'), ['PI01']);
      expect(kodlar('ışık'), ['R003']);
      expect(kodlar('KIRMIZI'), ['R003']);
      // Alanlar birleştirilip aranmaz.
      expect(kodlar('R003 Kırmızı'), isEmpty);
    });

    test(
      'B-402: kod araması küçük "i" ve "İ" ile de bulur (kodlar ASCII büyük '
      'harf, B-201)',
      () {
        expect(kodlar('siyah'), ['SIYAH-01']);
        expect(kodlar('pi01'), ['PI01']);
        expect(kodlar('Pİ01'), ['PI01']);
      },
      skip: 'B-402: turkceKucukHarf kodu "sıyah-01" yapar; "siyah" / "pi01" '
          'kodla eşleşmez',
    );
  });
}
