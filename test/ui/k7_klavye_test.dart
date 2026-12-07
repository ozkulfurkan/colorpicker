import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/router/yonlendirici.dart';
import 'package:renk_recetesi/core/widgets/kaydet_cubugu.dart';

import '../yardimcilar/test_uygulamasi.dart';

// UI-202 (docs/test-raporlari/ui-k1-2026-12-06.md): yatay küçük iPhone'da
// klavye açıkken formlar. Klavye açık ve iskelete kalan yükseklik kısaysa
// "Kaydet" alt çubuktan gövdenin sonuna taşınır; gövde kaydırılabilir kalır.

const _yatay = Size(667, 375);
const _klavye = 200.0;

Future<void> _formuAc(WidgetTester tester, String yol, Size boyut) async {
  tester.view.physicalSize = boyut;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(testUygulamasi());
  await tester.pumpAndSettle();
  ProviderScope.containerOf(tester.element(find.byType(MaterialApp)))
      .read(yonlendiriciProvider)
      .go(yol);
  await tester.pumpAndSettle();
}

Finder get _odakliAlan => find.byWidgetPredicate(
      (w) => w is EditableText && w.focusNode.hasFocus,
    );

/// Kaydet çubuğunun sabit (alt) biçimi var mı.
Finder get _altCubuk => find.byWidgetPredicate(
      (w) => w is KaydetCubugu && !w.govdede,
    );

Finder get _govdedeki => find.byWidgetPredicate(
      (w) => w is KaydetCubugu && w.govdede,
    );

void main() {
  final formlar = <String, (String, String)>{
    'Pigment formu': (Yollar.pigmentYeni, Metinler.kaydet),
    'Baz malzeme formu': (Yollar.bazMalzemeYeni, Metinler.kaydet),
    'Reçete formu': (Yollar.receteYeni, Metinler.kaydet),
    'L*a*b* gir': (Yollar.renkBulLab, Metinler.renkBulButon),
  };

  group('UI-202: 667 × 375 yatay, klavye açık', () {
    for (final MapEntry(key: ad, value: (yol, metin)) in formlar.entries) {
      testWidgets(
          '$ad: gövde en az 100 px, odaklı alan görünür, '
          '"$metin" gövdede kaydırılarak ulaşılır', (tester) async {
        await _formuAc(tester, yol, _yatay);
        expect(_altCubuk, findsOneWidget, reason: 'klavye kapalıyken çubuk');

        // Odak ilk yazı alanında (yeni kayıtta autofocus; reçetede elle).
        if (_odakliAlan.evaluate().isEmpty) {
          await tester.tap(find.byType(EditableText).first);
          await tester.pump();
        }
        tester.view.viewInsets = const FakeViewPadding(bottom: _klavye);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final govde = tester.getRect(find.byType(SingleChildScrollView).first);
        expect(govde.height, greaterThanOrEqualTo(100));
        expect(govde.bottom, lessThanOrEqualTo(_yatay.height - _klavye));
        expect(_altCubuk, findsNothing);
        expect(_govdedeki, findsOneWidget);

        final alan = tester.getRect(_odakliAlan);
        expect(alan.top, greaterThanOrEqualTo(govde.top - 1));
        expect(alan.bottom, lessThanOrEqualTo(govde.bottom + 1));

        final buton = find.widgetWithText(FilledButton, metin);
        await tester.ensureVisible(buton);
        await tester.pumpAndSettle();
        final r = tester.getRect(buton);
        expect(r.top, greaterThanOrEqualTo(govde.top));
        expect(r.bottom, lessThanOrEqualTo(govde.bottom));
        expect(_odakliAlan, findsOneWidget, reason: 'odak kaybolmaz');

        // Klavye kapanınca çubuk alta döner.
        tester.view.resetViewInsets();
        await tester.pumpAndSettle();
        expect(_altCubuk, findsOneWidget);
        expect(_govdedeki, findsNothing);
      });
    }
  });

  testWidgets('dikey 320 × 568, klavye 216: çubuk klavyenin üstünde kalır',
      (tester) async {
    await _formuAc(tester, Yollar.pigmentYeni, const Size(320, 568));
    tester.view.viewInsets = const FakeViewPadding(bottom: 216);
    await tester.pumpAndSettle();
    expect(_altCubuk, findsOneWidget);
    final buton =
        tester.getRect(find.widgetWithText(FilledButton, Metinler.kaydet));
    expect(buton.bottom, lessThanOrEqualTo(568 - 216));
  });
}
