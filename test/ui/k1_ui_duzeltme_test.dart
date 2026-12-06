import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/app.dart';
import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/theme/uygulama_temasi.dart';
import 'package:renk_recetesi/core/widgets/bos_durum.dart';

// UI test raporu 2026-12-05 bulgularının düzeltme testleri:
// UI-02 (açıklama kesilmesi), UI-04 (geniş webde hiza), UI-06 (başlık).

const _kucukIphone = Size(320, 568);
const _genisWeb = Size(1280, 800);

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

Future<void> _sekmeyeGec(WidgetTester tester, String etiket) async {
  await tester.tap(
    find
        .descendant(
          of: find.byType(NavigationBar),
          matching: find.text(etiket),
        )
        .first,
  );
  await tester.pumpAndSettle();
}

/// AppBar içindeki başlık metni.
Finder _appBarBasligi(String baslik) => find.descendant(
      of: find.byType(AppBar),
      matching: find.text(baslik),
    );

/// Boş durum bileşenindeki başlık metni.
Finder _bosDurumBasligi(String baslik) => find.descendant(
      of: find.byType(BosDurum),
      matching: find.text(baslik),
    );

void main() {
  testWidgets(
      'UI-02: 320x568 ve 1,3× yazıda Renk bul açıklaması tam ve kesilmeden '
      'gösterilir', (tester) async {
    await _uygulamayiAc(tester, yaziOlcegi: 1.3);
    await _sekmeyeGec(tester, Metinler.renkBul);
    expect(tester.takeException(), isNull);

    final bulucu = find.text(Metinler.renkBulBosAciklama);
    expect(bulucu, findsOneWidget);
    final aciklama = tester.widget<Text>(bulucu);
    expect(aciklama.maxLines, isNull);
    expect(aciklama.overflow, isNull);
  });

  group('UI-04: geniş webde AppBar başlığı ve alt menü içerikle hizalı', () {
    testWidgets('1280 px: başlık içerik alanının sol kenarı + 16 px',
        (tester) async {
      await _uygulamayiAc(tester, boyut: _genisWeb);

      final icerik = tester.getRect(find.byType(BosDurum));
      final baslik = tester.getTopLeft(_appBarBasligi(Metinler.receteler));
      expect(icerik.left, moreOrLessEquals(320));
      expect(baslik.dx, moreOrLessEquals(icerik.left + 16));
    });

    testWidgets('1280 px: alt menü hedefleri 640 px alanda ortalı',
        (tester) async {
      await _uygulamayiAc(tester, boyut: _genisWeb);

      final menu = tester.getRect(find.byType(NavigationBar));
      expect(menu.width, moreOrLessEquals(640));
      expect(menu.center.dx, moreOrLessEquals(_genisWeb.width / 2));
    });

    testWidgets('1280 px: alt menü zemini tam genişlikte', (tester) async {
      await _uygulamayiAc(tester, boyut: _genisWeb);
      final zeminRengi = UygulamaTemasi.acik.colorScheme.surfaceContainer;

      final zemin = find.ancestor(
        of: find.byType(NavigationBar),
        matching: find.byWidgetPredicate(
          (w) => w is ColoredBox && w.color == zeminRengi,
        ),
      );
      expect(zemin, findsWidgets);
      expect(tester.getSize(zemin.first).width, moreOrLessEquals(1280));
    });

    testWidgets('320 px: başlık 16 px, alt menü tam genişlikte',
        (tester) async {
      await _uygulamayiAc(tester);

      final baslik = tester.getTopLeft(_appBarBasligi(Metinler.receteler));
      expect(baslik.dx, moreOrLessEquals(16));
      expect(
        tester.getSize(find.byType(NavigationBar)).width,
        moreOrLessEquals(_kucukIphone.width),
      );
    });
  });

  testWidgets('UI-06: üç sekmenin boş durum başlığı ekran okuyucuda başlıktır',
      (tester) async {
    final semantik = tester.ensureSemantics();
    await _uygulamayiAc(tester);

    const sekmeler = [
      (Metinler.receteler, Metinler.recetelerBosBaslik),
      (Metinler.pigmentler, Metinler.pigmentlerBosBaslik),
      (Metinler.renkBul, Metinler.renkBulBosBaslik),
    ];
    for (final (sekme, baslik) in sekmeler) {
      await _sekmeyeGec(tester, sekme);
      expect(
        tester.getSemantics(_bosDurumBasligi(baslik)),
        containsSemantics(isHeader: true, label: baslik),
        reason: sekme,
      );
    }
    semantik.dispose();
  });
}
