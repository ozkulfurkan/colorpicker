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
import 'package:renk_recetesi/features/pigmentler/veri/drift_pigment_deposu.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';

import '../yardimcilar/sahte_bulut.dart';

// Pigment ekranları gerçek Drift deposuyla (bellek içi SQLite): ekranların
// yazdıkları veritabanında kalıcı mı?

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

  testWidgets(
      'Drift: stok kalıcı, eklenen listede, arşivlenen arşiv sayfasında',
      (tester) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final db = Veritabani(NativeDatabase.memory());
    final depo = DriftPigmentDeposu(db);
    final titan = (await tester.runAsync(
      () => depo.ekle(
        PigmentGirdisi(
          kod: 'P001',
          ad: 'Titan Beyazı',
          renkAilesi: RenkAilesi.beyaz,
          tip: PigmentTipi.toz,
        ),
      ),
    ))!;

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
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(Metinler.pigmentler),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('P001 · Titan Beyazı'), findsOneWidget);

    // Stok anahtarı veritabanına yazılır.
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    final sonra = await tester.runAsync(() => depo.getir(titan.id));
    expect(sonra!.stokta, isFalse);
    expect(find.text(Metinler.stokYok), findsOneWidget);

    // Yeni pigment formdan eklenir ve listede görünür.
    await tester.tap(find.text(Metinler.yeniPigment));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, Metinler.kod),
      'p002',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, Metinler.ad),
      'Krom Sarı',
    );
    await tester.tap(find.byType(DropdownButton<RenkAilesi>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sarı').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButton<PigmentTipi>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Toz').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, Metinler.kaydet));
    await tester.pumpAndSettle();

    expect(find.text('P002 · Krom Sarı'), findsOneWidget);
    expect(find.text(Metinler.eklendi('P002')), findsOneWidget);

    // Aynı kod ikinci kez: alan altında hata (depo arşivliler dahil bakar).
    await tester.tap(find.text(Metinler.yeniPigment));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, Metinler.kod),
      'P002',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, Metinler.ad),
      'Kopya',
    );
    await tester.tap(find.byType(DropdownButton<RenkAilesi>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sarı').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButton<PigmentTipi>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Toz').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, Metinler.kaydet));
    await tester.pumpAndSettle();
    expect(find.text(Metinler.kodZatenVar('P002')), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Metinler.cik));
    await tester.pumpAndSettle();

    // Arşivle: listeden kalkar, arşiv sayfasında görünür.
    await tester.tap(find.text('P001 · Titan Beyazı'));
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

    expect(find.text('P001 · Titan Beyazı'), findsNothing);
    await tester.tap(find.text(Metinler.arsivlenenPigmentler(1)));
    await tester.pumpAndSettle();
    expect(find.text('P001 · Titan Beyazı'), findsOneWidget);

    final arsivde = await tester.runAsync(() => depo.getir(titan.id));
    expect(arsivde!.arsivlendi, isTrue);

    await _agaciSokVeKapat(tester, db);
  });
}
