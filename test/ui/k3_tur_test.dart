// K3 UI tam tur (docs/test-raporlari/ui-k3-2026-12-06.md): fotoğraf
// sihirbazı, reçete detayının fotoğraf bölümü ve fotoğraf detayı için
// küçük ekran + büyük yazı, geniş ekran, dokunma alanı / kontrast, ekran
// okuyucu ve hata durumları. UI-401..404 düzeltildi; açık bulgular `skip:`
// ile işaretlidir.

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/widgets/hata_durumu.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_alani.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_detay_ekrani.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_ekle_ekrani.dart';

import '../fotograflar/ortak.dart';
import '../yardimcilar/sahte_fotograf_secici.dart';
import '../yardimcilar/test_uygulamasi.dart';

const Size _kucuk = Size(320, 568);
const Size _genis = Size(1280, 900);
const Size _orta = Size(375, 667);

Future<void> _ac(
  WidgetTester tester,
  Depolar d, {
  Size boyut = _kucuk,
  double? yazi,
}) async {
  tester.view.physicalSize = boyut;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  if (yazi != null) {
    tester.platformDispatcher.textScaleFactorTestValue = yazi;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }
  await tester.pumpWidget(
    testUygulamasi(
      pigmentDeposu: d.pigmentler,
      bazMalzemeDeposu: d.bazlar,
      receteDeposu: d.receteler,
      fotografDeposu: d.fotograflar,
      fotografSecici: d.secici,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _devam(WidgetTester tester) async {
  final b = find.widgetWithText(FilledButton, Metinler.devam);
  await tester.tap(b);
  await tester.pumpAndSettle();
}

/// Beyaz zemin seçer ve köşedeki boş zemine dokunur.
Future<void> _gecerliZemin(WidgetTester tester) async {
  await dokun(tester, find.text(Metinler.beyazZemin));
  await tester.ensureVisible(find.byType(FotografGorunumu));
  await tester.pumpAndSettle();
  await tester.tapAt(fotoNoktasi(tester, 0.05, 0.08));
  await tester.pumpAndSettle();
}

Future<void> _kurallar(WidgetTester tester) async {
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(textContrastGuideline));
}

void main() {
  group('küçük ekran ve büyük yazı (10.3, 10.10)', () {
    testWidgets(
        '375 × 667, 1,3× yazı: üç adım taşmasız, fotoğraf alanı ≥ 240, '
        'talimat kesilmez', (tester) async {
      final d = Depolar();
      d.secici.kaynakSecimiVar = false;
      final id = await d.recete();
      await d.fotograf(id);
      await _ac(tester, d, boyut: _orta, yazi: 1.3);
      await git(tester, Yollar.receteDetay(id));
      expect(tester.takeException(), isNull);
      await fotografSec(tester, d);
      expect(find.byType(FotografEkleEkrani), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byType(FotografGorunumu)).height,
        greaterThanOrEqualTo(240),
      );
      final talimat = tester.widget<Text>(find.text(Metinler.adimBolgeTalimat));
      expect(talimat.maxLines, isNull);
      expect(talimat.overflow, isNot(TextOverflow.ellipsis));

      await _devam(tester);
      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byType(FotografGorunumu)).height,
        greaterThanOrEqualTo(240),
      );
      await _gecerliZemin(tester);
      await _devam(tester);
      expect(find.text(Metinler.adim(3, 3)), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byType(SwitchListTile)).height,
        greaterThanOrEqualTo(56),
      );
    });

    testWidgets('375 × 667, 2,0× yazı: Adım 1 ve Adım 3 taşmasız',
        (tester) async {
      final d = Depolar();
      d.secici.kaynakSecimiVar = false;
      final id = await d.recete();
      await _ac(tester, d, boyut: _orta, yazi: 2.0);
      await git(tester, Yollar.receteDetay(id));
      await fotografSec(tester, d);
      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byType(FotografGorunumu)).height,
        greaterThanOrEqualTo(240),
      );
      await _devam(tester);
      // UI-404: alt çubuk büyük yazıda alt alta, taşmaz.
      expect(tester.takeException(), isNull);
      await tester.tap(find.text(Metinler.referansYok));
      await tester.pumpAndSettle();
      expect(find.text(Metinler.adim(3, 3)), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    for (final yazi in [1.3, 2.0]) {
      testWidgets('320 × 568, $yazi× yazı: fotoğraf detayı taşmasız',
          (tester) async {
        final d = Depolar();
        final id = await d.recete();
        await d.fotograf(id);
        final f = await d.fotograf(id);
        await _ac(tester, d, yazi: yazi);
        await git(tester, Yollar.fotografDetay(id, f.id));
        expect(find.byType(FotografDetayEkrani), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.ensureVisible(find.text(Metinler.fotografArsivle));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });

      testWidgets('320 × 568, $yazi× yazı: reçete detayı fotoğraf bölümü',
          (tester) async {
        final d = Depolar();
        final id = await d.recete();
        await d.fotograf(id);
        await d.fotograf(id);
        await _ac(tester, d, yazi: yazi);
        await git(tester, Yollar.receteDetay(id));
        await tester.ensureVisible(find.text(Metinler.fotografIpucu));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets(
        'UI-403: 320 × 568, 2,0× yazı: kaynak seçimi alt sayfası taşmaz, '
        '"Galeriden seç" görünür', (tester) async {
      final d = Depolar();
      final id = await d.recete();
      await _ac(tester, d, yazi: 2.0);
      await git(tester, Yollar.receteDetay(id));
      await metneDokun(tester, Metinler.fotografEkle);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text(Metinler.galeridenSec));
      await tester.pumpAndSettle();
      expect(find.byType(FotografEkleEkrani), findsOneWidget);
    });

    testWidgets(
        'UI-404: 320 px, 1,3× yazı: Adım 2 alt çubuğu ("Referans yok" + '
        '"Devam") taşmaz', (tester) async {
      final d = Depolar();
      d.secici.kaynakSecimiVar = false;
      final id = await d.recete();
      await _ac(tester, d, yazi: 1.3);
      await git(tester, Yollar.receteDetay(id));
      await fotografSec(tester, d);
      await _devam(tester);
      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.widgetWithText(FilledButton, Metinler.devam)).width,
        greaterThanOrEqualTo(88),
      );
    });

    testWidgets(
        'kaydırılabilir sayfada fotoğraf alanındaki dikey sürükleme kutuyu '
        'taşır, sayfayı kaydırmaz', (tester) async {
      final anlam = tester.ensureSemantics();
      final d = Depolar();
      d.secici.kaynakSecimiVar = false;
      final id = await d.recete();
      await _ac(tester, d, boyut: _orta, yazi: 2.0);
      await git(tester, Yollar.receteDetay(id));
      await fotografSec(tester, d);
      final kaydirma = tester
          .state<ScrollableState>(
            find
                .descendant(
                  of: find.byType(FotografEkleEkrani),
                  matching: find.byType(Scrollable),
                )
                .first,
          )
          .position;
      expect(kaydirma.maxScrollExtent, greaterThan(0));
      await tester.ensureVisible(find.byType(FotografGorunumu));
      await tester.pumpAndSettle();
      final once = kaydirma.pixels;
      final h = tester.getSize(find.byType(FotografGorunumu)).height;
      await tester.dragFrom(fotoNoktasi(tester, 0.5, 0.5), Offset(0, h * 0.2));
      await tester.pumpAndSettle();
      expect(kaydirma.pixels, once);
      expect(
        alanEtiketi(tester),
        isNot(Metinler.bolgeEtiketi(50, 50, Metinler.orta)),
      );
      anlam.dispose();
    });
  });

  group('geniş ekran (10.3)', () {
    testWidgets('1280 × 900: içerik 640 px, fotoğraf alanı ≤ 640 × 640',
        (tester) async {
      final d = Depolar();
      final id = await d.recete();
      await _ac(tester, d, boyut: _genis);
      await git(tester, Yollar.receteDetay(id));
      await fotografSec(tester, d);
      final alan = tester.getRect(find.byType(FotografGorunumu));
      expect(alan.width, lessThanOrEqualTo(640));
      expect(alan.height, lessThanOrEqualTo(640));
      expect(alan.center.dx, closeTo(640, 1));
      expect(tester.takeException(), isNull);
    });

    testWidgets('1280 × 900: fotoğraf detayı görseli ≤ 640 × 480',
        (tester) async {
      final d = Depolar();
      final id = await d.recete();
      final f = await d.fotograf(id);
      await _ac(tester, d, boyut: _genis);
      await git(tester, Yollar.fotografDetay(id, f.id));
      final alan = tester.getRect(find.byType(FotografGorunumu));
      expect(alan.width, lessThanOrEqualTo(640));
      expect(alan.height, lessThanOrEqualTo(480));
    });
  });

  group('dokunma alanı, etiket, kontrast', () {
    testWidgets('sihirbazın üç adımı (düğmeler açık)', (tester) async {
      final d = Depolar();
      final id = await d.recete();
      await d.fotograf(id);
      await _ac(tester, d, boyut: const Size(400, 1400));
      await git(tester, Yollar.receteDetay(id));
      await fotografSec(tester, d);
      await dokun(tester, find.text(Metinler.dugmelerleTasi));
      await _kurallar(tester);
      for (final m in [Metinler.kucuk, Metinler.orta, Metinler.buyuk]) {
        expect(
          tester
              .getSize(find
                  .ancestor(
                    of: find.text(m),
                    matching:
                        find.byWidgetPredicate((w) => w is ButtonStyleButton),
                  )
                  .first)
              .height,
          greaterThanOrEqualTo(48),
        );
      }
      await _devam(tester);
      await _kurallar(tester);
      expect(
        tester
            .getSize(find.widgetWithText(TextButton, Metinler.referansYok))
            .height,
        greaterThanOrEqualTo(48),
      );
      await tester.tap(find.text(Metinler.referansYok));
      await tester.pumpAndSettle();
      await _kurallar(tester);
    });

    testWidgets('reçete detayı fotoğraf bölümü ve fotoğraf detayı',
        (tester) async {
      final d = Depolar();
      final id = await d.recete();
      await d.fotograf(id);
      final f = await d.fotograf(id);
      await _ac(tester, d, boyut: const Size(400, 2400));
      await git(tester, Yollar.receteDetay(id));
      await _kurallar(tester);
      await git(tester, Yollar.fotografDetay(id, f.id));
      await _kurallar(tester);
      for (final m in [Metinler.anaFotografYap, Metinler.fotografArsivle]) {
        expect(
          tester.getSize(find.widgetWithText(OutlinedButton, m)).height,
          greaterThanOrEqualTo(48),
        );
      }
    });
  });

  group('ekran okuyucu (10.10)', () {
    testWidgets(
        'adım üst bloğu birlikte ve başlık olarak okunur; adım değişince '
        'odak başlığa', (tester) async {
      final anlam = tester.ensureSemantics();
      final d = Depolar();
      final id = await d.recete();
      await _ac(tester, d, boyut: const Size(400, 1400));
      await git(tester, Yollar.receteDetay(id));
      await fotografSec(tester, d);
      final ust = tester.getSemantics(
        find.bySemanticsLabel(RegExp(r'Adım 1 / 3\s+Numune bölgesini seçin')),
      );
      expect(ust, isSemantics(isHeader: true));
      await _devam(tester);
      final baslik = tester.widget<Focus>(find.byWidgetPredicate(
        (w) => w is Focus && w.focusNode?.debugLabel == 'adimBasligi',
      ));
      expect(baslik.focusNode!.hasFocus, isTrue);
      expect(
        find.bySemanticsLabel(RegExp(r'Adım 2 / 3\s+Zemine dokunun')),
        findsOneWidget,
      );
      anlam.dispose();
    });

    testWidgets('zemin türü düğmeleri "Zemin türü" altında, başta seçili yok',
        (tester) async {
      final anlam = tester.ensureSemantics();
      final d = Depolar();
      final id = await d.recete();
      await _ac(tester, d, boyut: const Size(400, 1400));
      await git(tester, Yollar.receteDetay(id));
      await fotografSec(tester, d);
      await _devam(tester);
      for (final m in [Metinler.beyazZemin, Metinler.griZemin]) {
        expect(
          tester.getSemantics(find.text(m)),
          isSemantics(isSelected: false, isButton: true),
        );
      }
      expect(find.bySemanticsLabel(Metinler.zeminTuru), findsOneWidget);
      anlam.dispose();
    });
  });

  group('hata ve salt okunur durumlar', () {
    testWidgets(
        'UI-401: fotoğraf akışı hata verirse detayda "Fotoğraflar (0)" ve '
        'boş alan yerine hata satırı gösterilir', (tester) async {
      final d = Depolar();
      final id = await d.recete();
      await d.fotograf(id);
      d.fotograflar.izleHatasi = true;
      await _ac(tester, d, boyut: const Size(400, 2400));
      await git(tester, Yollar.receteDetay(id));
      // Beklenen: kullanıcı fotoğrafların yüklenemediğini görür.
      expect(find.text(Metinler.fotograflar(0)), findsNothing);
      expect(find.text(Metinler.tekrarDene), findsOneWidget);
    });

    testWidgets(
        'UI-401: "Tekrar dene" akışı yeniden dinler; akış düzelince liste '
        'gelir', (tester) async {
      final d = Depolar();
      final id = await d.recete();
      await d.fotograf(id);
      d.fotograflar.izleHatasi = true;
      await _ac(tester, d, boyut: const Size(400, 2400));
      await git(tester, Yollar.receteDetay(id));
      expect(find.text(Metinler.fotograflarYuklenemedi), findsOneWidget);
      expect(find.text(Metinler.fotograflarBaslik), findsOneWidget);
      // Renk kutusu aile rengine düşer (notuyla).
      expect(find.text(Metinler.renkAilesiRengiNotu), findsOneWidget);
      d.fotograflar.izleHatasi = false;
      await tester.tap(find.text(Metinler.tekrarDene));
      await tester.pumpAndSettle();
      expect(find.text(Metinler.fotograflarYuklenemedi), findsNothing);
      expect(find.text(Metinler.fotograflar(1)), findsOneWidget);
    });

    testWidgets(
        'UI-405: fotoğraflar yüklenirken "(0)" yok, renk kutusu yeri 160 px '
        'korunur', (tester) async {
      final d = Depolar();
      final id = await d.recete();
      final f = await d.fotograf(id);
      d.receteler.anaFotografIdYaz(id, f.id);
      final kapi = Completer<void>();
      d.fotograflar.izleKapisi = kapi;
      await _ac(tester, d, boyut: const Size(400, 2400));
      await git(tester, Yollar.receteDetay(id));
      expect(find.text(Metinler.fotograflar(0)), findsNothing);
      expect(find.text(Metinler.fotograflarBaslik), findsOneWidget);
      expect(find.text(Metinler.renkAilesiRengiNotu), findsNothing);
      final baslikOnce =
          tester.getTopLeft(find.text(Metinler.fotograflarBaslik));
      kapi.complete();
      await tester.pumpAndSettle();
      expect(find.text(Metinler.fotograflar(1)), findsOneWidget);
      expect(find.text(Metinler.fotoLabBaslik), findsOneWidget);
      final baslikSonra = tester.getTopLeft(find.text(Metinler.fotograflar(1)));
      // Kutu 160 px yer tuttuğu için sayfa büyük ölçüde kaymaz.
      expect((baslikSonra.dy - baslikOnce.dy).abs(), lessThan(24));
    });

    testWidgets(
        'UI-405: Adım 3, liste gelmeden "ilk fotoğraf" metni ya da anahtar '
        'göstermez', (tester) async {
      final d = Depolar();
      d.secici.kaynakSecimiVar = false;
      final id = await d.recete();
      final kapi = Completer<void>();
      d.fotograflar.izleKapisi = kapi;
      await _ac(tester, d, boyut: const Size(400, 1400));
      await git(tester, Yollar.receteDetay(id));
      await fotografSec(tester, d);
      await _devam(tester);
      await tester.tap(find.text(Metinler.referansYok));
      await tester.pumpAndSettle();
      expect(find.text(Metinler.adim(3, 3)), findsOneWidget);
      expect(find.byType(SwitchListTile), findsNothing);
      expect(find.text(Metinler.ilkFotografAna), findsNothing);
      kapi.complete();
      await tester.pumpAndSettle();
      expect(find.text(Metinler.ilkFotografAna), findsOneWidget);
    });

    testWidgets(
        'B-501: beyaz zemin seçilip sarı numuneye dokunulursa "zemine '
        'benzemiyor" hatası, Devam yine basılabilir ama ilerlemez',
        (tester) async {
      final d = Depolar();
      d.secici.kaynakSecimiVar = false;
      d.secici.dosya = ornekDosya(ornekFotograf(numune: const [240, 220, 60]));
      final id = await d.recete();
      await _ac(tester, d, boyut: const Size(400, 1400));
      await git(tester, Yollar.receteDetay(id));
      await fotografSec(tester, d);
      await _devam(tester);
      await dokun(tester, find.text(Metinler.beyazZemin));
      await tester.tapAt(fotoNoktasi(tester, 0.5, 0.5));
      await tester.pumpAndSettle();
      await _devam(tester);
      expect(find.text(Metinler.adim(2, 3)), findsOneWidget);
      expect(find.text(Metinler.zeminUyumsuz), findsOneWidget);
      // Boş zemine dokununca hata kalkar ve ilerlenir.
      await tester.tapAt(fotoNoktasi(tester, 0.05, 0.08));
      await tester.pumpAndSettle();
      expect(find.text(Metinler.zeminUyumsuz), findsNothing);
      await _devam(tester);
      expect(find.text(Metinler.adim(3, 3)), findsOneWidget);
    });

    testWidgets(
        'UI-402: arşivlenmiş fotoğraf adresi açılınca arşivde olduğu yazılır, '
        'nedensiz pasif buton yok', (tester) async {
      final d = Depolar();
      final id = await d.recete();
      await d.fotograf(id);
      final f = await d.fotograf(id);
      await d.fotograflar.arsivle(f.id);
      await _ac(tester, d, boyut: const Size(400, 2400));
      await git(tester, Yollar.fotografDetay(id, f.id));
      expect(find.byType(FotografDetayEkrani), findsOneWidget);
      expect(find.textContaining(RegExp('arşiv', caseSensitive: false)),
          findsWidgets);
      expect(find.text(Metinler.anaFotografYap), findsNothing);
    });

    testWidgets('arşivli fotoğraf adresi salt okunur (arşivle butonu yok)',
        (tester) async {
      final d = Depolar();
      final id = await d.recete();
      await d.fotograf(id);
      final f = await d.fotograf(id);
      await d.fotograflar.arsivle(f.id);
      await _ac(tester, d, boyut: const Size(400, 2400));
      await git(tester, Yollar.fotografDetay(id, f.id));
      expect(find.text(Metinler.fotografArsivle), findsNothing);
      final ana = find.widgetWithText(OutlinedButton, Metinler.anaFotografYap);
      if (ana.evaluate().isNotEmpty) {
        expect(tester.widget<OutlinedButton>(ana).enabled, isFalse);
      }
    });

    testWidgets(
        'UI-105: fotoğraf detayında "Tekrar dene"ye basınca görünür geri '
        'bildirim var', (tester) async {
      final d = Depolar();
      final id = await d.recete();
      final f = await d.fotograf(id);
      d.fotograflar.izleHatasi = true;
      await _ac(tester, d, boyut: const Size(400, 1200));
      await git(tester, Yollar.fotografDetay(id, f.id));
      expect(find.text(Metinler.tekrarDene), findsOneWidget);
      await tester.tap(find.text(Metinler.tekrarDene));
      await tester.pump();
      // Buton pasif, yazısının yerinde bekleme göstergesi (TASARIM 4.6).
      expect(find.text(Metinler.tekrarDene), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.pump(HataDurumu.enAzBekleme);
      // Hata sürüyor: buton geri gelir.
      expect(find.text(Metinler.tekrarDene), findsOneWidget);
    });
  });
}
