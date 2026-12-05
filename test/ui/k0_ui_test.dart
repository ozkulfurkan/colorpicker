import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/app.dart';
import 'package:renk_recetesi/core/theme/uygulama_temasi.dart';
import 'package:renk_recetesi/core/widgets/bos_durum.dart';

// K0 UI test turu (docs/test-raporlari/ui-2026-12-05.md).
// Ölçüler docs/TASARIM.md 3.1, 3.3, 4.4 ve 5.1'den alınmıştır.

/// Test edilen ekran boyutları (mantıksal piksel).
const _kucukIphone = Size(320, 568);
const _ipad = Size(768, 1024);
const _genisWeb = Size(1280, 800);

/// Alt menü sekmeleri: etiket, seçili değil ikon, seçili ikon, boş durum başlığı.
const _sekmeler = [
  (
    'Reçeteler',
    Icons.receipt_long_outlined,
    Icons.receipt_long,
    'Henüz reçete yok',
  ),
  (
    'Pigmentler',
    Icons.palette_outlined,
    Icons.palette,
    'Henüz pigment yok',
  ),
  (
    'Renk bul',
    Icons.colorize_outlined,
    Icons.colorize,
    'Renk bul',
  ),
];

Future<void> _uygulamayiAc(
  WidgetTester tester, {
  Size boyut = _kucukIphone,
  double yaziOlcegi = 1.0,
}) async {
  tester.view.physicalSize = boyut;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  if (yaziOlcegi != 1.0) {
    tester.platformDispatcher.textScaleFactorTestValue = yaziOlcegi;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }
  await tester.pumpWidget(
    const ProviderScope(child: RenkRecetesiUygulamasi()),
  );
  await tester.pumpAndSettle();
}

/// Alt menüdeki (AppBar başlığı değil) sekme etiketi.
Finder _menuEtiketi(String etiket) => find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(etiket),
    );

/// Etiketi içeren alt menü hedefi.
Finder _menuHedefi(String etiket) => find.ancestor(
      of: _menuEtiketi(etiket),
      matching: find.byType(NavigationDestination),
    );

Future<void> _sekmeyeGec(WidgetTester tester, String etiket) async {
  await tester.tap(_menuEtiketi(etiket).first);
  await tester.pumpAndSettle();
}

void main() {
  group('Ekran boyutları: taşma yok', () {
    const boyutlar = [_kucukIphone, _ipad, _genisWeb];
    for (final boyut in boyutlar) {
      testWidgets(
          '${boyut.width.toInt()}x${boyut.height.toInt()}: '
          'üç sekmede de taşma hatası yok', (tester) async {
        await _uygulamayiAc(tester, boyut: boyut);
        expect(tester.takeException(), isNull);

        for (final sekme in _sekmeler) {
          await _sekmeyeGec(tester, sekme.$1);
          expect(tester.takeException(), isNull);
          expect(find.widgetWithText(AppBar, sekme.$1), findsWidgets);
          expect(find.text(sekme.$4), findsWidgets);
        }
      });
    }

    testWidgets('320x568 ve 1,3× yazı ölçeğinde taşma hatası yok',
        (tester) async {
      await _uygulamayiAc(tester, yaziOlcegi: 1.3);
      expect(tester.takeException(), isNull);

      for (final sekme in _sekmeler) {
        await _sekmeyeGec(tester, sekme.$1);
        expect(tester.takeException(), isNull);
      }
    });
  });

  group('İçerik genişliği (en çok 640 px, ortalı)', () {
    testWidgets('1280x800 geniş webde boş durum 640 px ve ortada',
        (tester) async {
      await _uygulamayiAc(tester, boyut: _genisWeb);

      final alan = tester.getRect(find.byType(BosDurum));
      expect(alan.width, lessThanOrEqualTo(640));
      expect(alan.width, greaterThan(600));
      expect(alan.center.dx, moreOrLessEquals(_genisWeb.width / 2));
    });

    testWidgets('320x568 küçük ekranda boş durum tam genişlikte',
        (tester) async {
      await _uygulamayiAc(tester);

      final alan = tester.getRect(find.byType(BosDurum));
      expect(alan.width, moreOrLessEquals(_kucukIphone.width));
    });
  });

  group('Alt menü (NavigationBar)', () {
    testWidgets('üç hedef, sırası, etiketleri ve ikonları TASARIM 5.1 ile aynı',
        (tester) async {
      await _uygulamayiAc(tester);

      final menu = tester.widget<NavigationBar>(find.byType(NavigationBar));
      expect(menu.destinations, hasLength(_sekmeler.length));
      expect(
        menu.labelBehavior,
        NavigationDestinationLabelBehavior.alwaysShow,
      );
      expect(menu.selectedIndex, 0, reason: 'Açılış sekmesi Reçeteler');

      for (var i = 0; i < _sekmeler.length; i++) {
        final hedef = menu.destinations[i] as NavigationDestination;
        expect(hedef.label, _sekmeler[i].$1);
        expect((hedef.icon as Icon).icon, _sekmeler[i].$2);
        expect((hedef.selectedIcon as Icon?)?.icon, _sekmeler[i].$3);
      }
    });

    testWidgets('her ikonun yanında metin var', (tester) async {
      await _uygulamayiAc(tester);

      for (final sekme in _sekmeler) {
        final hedef = _menuHedefi(sekme.$1);
        expect(hedef, findsWidgets, reason: '${sekme.$1} hedefi');
        expect(
          find.descendant(of: hedef, matching: find.byType(Icon)),
          findsWidgets,
          reason: '${sekme.$1} ikonu',
        );
        expect(_menuEtiketi(sekme.$1), findsWidgets);
      }
    });

    testWidgets('yalnız ikonlu buton yok: her IconButton bir tooltip taşır',
        (tester) async {
      await _uygulamayiAc(tester);

      for (final sekme in _sekmeler) {
        await _sekmeyeGec(tester, sekme.$1);
        for (final buton in tester.widgetList<IconButton>(
          find.byType(IconButton),
        )) {
          expect(buton.tooltip, isNotNull, reason: '${sekme.$1} ekranı');
        }
      }
    });

    testWidgets('seçili sekme dolgulu ikonla gösterilir', (tester) async {
      await _uygulamayiAc(tester);

      for (var i = 0; i < _sekmeler.length; i++) {
        final sekme = _sekmeler[i];
        await _sekmeyeGec(tester, sekme.$1);

        final menu = tester.widget<NavigationBar>(find.byType(NavigationBar));
        expect(menu.selectedIndex, i);
        expect(
          find.descendant(
            of: _menuHedefi(sekme.$1),
            matching: find.byIcon(sekme.$3),
          ),
          findsWidgets,
        );
      }
    });

    testWidgets('dokunma alanları en az 48 x 48 px', (tester) async {
      await _uygulamayiAc(tester);

      for (final sekme in _sekmeler) {
        final boyut = tester.getSize(_menuHedefi(sekme.$1));
        expect(boyut.width, greaterThanOrEqualTo(48), reason: sekme.$1);
        expect(boyut.height, greaterThanOrEqualTo(48), reason: sekme.$1);
      }
    });
  });

  group('Erişilebilirlik', () {
    testWidgets('alt menü hedeflerinin ekran okuyucu etiketleri var',
        (tester) async {
      final semantik = tester.ensureSemantics();
      await _uygulamayiAc(tester);

      for (final sekme in _sekmeler) {
        expect(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.bySemanticsLabel(RegExp(sekme.$1)),
          ),
          findsWidgets,
          reason: '${sekme.$1} semantik etiketi',
        );
      }
      semantik.dispose();
    });

    for (final boyut in const [_kucukIphone, _genisWeb]) {
      testWidgets(
          '${boyut.width.toInt()}x${boyut.height.toInt()}: Flutter '
          'erişilebilirlik kılavuzları (48 px, etiket, kontrast)',
          (tester) async {
        final semantik = tester.ensureSemantics();
        await _uygulamayiAc(tester, boyut: boyut);

        for (final sekme in _sekmeler) {
          await _sekmeyeGec(tester, sekme.$1);
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
        }
        semantik.dispose();
      });
    }
  });

  group('Boş durum (BosDurum) TASARIM 4.4 ölçüleri', () {
    testWidgets('ikon 48 px, başlık 22 px, açıklama 16 px', (tester) async {
      await _uygulamayiAc(tester);
      final renkler = UygulamaTemasi.acik.colorScheme;

      final ikon = tester.widget<Icon>(
        find.descendant(
          of: find.byType(BosDurum),
          matching: find.byType(Icon),
        ),
      );
      expect(ikon.size, 48);
      expect(ikon.color, renkler.onSurfaceVariant);

      final baslik = tester.widget<Text>(find.text('Henüz reçete yok'));
      expect(baslik.style?.fontSize, 22);
      expect(baslik.style?.fontWeight, FontWeight.w600);
      expect(baslik.style?.color, renkler.onSurface);

      final aciklama = tester.widget<Text>(
        find.text('Eklediğiniz reçeteler burada listelenecek.'),
      );
      expect(aciklama.style?.fontSize, 16);
      expect(aciklama.style?.color, renkler.onSurfaceVariant);
      expect(aciklama.textAlign, TextAlign.center);
    });
  });

  group('Tema: TASARIM 2 ve 5.1 değerleri', () {
    final tema = UygulamaTemasi.acik;

    test('yazı ölçeği tablosu (boyut / satır / ağırlık)', () {
      final metin = tema.textTheme;
      final beklenen = <String, (TextStyle?, num, num, FontWeight)>{
        'displayLarge': (metin.displayLarge, 45, 52, FontWeight.w400),
        'displayMedium': (metin.displayMedium, 36, 44, FontWeight.w400),
        'displaySmall': (metin.displaySmall, 32, 40, FontWeight.w400),
        'headlineLarge': (metin.headlineLarge, 28, 36, FontWeight.w600),
        'headlineMedium': (metin.headlineMedium, 24, 32, FontWeight.w600),
        'headlineSmall': (metin.headlineSmall, 22, 28, FontWeight.w600),
        'titleLarge': (metin.titleLarge, 22, 28, FontWeight.w600),
        'titleMedium': (metin.titleMedium, 18, 24, FontWeight.w600),
        'titleSmall': (metin.titleSmall, 16, 22, FontWeight.w600),
        'bodyLarge': (metin.bodyLarge, 16, 24, FontWeight.w400),
        'bodyMedium': (metin.bodyMedium, 16, 24, FontWeight.w400),
        'bodySmall': (metin.bodySmall, 14, 20, FontWeight.w400),
        'labelLarge': (metin.labelLarge, 16, 24, FontWeight.w600),
        'labelMedium': (metin.labelMedium, 14, 20, FontWeight.w600),
        'labelSmall': (metin.labelSmall, 12, 16, FontWeight.w500),
      };
      for (final MapEntry(key: rol, value: deger) in beklenen.entries) {
        final (stil, boyut, satir, agirlik) = deger;
        expect(stil, isNotNull, reason: rol);
        expect(stil!.fontSize, boyut, reason: rol);
        expect(
          stil.height! * boyut,
          moreOrLessEquals(satir.toDouble()),
          reason: rol,
        );
        expect(stil.fontWeight, agirlik, reason: rol);
        expect(stil.letterSpacing, 0, reason: rol);
      }
    });

    test('alt menü teması', () {
      final menu = tema.navigationBarTheme;
      final renkler = tema.colorScheme;
      expect(menu.height, 80);
      expect(menu.elevation, 0);
      expect(menu.backgroundColor, const Color(0xFFF2F2F4));
      expect(menu.indicatorColor, const Color(0xFFD6E4F5));
      expect(menu.labelBehavior, NavigationDestinationLabelBehavior.alwaysShow);

      final seciliIkon = menu.iconTheme!.resolve({WidgetState.selected});
      final pasifIkon = menu.iconTheme!.resolve(<WidgetState>{});
      expect(seciliIkon?.color, renkler.onSecondaryContainer);
      expect(seciliIkon?.size, 24);
      expect(pasifIkon?.color, renkler.onSurfaceVariant);

      final etiket = menu.labelTextStyle!.resolve(<WidgetState>{});
      expect(etiket?.fontSize, 14);
      expect(etiket?.fontWeight, FontWeight.w600);
    });

    test('dokunma alanı ve buton yüksekliği 48 px', () {
      expect(tema.materialTapTargetSize, MaterialTapTargetSize.padded);
      expect(tema.visualDensity, VisualDensity.standard);
      final minimum = tema.filledButtonTheme.style?.minimumSize
          ?.resolve(<WidgetState>{});
      expect(minimum?.height, 48);
    });
  });
}
