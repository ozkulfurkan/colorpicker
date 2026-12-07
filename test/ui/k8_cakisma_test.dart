// Çakışma kartı (TASARIM 15.4): başkası kaydı değiştirdiyse kaydetme
// reddedilir, form açık kalır, "Güncel hâlini yükle" onaydan sonra formu
// kaydın güncel hâliyle yeniden açar; kayıt arşivlendiyse üst listeye.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/app.dart';
import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/router/yonlendirici.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/widgets/cakisma_karti.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';

import '../fotograflar/ortak.dart';
import '../yardimcilar/bellek_baz_malzeme_deposu.dart';
import '../yardimcilar/bellek_pigment_deposu.dart';
import '../yardimcilar/test_uygulamasi.dart';

Future<void> _ac(WidgetTester tester, Widget uygulama, String yol) async {
  tester.view.physicalSize = const Size(400, 1800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(uygulama);
  await tester.pumpAndSettle();
  ProviderScope.containerOf(
    tester.element(find.byType(RenkRecetesiUygulamasi)),
  ).read(yonlendiriciProvider).push(yol);
  await tester.pumpAndSettle();
}

Finder _alan(String etiket) => find.widgetWithText(TextFormField, etiket);

String _metin(WidgetTester tester, String etiket) =>
    tester.widget<TextFormField>(_alan(etiket)).controller!.text;

Future<void> _kaydet(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(FilledButton, Metinler.kaydet));
  await tester.pumpAndSettle();
}

Future<void> _guncelHaliniYukle(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(OutlinedButton, Metinler.guncelHaliniYukle));
  await tester.pumpAndSettle();
  expect(find.text(Metinler.degisikliklerSilinsinMi), findsOneWidget);
  await tester.tap(find.descendant(
    of: find.byType(AlertDialog),
    matching: find.text(Metinler.guncelHaliniYukle),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('baz malzeme: çakışma kartı, Vazgeç yazılanları korur, '
      'onay güncel hâli yükler', (tester) async {
    final b = ornekBazMalzeme(kod: 'OZEL', ad: 'Özel');
    final depo = BellekBazMalzemeDeposu([b]);
    await _ac(tester, testUygulamasi(bazMalzemeDeposu: depo),
        Yollar.bazMalzemeDuzenle(b.id));

    // Başkası değiştirdi.
    await depo.guncelle(b.id,
        BazMalzemeGirdisi(kod: 'OZEL', ad: 'Sunucudaki', tip: b.tip));
    await tester.enterText(_alan(Metinler.ad), 'Benim yazdığım');
    await _kaydet(tester);

    expect(find.byType(CakismaKarti), findsOneWidget);
    expect(find.text(Metinler.cakisma), findsOneWidget);
    expect(_metin(tester, Metinler.ad), 'Benim yazdığım');

    // Vazgeç: form değişmez.
    await tester.tap(find.widgetWithText(OutlinedButton, Metinler.guncelHaliniYukle));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Metinler.vazgec));
    await tester.pumpAndSettle();
    expect(_metin(tester, Metinler.ad), 'Benim yazdığım');

    await _guncelHaliniYukle(tester);
    expect(find.byType(CakismaKarti), findsNothing);
    expect(_metin(tester, Metinler.ad), 'Sunucudaki');

    // Artık kaydedilebilir.
    await tester.enterText(_alan(Metinler.ad), 'Son hâl');
    await _kaydet(tester);
    expect((await depo.getir(b.id))!.ad, 'Son hâl');
  });

  testWidgets('pigment: arada arşivlendiyse "Bu kayıt artık yok" ve listeye',
      (tester) async {
    final p = ornekPigment(kod: 'P1');
    final depo = BellekPigmentDeposu([p]);
    await _ac(tester, testUygulamasi(pigmentDeposu: depo),
        Yollar.pigmentDuzenle(p.id));
    await depo.guncelle(
        p.id,
        PigmentGirdisi(
            kod: 'P1', ad: 'Başka', renkAilesi: p.renkAilesi, tip: p.tip));
    await depo.arsivle(p.id);
    await tester.enterText(_alan(Metinler.ad), 'Benim');
    await _kaydet(tester);
    expect(find.byType(CakismaKarti), findsOneWidget);

    await _guncelHaliniYukle(tester);
    expect(find.text(Metinler.kayitArtikYok), findsOneWidget);
    expect(find.byType(CakismaKarti), findsNothing);
    expect(find.text(Metinler.pigmentler), findsWidgets);
  });

  testWidgets('reçete: çakışma kartı ve güncel hâl', (tester) async {
    final d = Depolar();
    final id = await d.recete(kod: 'R1', renkAdi: 'Eski ad');
    await _ac(
      tester,
      testUygulamasi(
        bazMalzemeDeposu: d.bazlar,
        pigmentDeposu: d.pigmentler,
        receteDeposu: d.receteler,
        fotografDeposu: d.fotograflar,
      ),
      Yollar.receteDuzenle(id),
    );
    await d.receteler.guncelle(
      id,
      ReceteGirdisi(
        kod: 'R1',
        renkAdi: 'Sunucudaki ad',
        renkAilesi: RenkAilesi.mavi,
        bazMalzemeId: tpr.id,
        durum: ReceteDurumu.deneme,
        kalemler: const [],
      ),
    );
    await tester.enterText(_alan(Metinler.renkAdi), 'Benim adım');
    await _kaydet(tester);
    expect(find.byType(CakismaKarti), findsOneWidget);
    expect(_metin(tester, Metinler.renkAdi), 'Benim adım');

    await _guncelHaliniYukle(tester);
    expect(find.byType(CakismaKarti), findsNothing);
    expect(_metin(tester, Metinler.renkAdi), 'Sunucudaki ad');
  });
}
