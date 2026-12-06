import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:renk_recetesi/app.dart';
import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/router/yonlendirici.dart';

import '../yardimcilar/test_uygulamasi.dart';

// go_router 18 ile web adres davranışı (K2½): bilinmeyen adres Reçeteler'e
// döner; adresler büyük/küçük harfe duyarlıdır (go_router 15'ten beri).

GoRouter _yonlendirici(WidgetTester tester) => ProviderScope.containerOf(
      tester.element(find.byType(RenkRecetesiUygulamasi)),
    ).read(yonlendiriciProvider);

String _adres(WidgetTester tester) =>
    _yonlendirici(tester).routerDelegate.currentConfiguration.uri.toString();

Future<void> _ac(WidgetTester tester) async {
  await tester.pumpWidget(testUygulamasi());
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Açılış adresi Reçeteler', (tester) async {
    await _ac(tester);
    expect(_adres(tester), Yollar.receteler);
  });

  testWidgets('Doğrudan adres: pigment arşivi açılır', (tester) async {
    await _ac(tester);
    _yonlendirici(tester).go(Yollar.pigmentArsiv);
    await tester.pumpAndSettle();
    expect(_adres(tester), Yollar.pigmentArsiv);
    expect(find.widgetWithText(AppBar, Metinler.pigmentArsiviBaslik),
        findsOneWidget);
  });

  testWidgets('Bilinmeyen adres Reçeteler\'e döner', (tester) async {
    await _ac(tester);
    _yonlendirici(tester).go(Yollar.pigmentler);
    await tester.pumpAndSettle();
    _yonlendirici(tester).go('/boyle-bir-sayfa-yok');
    await tester.pumpAndSettle();
    expect(_adres(tester), Yollar.receteler);
  });

  testWidgets('Büyük harfli adres eşleşmez, Reçeteler\'e döner',
      (tester) async {
    await _ac(tester);
    _yonlendirici(tester).go('/PIGMENTLER/ARSIV');
    await tester.pumpAndSettle();
    expect(_adres(tester), Yollar.receteler);
    expect(find.widgetWithText(AppBar, Metinler.pigmentArsiviBaslik),
        findsNothing);
  });
}
