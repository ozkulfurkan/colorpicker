// K7 UI tester turu: UI-202 düzeltmesinin sınırları (K6 parti/miktar
// alanları, son alanlar, iPad ve geniş web), UI-105 "Tekrar dene"
// göstergesinin erişilebilirliği, UI-208 stok bölgesi odak durağı.

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/router/yonlendirici.dart';
import 'package:renk_recetesi/core/widgets/hata_durumu.dart';
import 'package:renk_recetesi/core/widgets/kaydet_cubugu.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';

import '../yardimcilar/bellek_baz_malzeme_deposu.dart';
import '../yardimcilar/bellek_pigment_deposu.dart';
import '../yardimcilar/test_uygulamasi.dart';

Finder get _altCubuk =>
    find.byWidgetPredicate((w) => w is KaydetCubugu && !w.govdede);
Finder get _govdedeki =>
    find.byWidgetPredicate((w) => w is KaydetCubugu && w.govdede);
Finder get _odakliAlan => find.byWidgetPredicate(
      (w) => w is EditableText && w.focusNode.hasFocus,
    );

Future<void> _ac(WidgetTester tester, String yol, Size boyut,
    {Widget? uygulama}) async {
  tester.view.physicalSize = boyut;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(uygulama ?? testUygulamasi());
  await tester.pumpAndSettle();
  ProviderScope.containerOf(tester.element(find.byType(MaterialApp)))
      .read(yonlendiriciProvider)
      .go(yol);
  await tester.pumpAndSettle();
}

/// Odaklı alan klavyenin üstündeki gövdede görünüyor mu.
void _odakliGorunur(
    WidgetTester tester, double ekranYuksekligi, double klavye) {
  final r = tester.getRect(_odakliAlan);
  final govde = tester.getRect(find.byType(SingleChildScrollView).first);
  expect(r.top, greaterThanOrEqualTo(govde.top - 1));
  // En az ilk satır (imleç) görünür; çok satırlı Notlar'ın alt satırları
  // yazdıkça kaydırılır (Flutter varsayılanı).
  expect(r.top + 24, lessThanOrEqualTo(ekranYuksekligi - klavye + 1));
}

void main() {
  const yatay = Size(667, 375);
  const klavye = 200.0;

  group('UI-202 sınırları', () {
    final formlar = <String, String>{
      'Pigment formu': Yollar.pigmentYeni,
      'Baz malzeme formu': Yollar.bazMalzemeYeni,
      'Reçete formu': Yollar.receteYeni,
      'L*a*b* gir': Yollar.renkBulLab,
    };

    for (final MapEntry(key: ad, value: yol) in formlar.entries) {
      testWidgets('$ad, yatay + klavye: son yazı alanı odakta görünür',
          (tester) async {
        await _ac(tester, yol, yatay);
        final son = find.byType(EditableText).last;
        await tester.ensureVisible(son);
        await tester.tap(son);
        await tester.pump();
        tester.view.viewInsets = const FakeViewPadding(bottom: klavye);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(_govdedeki, findsOneWidget);
        _odakliGorunur(tester, yatay.height, klavye);
      });

      for (final (cihaz, boyut, klv) in [
        ('iPad yatay 1024×768, klavye 400', const Size(1024, 768), 400.0),
        ('iPad dikey 768×1024, klavye 320', const Size(768, 1024), 320.0),
        ('iPad mini yatay 1133×744, klavye 400', const Size(1133, 744), 400.0),
        ('geniş web 1440×900, klavye yok', const Size(1440, 900), 0.0),
      ]) {
        testWidgets('$ad, $cihaz: Kaydet alt çubukta kalır', (tester) async {
          await _ac(tester, yol, boyut);
          await tester.tap(find.byType(EditableText).first);
          await tester.pump();
          if (klv > 0) {
            tester.view.viewInsets = FakeViewPadding(bottom: klv);
          }
          await tester.pumpAndSettle();
          expect(_altCubuk, findsOneWidget);
          expect(_govdedeki, findsNothing);
        });
      }

      testWidgets('$ad, büyük iPhone yatay 932×430 + klavye 200: gövdede',
          (tester) async {
        await _ac(tester, yol, const Size(932, 430));
        await tester.tap(find.byType(EditableText).first);
        await tester.pump();
        tester.view.viewInsets = const FakeViewPadding(bottom: 200);
        await tester.pumpAndSettle();
        expect(_govdedeki, findsOneWidget);
        expect(_altCubuk, findsNothing);
      });

      testWidgets('$ad, dikey 320×568 + klavye 253 (öneri şeridi): altta',
          (tester) async {
        await _ac(tester, yol, const Size(320, 568));
        await tester.tap(find.byType(EditableText).first);
        await tester.pump();
        tester.view.viewInsets = const FakeViewPadding(bottom: 253);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(_altCubuk, findsOneWidget);
        final buton = tester.getRect(find.byType(FilledButton).last);
        expect(buton.bottom, lessThanOrEqualTo(568 - 253 + 0.5));
      });
    }

    testWidgets(
        'Reçete formu (K6), yatay + klavye: parti ve kalem miktarı alanı '
        'odakta görünür, Kaydet gövdede', (tester) async {
      final pigmentler = BellekPigmentDeposu(<Pigment>[
        ornekPigment(kod: 'P001', ad: 'Titan Beyazı'),
      ]);
      final bazlar = BellekBazMalzemeDeposu([
        ornekBazMalzeme(kod: 'TPR', ad: 'TPR'),
      ]);
      await _ac(
        tester,
        Yollar.receteYeni,
        yatay,
        uygulama: testUygulamasi(
          pigmentDeposu: pigmentler,
          bazMalzemeDeposu: bazlar,
        ),
      );

      final parti = find.widgetWithText(TextFormField, Metinler.partiMiktari);
      await tester.ensureVisible(parti);
      await tester.tap(parti);
      await tester.pump();
      tester.view.viewInsets = const FakeViewPadding(bottom: klavye);
      await tester.pumpAndSettle();
      expect(_govdedeki, findsOneWidget);
      _odakliGorunur(tester, yatay.height, klavye);

      await tester.enterText(parti, '350');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();

      final ekle = find.text(Metinler.pigmentEkle);
      await tester.ensureVisible(ekle);
      await tester.tap(ekle);
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('P001 · Titan Beyazı'),
      ));
      await tester.pumpAndSettle();

      final miktar = find.widgetWithText(TextFormField, Metinler.miktar);
      await tester.ensureVisible(miktar);
      await tester.tap(miktar);
      await tester.pump();
      tester.view.viewInsets = const FakeViewPadding(bottom: klavye);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(_govdedeki, findsOneWidget);
      _odakliGorunur(tester, yatay.height, klavye);
      await tester.enterText(miktar, '1,2');
      await tester.pumpAndSettle();
      _odakliGorunur(tester, yatay.height, klavye);
      expect(find.textContaining('phr'), findsWidgets);
    });
  });

  group('UI-105 Tekrar dene', () {
    testWidgets(
        'bekleme göstergesi ekran okuyucuya "Yükleniyor…" ve canlı '
        'bölge olarak bildirilir; buton pasif', (tester) async {
      final semantik = tester.ensureSemantics();
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: HataDurumu(tekrarDene: () {})),
      ));
      await tester.tap(find.text(Metinler.tekrarDene));
      await tester.pump();
      final dugum = tester.getSemantics(find.byType(OutlinedButton));
      expect(dugum.getSemanticsData().label, contains(Metinler.yukleniyor));
      expect(
        dugum,
        isSemantics(
          isLiveRegion: true,
          isButton: true,
          hasEnabledState: true,
          isEnabled: false,
        ),
      );
      await tester.pump(HataDurumu.enAzBekleme);
      semantik.dispose();
    });

    testWidgets('deneme yine başarısızsa klavye odağı "Tekrar dene"ye döner',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: HataDurumu(tekrarDene: () {})),
      ));
      // Tab ile butona gel ve Enter'la bas.
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      final once = FocusManager.instance.primaryFocus;
      expect(once?.context?.widget, isNotNull);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      await tester.pump(HataDurumu.enAzBekleme);
      await tester.pump();
      final odakli = FocusManager.instance.primaryFocus;
      final butonda = odakli != null &&
          odakli.context != null &&
          find
              .ancestor(
                of: find.byWidget(odakli.context!.widget),
                matching: find.byType(OutlinedButton),
              )
              .evaluate()
              .isNotEmpty;
      expect(butonda, isTrue,
          reason: 'UI-K7-01: odak beklemeden sonra butona dönmeli');
    });
  });

  testWidgets('UI-208: stok bölgesi tek odak durağı, etiket ve durum okunur',
      (tester) async {
    final semantik = tester.ensureSemantics();
    final pigmentler = BellekPigmentDeposu(<Pigment>[
      ornekPigment(kod: 'P001', ad: 'Titan Beyazı'),
    ]);
    await _ac(tester, Yollar.pigmentler, const Size(1280, 800),
        uygulama: testUygulamasi(pigmentDeposu: pigmentler));
    final anahtar = find.byType(Switch);
    expect(anahtar, findsOneWidget);
    final dugum = tester.getSemantics(anahtar);
    expect(dugum.getSemanticsData().label,
        contains(Metinler.stokEtiketi('P001', 'Titan Beyazı')));
    expect(
      dugum,
      isSemantics(hasToggledState: true, isToggled: true, hasTapAction: true),
    );
    semantik.dispose();
  });

  group('UI-K7-02: kısa ekranda Kaydet arşiv bölümünden önce', () {
    for (final arsivde in [false, true]) {
      final dugme = arsivde ? Metinler.arsivdenCikar : Metinler.arsivle;
      final formlar = <String, (String, Widget Function())>{
        'Pigment formu': (
          Yollar.pigmentDuzenle('id-P001'),
          () => testUygulamasi(
                pigmentDeposu: BellekPigmentDeposu(<Pigment>[
                  ornekPigment(kod: 'P001', arsivlendi: arsivde),
                ]),
              ),
        ),
        'Baz malzeme formu': (
          Yollar.bazMalzemeDuzenle('id-B001'),
          () => testUygulamasi(
                bazMalzemeDeposu: BellekBazMalzemeDeposu([
                  ornekBazMalzeme(kod: 'B001', arsivlendi: arsivde),
                ]),
              ),
        ),
      };
      for (final MapEntry(key: ad, value: (yol, uygulama)) in formlar.entries) {
        testWidgets(
            '$ad (${arsivde ? 'arşivde' : 'etkin'}): '
            'gövdedeki Kaydet, ayırıcı ve "$dugme" önünde', (tester) async {
          await _ac(tester, yol, yatay, uygulama: uygulama());
          await tester.tap(find.byType(EditableText).first);
          await tester.pump();
          tester.view.viewInsets = const FakeViewPadding(bottom: klavye);
          addTearDown(tester.view.resetViewInsets);
          await tester.pumpAndSettle();
          expect(_altCubuk, findsNothing);
          expect(_govdedeki, findsOneWidget);

          final kaydet = tester.getRect(_govdedeki);
          final ayirici = tester.getRect(find.byType(Divider).last);
          final arsiv = tester.getRect(find.text(dugme));
          expect(kaydet.bottom, lessThanOrEqualTo(ayirici.top));
          expect(ayirici.bottom, lessThanOrEqualTo(arsiv.top));
        });
      }
    }
  });
}
