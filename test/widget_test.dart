import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/app.dart';

Future<void> _uygulamayiAc(WidgetTester tester) async {
  await tester.pumpWidget(
    const ProviderScope(child: RenkRecetesiUygulamasi()),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Uygulama açılınca Reçeteler sekmesi ve boş durumu görünür',
      (tester) async {
    await _uygulamayiAc(tester);

    expect(find.widgetWithText(AppBar, 'Reçeteler'), findsOneWidget);
    expect(find.text('Henüz reçete yok'), findsOneWidget);
    expect(
      find.text('Eklediğiniz reçeteler burada listelenecek.'),
      findsOneWidget,
    );
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byIcon(Icons.palette_outlined), findsOneWidget);
    expect(find.byIcon(Icons.colorize_outlined), findsOneWidget);
  });

  testWidgets('Alt menüden Pigmentler sekmesine geçilir', (tester) async {
    await _uygulamayiAc(tester);

    await tester.tap(find.byIcon(Icons.palette_outlined));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(AppBar, 'Pigmentler'), findsOneWidget);
    expect(find.text('Henüz pigment yok'), findsOneWidget);
    expect(
      find.text('Eklediğiniz pigmentler burada listelenecek.'),
      findsOneWidget,
    );
    expect(find.text('Henüz reçete yok'), findsNothing);
  });

  testWidgets('Alt menüden Renk bul sekmesine geçilir', (tester) async {
    await _uygulamayiAc(tester);

    await tester.tap(find.byIcon(Icons.colorize_outlined));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(AppBar, 'Renk bul'), findsOneWidget);
    expect(
      find.text(
        'Bir fotoğraf ya da L*a*b* değeri girerek arşivdeki en yakın '
        'reçeteleri bulabileceksiniz.',
      ),
      findsOneWidget,
    );
    expect(find.text('Henüz reçete yok'), findsNothing);
  });

  testWidgets('Reçeteler sekmesine geri dönülür', (tester) async {
    await _uygulamayiAc(tester);

    await tester.tap(find.byIcon(Icons.palette_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.receipt_long_outlined));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(AppBar, 'Reçeteler'), findsOneWidget);
    expect(find.text('Henüz reçete yok'), findsOneWidget);
  });
}
