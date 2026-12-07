// K4½ deneysel reçete önerisi motoru testleri (KARARLAR "K4½ – Deneysel
// reçete önerisi (yöntem)"): simpleks çözücü, aday süzgeci, kesin geri
// kazanım, dış değer, yuvarlama, uyarılar, ön doldurma, belirlenimcilik,
// başarım.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf.dart';
import 'package:renk_recetesi/features/oneri/veri/karisim_cozucu.dart';
import 'package:renk_recetesi/features/oneri/veri/recete_onerisi.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';
import 'package:renk_recetesi/features/renk_bul/veri/renk_bul.dart';

final DateTime _t = DateTime.utc(2026, 12, 6);

BazMalzeme _baz(String id) => BazMalzeme(
      id: id,
      kod: id.toUpperCase(),
      ad: 'Baz $id',
      tip: BazMalzemeTipi.tpr,
      notlar: null,
      arsivlendi: false,
      olusturmaZamani: _t,
      guncellemeZamani: _t,
    );

Pigment _pigment(String id, {bool stokta = true, bool arsivli = false}) =>
    Pigment(
      id: id,
      kod: id.toUpperCase(),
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

final Pigment _p0 = _pigment('p0');

const ZeminDuzeltmesi _zemin = ZeminDuzeltmesi(
  tur: ZeminTuru.beyaz,
  zemin: ReferansNoktasi(x: 0.1, y: 0.1, rgb: Srgb(0.9, 0.9, 0.9)),
);

/// Test verisi: reçeteler ve ana fotoğrafları birlikte kurulur.
final class _Arsiv {
  final List<ReceteDetayi> receteler = [];
  final Map<String, AnaFotoOzeti> fotolar = {};

  ReceteDetayi ekle(
    String kod,
    Lab? lab, {
    Map<Pigment, double>? kalemler,
    String baz = 'baz1',
    bool arsivli = false,
    DuzeltmeBilgisi duzeltme = _zemin,
    RenkAilesi aile = RenkAilesi.kirmizi,
  }) {
    final id = 'id-$kod';
    var sira = 0;
    final detay = ReceteDetayi(
      recete: Recete(
        id: id,
        kod: kod,
        renkAdi: 'Renk $kod',
        renkAilesi: aile,
        bazMalzemeId: baz,
        numuneKalinligiMm: null,
        durum: ReceteDurumu.onayli,
        musteri: null,
        tarih: null,
        notlar: null,
        arsivlendi: arsivli,
        anaFotografId: lab == null ? null : 'f-$id',
        olusturmaZamani: _t,
        guncellemeZamani: _t,
      ),
      bazMalzeme: _baz(baz),
      kalemler: [
        for (final MapEntry(key: p, value: phr)
            in (kalemler ?? {_p0: 1.0}).entries)
          ReceteKalemi(
              id: '$id-${p.id}', pigment: p, oranPhr: phr, sira: sira++),
      ],
    );
    receteler.add(detay);
    if (lab != null) {
      fotolar[id] =
          AnaFotoOzeti(fotografId: 'f-$id', fotoLab: lab, duzeltme: duzeltme);
    }
    return detay;
  }

  OneriSonucu oner(
    Lab hedef, {
    HedefDuzeltmesi duzeltme = HedefDuzeltmesi.duzeltmeli,
    String baz = 'baz1',
    int k = OneriAyarlari.varsayilanKomsu,
    Iterable<ReceteDetayi>? sira,
  }) =>
      receteOner(
        hedef: RenkBulHedefi(lab: hedef, duzeltme: duzeltme),
        bazMalzemeId: baz,
        receteler: sira ?? receteler,
        anaFotolar: fotolar,
        k: k,
      );
}

/// XYZ'de karışım → L*a*b* (motorun karışım uzayı).
Lab _karisim(List<(double, Lab)> parcalar) {
  var x = 0.0, y = 0.0, z = 0.0;
  for (final (w, lab) in parcalar) {
    final c = lab.xyz;
    x += w * c.x;
    y += w * c.y;
    z += w * c.z;
  }
  return Xyz(x, y, z).lab;
}

double _agirlik(ReceteOnerisi o, String kod) =>
    o.kaynaklar.firstWhere((k) => k.detay.recete.kod == kod).agirlik;

double? _phr(ReceteOnerisi o, String pigmentId) {
  for (final k in o.kalemler) {
    if (k.pigment.id == pigmentId) return k.oranPhr;
  }
  return null;
}

const Lab _kirmizi = Lab(50, 40, 20);
const Lab _turuncu = Lab(55, 10, 30);
const Lab _mor = Lab(45, 20, -5);
const Lab _beyaz = Lab(92, 0, 2);
const Lab _lacivert = Lab(20, 5, -40);

void main() {
  final p1 = _pigment('p1');
  final p2 = _pigment('p2');
  final p3 = _pigment('p3');
  final p4 = _pigment('p4');

  group('simpleksteEnKucukKareler', () {
    test('hedef iç noktada: ağırlıklar kesin', () {
      final noktalar = <Vektor3>[(0, 0, 0), (1, 0, 0), (0, 1, 0), (0, 0, 1)];
      final c = simpleksteEnKucukKareler(noktalar, (0.2, 0.3, 0.1));
      expect(c.agirliklar[0], closeTo(0.4, 1e-12));
      expect(c.agirliklar[1], closeTo(0.2, 1e-12));
      expect(c.agirliklar[2], closeTo(0.3, 1e-12));
      expect(c.agirliklar[3], closeTo(0.1, 1e-12));
      expect(c.artik, closeTo(0, 1e-12));
    });

    test('dışarıdaki hedef en yakın kenara izdüşer', () {
      final c = simpleksteEnKucukKareler(
        [(0, 0, 0), (2, 0, 0)],
        (0.5, 1, 0),
      );
      expect(c.agirliklar[0], closeTo(0.75, 1e-12));
      expect(c.agirliklar[1], closeTo(0.25, 1e-12));
      expect(c.artik, closeTo(1, 1e-12));
    });

    test('kenarın ötesinde: en yakın köşe, ağırlık 1', () {
      final c = simpleksteEnKucukKareler(
        [(0, 0, 0), (1, 0, 0), (0, 1, 0)],
        (3, -1, 0),
      );
      expect(c.agirliklar, [1.0 * 0, 1.0, 0.0].map((x) => closeTo(x, 1e-12)));
      expect(c.artik, closeTo(math.sqrt(5), 1e-12));
    });

    test('eşit artıkta daha az noktalı ve önce gelen seçilir', () {
      final c = simpleksteEnKucukKareler(
        [(1, 0, 0), (1, 0, 0), (0, 0, 0)],
        (1, 0, 0),
      );
      expect(c.agirliklar, [1.0, 0.0, 0.0]);
    });

    test('afin bağımlı (doğrusal) noktalar sorun çıkarmaz', () {
      final c = simpleksteEnKucukKareler(
        [(0, 0, 0), (1, 0, 0), (2, 0, 0), (3, 0, 0), (4, 0, 0)],
        (2.5, 0, 0),
      );
      expect(c.artik, closeTo(0, 1e-12));
      final toplam = c.agirliklar.fold<double>(0, (a, b) => a + b);
      expect(toplam, closeTo(1, 1e-12));
      expect(c.agirliklar.every((w) => w >= 0), isTrue);
    });

    test('boş girdi hata', () {
      expect(
          () => simpleksteEnKucukKareler([], (0, 0, 0)), throwsArgumentError);
    });

    test('sonlu olmayan değer ve 8\'den çok nokta hata (backend-4, G-504)', () {
      for (final kotu in [
        double.nan,
        double.infinity,
        double.negativeInfinity
      ]) {
        expect(
          () => simpleksteEnKucukKareler([(0, 0, 0), (1, 1, 1)], (kotu, 0, 0)),
          throwsArgumentError,
        );
        expect(
          () => simpleksteEnKucukKareler([(0, kotu, 0), (1, 1, 1)], (0, 0, 0)),
          throwsArgumentError,
        );
      }
      final sekiz = [for (var i = 0; i < 8; i++) (i.toDouble(), 0.0, 0.0)];
      expect(
          simpleksteEnKucukKareler(sekiz, (3, 0, 0)).artik, closeTo(0, 1e-12));
      expect(
        () => simpleksteEnKucukKareler([...sekiz, (9, 0, 0)], (3, 0, 0)),
        throwsArgumentError,
      );
    });

    test('receteOner: sonlu olmayan hedef hata (backend-4)', () {
      final arsiv = _Arsiv()
        ..ekle('R1', const Lab(30, 0, 0), kalemler: {p1: 1})
        ..ekle('R2', const Lab(80, 0, 0), kalemler: {p2: 1});
      for (final kotu in [
        const Lab(double.nan, 0, 0),
        const Lab(50, double.infinity, 0),
        const Lab(50, 0, double.negativeInfinity),
      ]) {
        expect(() => arsiv.oner(kotu), throwsArgumentError);
      }
    });
  });

  group('kesin geri kazanım', () {
    test('iki adayın karışımı: ağırlıklar ve phr', () {
      final arsiv = _Arsiv()
        ..ekle('R1', _kirmizi, kalemler: {p1: 2.0, p2: 0.5})
        ..ekle('R2', _turuncu, kalemler: {p1: 1.0, p3: 0.25})
        ..ekle('R9', _lacivert, kalemler: {p4: 3.0});
      final hedef = _karisim([(0.6, _kirmizi), (0.4, _turuncu)]);
      final o = arsiv.oner(hedef) as ReceteOnerisi;
      expect(_agirlik(o, 'R1'), closeTo(0.6, 1e-6));
      expect(_agirlik(o, 'R2'), closeTo(0.4, 1e-6));
      expect(_agirlik(o, 'R9'), closeTo(0, 1e-6));
      expect(o.tahminiDeltaE, lessThan(1e-6));
      expect(o.uyumHatasi, lessThan(1e-6));
      expect(o.disDeger, isFalse);
      // 0,6·2 + 0,4·1 = 1,6; 0,6·0,5 = 0,3; 0,4·0,25 = 0,1; p4 yok.
      expect(_phr(o, 'p1'), 1.6);
      expect(_phr(o, 'p2'), 0.3);
      expect(_phr(o, 'p3'), 0.1);
      expect(_phr(o, 'p4'), isNull);
      expect(o.kalemler.map((k) => k.pigment.id), ['p1', 'p2', 'p3']);
      expect(o.agirlikliKaynaklar.map((k) => k.detay.recete.kod), ['R1', 'R2']);
    });

    test('üç adayın karışımı (k = 4, dördüncü uzak aday ağırlıksız)', () {
      final arsiv = _Arsiv()
        ..ekle('R012', _kirmizi, kalemler: {p1: 1.0})
        ..ekle('R044', _turuncu, kalemler: {p2: 2.0})
        ..ekle('R101', _mor, kalemler: {p3: 4.0})
        ..ekle('R200', _beyaz, kalemler: {p4: 1.0})
        ..ekle('R300', _lacivert, kalemler: {p4: 5.0});
      final hedef = _karisim([(0.5, _kirmizi), (0.3, _turuncu), (0.2, _mor)]);
      final o = arsiv.oner(hedef) as ReceteOnerisi;
      expect(o.kaynaklar, hasLength(4));
      expect(_agirlik(o, 'R012'), closeTo(0.5, 1e-6));
      expect(_agirlik(o, 'R044'), closeTo(0.3, 1e-6));
      expect(_agirlik(o, 'R101'), closeTo(0.2, 1e-6));
      expect(o.kaynaklar.map((k) => k.detay.recete.kod).take(3),
          ['R012', 'R044', 'R101']);
      expect(_phr(o, 'p1'), 0.5);
      expect(_phr(o, 'p2'), 0.6);
      expect(_phr(o, 'p3'), 0.8);
      expect(_phr(o, 'p4'), isNull);
      // phr azalan sıra.
      expect(o.kalemler.map((k) => k.pigment.id), ['p3', 'p2', 'p1']);
      expect(o.tahminiDeltaE, lessThan(1e-6));
      expect(o.agirlikliKaynaklar, hasLength(3));
    });

    test('hedef bir adayın ta kendisi: ağırlık 1, phr aynen', () {
      final arsiv = _Arsiv()
        ..ekle('R1', _kirmizi, kalemler: {p1: 1.234, p2: 0.007})
        ..ekle('R2', _turuncu, kalemler: {p3: 9.0})
        ..ekle('R3', _mor, kalemler: {p4: 9.0});
      final o = arsiv.oner(_kirmizi) as ReceteOnerisi;
      expect(o.kaynaklar.first.detay.recete.kod, 'R1');
      expect(o.kaynaklar.first.agirlik, closeTo(1, 1e-12));
      expect(_phr(o, 'p1'), 1.234);
      expect(_phr(o, 'p2'), 0.007);
      expect(o.kalemler, hasLength(2));
      expect(o.tahminiDeltaE, lessThan(1e-9));
      expect(o.guven, OneriGuveni.iyi);
      expect(o.agirlikliKaynaklar.single.detay.recete.kod, 'R1');
    });
  });

  group('güven ve dış değer', () {
    test('kapsanan alanın dışındaki hedef: dış değer, güven düşük', () {
      final arsiv = _Arsiv()
        ..ekle('R1', _kirmizi, kalemler: {p1: 1})
        ..ekle('R2', _turuncu, kalemler: {p2: 1})
        ..ekle('R3', _mor, kalemler: {p3: 1});
      final o = arsiv.oner(const Lab(60, -60, 50)) as ReceteOnerisi;
      expect(o.disDeger, isTrue);
      expect(o.uyumHatasi, greaterThan(OneriAyarlari.disDegerEsigi));
      expect(o.guven, OneriGuveni.dusuk);
      expect(o.tahminiDeltaE, greaterThan(3));
    });

    test('hafif dışarıda (uyum hatası küçük ama > 0) güven iyi ya da orta', () {
      final arsiv = _Arsiv()
        ..ekle('R1', _kirmizi, kalemler: {p1: 1})
        ..ekle('R2', _turuncu, kalemler: {p2: 1});
      final orta = _karisim([(0.5, _kirmizi), (0.5, _turuncu)]);
      final hedef = Lab(orta.l + 0.3, orta.a, orta.b);
      final o = arsiv.oner(hedef) as ReceteOnerisi;
      expect(o.disDeger, isFalse);
      expect(o.uyumHatasi, greaterThan(0.1));
      expect(o.guven, isNot(OneriGuveni.dusuk));
    });

    test('yakın kaynakların karışımı: güven iyi; düzeltmesiz hedefte orta', () {
      const a = Lab(50, 20, 10), b = Lab(52, 22, 12);
      final arsiv = _Arsiv()
        ..ekle('R1', a)
        ..ekle('R2', b);
      final hedef = _karisim([(0.5, a), (0.5, b)]);
      final o = arsiv.oner(hedef) as ReceteOnerisi;
      expect(o.guven, OneriGuveni.iyi);
      expect(o.hedefDuzeltmesiz, isFalse);
      final d = arsiv.oner(hedef, duzeltme: HedefDuzeltmesi.duzeltmesiz)
          as ReceteOnerisi;
      expect(d.guven, OneriGuveni.orta);
      expect(d.hedefDuzeltmesiz, isTrue);
    });

    test('oneriGuveni eşikleri', () {
      OneriGuveni g(double t, double k,
              {bool dis = false, bool duzeltmesiz = false}) =>
          oneriGuveni(
            disDeger: dis,
            tahminiDeltaE: t,
            enYakinKaynakDeltaE: k,
            hedefDuzeltmesiz: duzeltmesiz,
          );
      expect(g(2.0, 5.0), OneriGuveni.iyi);
      expect(g(2.06, 1), OneriGuveni.orta);
      expect(g(0.5, 5.06), OneriGuveni.orta);
      expect(g(4.94, 9), OneriGuveni.orta);
      expect(g(5.0, 1), OneriGuveni.dusuk);
      expect(g(0, 0, dis: true), OneriGuveni.dusuk);
      expect(g(0, 0, duzeltmesiz: true), OneriGuveni.orta);
      expect(g(3, 0, duzeltmesiz: true), OneriGuveni.orta);
      expect(g(6, 0, duzeltmesiz: true), OneriGuveni.dusuk);
      expect(g(double.nan, 0), OneriGuveni.dusuk);
    });

    test('eşikler gösterilen 1 ondalıklı değere uygulanır (backend-2)', () {
      OneriGuveni g(double t, double k) => oneriGuveni(
            disDeger: false,
            tahminiDeltaE: t,
            enYakinKaynakDeltaE: k,
            hedefDuzeltmesiz: false,
          );
      // Ham 2,04 → "2,0" → İyi; ham 2,06 → "2,1" → Orta.
      expect(g(2.04, 1), OneriGuveni.iyi);
      expect(g(2.06, 1), OneriGuveni.orta);
      // En yakın kaynak: ham 5,04 → "5,0" → İyi; 5,06 → "5,1" → Orta.
      expect(g(1, 5.04), OneriGuveni.iyi);
      expect(g(1, 5.06), OneriGuveni.orta);
      // Ham 4,96 → "5,0": "< 5,0" değil → Düşük; 4,94 → "4,9" → Orta.
      expect(g(4.96, 9), OneriGuveni.dusuk);
      expect(g(4.94, 9), OneriGuveni.orta);
      expect(gosterilenDeltaE(4.96), 5.0);
      expect(gosterilenDeltaE(2.04), 2.0);
      expect(gosterilenDeltaE(double.infinity), double.infinity);
      expect(g(1, double.infinity), OneriGuveni.orta);
    });

    test('kaynaklar hedefe çok uzaksa güven en çok orta', () {
      final arsiv = _Arsiv()
        ..ekle('R1', const Lab(30, 0, 0), kalemler: {p1: 1})
        ..ekle('R2', const Lab(80, 0, 0), kalemler: {p2: 1});
      final hedef =
          _karisim([(0.5, const Lab(30, 0, 0)), (0.5, const Lab(80, 0, 0))]);
      final o = arsiv.oner(hedef) as ReceteOnerisi;
      expect(o.tahminiDeltaE, lessThan(1e-6));
      expect(o.disDeger, isFalse);
      expect(o.guven, OneriGuveni.orta);
    });
  });

  group('kaynak yüzdeleri (en büyük kalan, backend-3)', () {
    test('0,995 / 0,005 → 100 / 0 (ikincisi "< %1" gösterilir)', () {
      expect(yuzdeleriDagit([0.995, 0.005]), [100, 0]);
    });

    test('üç eşit 1/3 → 34 / 33 / 33 (eşitlikte önce gelen)', () {
      expect(yuzdeleriDagit([1 / 3, 1 / 3, 1 / 3]), [34, 33, 33]);
    });

    test('yuvarlama toplamı 100 dışına çıkarmaz', () {
      // Eski yöntem: 99,5 → 100 ve 0,5 → 1 (toplam 101).
      expect(yuzdeleriDagit([0.985, 0.015]), [99, 1]);
      expect(yuzdeleriDagit([0.5, 0.5]), [50, 50]);
      expect(yuzdeleriDagit([0.454, 0.273, 0.273]), [46, 27, 27]);
      expect(yuzdeleriDagit([]), isEmpty);
      expect(yuzdeleriDagit([0, 0]), [0, 0]);
      expect(yuzdeleriDagit([1]), [100]);
      final rastgele = math.Random(7);
      for (var t = 0; t < 200; t++) {
        final w = [
          for (var i = 0; i < 2 + rastgele.nextInt(7); i++)
            rastgele.nextDouble()
        ];
        final y = yuzdeleriDagit(w);
        expect(y.fold<int>(0, (a, b) => a + b), 100);
        expect(y.every((x) => x >= 0), isTrue);
      }
    });

    test('ReceteOnerisi.kaynakYuzdeleri ağırlıklı kaynaklar sırasıyla', () {
      final arsiv = _Arsiv()
        ..ekle('R1', const Lab(30, 0, 0), kalemler: {p1: 1})
        ..ekle('R2', const Lab(80, 0, 0), kalemler: {p2: 1});
      final hedef =
          _karisim([(0.5, const Lab(30, 0, 0)), (0.5, const Lab(80, 0, 0))]);
      final o = arsiv.oner(hedef) as ReceteOnerisi;
      expect(o.kaynakYuzdeleri, [50, 50]);
      expect(o.kaynakYuzdeleri, hasLength(o.agirlikliKaynaklar.length));
    });
  });

  group('aday süzgeci', () {
    test('2 adaydan azsa yetersiz veri ve sayı', () {
      final arsiv = _Arsiv()..ekle('R1', _kirmizi, kalemler: {p1: 1});
      final o = arsiv.oner(_kirmizi);
      expect(o, isA<OneriYetersizVeri>());
      expect((o as OneriYetersizVeri).adaySayisi, 1);
      expect((_Arsiv().oner(_kirmizi) as OneriYetersizVeri).adaySayisi, 0);
    });

    test(
        'arşivli, düzeltmesiz, okunamayan, fotoğrafsız ve başka bazdakiler '
        'sayılmaz', () {
      final arsiv = _Arsiv()
        ..ekle('R1', _kirmizi, kalemler: {p1: 1})
        ..ekle('A', _kirmizi, arsivli: true)
        ..ekle('D', _kirmizi, duzeltme: const Duzeltmesiz())
        ..ekle('O', _kirmizi, duzeltme: const DuzeltmeOkunamadi('{bozuk'))
        ..ekle('F', null)
        ..ekle('K', _kirmizi, kalemler: {})
        ..ekle('B', _kirmizi, baz: 'baz2');
      expect((arsiv.oner(_kirmizi) as OneriYetersizVeri).adaySayisi, 1);
      expect(
          (arsiv.oner(_kirmizi, baz: 'baz2') as OneriYetersizVeri).adaySayisi,
          1);
    });

    test('başka bazdaki tam eşleşme kullanılmaz', () {
      final arsiv = _Arsiv()
        ..ekle('B', _mor, baz: 'baz2', kalemler: {p4: 1})
        ..ekle('R1', _kirmizi, kalemler: {p1: 1})
        ..ekle('R2', _turuncu, kalemler: {p2: 1});
      final o = arsiv.oner(_mor) as ReceteOnerisi;
      expect(o.adaySayisi, 2);
      expect(o.kaynaklar.map((k) => k.detay.recete.kod),
          unorderedEquals(['R1', 'R2']));
      expect(_phr(o, 'p4'), isNull);
    });

    test('oneriAdaySayilari: baz başına aynı kural', () {
      final arsiv = _Arsiv()
        ..ekle('R1', _kirmizi)
        ..ekle('R2', _turuncu)
        ..ekle('A', _kirmizi, arsivli: true)
        ..ekle('D', _kirmizi, duzeltme: const Duzeltmesiz())
        ..ekle('K', _kirmizi, kalemler: {})
        ..ekle('F', null)
        ..ekle('B', _mor, baz: 'baz2')
        ..ekle('C', _mor, baz: 'baz3', arsivli: true);
      expect(
        oneriAdaySayilari(
            receteler: arsiv.receteler, anaFotolar: arsiv.fotolar),
        {'baz1': 2, 'baz2': 1},
      );
    });

    test('referanslı düzeltme de aday sayılır', () {
      const referansli = ReferansliDuzeltme(
        beyaz: ReferansNoktasi(x: 0.1, y: 0.1, rgb: Srgb(0.9, 0.9, 0.9)),
        gri: ReferansNoktasi(x: 0.2, y: 0.2, rgb: Srgb(0.5, 0.5, 0.5)),
      );
      final arsiv = _Arsiv()
        ..ekle('R1', _kirmizi, duzeltme: referansli)
        ..ekle('R2', _turuncu);
      expect(arsiv.oner(_kirmizi), isA<ReceteOnerisi>());
    });

    test('k en yakın komşuyu alır ve 2…8 arasına kırpılır', () {
      final arsiv = _Arsiv();
      for (var i = 0; i < 12; i++) {
        arsiv.ekle(
            'R${i.toString().padLeft(2, '0')}', Lab(50 + i.toDouble(), 10, 10));
      }
      final hedef = const Lab(50, 10, 10);
      expect((arsiv.oner(hedef) as ReceteOnerisi).kaynaklar, hasLength(4));
      expect(
          (arsiv.oner(hedef, k: 1) as ReceteOnerisi).kaynaklar, hasLength(2));
      expect(
          (arsiv.oner(hedef, k: 50) as ReceteOnerisi).kaynaklar, hasLength(8));
      final o = arsiv.oner(hedef, k: 3) as ReceteOnerisi;
      expect(o.adaySayisi, 12);
      expect(o.kaynaklar.map((k) => k.detay.recete.kod),
          unorderedEquals(['R00', 'R01', 'R02']));
    });
  });

  group('phr yuvarlama ve sıra', () {
    test('3 ondalığa yuvarlanır, yuvarlanınca 0 olan atılır', () {
      final arsiv = _Arsiv()
        ..ekle('R1', _kirmizi,
            kalemler: {p1: 1.2345, p2: 0.0009, p3: 0.0031, p4: 0.0013})
        ..ekle('R2', _turuncu, kalemler: {p1: 1.2347});
      final hedef = _karisim([(0.5, _kirmizi), (0.5, _turuncu)]);
      final o = arsiv.oner(hedef) as ReceteOnerisi;
      expect(_agirlik(o, 'R1'), closeTo(0.5, 1e-6));
      expect(_phr(o, 'p1'), 1.235); // 1,2346
      expect(_phr(o, 'p2'), isNull); // 0,00045
      expect(_phr(o, 'p3'), 0.002); // 0,00155
      expect(_phr(o, 'p4'), 0.001); // 0,00065
      final p1Kalem = o.kalemler.first;
      expect(p1Kalem.hamPhr, closeTo(1.2346, 1e-9));
      // Toplam yuvarlanmamışlardan: 1,2346 + 0,00155 + 0,00065 = 1,2368.
      expect(o.toplamPhr, 1.237);
    });

    test('eşit phr kodla sıralanır', () {
      final pb = _pigment('b');
      final pa = _pigment('a');
      final arsiv = _Arsiv()
        ..ekle('R1', _kirmizi, kalemler: {pb: 1, pa: 1})
        ..ekle('R2', _turuncu);
      final o = arsiv.oner(_kirmizi) as ReceteOnerisi;
      expect(o.kalemler.map((k) => k.pigment.kod), ['A', 'B']);
    });
  });

  group('uyarılar ve ön doldurma', () {
    test('arşivli ve stokta olmayan pigment, düzeltme uyuşmazlığı', () {
      final arsivli = _pigment('ar', arsivli: true, stokta: false);
      final stoksuz = _pigment('st', stokta: false);
      final arsiv = _Arsiv()
        ..ekle('R1', _kirmizi, kalemler: {p1: 2, arsivli: 1, stoksuz: 0.5})
        ..ekle('R2', _turuncu, kalemler: {p2: 1});
      final o = arsiv.oner(_kirmizi, duzeltme: HedefDuzeltmesi.duzeltmesiz)
          as ReceteOnerisi;
      expect(o.uyarilar.map((u) => (u.tur, u.pigment?.id)), [
        (OneriUyariTuru.duzeltmeUyumsuz, null),
        (OneriUyariTuru.arsivliPigment, 'ar'),
        (OneriUyariTuru.stoktaYokPigment, 'st'),
      ]);

      expect(o.hedefDuzeltmesiz, isTrue);
      expect(o.arsivliCikarilan.map((k) => (k.pigment.id, k.oranPhr)),
          [('ar', 1.0)]);

      final form = oneriFormDegerleri(o);
      expect(form.durum, ReceteDurumu.deneme);
      expect(form.bazMalzemeId, 'baz1');
      expect(form.arsivliCikarilan.single.pigment.id, 'ar');
      // Arşivli pigment kaleme alınmaz; stoksuz kalır; öneri sırası.
      expect(form.kalemler.map((k) => (k.pigmentId, k.oranPhr)),
          [('p1', 2.0), ('st', 0.5)]);
    });

    test('düzeltmeli hedef ve temiz pigmentler: uyarı yok', () {
      final arsiv = _Arsiv()
        ..ekle('R1', _kirmizi, kalemler: {p1: 1})
        ..ekle('R2', _turuncu, kalemler: {p2: 1});
      expect((arsiv.oner(_kirmizi) as ReceteOnerisi).uyarilar, isEmpty);
    });
  });

  test('belirlenimci: girdi sırası sonucu değiştirmez', () {
    final rastgele = math.Random(7);
    final arsiv = _Arsiv();
    for (var i = 0; i < 40; i++) {
      arsiv.ekle(
        'R$i',
        Lab(30 + rastgele.nextDouble() * 40, rastgele.nextDouble() * 60 - 30,
            rastgele.nextDouble() * 60 - 30),
        kalemler: {p1: rastgele.nextDouble() * 3, p2: rastgele.nextDouble()},
      );
    }
    // Eşit renkli iki reçete: kodla sıralanır.
    arsiv
      ..ekle('Z2', const Lab(50, 5, 5))
      ..ekle('Z1', const Lab(50, 5, 5));
    const hedef = Lab(50, 5, 5);
    final a = arsiv.oner(hedef, k: 6) as ReceteOnerisi;
    final karisik = [...arsiv.receteler]..shuffle(math.Random(1));
    final b = arsiv.oner(hedef, k: 6, sira: karisik) as ReceteOnerisi;
    expect(b.kaynaklar.map((k) => (k.detay.recete.kod, k.agirlik)),
        a.kaynaklar.map((k) => (k.detay.recete.kod, k.agirlik)));
    expect(b.kalemler.map((k) => (k.pigment.id, k.oranPhr)),
        a.kalemler.map((k) => (k.pigment.id, k.oranPhr)));
    expect(b.tahminiLab, a.tahminiLab);
    expect(a.kaynaklar.first.detay.recete.kod, 'Z1');
  });

  test('başarım: 1000 reçete, k = 8, < 100 ms', () {
    final rastgele = math.Random(42);
    final pigmentler = [for (var i = 0; i < 30; i++) _pigment('p$i')];
    final arsiv = _Arsiv();
    for (var i = 0; i < 1000; i++) {
      arsiv.ekle(
        'R$i',
        Lab(rastgele.nextDouble() * 100, rastgele.nextDouble() * 200 - 100,
            rastgele.nextDouble() * 200 - 100),
        kalemler: {
          for (var j = 0; j < 4; j++)
            pigmentler[rastgele.nextInt(30)]: rastgele.nextDouble() * 5,
        },
      );
    }
    const hedef = Lab(45, 12, -8);
    arsiv.oner(hedef, k: 8); // ısınma
    final saat = Stopwatch()..start();
    final o = arsiv.oner(hedef, k: 8);
    saat.stop();
    expect(o, isA<ReceteOnerisi>());
    expect(saat.elapsedMilliseconds, lessThan(100));
  });
}
