import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:renk_recetesi/app.dart';
import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/router/yonlendirici.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';

import '../yardimcilar/bellek_pigment_deposu.dart';
import '../yardimcilar/test_uygulamasi.dart';

// Pigment UI test raporundaki bulguların düzeltmeleri
// (docs/test-raporlari/ui-pigment-2026-12-06.md): UI-101, UI-102, UI-103,
// UI-106.

final _titan = ornekPigment(
  kod: 'P001',
  ad: 'Titan Beyazı',
  renkAilesi: RenkAilesi.beyaz,
);
final _kromArsivde = ornekPigment(
  kod: 'P007',
  ad: 'Krom Sarı',
  renkAilesi: RenkAilesi.sari,
  arsivlendi: true,
);

Future<void> _pigmentlereGit(
  WidgetTester tester, {
  List<Pigment> pigmentler = const [],
}) async {
  tester.view.physicalSize = const Size(400, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    testUygulamasi(pigmentDeposu: BellekPigmentDeposu(pigmentler)),
  );
  await tester.pumpAndSettle();
  await tester.tap(
    find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(Metinler.pigmentler),
    ),
  );
  await tester.pumpAndSettle();
}

GoRouter _yonlendirici(WidgetTester tester) => ProviderScope.containerOf(
      tester.element(find.byType(RenkRecetesiUygulamasi)),
    ).read(yonlendiriciProvider);

Finder _alan(String etiket) => find.widgetWithText(TextFormField, etiket);

/// Alanın içindeki `TextField`'ın süslemesi.
InputDecoration _susleme(WidgetTester tester, String etiket) => tester
    .widget<TextField>(
      find.descendant(of: _alan(etiket), matching: find.byType(TextField)),
    )
    .decoration!;

void main() {
  group('UI-101: adres değişikliği (web geri tuşu) kaydedilmemişi sorar', () {
    testWidgets('değişiklik varsa onExit diyaloğu: Vazgeç formda tutar',
        (tester) async {
      await _pigmentlereGit(tester);
      await tester.tap(find.text(Metinler.yeniPigment));
      await tester.pumpAndSettle();
      await tester.enterText(_alan(Metinler.kod), 'P009');
      await tester.pump();

      // Tarayıcının geri tuşu yönlendiriciye yeni adres olarak gelir.
      _yonlendirici(tester).go(Yollar.pigmentler);
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text(Metinler.kaydetmedenCikBaslik), findsOneWidget);
      await tester.tap(find.text(Metinler.vazgec));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.widgetWithText(AppBar, Metinler.yeniPigment), findsOneWidget);
      expect(find.text('P009'), findsOneWidget);

      // Uygulama içi geri: PopScope sorar, onExit ikinci kez sormaz.
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(find.text(Metinler.cik));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text(Metinler.pigmentlerBosBaslik), findsOneWidget);
    });

    testWidgets('değişiklik varsa onExit diyaloğu: Çık listeye döner',
        (tester) async {
      await _pigmentlereGit(tester, pigmentler: [_titan]);
      await tester.tap(find.text('P001 · Titan Beyazı'));
      await tester.pumpAndSettle();
      await tester.enterText(_alan(Metinler.ad), 'Başka ad');
      await tester.pump();

      _yonlendirici(tester).go(Yollar.pigmentler);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(find.text(Metinler.cik));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('P001 · Titan Beyazı'), findsOneWidget);
    });

    testWidgets('değişiklik yoksa adres değişikliğinde diyalog çıkmaz',
        (tester) async {
      await _pigmentlereGit(tester);
      await tester.tap(find.text(Metinler.yeniPigment));
      await tester.pumpAndSettle();

      _yonlendirici(tester).go(Yollar.pigmentler);
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text(Metinler.pigmentlerBosBaslik), findsOneWidget);
    });
  });

  testWidgets('UI-102: isteğe bağlı alanlar etikette değil, yardım metninde',
      (tester) async {
    await _pigmentlereGit(tester);
    await tester.tap(find.text(Metinler.yeniPigment));
    await tester.pumpAndSettle();

    expect(find.textContaining('(isteğe bağlı)'), findsNothing);
    expect(find.text(Metinler.istegeBagli), findsNWidgets(4));
    for (final etiket in [
      Metinler.tedarikci,
      Metinler.kgFiyati,
      Metinler.isiDayanimi,
      Metinler.notlar,
    ]) {
      final susleme = _susleme(tester, etiket);
      expect(susleme.labelText, etiket);
      expect(susleme.helperText, Metinler.istegeBagli, reason: etiket);
    }
    // Zorunlu alanlarda yardım metni yok.
    expect(_susleme(tester, Metinler.kod).helperText, isNull);
    expect(_susleme(tester, Metinler.ad).helperText, isNull);
  });

  testWidgets('UI-103: arşiv sayfasının başlığı "Pigment arşivi"; bağlantı '
      'metni aynı', (tester) async {
    await _pigmentlereGit(tester, pigmentler: [_titan, _kromArsivde]);
    expect(find.text(Metinler.arsivlenenPigmentler(1)), findsOneWidget);

    await tester.tap(find.text(Metinler.arsivlenenPigmentler(1)));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(AppBar, 'Pigment arşivi'), findsOneWidget);
    expect(find.text('P007 · Krom Sarı'), findsOneWidget);
  });

  testWidgets('UI-106: bulunamadı sayfasının AppBar başlığı "Pigment"',
      (tester) async {
    await _pigmentlereGit(tester, pigmentler: [_titan]);
    _yonlendirici(tester).go('/pigmentler/olmayan-kimlik');
    await tester.pumpAndSettle();

    expect(find.text(Metinler.pigmentBulunamadiBaslik), findsOneWidget);
    expect(find.widgetWithText(AppBar, 'Pigment'), findsOneWidget);
    expect(find.text(Metinler.pigmentiDuzenle), findsNothing);
  });
}
