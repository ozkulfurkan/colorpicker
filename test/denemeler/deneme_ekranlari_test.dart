// Deneme döngüsü ekranları (docs/TASARIM.md 19). Bütün veriler uydurmadır.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/router/yonlendirici.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/features/denemeler/duzeltme_ekrani.dart';
import 'package:renk_recetesi/features/denemeler/veri/deneme_hesaplari.dart';
import 'package:renk_recetesi/features/formulasyon/veri/hedef.dart';
import 'package:renk_recetesi/features/olcumler/veri/olcum.dart';
import 'package:renk_recetesi/features/receteler/recete_formu_ekrani.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';

import '../formulasyon/uydurma.dart';
import '../yardimcilar/bellek_baz_malzeme_deposu.dart';
import '../yardimcilar/bellek_olcum_deposu.dart';
import '../yardimcilar/bellek_pigment_deposu.dart';
import '../yardimcilar/bellek_recete_deposu.dart';
import '../yardimcilar/sahte_bulut.dart';
import '../yardimcilar/test_uygulamasi.dart';

const _istenen = {0: 2.0, 2: 0.4, 4: 0.12};

/// Bu partide pigmentler farklı güçte.
Map<int, double> _sapmali(Map<int, double> phr) => {
      for (final e in phr.entries)
        e.key: e.value * const {0: 0.9, 2: 0.8, 4: 1.35}[e.key]!,
    };

class _Ortam {
  final dunya = UydurmaDunya();
  late final pigmentler = BellekPigmentDeposu(dunya.pigmentler);
  late final bazlar = BellekBazMalzemeDeposu([dunya.baz]);
  late final receteler =
      BellekReceteDeposu(pigmentler: pigmentler, bazlar: bazlar);
  late final olcumler = BellekOlcumDeposu(receteler);
  late final hedef = RenkHedefi(id: 'hedef-1', renk: dunya.hedef(_istenen));

  Future<ReceteDetayi> ekle(
    String kod,
    Map<int, double> phr, {
    Reflektans? olculen,
    RenkHedefi? hedef,
    double? partiKg,
  }) =>
      receteler.ekle(ReceteGirdisi(
        kod: kod,
        renkAdi: 'Uydurma renk',
        renkAilesi: RenkAilesi.mavi,
        bazMalzemeId: dunya.baz.id,
        partiMiktariKg: partiKg,
        kalemler: [
          for (final e in phr.entries)
            partiKg == null
                ? ReceteKalemGirdisi(pigmentId: 'p${e.key}', oranPhr: e.value)
                : ReceteKalemGirdisi.miktarla(
                    pigmentId: 'p${e.key}',
                    miktar: e.value * partiKg * 10,
                    birim: MiktarBirimi.g,
                    partiKg: partiKg,
                  ),
        ],
        olcum: olculen == null
            ? null
            : OlcumGirdisi(reflektans: olculen, kosullar: dunya.kosullar),
        hedef: hedef,
      ));

  Future<void> arsiv(int sayi) async {
    for (final d in dunya.receteler(sayi)) {
      await ekle(d.recete.kod, {
        for (final k in d.kalemler)
          int.parse(k.pigment.id.substring(1)): k.oranPhr,
      }, olculen: d.gecerliOlcum!.reflektans);
    }
  }

  Future<ReceteDetayi> ilkDeneme({bool olcumlu = true}) => ekle(
        'D001',
        _istenen,
        olculen: olcumlu ? dunya.bas(_sapmali(_istenen)) : null,
        hedef: hedef,
        partiKg: 100,
      );
}

Future<ProviderContainer> _ac(
  WidgetTester t,
  _Ortam o,
  String yol, {
  Size ekran = const Size(400, 4000),
  double yazi = 1,
  bool izleyici = false,
}) async {
  t.view.physicalSize = ekran;
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = yazi;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  await t.pumpWidget(testUygulamasi(
    pigmentDeposu: o.pigmentler,
    bazMalzemeDeposu: o.bazlar,
    receteDeposu: o.receteler,
    olcumDeposu: o.olcumler,
    oturumDeposu: izleyici ? SahteOturumDeposu(oturum: izleyiciOturumu) : null,
  ));
  await t.pumpAndSettle();
  final kap =
      ProviderScope.containerOf(t.element(find.byType(NavigationBar)));
  kap.read(yonlendiriciProvider).go(yol);
  await t.pumpAndSettle();
  return kap;
}

Future<void> _bas(WidgetTester t, String metin) async {
  await t.ensureVisible(find.text(metin).last);
  await t.pumpAndSettle();
  await t.tap(find.text(metin).last);
  await t.pumpAndSettle();
}

void main() {
  testWidgets(
      'döngü: tutmayan deneme → düzelt → 2. deneme → ölç → onayla', (t) async {
    final o = _Ortam();
    await o.arsiv(60);
    final d1 = await o.ilkDeneme();
    await _ac(t, o, Yollar.receteDetay(d1.recete.id));
    expect(find.text(Metinler.denemeTutmadi), findsOneWidget);
    expect(find.textContaining(DenemeFarki.hesapla(d1)!.yon), findsOneWidget);

    await _bas(t, Metinler.denemeyiDuzelt);
    expect(find.byType(DuzeltmeEkrani), findsOneWidget);
    expect(find.text(Metinler.eklenecekler), findsOneWidget);
    await _bas(t, Metinler.yeniSarj);
    expect(find.text(Metinler.tartilacaklar), findsOneWidget);

    await _bas(t, Metinler.sonrakiDenemeKaydet(2));
    expect(find.byType(ReceteFormuEkrani), findsOneWidget);
    expect(find.text('D001-2'), findsOneWidget);
    await _bas(t, Metinler.kaydet);

    final d2 = (await t.runAsync(() => o.receteler.izle().first))!
        .singleWhere((d) => d.recete.kod == 'D001-2');
    expect(d2.recete.denemeNo, 2);
    expect(d2.hedef!.id, o.hedef.id);
    expect(d2.recete.partiMiktariKg, 100);
    expect(find.text(Metinler.denemeOlcumBekliyor), findsOneWidget);
    expect(find.text(Metinler.olculmedi), findsOneWidget);

    // Yeni numune basılıp ölçülür.
    final sonuc = o.dunya.bas(_sapmali({
      for (final k in d2.kalemler)
        int.parse(k.pigment.id.substring(1)): k.oranPhr,
    }));
    await o.olcumler.kaydet(
      d2.recete.id,
      OlcumGirdisi(reflektans: sonuc, kosullar: o.dunya.kosullar),
    );
    await t.pumpAndSettle();
    expect(find.text(Metinler.denemeTuttu), findsOneWidget);
    expect(deltaE2000(o.hedef.renk.lab, sonuc.lab()), lessThan(2));

    await _bas(t, Metinler.onayla);
    final son = await t.runAsync(() => o.receteler.getir(d2.recete.id));
    expect(son!.recete.durum, ReceteDurumu.onayli);
    // Tutmayan deneme silinmez.
    expect(find.byKey(ValueKey('deneme-${d1.recete.id}')), findsOneWidget);
  });

  testWidgets('aynı şarja ekleme: toplam gramlar kaydedilir, azalan yok',
      (t) async {
    final o = _Ortam();
    await o.arsiv(60);
    final d1 = await o.ilkDeneme();
    await _ac(t, o, ReceteKonumu.receteler.duzeltme(d1.recete.id));
    expect(find.text(Metinler.eklenecekler), findsOneWidget);
    await _bas(t, Metinler.sonrakiDenemeKaydet(2));
    await _bas(t, Metinler.kaydet);
    final d2 = (await t.runAsync(() => o.receteler.izle().first))!
        .singleWhere((d) => d.recete.kod == 'D001-2');
    expect(d2.recete.notlar, contains('Aynı şarja eklendi'));
    double gram(ReceteDetayi d, String p) => d.kalemler
        .where((k) => k.pigment.id == p)
        .fold(0, (t, k) => t + k.oranPhr * d.recete.partiMiktariKg! * 10);
    for (final p in ['p0', 'p2', 'p4']) {
      expect(gram(d2, p), greaterThanOrEqualTo(gram(d1, p) - 1e-6));
    }
  });

  testWidgets('tutmadan onay sorulur; ölçülmemiş denemede düğme yok',
      (t) async {
    final o = _Ortam();
    final d1 = await o.ilkDeneme();
    await _ac(t, o, Yollar.receteDetay(d1.recete.id));
    await _bas(t, Metinler.onayla);
    expect(find.text(Metinler.tutmadanOnayBaslik), findsOneWidget);
    await _bas(t, Metinler.onayla);
    expect((await t.runAsync(() => o.receteler.getir(d1.recete.id)))!
        .recete.durum, ReceteDurumu.onayli);

    final o2 = _Ortam();
    final d = await o2.ilkDeneme(olcumlu: false);
    await _ac(t, o2, Yollar.receteDetay(d.recete.id));
    expect(find.text(Metinler.onayla), findsNothing);
    expect(find.text(Metinler.denemeOlcumBekliyor), findsOneWidget);
  });

  testWidgets('son deneme arşivlenince önceki düzeltilebilir', (t) async {
    final o = _Ortam();
    final d1 = await o.ilkDeneme();
    final d2 = await o.ekle('D001-2', _istenen, hedef: o.hedef, partiKg: 100);
    await _ac(t, o, Yollar.receteDetay(d1.recete.id));
    expect(find.text(Metinler.denemeyiDuzelt), findsNothing);
    await o.receteler.arsivle(d2.recete.id);
    await t.pumpAndSettle();
    expect(find.text(Metinler.denemeyiDuzelt), findsOneWidget);
    expect(find.textContaining(Metinler.denemeArsivde), findsOneWidget);
  });

  testWidgets('şarjda arşivli pigment varsa ekleme kaydedilmez', (t) async {
    final o = _Ortam();
    await o.arsiv(60);
    final d1 = await o.ilkDeneme();
    await o.pigmentler.arsivle('p4');
    await _ac(t, o, ReceteKonumu.receteler.duzeltme(d1.recete.id));
    if (find.text(Metinler.tartilacaklar).evaluate().isNotEmpty) {
      await _bas(t, Metinler.ayniSarjaEkle);
    }
    expect(find.textContaining('arşivdeki pigment var'), findsOneWidget);
    expect(find.text(Metinler.sonrakiDenemeKaydet(2)), findsNothing);
  });

  testWidgets('modele katma: ölçüm menüsünden çıkarılır', (t) async {
    final o = _Ortam();
    final d1 = await o.ilkDeneme();
    await _ac(t, o, Yollar.receteDetay(d1.recete.id));
    await t.ensureVisible(find.byIcon(Icons.more_vert).last);
    await t.tap(find.byIcon(Icons.more_vert).last);
    await t.pumpAndSettle();
    await _bas(t, Metinler.modeleKatma);
    expect(find.text(Metinler.modeleKatilmiyor), findsOneWidget);
    expect(o.receteler.olcumler[d1.recete.id]!.single.modeleDahil, isFalse);
  });

  testWidgets('model yetersizse düzeltme nedeni söylenir', (t) async {
    final o = _Ortam();
    final d1 = await o.ilkDeneme();
    await _ac(t, o, ReceteKonumu.receteler.duzeltme(d1.recete.id));
    expect(find.textContaining('en az 12'), findsOneWidget);
    expect(find.text(Metinler.sonrakiDenemeKaydet(2)), findsNothing);
  });

  testWidgets('model durumunda ilk denemede tutma oranı', (t) async {
    final o = _Ortam();
    await o.ilkDeneme();
    await _ac(t, o, Yollar.modelDurumu);
    expect(find.text(Metinler.ilkDenemedeTutan), findsOneWidget);
    expect(find.text(Metinler.ilkDenemeOrani(1, 0, 0)), findsOneWidget);
  });

  testWidgets('izleyici görür, değiştiremez', (t) async {
    final o = _Ortam();
    final d1 = await o.ilkDeneme();
    await _ac(t, o, Yollar.receteDetay(d1.recete.id), izleyici: true);
    expect(find.text(Metinler.denemeTutmadi), findsOneWidget);
    expect(find.text(Metinler.denemeyiDuzelt), findsNothing);
    expect(find.text(Metinler.onayla), findsNothing);
  });

  testWidgets('küçük telefon, 1,3× yazı: taşma yok', (t) async {
    final o = _Ortam();
    await o.arsiv(60);
    final d1 = await o.ilkDeneme();
    final kap = await _ac(t, o, Yollar.receteDetay(d1.recete.id),
        ekran: const Size(360, 640), yazi: 1.3);
    expect(t.takeException(), isNull);
    kap
        .read(yonlendiriciProvider)
        .go(ReceteKonumu.receteler.duzeltme(d1.recete.id));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    await t.drag(find.byType(ListView).last, const Offset(0, -900));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });
}
