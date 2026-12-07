import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/app.dart';
import 'package:renk_recetesi/core/veri/yeniden_deneme.dart';
import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/veri/veritabani.dart';
import 'package:renk_recetesi/core/veri/veritabani_provider.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/drift_baz_malzeme_deposu.dart';

import '../yardimcilar/sahte_bulut.dart';

// Baz malzeme ekranları gerçek Drift deposuyla (bellek içi SQLite):
// varsayılan 5 kayıt listede mi, formdan eklenen veritabanında kalıcı mı?

Future<void> _agaciSokVeKapat(WidgetTester tester, Veritabani db) async {
  // Drift akışları kapanırken sıfır süreli bir zamanlayıcı kurar; ağaç
  // sökülüp bir kare ilerletilmezse "bekleyen Timer" hatası çıkar.
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(milliseconds: 10));
  await db.close();
}

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  testWidgets('Drift: varsayılan 5 kayıt koda göre; eklenen ve arşivlenen '
      'kalıcı', (tester) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final db = Veritabani(NativeDatabase.memory());
    final depo = DriftBazMalzemeDeposu(db);

    await tester.pumpWidget(
      ProviderScope(
        retry: yenidenDenemeYok,
        overrides: [
          ...bulutTestOverrides(),
          veritabaniProvider.overrideWithValue(db),
        ],
        child: const RenkRecetesiUygulamasi(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(Metinler.ayarlar));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Metinler.bazMalzemeler));
    await tester.pumpAndSettle();

    const sira = [
      'DIGER · Diğer',
      'PVC-AIR · PVC Airblow',
      'PVC-MIK · PVC Mikrolayt',
      'TPR · TPR',
      'TPU · TPU',
    ];
    var oncekiY = -1.0;
    for (final baslik in sira) {
      expect(find.text(baslik), findsOneWidget, reason: baslik);
      final y = tester.getTopLeft(find.text(baslik)).dy;
      expect(y, greaterThan(oncekiY), reason: baslik);
      oncekiY = y;
    }

    // Formdan ekle.
    await tester.tap(find.text(Metinler.yeniBazMalzeme));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, Metinler.kod),
      'eva',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, Metinler.ad),
      'EVA',
    );
    await tester.tap(find.byType(DropdownButton<BazMalzemeTipi>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Diğer').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, Metinler.kaydet));
    await tester.pumpAndSettle();

    expect(find.text('EVA · EVA'), findsOneWidget);
    final kayitlar = (await tester.runAsync(depo.listele))!;
    expect(kayitlar.map((b) => b.kod), contains('EVA'));
    expect(kayitlar, hasLength(6));

    // Aynı kod ikinci kez: alan altında hata.
    await tester.tap(find.text(Metinler.yeniBazMalzeme));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, Metinler.kod),
      'TPU',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, Metinler.ad),
      'Kopya',
    );
    await tester.tap(find.byType(DropdownButton<BazMalzemeTipi>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('TPU').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, Metinler.kaydet));
    await tester.pumpAndSettle();
    expect(find.text(Metinler.kodZatenVar('TPU')), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Metinler.cik));
    await tester.pumpAndSettle();

    // Arşivle: listeden kalkar, veritabanında arşivli.
    await tester.tap(find.text('TPR · TPR'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(Metinler.arsivle));
    await tester.tap(find.text(Metinler.arsivle));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text(Metinler.arsivle),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('TPR · TPR'), findsNothing);
    expect(find.text(Metinler.arsivlenenBazMalzemeler(1)), findsOneWidget);
    final etkinler = (await tester.runAsync(depo.listele))!;
    expect(etkinler.map((b) => b.kod), isNot(contains('TPR')));

    await _agaciSokVeKapat(tester, db);
  });
}
