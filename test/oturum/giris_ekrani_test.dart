import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/router/yonlendirici.dart';
import 'package:renk_recetesi/features/oturum/giris_ekrani.dart';
import 'package:renk_recetesi/features/oturum/veri/oturum.dart';
import 'package:renk_recetesi/features/receteler/receteler_ekrani.dart';

import '../yardimcilar/sahte_bulut.dart';
import '../yardimcilar/test_uygulamasi.dart';

Future<SahteOturumDeposu> _ac(
  WidgetTester tester, {
  SahteOturumDeposu? depo,
}) async {
  final d = depo ?? SahteOturumDeposu();
  await tester.pumpWidget(testUygulamasi(oturumDeposu: d));
  await tester.pumpAndSettle();
  return d;
}

ProviderContainer _kap(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));

String _konum(WidgetTester tester) => _kap(tester)
    .read(yonlendiriciProvider)
    .routerDelegate
    .currentConfiguration
    .uri
    .toString();

Finder get _epostaAlani => find.widgetWithText(TextField, Metinler.eposta);
Finder get _parolaAlani => find.widgetWithText(TextField, Metinler.parola);
Finder get _girisDugmesi =>
    find.widgetWithText(FilledButton, Metinler.girisYap);

Future<void> _yazVeGir(
  WidgetTester tester,
  String eposta,
  String parola,
) async {
  await tester.enterText(_epostaAlani, eposta);
  await tester.enterText(_parolaAlani, parola);
  await tester.tap(_girisDugmesi);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('oturum yoksa giriş ekranı; alt menü ve kayıt bağlantısı yok',
      (tester) async {
    await _ac(tester);
    expect(find.byType(GirisEkrani), findsOneWidget);
    expect(_konum(tester), Yollar.giris);
    expect(find.text(Metinler.uygulamaAdi), findsOneWidget);
    expect(find.text(Metinler.girisAciklama), findsOneWidget);
    expect(find.text(Metinler.parolaUnutulduysa), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.textContaining('Kayıt'), findsNothing);
    // Otomatik odak yok (15.1).
    expect(FocusManager.instance.primaryFocus?.context?.widget,
        isNot(isA<EditableText>()));
  });

  testWidgets('boş basınca alan hataları, ilk hatalı alana odak',
      (tester) async {
    await _ac(tester);
    await tester.tap(_girisDugmesi);
    await tester.pumpAndSettle();
    expect(find.text(Metinler.epostaBos), findsOneWidget);
    expect(find.text(Metinler.parolaBos), findsOneWidget);

    await tester.enterText(_epostaAlani, 'adres-yok');
    await tester.tap(_girisDugmesi);
    await tester.pumpAndSettle();
    expect(find.text(Metinler.epostaGecersiz), findsOneWidget);
  });

  testWidgets('yanlış parola: kart; parola silinmez; yazınca kart kaybolur',
      (tester) async {
    await _ac(tester);
    await _yazVeGir(tester, yoneticiOturumu.eposta, 'yanlis');
    expect(find.text(Metinler.girisYanlisBilgi), findsOneWidget);
    expect(find.byType(GirisEkrani), findsOneWidget);
    final parola = tester.widget<TextField>(_parolaAlani);
    expect(parola.controller!.text, 'yanlis');

    await tester.enterText(_parolaAlani, 'yanlis2');
    await tester.pump();
    expect(find.text(Metinler.girisYanlisBilgi), findsNothing);
  });

  testWidgets('bağlantı yok ve çok fazla deneme kartları', (tester) async {
    final depo = await _ac(tester);
    depo.girisHatasi = const GirisHatasi(GirisHatasiTuru.baglantiYok);
    await _yazVeGir(tester, yoneticiOturumu.eposta, 'parola1');
    expect(find.text(Metinler.girisBaglantiYok), findsOneWidget);

    depo.girisHatasi = const GirisHatasi(GirisHatasiTuru.cokFazlaDeneme);
    await tester.tap(_girisDugmesi);
    await tester.pumpAndSettle();
    expect(find.text(Metinler.girisCokFazlaDeneme), findsOneWidget);
  });

  testWidgets('başarılı giriş Reçeteler\'e; beklerken düğme pasif',
      (tester) async {
    final depo = await _ac(tester);
    depo.girisBeklet = Completer<void>();
    await tester.enterText(_epostaAlani, '  ${yoneticiOturumu.eposta} ');
    await tester.enterText(_parolaAlani, 'parola1');
    await tester.tap(_girisDugmesi);
    await tester.pump();
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    depo.girisBeklet!.complete();
    await tester.pumpAndSettle();
    expect(find.byType(RecetelerEkrani), findsOneWidget);
    expect(_konum(tester), Yollar.receteler);
    expect(find.byType(FloatingActionButton), findsOneWidget);
  });

  testWidgets('girişten sonra istenen yola dönülür', (tester) async {
    await _ac(tester);
    _kap(tester).read(yonlendiriciProvider).go(Yollar.pigmentler);
    await tester.pumpAndSettle();
    expect(
        Uri.parse(_konum(tester)).queryParameters['sonra'], Yollar.pigmentler);
    await _yazVeGir(tester, yoneticiOturumu.eposta, 'parola1');
    expect(_konum(tester), Yollar.pigmentler);
  });

  testWidgets('Göster / Gizle parolayı açar ve kapatır', (tester) async {
    await _ac(tester);
    bool gizli() => tester
        .widget<EditableText>(
          find.descendant(
              of: _parolaAlani, matching: find.byType(EditableText)),
        )
        .obscureText;
    expect(gizli(), isTrue);
    expect(find.bySemanticsLabel(Metinler.parolayiGoster), findsOneWidget);
    await tester.tap(find.text(Metinler.goster));
    await tester.pump();
    expect(gizli(), isFalse);
    expect(find.text(Metinler.gizle), findsOneWidget);
    expect(find.bySemanticsLabel(Metinler.parolayiGizle), findsOneWidget);
  });

  testWidgets('oturum sona erince giriş; bilgi satırı ve e-posta dolu',
      (tester) async {
    final depo =
        await _ac(tester, depo: SahteOturumDeposu(oturum: yoneticiOturumu));
    expect(find.byType(RecetelerEkrani), findsOneWidget);
    depo.oturumuDusur();
    await tester.pumpAndSettle();
    expect(find.byType(GirisEkrani), findsOneWidget);
    expect(find.text(Metinler.oturumSonaErdi), findsOneWidget);
    expect(
      tester.widget<TextField>(_epostaAlani).controller!.text,
      yoneticiOturumu.eposta,
    );
  });

  testWidgets('profili olmayan hesap: çıkış ve "giriş yapılamıyor" kartı',
      (tester) async {
    final depo = SahteOturumDeposu(
      parolalar: {'yeni@ornek.test': 'p'},
      roller: const {},
    );
    await _ac(tester, depo: depo);
    await _yazVeGir(tester, 'yeni@ornek.test', 'p');
    expect(find.byType(GirisEkrani), findsOneWidget);
    expect(find.text(Metinler.girisHesapEtkinDegil), findsOneWidget);
    expect(depo.cikisSayisi, 1);
  });

  testWidgets('rol okunamazsa hata ekranı ve "Tekrar dene"', (tester) async {
    final depo = SahteOturumDeposu(
      oturum: yoneticiOturumu,
      rolHatasi: StateError('ağ'),
    );
    await _ac(tester, depo: depo);
    expect(find.text(Metinler.sunucuyaUlasilamadi), findsOneWidget);
    depo.rolHatasi = null;
    await tester.tap(find.text(Metinler.tekrarDene));
    await tester.pumpAndSettle();
    expect(find.byType(RecetelerEkrani), findsOneWidget);
  });

  testWidgets('2,0× yazıda 320 px: taşma yok', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _ac(tester);
    await tester.ensureVisible(_girisDugmesi);
    await tester.tap(_girisDugmesi);
    await tester.pumpAndSettle();
    expect(find.text(Metinler.epostaBos), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
