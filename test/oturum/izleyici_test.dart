import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/router/yonlendirici.dart';
import 'package:renk_recetesi/features/oturum/giris_ekrani.dart';
import 'package:renk_recetesi/features/oturum/veri/oturum.dart';

import '../fotograflar/ortak.dart';
import '../yardimcilar/bellek_pigment_deposu.dart';
import '../yardimcilar/sahte_bulut.dart';
import '../yardimcilar/test_uygulamasi.dart';

Future<SahteOturumDeposu> _ac(
  WidgetTester tester,
  Depolar d, {
  Oturum oturum = izleyiciOturumu,
}) async {
  tester.view.physicalSize = const Size(400, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final depo = SahteOturumDeposu(oturum: oturum);
  await tester.pumpWidget(
    testUygulamasi(
      pigmentDeposu: d.pigmentler,
      bazMalzemeDeposu: d.bazlar,
      receteDeposu: d.receteler,
      fotografDeposu: d.fotograflar,
      fotografSecici: d.secici,
      oturumDeposu: depo,
    ),
  );
  await tester.pumpAndSettle();
  return depo;
}

ProviderContainer _kap(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));

String _konum(WidgetTester tester) => _kap(tester)
    .read(yonlendiriciProvider)
    .routerDelegate
    .currentConfiguration
    .uri
    .path;

Future<void> _git(WidgetTester tester, String yol) async {
  _kap(tester).read(yonlendiriciProvider).go(yol);
  await tester.pumpAndSettle();
}

void main() {
  group('izleyici (TASARIM 15.3)', () {
    testWidgets('Reçeteler: FAB yok, boş durum ekleme çağırmaz',
        (tester) async {
      await _ac(tester, Depolar());
      expect(find.byType(FloatingActionButton), findsNothing);
      expect(find.text(Metinler.recetelerBosBaslik), findsOneWidget);
      expect(find.text(Metinler.recetelerIzleyiciBosAciklama), findsOneWidget);
      expect(find.text(Metinler.recetelerBosAciklama), findsNothing);
      // Ayarlar düğmesi izleyicide de var.
      expect(find.text(Metinler.ayarlar), findsOneWidget);
    });

    testWidgets('Reçeteler: arşiv bağlantısı ve arşivli kayıt görünmez',
        (tester) async {
      final d = Depolar();
      final id = await d.recete(kod: 'R1');
      await d.recete(kod: 'R2');
      await d.receteler.arsivle(id);
      await _ac(tester, d);
      expect(find.textContaining('R2'), findsWidgets);
      expect(find.textContaining('Arşiv'), findsNothing);
    });

    testWidgets(
        'Reçete detayı: Düzenle, Arşivle, Fotoğraf ekle yok; '
        'fotoğrafsız reçetede şerit yok', (tester) async {
      final d = Depolar();
      final id = await d.recete();
      await _ac(tester, d);
      await _git(tester, Yollar.receteDetay(id));
      expect(find.text(Metinler.duzenleButonu), findsNothing);
      expect(find.text(Metinler.arsivle), findsNothing);
      expect(find.text(Metinler.fotografEkle), findsNothing);
      expect(find.text(Metinler.fotograflarBaslik), findsNothing);
      expect(find.text(Metinler.fotograflar(0)), findsNothing);
    });

    testWidgets('Fotoğraf detayı: "Ana fotoğraf yap" ve arşivle yok',
        (tester) async {
      final d = Depolar();
      final id = await d.recete();
      await d.fotograf(id);
      final ikinci = await d.fotograf(id);
      await _ac(tester, d);
      await _git(tester, Yollar.receteDetay(id));
      expect(find.text(Metinler.fotograflar(2)), findsOneWidget);
      await _git(tester, Yollar.fotografDetay(id, ikinci.id));
      expect(find.text(Metinler.anaFotografYap), findsNothing);
      expect(find.text(Metinler.fotografArsivle), findsNothing);
    });

    testWidgets(
        'Pigmentler: FAB ve anahtar yok, "Stokta"/"Yok" metni, '
        'satır dokunulmaz', (tester) async {
      final d = Depolar(pigmentListesi: [
        ornekPigment(kod: 'P1'),
        ornekPigment(kod: 'P2', ad: 'Kırmızı', stokta: false),
      ]);
      await _ac(tester, d);
      await _git(tester, Yollar.pigmentler);
      expect(find.byType(FloatingActionButton), findsNothing);
      expect(find.byType(Switch), findsNothing);
      expect(find.text(Metinler.stokta), findsOneWidget);
      expect(find.text(Metinler.stokYok), findsOneWidget);
      await tester.tap(find.textContaining('P1'));
      await tester.pumpAndSettle();
      expect(_konum(tester), Yollar.pigmentler);
    });

    testWidgets('Pigmentler boş: izleyici metni', (tester) async {
      await _ac(tester, Depolar());
      await _git(tester, Yollar.pigmentler);
      expect(find.text(Metinler.pigmentlerIzleyiciBosAciklama), findsOneWidget);
    });

    testWidgets('Ayarlar: yalnız Hesap; rol "İzleyici"', (tester) async {
      await _ac(tester, Depolar());
      await _git(tester, Yollar.ayarlar);
      expect(find.text(Metinler.bazMalzemeler), findsNothing);
      expect(find.text(Metinler.iceAktar), findsNothing);
      expect(find.text(Metinler.disaAktar), findsNothing);
      expect(find.text(Metinler.hesap), findsOneWidget);
      expect(find.text(izleyiciOturumu.eposta), findsOneWidget);
      expect(find.text(Metinler.izleyici), findsOneWidget);
    });

    testWidgets('doğrudan adresle yönetim sayfalarına girilemez',
        (tester) async {
      final d = Depolar();
      final id = await d.recete();
      await _ac(tester, d);
      final beklenen = {
        Yollar.receteYeni: Yollar.receteler,
        Yollar.receteArsiv: Yollar.receteler,
        Yollar.receteDuzenle(id): Yollar.receteDetay(id),
        Yollar.fotografEkle(id): Yollar.receteDetay(id),
        Yollar.pigmentYeni: Yollar.pigmentler,
        Yollar.pigmentArsiv: Yollar.pigmentler,
        Yollar.bazMalzemeler: Yollar.ayarlar,
        Yollar.iceAktar: Yollar.ayarlar,
        Yollar.disaAktar: Yollar.ayarlar,
      };
      for (final MapEntry(key: yol, value: hedef) in beklenen.entries) {
        await _git(tester, yol);
        expect(_konum(tester), hedef, reason: yol);
        expect(find.byType(SnackBar), findsNothing);
      }
    });
  });

  group('yönetici', () {
    testWidgets('Ayarlar: üç satır ve Hesap "Yönetici"', (tester) async {
      await _ac(tester, Depolar(), oturum: yoneticiOturumu);
      await _git(tester, Yollar.ayarlar);
      expect(find.text(Metinler.bazMalzemeler), findsOneWidget);
      expect(find.text(Metinler.iceAktar), findsOneWidget);
      expect(find.text(Metinler.disaAktar), findsOneWidget);
      expect(find.text(Metinler.yonetici), findsOneWidget);
    });

    testWidgets('Reçete detayı ve Pigmentler: değiştiren düğmeler var',
        (tester) async {
      final d = Depolar(pigmentListesi: [ornekPigment(kod: 'P1')]);
      final id = await d.recete();
      await _ac(tester, d, oturum: yoneticiOturumu);
      await _git(tester, Yollar.receteDetay(id));
      expect(find.text(Metinler.duzenleButonu), findsOneWidget);
      expect(find.text(Metinler.arsivle), findsOneWidget);
      expect(find.text(Metinler.fotografEkle), findsOneWidget);
      await _git(tester, Yollar.pigmentler);
      expect(find.byType(FloatingActionButton), findsOneWidget);
      expect(find.byType(Switch), findsOneWidget);
    });

    testWidgets('Çıkış yap: onay sorar; Vazgeç kalır, onaylayınca giriş',
        (tester) async {
      final depo = await _ac(tester, Depolar(), oturum: yoneticiOturumu);
      await _git(tester, Yollar.ayarlar);
      await tester.ensureVisible(find.text(Metinler.cikisYap));
      await tester.tap(find.text(Metinler.cikisYap));
      await tester.pumpAndSettle();
      expect(find.text(Metinler.cikisYapilsinMi), findsOneWidget);
      expect(find.text(Metinler.cikisAciklama), findsOneWidget);
      await tester.tap(find.text(Metinler.vazgec));
      await tester.pumpAndSettle();
      expect(depo.cikisSayisi, 0);
      expect(_konum(tester), Yollar.ayarlar);

      await tester.tap(find.text(Metinler.cikisYap));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, Metinler.cikisYap));
      await tester.pumpAndSettle();
      expect(depo.cikisSayisi, 1);
      expect(find.byType(GirisEkrani), findsOneWidget);
      expect(_konum(tester), Yollar.giris);
      // Kullanıcının kendi çıkışında bilgi satırı ve e-posta yok.
      expect(find.text(Metinler.oturumSonaErdi), findsNothing);
    });
  });
}
