import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/router/yonlendirici.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/widgets/hata_durumu.dart';
import 'package:renk_recetesi/features/pigmentler/pigment_liste_satiri.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';

import '../yardimcilar/bellek_pigment_deposu.dart';
import '../yardimcilar/test_uygulamasi.dart';

// UI tester denetimi (docs/test-raporlari/ui-pigment-2026-12-06.md):
// ekran okuyucu etiketleri (TASARIM 7.7), arşiv hata akışları (7.5, 7.6,
// 7.8), klavye ile alt çubuk (7.4), geniş ekran (7.1, 7.4) ve 1,3× yazı.

final _titan = ornekPigment(
  kod: 'P001',
  ad: 'Titan Beyazı',
  renkAilesi: RenkAilesi.beyaz,
  tip: PigmentTipi.masterbatch,
);
final _ultramarin = ornekPigment(
  kod: 'P003',
  ad: 'Ultramarin Mavi',
  tedarikci: 'Acme',
);
final _kromArsivde = ornekPigment(
  kod: 'P007',
  ad: 'Krom Sarı',
  renkAilesi: RenkAilesi.sari,
  arsivlendi: true,
);

/// Arşivleme ve arşivden çıkarma hatası verebilen bellek deposu.
class _ArsivHatasiDeposu extends BellekPigmentDeposu {
  _ArsivHatasiDeposu(super.baslangic);

  bool arsivleHatasi = false;
  bool cikarHatasi = false;

  @override
  Future<void> arsivle(String id) async {
    if (arsivleHatasi) throw StateError('test: arşivleme hatası');
    await super.arsivle(id);
  }

  @override
  Future<void> arsivdenCikar(String id) async {
    if (cikarHatasi) throw StateError('test: arşivden çıkarma hatası');
    await super.arsivdenCikar(id);
  }
}

/// Uygulamayı açar ve Pigmentler sekmesine geçer.
Future<BellekPigmentDeposu> _pigmentlereGit(
  WidgetTester tester, {
  Size boyut = const Size(400, 900),
  List<Pigment> pigmentler = const [],
  BellekPigmentDeposu? depo,
}) async {
  tester.view.physicalSize = boyut;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final kullanilan = depo ?? BellekPigmentDeposu(pigmentler);
  await tester.pumpWidget(testUygulamasi(pigmentDeposu: kullanilan));
  await tester.pumpAndSettle();
  await tester.tap(
    find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(Metinler.pigmentler),
    ),
  );
  await tester.pumpAndSettle();
  return kullanilan;
}

/// [kod]'lu satırın stok anahtarı.
Finder _anahtar(String kod) => find.descendant(
      of: find.ancestor(
        of: find.textContaining('$kod · '),
        matching: find.byType(PigmentListeSatiri),
      ),
      matching: find.byType(Switch),
    );

/// Açık düzenleme formunda "Arşivle"ye basar ve diyalogda onaylar.
Future<void> _arsivleVeOnayla(WidgetTester tester) async {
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
}

void main() {
  group('Stok bölgesi (UI-107, UI-208)', () {
    testWidgets('UI-107: bölge satır yüksekliğinde; üst/alt şerit stoku '
        'değiştirir', (tester) async {
      final depo = await _pigmentlereGit(tester, pigmentler: [_ultramarin]);
      final satir = tester.getRect(find.byType(PigmentListeSatiri));
      final anahtar = tester.getRect(_anahtar('P003'));

      // Anahtarın hizasında, satırın üst kenarına 3 px mesafede dokunuş.
      await tester.tapAt(Offset(anahtar.center.dx, satir.top + 3));
      await tester.pumpAndSettle();
      expect((await depo.getir(_ultramarin.id))!.stokta, isFalse);

      await tester.tapAt(Offset(anahtar.center.dx, satir.bottom - 3));
      await tester.pumpAndSettle();
      expect((await depo.getir(_ultramarin.id))!.stokta, isTrue);
    });

    testWidgets('UI-208: satırda iki odak durağı var (gövde, stok bölgesi); '
        'anahtar ayrıca odak almaz', (tester) async {
      await _pigmentlereGit(tester, pigmentler: [_ultramarin]);
      final satir = tester.element(find.byType(PigmentListeSatiri));

      bool satirIcinde(FocusNode n) {
        final c = n.context;
        if (c == null) return false;
        var icinde = false;
        c.visitAncestorElements((e) {
          if (e == satir) icinde = true;
          return !icinde;
        });
        return icinde;
      }

      final duraklar = FocusManager.instance.rootScope.traversalDescendants
          .where(satirIcinde)
          .toList();
      expect(duraklar, hasLength(2));
    });
  });

  group('Ekran okuyucu (TASARIM 7.7)', () {
    testWidgets('stok bölgesi anahtar durumunu bildirir ve değişince günceller',
        (tester) async {
      final semantik = tester.ensureSemantics();
      await _pigmentlereGit(tester, pigmentler: [_ultramarin]);

      expect(
        tester.getSemantics(_anahtar('P003')),
        isSemantics(
          label: Metinler.stokEtiketi('P003', 'Ultramarin Mavi'),
          hasToggledState: true,
          isToggled: true,
        ),
      );

      await tester.tap(_anahtar('P003'));
      await tester.pumpAndSettle();

      expect(
        tester.getSemantics(_anahtar('P003')),
        isSemantics(
          label: Metinler.stokEtiketi('P003', 'Ultramarin Mavi'),
          hasToggledState: true,
          isToggled: false,
        ),
      );
      semantik.dispose();
    });

    testWidgets('arşiv bağlantı satırı: buton, "Arşivlenen pigmentler, n pigment"',
        (tester) async {
      final semantik = tester.ensureSemantics();
      await _pigmentlereGit(tester, pigmentler: [_titan, _kromArsivde]);

      expect(
        tester.getSemantics(find.text(Metinler.arsivlenenPigmentler(1))),
        isSemantics(
          label: Metinler.arsivBaglantiEtiketi(1),
          isButton: true,
          hasTapAction: true,
        ),
      );
      semantik.dispose();
    });

    testWidgets('arşiv sayfasındaki satır: buton, etiket "…, arşivde"',
        (tester) async {
      final semantik = tester.ensureSemantics();
      await _pigmentlereGit(tester, pigmentler: [_titan, _kromArsivde]);
      await tester.tap(find.text(Metinler.arsivlenenPigmentler(1)));
      await tester.pumpAndSettle();

      expect(
        tester.getSemantics(find.text('P007 · Krom Sarı')),
        isSemantics(
          label: 'P007, Krom Sarı, Sarı · Toz, arşivde',
          isButton: true,
          hasTapAction: true,
        ),
      );
      semantik.dispose();
    });
  });

  group('Arşiv hata akışları (TASARIM 7.5, 7.6, 7.8)', () {
    testWidgets('arşivleme başarısız: form açık kalır, bilgi çubuğu çıkar',
        (tester) async {
      final depo = _ArsivHatasiDeposu([_titan])..arsivleHatasi = true;
      await _pigmentlereGit(tester, depo: depo);
      await tester.tap(find.text('P001 · Titan Beyazı'));
      await tester.pumpAndSettle();

      await _arsivleVeOnayla(tester);

      expect(find.text(Metinler.pigmentArsivlenemedi), findsOneWidget);
      expect(
        find.widgetWithText(AppBar, Metinler.pigmentiDuzenle),
        findsOneWidget,
      );
      expect(depo.kayit(_titan.id)!.arsivlendi, isFalse);
    });

    testWidgets('formda arşivden çıkarma başarısız: form açık kalır',
        (tester) async {
      final depo = _ArsivHatasiDeposu([_kromArsivde])..cikarHatasi = true;
      await _pigmentlereGit(tester, depo: depo);
      await tester.tap(
        find.widgetWithText(TextButton, Metinler.arsivlenenPigmentler(1)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('P007 · Krom Sarı'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text(Metinler.arsivdenCikar));
      await tester.tap(find.text(Metinler.arsivdenCikar));
      await tester.pumpAndSettle();

      expect(find.text(Metinler.pigmentArsivdenCikarilamadi), findsOneWidget);
      expect(
        find.widgetWithText(AppBar, Metinler.pigmentiDuzenle),
        findsOneWidget,
      );
      expect(find.text(Metinler.arsivdePigmentBilgi), findsOneWidget);
      expect(depo.kayit(_kromArsivde.id)!.arsivlendi, isTrue);
    });

    testWidgets('listede "Geri al" başarısız: bilgi çubuğu, pigment arşivde',
        (tester) async {
      final depo = _ArsivHatasiDeposu([_titan])..cikarHatasi = true;
      await _pigmentlereGit(tester, depo: depo);
      await tester.tap(find.text('P001 · Titan Beyazı'));
      await tester.pumpAndSettle();
      await _arsivleVeOnayla(tester);
      expect(find.text(Metinler.arsivlendi('P001')), findsOneWidget);

      await tester.tap(find.text(Metinler.geriAl));
      await tester.pumpAndSettle();

      expect(find.text(Metinler.pigmentArsivdenCikarilamadi), findsOneWidget);
      expect(depo.kayit(_titan.id)!.arsivlendi, isTrue);
      expect(find.text(Metinler.listedePigmentYokBaslik), findsOneWidget);
    });
  });

  testWidgets('arşiv sayfası: yüklenemezse hata durumu, "Tekrar dene" yükler',
      (tester) async {
    final depo = BellekPigmentDeposu([_titan, _kromArsivde])
      ..izleHatasi = true;
    await _pigmentlereGit(tester, depo: depo);
    final kap = ProviderScope.containerOf(
      tester.element(find.byType(NavigationBar)),
    );
    kap.read(yonlendiriciProvider).go(Yollar.pigmentArsiv);
    await tester.pumpAndSettle();

    expect(
      find.widgetWithText(AppBar, Metinler.pigmentArsiviBaslik),
      findsOneWidget,
    );
    expect(find.byType(HataDurumu), findsOneWidget);

    depo.izleHatasi = false;
    await tester.tap(find.text(Metinler.tekrarDene));
    await tester.pumpAndSettle();

    expect(find.byType(HataDurumu), findsNothing);
    expect(find.text('P007 · Krom Sarı'), findsOneWidget);
  });

  testWidgets('klavye açıkken "Kaydet" klavyenin üstünde ve 48 px (TASARIM 7.4)',
      (tester) async {
    await _pigmentlereGit(tester);
    await tester.tap(find.text(Metinler.yeniPigment));
    await tester.pumpAndSettle();

    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();

    final kaydet =
        tester.getRect(find.widgetWithText(FilledButton, Metinler.kaydet));
    expect(kaydet.bottom, lessThanOrEqualTo(900 - 300));
    expect(kaydet.height, greaterThanOrEqualTo(48));
  });

  group('Geniş ekran 1280 px (TASARIM 7.1, 7.4)', () {
    testWidgets('liste 640 px ortada; FAB içerik alanının sağ kenarında',
        (tester) async {
      await _pigmentlereGit(
        tester,
        boyut: const Size(1280, 800),
        pigmentler: [_titan],
      );

      final liste = tester.getRect(find.byType(ListView));
      expect(liste.left, moreOrLessEquals(320));
      expect(liste.width, moreOrLessEquals(640));
      final fab = tester.getRect(find.byType(FloatingActionButton));
      expect(fab.right, moreOrLessEquals(liste.right - 16));
    });

    testWidgets('form alanları ve "Kaydet" 640 px alanda, kenar 16',
        (tester) async {
      await _pigmentlereGit(
        tester,
        boyut: const Size(1280, 800),
        pigmentler: [_titan],
      );
      await tester.tap(find.text('P001 · Titan Beyazı'));
      await tester.pumpAndSettle();

      final kod =
          tester.getRect(find.widgetWithText(TextFormField, Metinler.kod));
      expect(kod.left, moreOrLessEquals(336));
      expect(kod.width, moreOrLessEquals(608));
      final kaydet =
          tester.getRect(find.widgetWithText(FilledButton, Metinler.kaydet));
      expect(kaydet.left, moreOrLessEquals(336));
      expect(kaydet.width, moreOrLessEquals(608));
    });
  });

  testWidgets('375x667 ve 1,3× yazıda liste ve düzenleme formu taşmaz',
      (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _pigmentlereGit(
      tester,
      boyut: const Size(375, 667),
      pigmentler: [_ultramarin, _kromArsivde],
    );
    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byType(PigmentListeSatiri)).height,
      greaterThanOrEqualTo(72),
    );
    expect(tester.getSize(_anahtar('P003')).height, greaterThanOrEqualTo(48));

    await tester.tap(find.text('P003 · Ultramarin Mavi'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.text(Metinler.arsivle));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text(Metinler.arsivleAciklama), findsOneWidget);
  });
}
