// Tutmayan denemeyi düzeltme (duzeltme.dart). Bütün veriler uydurmadır.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/features/formulasyon/veri/baz_modeli.dart';
import 'package:renk_recetesi/features/formulasyon/veri/recete_ara.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';

import 'uydurma.dart';

/// Üretimdeki sapma: pigmentler bu partide farklı güçte (model bilmez).
const _guc = {0: 0.9, 1: 1.15, 2: 0.85, 3: 0.8, 4: 1.35, 5: 1.2, 6: 1.15};

Map<int, double> _sapmali(Map<int, double> phr) =>
    {for (final e in phr.entries) e.key: e.value * (_guc[e.key] ?? 1)};

int _no(String id) => int.parse(id.substring(1));

void main() {
  final d = UydurmaDunya();
  late BazModeli model;

  setUpAll(() async {
    model = await BazModeli.kur(
      receteler: d.receteler(100, tartim: 0.01, olcum: 0.004),
      kosullar: d.kosullar,
    );
  });

  ReceteDetayi deneme(Map<int, double> phr, {double kg = 100, bool egri = true}) =>
      d.recete('deneme', phr,
          olculen: d.bas(_sapmali(phr)), egri: egri, partiKg: kg);

  test('1. deneme ΔE ≈ 4: yeni şarj ve aynı şarja ekleme 2 altına iner',
      () async {
    const phr = {0: 2.0, 2: 0.4, 4: 0.12};
    final hedef = d.hedef(phr);
    final ilk = deneme(phr);
    final fark = deltaE2000(hedef.lab, ilk.gecerliOlcum!.lab);
    expect(fark, inInclusiveRange(3.5, 5));

    final s = await denemeyiDuzelt(model: model, hedef: hedef, deneme: ilk);
    expect(s.engel, isNull);

    final yeni = d.bas(_sapmali({
      for (final k in s.yeniSarj!.kalemler) _no(k.pigment.id): k.phr,
    }));
    final ekli = d.bas(_sapmali({
      for (final k in s.ekleme!.sonuc.kalemler) _no(k.pigment.id): k.phr,
    }));
    // ignore: avoid_print
    print('deneme ${fark.toStringAsFixed(2)} → yeni şarj '
        '${deltaE2000(hedef.lab, yeni.lab()).toStringAsFixed(2)}, ekleme '
        '${deltaE2000(hedef.lab, ekli.lab()).toStringAsFixed(2)} '
        '(ek baz ${s.ekleme!.ekBazKg} kg)');
    expect(deltaE2000(hedef.lab, yeni.lab()), lessThan(2));
    expect(deltaE2000(hedef.lab, ekli.lab()), lessThan(2));
  });

  test('ekleme asla negatif değil, eldeki pigment azalmaz; çoğunlukla tutar',
      () async {
    final rnd = math.Random(3);
    var tutan = 0, toplam = 0, kurtarilamayan = 0, yeniTutan = 0, bazli = 0;
    for (final r in UydurmaDunya(tohum: 41).receteler(40)) {
      final istenen = {
        for (final k in r.kalemler) _no(k.pigment.id): k.oranPhr,
      };
      final hedef = d.hedef(istenen);
      final phr = {
        for (final e in istenen.entries)
          e.key: e.value * (0.7 + 0.6 * rnd.nextDouble()),
      };
      final ilk = deneme(phr, kg: 50);
      final s = await denemeyiDuzelt(model: model, hedef: hedef, deneme: ilk);
      toplam++;
      double gercek(FormulSecenegi f) => deltaE2000(
          hedef.lab,
          d
              .bas(_sapmali(
                  {for (final k in f.kalemler) _no(k.pigment.id): k.phr}))
              .lab());
      if (gercek(s.yeniSarj!) <= 2) yeniTutan++;
      final e = s.ekleme;
      if (e == null) {
        kurtarilamayan++;
        continue;
      }
      if (e.ekBazKg > 0) bazli++;
      expect(e.ekBazKg, inInclusiveRange(0, 101));
      expect(e.eklenecekler.every((k) => k.gram > 0), isTrue);
      final yeniKg = 50 + e.ekBazKg;
      for (final k in ilk.kalemler) {
        final sonra =
            e.sonuc.kalemler.singleWhere((x) => x.pigment.id == k.pigment.id);
        final ek = e.eklenecekler
            .where((x) => x.pigment.id == k.pigment.id)
            .fold<double>(0, (t, x) => t + x.gram);
        expect(sonra.gram, closeTo(k.oranPhr * 500 + ek, 1e-6));
        expect(sonra.gram, closeTo(sonra.phr * yeniKg * 10, 1e-6));
      }
      if (gercek(e.sonuc) <= 2) tutan++;
    }
    // ignore: avoid_print
    print('ekleme: $tutan / ${toplam - kurtarilamayan} tuttu ($bazli ek '
        'bazla), $kurtarilamayan kurtarılamaz; yeni şarj $yeniTutan / $toplam');
    expect(tutan / (toplam - kurtarilamayan), greaterThan(0.7));
    expect(yeniTutan / toplam, greaterThan(0.7));
  });

  test('fazla koyu şarj: ham baz miktarını hesaplar', () async {
    const phr = {0: 5.0, 1: 0.12};
    final hedef = d.hedef({0: 5.0, 1: 0.05});
    final s = await denemeyiDuzelt(
        model: model, hedef: hedef, deneme: deneme(phr, kg: 10));
    // ignore: avoid_print
    print('koyu şarj 10 kg: ek baz ${s.ekleme!.ekBazKg} kg, '
        '${[for (final k in s.ekleme!.eklenecekler) '${k.pigment.kod} ${k.gram}']}');
    expect(s.ekleme!.ekBazKg, greaterThan(0));
    expect(s.ekleme!.sonuc.tahminiDeltaE, lessThan(1.7));
  });

  test('kurtarılamayan şarj söylenir, yeni şarj yine verilir', () async {
    final hedef = d.hedef({0: 3.0});
    final s = await denemeyiDuzelt(
        model: model, hedef: hedef, deneme: deneme({1: 0.15, 0: 0.5}));
    expect(s.ekleme, isNull);
    expect(s.yeniSarj, isNotNull);
  });

  test('sonucun yalnız L*a*b*’i varsa da düzeltir; belirlenimci', () async {
    const phr = {0: 2.0, 2: 0.4, 4: 0.12};
    final hedef = d.hedef(phr);
    Future<DuzeltmeSonucu> hesap() => denemeyiDuzelt(
        model: model, hedef: hedef, deneme: deneme(phr, egri: false));
    final a = await hesap(), b = await hesap();
    final yeni = d.bas(_sapmali({
      for (final k in a.yeniSarj!.kalemler) _no(k.pigment.id): k.phr,
    }));
    expect(deltaE2000(hedef.lab, yeni.lab()), lessThan(2));
    expect([for (final k in a.yeniSarj!.kalemler) (k.pigment.id, k.gram)],
        [for (final k in b.yeniSarj!.kalemler) (k.pigment.id, k.gram)]);
  });

  test('pigment stokta yoksa: ya denemeden iyi bir reçete ya da hiç', () async {
    var verilen = 0;
    for (final (n, r) in UydurmaDunya(tohum: 21).receteler(20).indexed) {
      final phr = {for (final k in r.kalemler) _no(k.pigment.id): k.oranPhr};
      final yok = phr.keys.last;
      final k = UydurmaDunya(stoksuz: {yok});
      final kisitli = await BazModeli.kur(
          receteler: k.receteler(100), kosullar: k.kosullar);
      final dn = k.recete('deneme', phr,
          olculen: d.bas(_sapmali(phr)), partiKg: 100);
      final hedef = d.hedef(phr);
      final s =
          await denemeyiDuzelt(model: kisitli, hedef: hedef, deneme: dn);
      final y = s.yeniSarj;
      if (y == null) continue;
      verilen++;
      final fark = deltaE2000(hedef.lab, dn.gecerliOlcum!.lab);
      expect(y.kalemler.any((k) => k.pigment.id == 'p$yok'), isFalse);
      expect(y.tahminiDeltaE, lessThanOrEqualTo(fark > 2 ? fark : 2),
          reason: '$n');
      final gercek = deltaE2000(
          hedef.lab,
          d
              .bas(_sapmali(
                  {for (final k in y.kalemler) _no(k.pigment.id): k.phr}))
              .lab());
      // Beklenti dürüst: gerçek fark yazılan %90 sınırını çok aşmaz.
      expect(gercek, lessThan(y.beklenen.yuzde90 + 3), reason: '$n');
    }
    // ignore: avoid_print
    print('stoksuz pigment: 20 denemenin $verilen tanesinde yeni reçete');
  });

  test('engeller: ölçüm yok, şarj yok, model yetersiz', () async {
    final hedef = d.hedef({0: 2.0});
    final olcumsuz = ReceteDetayi(
      recete: deneme({0: 1.0}).recete,
      bazMalzeme: d.baz,
      kalemler: deneme({0: 1.0}).kalemler,
    );
    expect(
      (await denemeyiDuzelt(model: model, hedef: hedef, deneme: olcumsuz))
          .engel,
      DuzeltmeEngeli.eksikBilgi,
    );
    final az = await BazModeli.kur(
        receteler: d.receteler(4), kosullar: d.kosullar);
    expect(
      (await denemeyiDuzelt(
              model: az, hedef: hedef, deneme: deneme({0: 1.0})))
          .engel,
      DuzeltmeEngeli.modelYetersiz,
    );
  });
}
