import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/features/formulasyon/veri/baz_modeli.dart';
import 'package:renk_recetesi/features/formulasyon/veri/hedef.dart';
import 'package:renk_recetesi/features/formulasyon/veri/nnls.dart';
import 'package:renk_recetesi/features/formulasyon/veri/recete_ara.dart';
import 'package:renk_recetesi/features/olcumler/veri/olcum.dart';

import 'uydurma.dart';

String _yaz(DogrulamaOzeti? d) => d == null
    ? 'yok'
    : '${d.sayi} reçete, ortanca ${d.ortanca.toStringAsFixed(2)}, '
        '%90 ${d.yuzde90.toStringAsFixed(2)}, '
        'ΔE≤2 %${(d.tutanOran * 100).round()}';

void main() {
  group('negatifsizCoz', () {
    test('kısıtsız çözüm pozitifse onu bulur', () {
      // [2 1;1 3]x = [3;5] → x = (0,8; 1,4)
      final x = negatifsizCoz(
          Float64List.fromList([2, 1, 1, 3]), Float64List.fromList([3, 5]));
      expect(x[0], closeTo(0.8, 1e-12));
      expect(x[1], closeTo(1.4, 1e-12));
    });

    test('negatif çıkacak değişken sıfırda kalır; eniyilik koşulu sağlanır',
        () {
      final rnd = math.Random(5);
      for (var deneme = 0; deneme < 200; deneme++) {
        const n = 6, m = 9;
        final a = List.generate(
            m, (_) => List.generate(n, (_) => rnd.nextDouble() * 2 - 1));
        final b = List.generate(m, (_) => rnd.nextDouble() * 2 - 1);
        final g = Float64List(n * n), h = Float64List(n);
        for (var i = 0; i < n; i++) {
          for (var s = 0; s < m; s++) {
            h[i] += a[s][i] * b[s];
            for (var j = 0; j < n; j++) {
              g[i * n + j] += a[s][i] * a[s][j];
            }
          }
        }
        final x = negatifsizCoz(g, h);
        for (var i = 0; i < n; i++) {
          var t = h[i];
          for (var j = 0; j < n; j++) {
            t -= g[i * n + j] * x[j];
          }
          expect(x[i], greaterThanOrEqualTo(0));
          expect(t, lessThan(1e-7));
          if (x[i] > 0) expect(t.abs(), lessThan(1e-7));
        }
      }
    });
  });

  test('gram tartılabilir basamağa yuvarlanır', () {
    expect(gramYuvarla(0.126), 0.13);
    expect(gramYuvarla(12.34), 12.3);
    expect(gramYuvarla(456.7), 457);
    expect(gramYuvarla(0.004), 0);
  });

  group('Katsayıları bilinen uydurma veri', () {
    final dunya = UydurmaDunya();
    late BazModeli model;
    setUpAll(() async {
      model = await BazModeli.kur(
          receteler: dunya.receteler(120), kosullar: dunya.kosullar);
    });

    test('doğrulama gürültüsüz veride çok iyi, eski yöntemden de iyi', () {
      // ignore: avoid_print
      print('gürültüsüz 120: yeni ${_yaz(model.dogrulama)}; '
          'eski ${_yaz(model.eskiYontem)}');
      expect(model.dusukHassasiyet, isFalse);
      expect(model.eksik, isNull);
      expect(model.dogrulama!.ortanca, lessThan(0.5));
      expect(
          model.dogrulama!.ortanca, lessThan(model.eskiYontem!.ortanca / 2));
    });

    for (final phr in <Map<int, double>>[
      {0: 2, 2: 0.4},
      {0: 1.5, 3: 0.3, 1: 0.04},
      {0: 2.5, 4: 0.15, 5: 0.1},
      {6: 0.9, 7: 0.5, 1: 0.05},
      {0: 1.2, 2: 0.5, 9: 0.2},
    ]) {
      test('pigmentleri ve gramajları geri bulur: $phr', () async {
        final s = await receteAra(
            model: model, hedef: dunya.hedef(phr), sarjKg: 25);
        expect(s, isNotEmpty);
        expect(s.length, lessThanOrEqualTo(3));
        // Aynı rengi veren birden çok pigment takımı olabilir (ucuzu öne
        // geçer); gerçeği en çok üç seçenekten biri olmalı.
        final kimlikler = {for (final p in phr.keys) 'p$p'};
        final bulunan = s.singleWhere((x) =>
            x.kalemler.length == kimlikler.length &&
            x.kalemler.every((k) => kimlikler.contains(k.pigment.id)));
        expect(bulunan.tahminiDeltaE, lessThan(0.5));
        for (final k in bulunan.kalemler) {
          final gercek = phr[int.parse(k.pigment.id.substring(1))]!;
          expect(k.phr, closeTo(gercek, gercek * 0.2), reason: k.pigment.kod);
          expect(k.gram, closeTo(k.phr * 250, 1e-6));
          expect(k.aralikDisi, isFalse);
        }
        final ilk = s.first;
        // Önerinin gerçek dünyada basılmışı hedefe yakın.
        final basilan = dunya.bas({
          for (final k in ilk.kalemler)
            int.parse(k.pigment.id.substring(1)): k.phr,
        });
        expect(deltaE2000(basilan.lab(), dunya.bas(phr).lab()), lessThan(0.5));
        expect(ilk.isiklar.map((i) => i.isik), [Isik.a, Isik.tl84]);
        expect(ilk.maliyet, greaterThan(0));
        expect(ilk.dayanaklar, hasLength(3));
      });
    }

    test('aynı girdi, farklı reçete sırası: aynı sonuç', () async {
      final ters = await BazModeli.kur(
          receteler: dunya.receteler(120).reversed, kosullar: dunya.kosullar);
      final h = dunya.hedef({0: 2, 3: 0.2, 4: 0.1});
      String metin(List<FormulSecenegi> s) => [
            for (final x in s)
              '${x.tahminiDeltaE} ${x.beklenen} '
                  '${[for (final k in x.kalemler) '${k.pigment.id}=${k.gram}']}',
          ].join('\n');
      final a = await receteAra(model: model, hedef: h, sarjKg: 50);
      final b = await receteAra(model: ters, hedef: h, sarjKg: 50);
      expect(metin(a), metin(b));
      expect(ters.dogrulama!.ortanca, model.dogrulama!.ortanca);
    });

    test('stokta olmayan pigment önerilmez', () async {
      final s = await receteAra(
        model: model,
        hedef: dunya.hedef({0: 2, 2: 0.4}),
        sarjKg: 25,
        stokta: (p) => p.id != 'p2',
      );
      expect(s, isNotEmpty);
      for (final x in s) {
        expect(x.kalemler.any((k) => k.pigment.id == 'p2'), isFalse);
      }
    });

    test('yalnız L*a*b* hedefinde de dalga boyu modeli kullanılır', () async {
      final h = dunya.hedef({0: 2, 3: 0.3, 1: 0.03}, egri: false);
      final s = await receteAra(model: model, hedef: h, sarjKg: 25);
      expect(s.first.tahminiDeltaE, lessThan(0.6));
      expect(s.first.isiklar, isEmpty);
    });

    test('ulaşılamayan renk: en yakın sonuç ve büyük tahmini fark', () async {
      const h = FormulasyonHedefi(lab: Lab(60, 90, -90));
      final s = await receteAra(model: model, hedef: h, sarjKg: 25);
      expect(s.first.tahminiDeltaE, greaterThan(5));
      for (final x in s) {
        for (final k in x.kalemler) {
          expect(k.gram, greaterThan(0));
          expect(k.phr, lessThanOrEqualTo(k.aralik.enCok * 1.51));
        }
      }
    });

    test('SCE ölçülmüş hedef SCI modeliyle hesaplanmaz', () async {
      const h = FormulasyonHedefi(
          lab: Lab(60, 0, 0), kosullar: OlcumKosullari(mod: OlcumModu.sce));
      expect(await receteAra(model: model, hedef: h, sarjKg: 25), isEmpty);
    });
  });

  test('gürültülü 300 reçete: doğrulama raporu ve süre', () async {
    final dunya = UydurmaDunya(tohum: 11);
    final receteler = dunya.receteler(300, tartim: 0.02, olcum: 0.008);
    final saat = Stopwatch()..start();
    final model =
        await BazModeli.kur(receteler: receteler, kosullar: dunya.kosullar);
    final modelMs = saat.elapsedMilliseconds;
    saat.reset();
    final gercekler = <double>[], tahminler = <double>[], sinirlar = <double>[];
    final rnd = math.Random(3);
    for (var i = 0; i < 20; i++) {
      final hedef = dunya.hedef({
        0: 1 + rnd.nextDouble() * 2,
        2 + rnd.nextInt(4): 0.1 + 0.4 * rnd.nextDouble(),
        6 + rnd.nextInt(3): 0.1 + 0.5 * rnd.nextDouble(),
      });
      final s = await receteAra(model: model, hedef: hedef, sarjKg: 30);
      final basilan = dunya.bas({
        for (final k in s.first.kalemler)
          int.parse(k.pigment.id.substring(1)): k.phr,
      });
      gercekler.add(deltaE2000(basilan.lab(), hedef.lab));
      tahminler.add(s.first.tahminiDeltaE);
      sinirlar.add(s.first.beklenen.yuzde90);
    }
    final aramaMs = saat.elapsedMilliseconds / 20;
    final ozet = DogrulamaOzeti.hesapla(gercekler)!;
    // ignore: avoid_print
    print('gürültülü 300: yeni ${_yaz(model.dogrulama)}; '
        'eski ${_yaz(model.eskiYontem)}; '
        'düzeltme ${model.sapmaDuzeltmesi}; öneri basılınca ${_yaz(ozet)}; '
        'model $modelMs ms, arama $aramaMs ms');
    expect(model.dogrulama!.sayi, greaterThan(290));
    expect(model.dogrulama!.ortanca, lessThan(1.5));
    expect(ozet.tutanOran, greaterThan(0.9));
    // Beklenen hata dürüst: gerçek fark çoğunlukla sınırın içinde.
    var icinde = 0;
    for (var i = 0; i < 20; i++) {
      if (gercekler[i] <= sinirlar[i]) icinde++;
    }
    expect(icinde, greaterThanOrEqualTo(17));
    expect(modelMs + aramaMs, lessThan(3000));
  });

  test('yalnız L*a*b* olan reçeteler: üç kanal, düşük hassasiyet', () async {
    final dunya = UydurmaDunya();
    final model = await BazModeli.kur(
        receteler: dunya.receteler(150, egri: false), kosullar: dunya.kosullar);
    // ignore: avoid_print
    print('yalnız L*a*b* 150: yeni ${_yaz(model.dogrulama)}; '
        'eski ${_yaz(model.eskiYontem)}');
    expect(model.dusukHassasiyet, isTrue);
    expect(model.dogrulama, isNotNull);
    final s = await receteAra(
        model: model, hedef: dunya.hedef({0: 2, 2: 0.4}), sarjKg: 25);
    expect(s, isNotEmpty);
    expect(s.first.isiklar, isEmpty);
  });

  group('Yetersiz veri', () {
    final dunya = UydurmaDunya();

    test('hiç ölçüm yok ve az reçete', () async {
      final bos =
          await BazModeli.kur(receteler: const [], kosullar: dunya.kosullar);
      expect(bos.eksik, ModelEksigi.azRecete);
      expect(
          await receteAra(
              model: bos, hedef: dunya.hedef({0: 1}), sarjKg: 25),
          isEmpty);
      final az = await BazModeli.kur(
          receteler: dunya.receteler(6), kosullar: dunya.kosullar);
      expect(az.eksik, ModelEksigi.azRecete);
      final tek = await BazModeli.kur(
          receteler: dunya.receteler(1), kosullar: dunya.kosullar);
      expect(tek.eksik, ModelEksigi.azRecete);
    });

    test('farklı koşulda ölçülen reçete sayılır ama öğrenilmez', () async {
      final model = await BazModeli.kur(receteler: [
        ...dunya.receteler(20),
        dunya.recete('x', {0: 1, 2: 0.2},
            kosul: const OlcumKosullari(mod: OlcumModu.sce)),
      ], kosullar: dunya.kosullar);
      expect(model.olculen, 21);
      expect(model.farkliKosul, 1);
      expect(model.numuneler, hasLength(20));
    });

    test('ikiz reçete birlikte dışarıda bırakılır', () async {
      // Pigment yalnız iki özdeş reçetede: başka kanıt yok, sınanamaz.
      final model = await BazModeli.kur(receteler: [
        for (final r in dunya.receteler(40))
          if (!r.kalemler.any((k) => k.pigment.id == 'p8')) r,
        dunya.recete('a', {0: 1, 8: 0.2}),
        dunya.recete('b', {0: 1, 8: 0.2}),
      ], kosullar: dunya.kosullar);
      expect(model.sinanamayan, 2);
      expect(
          model.zayifPigmentler
              .where((z) => z.pigment.id == 'p8')
              .single
              .receteSayisi,
          2);
    });

    test('hep aynı oranda birlikte kullanılan pigmentler ayırt edilemez',
        () async {
      final model = await BazModeli.kur(receteler: [
        for (final r in dunya.receteler(80))
          if (!r.kalemler.any((k) => k.pigment.id == 'p8' ||
              k.pigment.id == 'p9')) r,
        for (var i = 1; i <= 6; i++)
          dunya.recete('c$i', {0: 1.0 + i * 0.3, 8: 0.05 * i, 9: 0.1 * i}),
      ], kosullar: dunya.kosullar);
      final zayif = {
        for (final z in model.zayifPigmentler)
          if (z.birlikte != null) z.pigment.id: z.birlikte!.id,
      };
      expect(zayif['p8'], 'p9');
      expect(zayif['p9'], 'p8');
      expect(model.zayifPigmentler.any((z) => z.pigment.id == 'p0'), isFalse);
    });

    test('en yakın ölçülmüş reçeteler', () {
      final l = enYakinOlculenler(
          dunya.receteler(30), dunya.hedef({0: 2, 2: 0.4}));
      expect(l, hasLength(3));
      expect(l[0].deltaE, lessThanOrEqualTo(l[1].deltaE));
    });
  });

  group('dürüst beklenti', () {
    test('neredeyse aynı bileşimler ve aynı hedefin denemeleri bir sayılır',
        () async {
      final d = UydurmaDunya();
      final tek = await BazModeli.kur(
          receteler: d.receteler(6), kosullar: d.kosullar);
      final ikizli = await BazModeli.kur(
        receteler: [
          ...d.receteler(6),
          for (var i = 0; i < 16; i++)
            d.recete('ikiz$i', {0: 2.0, 2: 0.4 * (1 + i / 1000)}),
        ],
        kosullar: d.kosullar,
      );
      expect(ikizli.dogrulama!.sayi, lessThanOrEqualTo(7));
      expect(tek.eksik, ModelEksigi.azRecete);
      expect(ikizli.eksik, ModelEksigi.azRecete);
      final gruplar = {
        for (final n in ikizli.numuneler)
          if (n.detay.recete.id.startsWith('ikiz')) n.grup,
      };
      expect(gruplar, hasLength(1));
    });

    test('başka ışıkta istenen renk: karşılaştırma aynı koşulda', () async {
      final d = UydurmaDunya();
      for (final egri in [true, false]) {
        final m = await BazModeli.kur(
            receteler: d.receteler(80, egri: egri), kosullar: d.kosullar);
        final r = d.bas({0: 2, 4: 0.2});
        final s = (await receteAra(
          model: m,
          hedef: FormulasyonHedefi(
            lab: r.lab(isik: Isik.a),
            reflektans: r,
            kosullar: const OlcumKosullari(isik: Isik.a),
          ),
          sarjKg: 25,
        ))
            .first;
        expect(s.istenenLab, r.lab(isik: egri ? Isik.a : Isik.d65));
        expect(s.tahminiDeltaE,
            closeTo(deltaE2000(s.istenenLab, s.tahminiLab), 1e-9));
      }
    });

    // Bilinen dünyada öneriyi "basıp" yazılan beklentiyle karşılaştırır.
    for (final (egri, sayi, enAz) in [(true, 60, 0.85), (false, 150, 0.75)]) {
      test('beklenen fark tutuyor (${egri ? 'dalga boyu' : 'L*a*b*'})',
          () async {
        final d = UydurmaDunya();
        final m = await BazModeli.kur(
          receteler:
              d.receteler(sayi, tartim: 0.02, olcum: 0.008, egri: egri),
          kosullar: d.kosullar,
        );
        var icinde = 0, toplam = 0;
        for (final r in UydurmaDunya(tohum: 1007).receteler(60)) {
          final egrisi = r.gecerliOlcum!.reflektans!;
          final s = await receteAra(
            model: m,
            hedef: FormulasyonHedefi(
                lab: egrisi.lab(), reflektans: egri ? egrisi : null),
            sarjKg: 25,
          );
          if (s.isEmpty) continue;
          final gercek = d.bas({
            for (final k in s.first.kalemler)
              int.parse(k.pigment.id.substring(1)): k.phr,
          }).lab();
          toplam++;
          if (deltaE2000(egrisi.lab(), gercek) <= s.first.beklenen.yuzde90) {
            icinde++;
          }
        }
        // ignore: avoid_print
        print('beklenen fark ${egri ? 'egri' : 'lab'}: $icinde / $toplam');
        expect(toplam, greaterThan(20));
        expect(icinde / toplam, greaterThan(enAz));
      });
    }

    // Baz tek başına da açık renklidir: model, açık rengi beyazsız ve birkaç
    // gram pigmentle de "tutturur". O dozlar hiç ölçülmediği için basınca
    // tutmaz; ölçülmüş reçetelere benzeyen bileşim öne geçmeli.
    test('açık renkte hiç ölçülmemiş birkaç gramlık reçete önerilmez',
        () async {
      final d = UydurmaDunya(gucKaybi: 0.12);
      final m = await BazModeli.kur(
        receteler: d.receteler(60, tartim: 0.04, olcum: 0.004),
        kosullar: d.kosullar,
      );
      final farklar = <double>[];
      var icinde = 0, beyazli = 0;
      for (final renk in [2, 3, 4, 5, 6, 7, 8, 9]) {
        for (final miktar in [0.06, 0.12, 0.2]) {
          final lab = d.bas({0: 2.5, 1: 0.01, renk: miktar}).lab();
          final s = await receteAra(
              model: m, hedef: FormulasyonHedefi(lab: lab), sarjKg: 25);
          if (s.isEmpty) continue;
          final phr = {
            for (final k in s.first.kalemler)
              int.parse(k.pigment.id.substring(1)): k.phr,
          };
          final fark = deltaE2000(lab, d.bas(phr).lab());
          farklar.add(fark);
          if (fark <= s.first.beklenen.yuzde90) icinde++;
          if (phr.containsKey(0)) beyazli++;
        }
      }
      farklar.sort();
      // ignore: avoid_print
      print('açık renk: ${farklar.length} öneri, ortanca '
          '${farklar[farklar.length ~/ 2].toStringAsFixed(2)}, en çok '
          '${farklar.last.toStringAsFixed(2)}, sınırda $icinde, '
          'beyazlı $beyazli');
      expect(farklar.length, greaterThan(16));
      expect(farklar[farklar.length ~/ 2], lessThan(1.5));
      expect(icinde / farklar.length, greaterThanOrEqualTo(0.85));
      expect(farklar.last, lessThan(4));
      expect(beyazli, farklar.length);
    });
  });
}
