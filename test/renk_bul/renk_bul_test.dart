// Renk bul veri katmanı testleri (K4; KARARLAR "K4 Renk bul kapsamı", B2,
// B12, B-503): en yakın reçeteler, sayılar, düzeltme uyuşmazlığı, canlı
// güncelleme ve elle L*a*b* girişi.

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'package:renk_recetesi/core/foto/fotograf_hazirlama.dart';
import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/veri/veritabani.dart';
import 'package:renk_recetesi/core/veri/veritabani_provider.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/drift_baz_malzeme_deposu.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_saglayicilari.dart';
import 'package:renk_recetesi/features/fotograflar/veri/drift_fotograf_deposu.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf.dart';
import 'package:renk_recetesi/features/pigmentler/veri/drift_pigment_deposu.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';
import 'package:renk_recetesi/features/receteler/veri/drift_recete_deposu.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';
import 'package:renk_recetesi/features/renk_bul/renk_bul_saglayicilari.dart';
import 'package:renk_recetesi/features/renk_bul/veri/renk_bul.dart';

final DateTime _t = DateTime.utc(2026, 12, 6);

final BazMalzeme _baz = BazMalzeme(
  id: 'baz1',
  kod: 'TPR',
  ad: 'TPR Siyah',
  tip: BazMalzemeTipi.tpr,
  notlar: null,
  arsivlendi: false,
  olusturmaZamani: _t,
  guncellemeZamani: _t,
);

Pigment _pigment(String id, {bool stokta = true, bool arsivli = false}) =>
    Pigment(
      id: id,
      kod: id,
      ad: 'Pigment $id',
      renkAilesi: RenkAilesi.mavi,
      tip: PigmentTipi.toz,
      tedarikci: null,
      kgFiyati: null,
      stokta: stokta,
      isiDayanimiC: null,
      notlar: null,
      arsivlendi: arsivli,
      olusturmaZamani: _t,
      guncellemeZamani: _t,
    );

ReceteDetayi _recete(
  String id, {
  String? kod,
  bool arsivli = false,
  List<Pigment>? pigmentler,
}) =>
    ReceteDetayi(
      recete: Recete(
        id: id,
        kod: kod ?? id,
        renkAdi: 'Renk $id',
        renkAilesi: RenkAilesi.mavi,
        bazMalzemeId: _baz.id,
        numuneKalinligiMm: null,
        durum: ReceteDurumu.deneme,
        musteri: null,
        tarih: null,
        notlar: null,
        arsivlendi: arsivli,
        anaFotografId: null,
        olusturmaZamani: _t,
        guncellemeZamani: _t,
      ),
      bazMalzeme: _baz,
      kalemler: [
        for (final (i, p) in (pigmentler ?? [_pigment('p1')]).indexed)
          ReceteKalemi(id: '$id-k$i', pigment: p, oranPhr: 1, sira: i),
      ],
    );

const _zemin = ZeminDuzeltmesi(
  tur: ZeminTuru.beyaz,
  zemin: ReferansNoktasi(x: 0.1, y: 0.1, rgb: Srgb(0.9, 0.9, 0.9)),
);

AnaFotoOzeti _foto(String receteId, Lab lab,
        {DuzeltmeBilgisi duzeltme = _zemin}) =>
    AnaFotoOzeti(fotografId: 'f-$receteId', fotoLab: lab, duzeltme: duzeltme);

const _hedefLab = Lab(50, 10, -20);
const _hedef =
    RenkBulHedefi(lab: _hedefLab, duzeltme: HedefDuzeltmesi.duzeltmeli);

void main() {
  group('enYakinReceteleriBul', () {
    test('artan ΔE2000 sırası; değerler ve reçete özeti doğru', () {
      final receteler = [
        _recete('r1', kod: 'A1'),
        _recete('r2', kod: 'A2', pigmentler: [
          _pigment('p1'),
          _pigment('p2', stokta: false),
          _pigment('p3', arsivli: true),
        ]),
        _recete('r3', kod: 'A3'),
      ];
      final fotolar = {
        'r1': _foto('r1', const Lab(70, 0, 0)),
        'r2': _foto('r2', const Lab(50, 10, -21)),
        'r3': _foto('r3', const Lab(52, 12, -20)),
      };
      final ozet = enYakinReceteleriBul(
          hedef: _hedef, receteler: receteler, anaFotolar: fotolar);
      expect(ozet.sonuclar.map((s) => s.kod), ['A2', 'A3', 'A1']);
      for (final s in ozet.sonuclar) {
        expect(s.deltaE, deltaE2000(_hedefLab, fotolar[s.receteId]!.fotoLab));
      }
      final ilk = ozet.sonuclar.first;
      expect(ilk.receteId, 'r2');
      expect(ilk.renkAdi, 'Renk r2');
      expect(ilk.bazAdi, 'TPR Siyah');
      expect(ilk.yapilabilir, isFalse);
      expect(ilk.eksikPigmentSayisi, 2);
      expect(ilk.anaFotografId, 'f-r2');
      expect(ilk.fotoLab, const Lab(50, 10, -21));
      expect(ozet.sonuclar.last.yapilabilir, isTrue);
      expect(ozet.sonuclar.last.eksikPigmentSayisi, 0);
      expect(ozet.karsilastirilan, 3);
      expect(ozet.fotografsiz, 0);
      expect(ozet.okunamayan, 0);
    });

    test('eşit ΔE: koda göre, kod da eşitse kimliğe göre', () {
      const lab = Lab(40, 5, 5);
      final receteler = [
        _recete('z', kod: 'B'),
        _recete('y', kod: 'A'),
        _recete('x', kod: 'C'),
        _recete('w', kod: 'A'),
      ];
      final ozet = enYakinReceteleriBul(
        hedef: _hedef,
        receteler: receteler,
        anaFotolar: {for (final r in receteler) r.recete.id: _foto('', lab)},
      );
      expect(ozet.sonuclar.map((s) => s.receteId), ['w', 'y', 'z', 'x']);
    });

    test('en çok 10 sonuç; karşılaştırılan sayısı hepsini sayar', () {
      final receteler = [
        for (var i = 0; i < 25; i++)
          _recete('r$i', kod: 'K${i.toString().padLeft(2, '0')}'),
      ];
      final fotolar = {
        for (var i = 0; i < 25; i++)
          'r$i': _foto('r$i', Lab(50 + i.toDouble(), 10, -20)),
      };
      final ozet = enYakinReceteleriBul(
          hedef: _hedef, receteler: receteler, anaFotolar: fotolar);
      expect(ozet.sonuclar, hasLength(RenkBulOzeti.enCok));
      expect(ozet.sonuclar.map((s) => s.kod),
          [for (var i = 0; i < 10; i++) 'K${i.toString().padLeft(2, '0')}']);
      expect(ozet.karsilastirilan, 25);
    });

    test('arşivli reçete atlanır ve sayılmaz', () {
      final ozet = enYakinReceteleriBul(
        hedef: _hedef,
        receteler: [_recete('r1'), _recete('r2', arsivli: true)],
        anaFotolar: {
          'r1': _foto('r1', const Lab(60, 0, 0)),
          'r2': _foto('r2', _hedefLab),
        },
      );
      expect(ozet.sonuclar.map((s) => s.receteId), ['r1']);
      expect(ozet.karsilastirilan, 1);
      expect(ozet.fotografsiz, 0);
    });

    test('fotoğrafsız ve düzeltmesi okunamayan reçeteler dışarıda, sayılır',
        () {
      final ozet = enYakinReceteleriBul(
        hedef: _hedef,
        receteler: [
          _recete('r1'),
          _recete('r2'),
          _recete('r3'),
          _recete('r4'),
        ],
        anaFotolar: {
          'r1': _foto('r1', const Lab(60, 0, 0)),
          'r3': _foto('r3', _hedefLab,
              duzeltme: const DuzeltmeOkunamadi('{"v":2}')),
          // Arşivsiz listede olmayan reçetenin fotoğrafı yok sayılır.
          'baska': _foto('baska', _hedefLab),
        },
      );
      expect(ozet.sonuclar.map((s) => s.receteId), ['r1']);
      expect(ozet.karsilastirilan, 1);
      expect(ozet.fotografsiz, 2);
      expect(ozet.okunamayan, 1);
    });

    test('boş listede sonuç yok, sayılar 0', () {
      final ozet = enYakinReceteleriBul(
          hedef: _hedef, receteler: const [], anaFotolar: const {});
      expect(ozet.sonuclar, isEmpty);
      expect(
          [ozet.karsilastirilan, ozet.fotografsiz, ozet.okunamayan], [0, 0, 0]);
    });

    test('düzeltme uyuşmazlığı: hedef ↔ ana fotoğrafın düzeltmesi', () {
      const referansli = ReferansliDuzeltme(
        beyaz: ReferansNoktasi(x: 0.1, y: 0.1, rgb: Srgb(0.9, 0.9, 0.9)),
        gri: ReferansNoktasi(x: 0.2, y: 0.1, rgb: Srgb(0.5, 0.5, 0.5)),
      );
      final receteler = [_recete('z'), _recete('r'), _recete('y')];
      final fotolar = {
        'z': _foto('z', const Lab(50, 10, -19)),
        'r': _foto('r', const Lab(50, 10, -18), duzeltme: referansli),
        'y': _foto('y', const Lab(50, 10, -17), duzeltme: const Duzeltmesiz()),
      };
      Map<String, bool> uyumsuz(HedefDuzeltmesi d) => {
            for (final s in enYakinReceteleriBul(
              hedef: RenkBulHedefi(lab: _hedefLab, duzeltme: d),
              receteler: receteler,
              anaFotolar: fotolar,
            ).sonuclar)
              s.receteId: s.duzeltmeUyumsuz,
          };
      expect(uyumsuz(HedefDuzeltmesi.duzeltmeli),
          {'z': false, 'r': false, 'y': true});
      expect(uyumsuz(HedefDuzeltmesi.duzeltmesiz),
          {'z': true, 'r': true, 'y': false});
    });

    test('başarım: 5000 reçete 200 ms altında', () {
      final receteler = [
        for (var i = 0; i < 5000; i++) _recete('r$i', kod: 'K$i'),
      ];
      final fotolar = {
        for (var i = 0; i < 5000; i++)
          'r$i': _foto(
              'r$i',
              Lab((i * 7 % 100).toDouble(), (i * 13 % 255 - 128).toDouble(),
                  (i * 17 % 255 - 128).toDouble())),
      };
      // Isınma (JIT).
      enYakinReceteleriBul(
          hedef: _hedef, receteler: receteler, anaFotolar: fotolar);
      final saat = Stopwatch()..start();
      final ozet = enYakinReceteleriBul(
          hedef: _hedef, receteler: receteler, anaFotolar: fotolar);
      saat.stop();
      expect(ozet.karsilastirilan, 5000);
      expect(ozet.sonuclar, hasLength(10));
      expect(saat.elapsedMilliseconds, lessThan(200));
    });
  });

  group('labAlaniCoz / labGirisiCoz', () {
    test('virgül ve nokta ondalık; eksi işaretleri; + ve boşluk', () {
      expect(labAlaniCoz('42,5', LabBileseni.l), (deger: 42.5, hata: null));
      expect(labAlaniCoz(' 42.5 ', LabBileseni.l), (deger: 42.5, hata: null));
      expect(labAlaniCoz('-3,25', LabBileseni.a), (deger: -3.25, hata: null));
      expect(
          labAlaniCoz('\u221228', LabBileseni.b), (deger: -28.0, hata: null));
      expect(labAlaniCoz('+12', LabBileseni.a), (deger: 12.0, hata: null));
      expect(labAlaniCoz(',5', LabBileseni.l), (deger: 0.5, hata: null));
      expect(labAlaniCoz('7,', LabBileseni.l), (deger: 7.0, hata: null));
      final sifir = labAlaniCoz('-0', LabBileseni.a).deger!;
      expect(sifir, 0);
      expect(sifir.isNegative, isFalse);
    });

    test('sınırlar dahil (B12)', () {
      expect(labAlaniCoz('0', LabBileseni.l).deger, 0);
      expect(labAlaniCoz('100', LabBileseni.l).deger, 100);
      expect(labAlaniCoz('100,00', LabBileseni.l).deger, 100);
      expect(labAlaniCoz('-128', LabBileseni.a).deger, -128);
      expect(labAlaniCoz('127', LabBileseni.b).deger, 127);
    });

    test('aralık dışı mesajları', () {
      expect(labAlaniCoz('100,1', LabBileseni.l).hata,
          'L* 0 ile 100 arasında olmalı.');
      expect(labAlaniCoz('-0,1', LabBileseni.l).hata,
          'L* 0 ile 100 arasında olmalı.');
      expect(labAlaniCoz('-128,5', LabBileseni.a).hata,
          'a* \u2212128 ile 127 arasında olmalı.');
      expect(labAlaniCoz('127,01', LabBileseni.b).hata,
          'b* \u2212128 ile 127 arasında olmalı.');
      // Aralık, ondalık hatasından önce gelir.
      expect(labAlaniCoz('120,555', LabBileseni.l).hata, Metinler.labLAralik);
      // Taşan rakam dizisi de aralık dışıdır.
      expect(labAlaniCoz('9' * 400, LabBileseni.l).hata, Metinler.labLAralik);
    });

    test('en çok 2 ondalık', () {
      expect(labAlaniCoz('42,555', LabBileseni.l).hata,
          'En çok 2 ondalık basamak girin.');
      expect(labAlaniCoz('-1.000', LabBileseni.a).hata, Metinler.labOndalik);
      expect(labAlaniCoz('42,55', LabBileseni.l).deger, 42.55);
    });

    test('boş ve sayı olmayan girişler', () {
      expect(labAlaniCoz('', LabBileseni.l),
          (deger: null, hata: 'L* değerini girin.'));
      expect(labAlaniCoz('   ', LabBileseni.a).hata, 'a* değerini girin.');
      for (final metin in [
        'abc',
        '1.000,5',
        '1,5,',
        '1e2',
        '--5',
        '+-5',
        '5-',
        '.',
        ',',
        '-',
        '+',
        '4 2',
        'NaN',
        'Infinity',
        '0x10',
      ]) {
        expect(labAlaniCoz(metin, LabBileseni.b).hata,
            'Geçerli bir sayı girin. Örn. 42,5',
            reason: metin);
      }
    });

    test('üç alan birlikte: hepsi geçerliyse Lab, değilse alan hataları', () {
      expect(labGirisiCoz('42,1', '3,2', '-28').lab, const Lab(42.1, 3.2, -28));
      final hatali = labGirisiCoz('120', '', '5');
      expect(hatali.lab, isNull);
      expect(hatali.lHata, Metinler.labLAralik);
      expect(hatali.aHata, Metinler.labDegerGirin('a*'));
      expect(hatali.bHata, isNull);
    });
  });

  group('yakinlikBandi', () {
    test('bant gösterilen 1 ondalıklı değerden seçilir', () {
      final ornekler = {
        0.0: YakinlikBandi.cokYakin,
        0.94: YakinlikBandi.cokYakin,
        0.95: YakinlikBandi.yakin, // "1,0" gösterilir
        1.0: YakinlikBandi.yakin,
        1.94: YakinlikBandi.yakin,
        1.95: YakinlikBandi.farkEdilir, // "2,0"
        2.0: YakinlikBandi.farkEdilir,
        4.94: YakinlikBandi.farkEdilir,
        4.95: YakinlikBandi.uzak, // "5,0"
        5.0: YakinlikBandi.uzak,
        87.3: YakinlikBandi.uzak,
        double.nan: YakinlikBandi.uzak,
        double.infinity: YakinlikBandi.uzak,
      };
      ornekler.forEach((deltaE, bant) {
        expect(yakinlikBandi(deltaE), bant, reason: '$deltaE');
      });
    });

    test('bant ile gösterim çelişmez (0,00–9,99 tarama)', () {
      for (var i = 0; i < 1000; i++) {
        final deltaE = i / 100;
        final gosterilen = labSayiYaz(deltaE); // "1,0" gibi
        final onda = int.parse(gosterilen.replaceAll(',', ''));
        final beklenen = onda <= 9
            ? YakinlikBandi.cokYakin
            : onda <= 19
                ? YakinlikBandi.yakin
                : onda <= 49
                    ? YakinlikBandi.farkEdilir
                    : YakinlikBandi.uzak;
        expect(yakinlikBandi(deltaE), beklenen, reason: '$deltaE');
      }
    });

    test('sözcükler', () {
      expect(YakinlikBandi.values.map(yakinlikSozcugu),
          ['Çok yakın', 'Yakın', 'Fark edilir', 'Uzak']);
    });
  });

  group('renkBulSayilariHesapla', () {
    test('arşivli sayılmaz; fotoğrafsız ve okunamayan ayrı', () {
      final sayilar = renkBulSayilariHesapla(
        receteler: [
          _recete('r1'),
          _recete('r2'),
          _recete('r3'),
          _recete('r4', arsivli: true),
        ],
        anaFotolar: {
          'r1': _foto('r1', _hedefLab),
          'r3': _foto('r3', _hedefLab,
              duzeltme: const DuzeltmeOkunamadi('bozuk')),
          'r4': _foto('r4', _hedefLab),
        },
      );
      expect(sayilar, (karsilastirilabilir: 1, fotografsiz: 1, okunamayan: 1));
    });
  });

  group('renkBulProvider (Drift)', () {
    setUpAll(() {
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    });

    late Veritabani db;
    late ProviderContainer kapsayici;

    setUp(() {
      db = Veritabani(NativeDatabase.memory());
      kapsayici = ProviderContainer(
        overrides: [veritabaniProvider.overrideWithValue(db)],
      );
    });

    tearDown(() async {
      kapsayici.dispose();
      await db.close();
    });

    Future<RenkBulOzeti> sonraki(
      List<RenkBulOzeti> gelenler,
      bool Function(RenkBulOzeti) kosul,
    ) async {
      for (var i = 0; i < 200; i++) {
        if (gelenler.isNotEmpty && kosul(gelenler.last)) return gelenler.last;
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      fail('Beklenen sonuç gelmedi');
    }

    test('reçete, stok ve ana fotoğraf değişince yeniden hesaplanır', () async {
      final bazId = (await DriftBazMalzemeDeposu(db).listele()).first.id;
      final pigmentler = DriftPigmentDeposu(db);
      final receteler = DriftReceteDeposu(db);
      final fotograflar = DriftFotografDeposu(db);
      final pigment = await pigmentler.ekle(PigmentGirdisi(
        kod: 'P1',
        ad: 'Mavi',
        renkAilesi: RenkAilesi.mavi,
        tip: PigmentTipi.toz,
      ));
      Future<String> recete(String kod) async => (await receteler.ekle(
            ReceteGirdisi(
              kod: kod,
              renkAdi: 'Lacivert',
              renkAilesi: RenkAilesi.mavi,
              bazMalzemeId: bazId,
              kalemler: [
                ReceteKalemGirdisi(pigmentId: pigment.id, oranPhr: 1),
              ],
            ),
          ))
              .recete
              .id;
      Future<Fotograf> foto(String receteId, Lab lab) =>
          fotograflar.ekle(FotografGirdisi(
            receteId: receteId,
            dosya: HazirFotograf(
              bayt: img.encodeJpg(img.Image(width: 16, height: 12)),
              genislik: 16,
              yukseklik: 12,
              cekimTarihi: DateTime.utc(2026, 12, 1),
              cekimTarihiExiften: true,
            ),
            bolge: const NumuneBolgesi(x: 0.4, y: 0.4, gen: 0.2, yuk: 0.2),
            duzeltme: const Duzeltmesiz(),
            hamOrtalama: const Srgb(0.2, 0.3, 0.4),
            fotoLab: lab,
            anaYap: true,
          ));

      final r1 = await recete('R1');
      await recete('R2'); // fotoğrafsız
      await foto(r1, const Lab(50, 10, -22));

      const hedef =
          RenkBulHedefi(lab: _hedefLab, duzeltme: HedefDuzeltmesi.duzeltmesiz);
      final gelenler = <RenkBulOzeti>[];
      final dinleyici = kapsayici.listen<AsyncValue<RenkBulOzeti>>(
        renkBulProvider(hedef),
        (_, yeni) {
          if (yeni case AsyncData(:final value)) gelenler.add(value);
        },
        fireImmediately: true,
      );
      addTearDown(dinleyici.close);

      var ozet = await sonraki(gelenler, (o) => o.karsilastirilan == 1);
      expect(ozet.fotografsiz, 1);
      expect(ozet.sonuclar.single.yapilabilir, isTrue);
      expect(ozet.sonuclar.single.duzeltmeUyumsuz, isFalse);

      // Stok değişimi: yapılabilir düşer.
      await pigmentler.stokDegistir(pigment.id, stokta: false);
      ozet = await sonraki(gelenler, (o) => !o.sonuclar.single.yapilabilir);
      expect(ozet.sonuclar.single.eksikPigmentSayisi, 1);

      // Yeni reçete + ana fotoğraf: daha yakın olan öne geçer.
      final r3 = await recete('R3');
      await foto(r3, _hedefLab);
      ozet = await sonraki(gelenler, (o) => o.karsilastirilan == 2);
      expect(ozet.sonuclar.map((s) => s.kod), ['R3', 'R1']);
      expect(ozet.sonuclar.first.deltaE, 0);
      expect(ozet.fotografsiz, 1);

      // Arşivlenen reçete sonuçtan çıkar.
      await receteler.arsivle(r3);
      ozet = await sonraki(gelenler, (o) => o.karsilastirilan == 1);
      expect(ozet.sonuclar.single.kod, 'R1');

      // Hedefsiz sayılar da aynı kaynaklardan gelir.
      final sayilar = kapsayici.listen(renkBulSayilariProvider, (_, __) {});
      addTearDown(sayilar.close);
      for (var i = 0; i < 200 && !sayilar.read().hasValue; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      expect(sayilar.read().requireValue,
          (karsilastirilabilir: 1, fotografsiz: 1, okunamayan: 0));
    });

    test('kaynak hata verirse hata durumu döner', () async {
      final k = ProviderContainer(overrides: [
        veritabaniProvider.overrideWithValue(db),
        anaFotolarProvider
            .overrideWith((ref) => Stream.error(StateError('test'))),
      ]);
      addTearDown(k.dispose);
      final dinleyici = k.listen(renkBulProvider(_hedef), (_, __) {});
      addTearDown(dinleyici.close);
      for (var i = 0; i < 200 && !dinleyici.read().hasError; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      expect(dinleyici.read().error, isA<StateError>());
    });
  });
}
