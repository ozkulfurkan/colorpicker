import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthException, AuthRetryableFetchException;

import 'package:renk_recetesi/core/bulut/guvenli_oturum_saklama.dart';
import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/features/oturum/giris_ekrani.dart';
import 'package:renk_recetesi/features/oturum/ikinci_adim_ekranlari.dart';
import 'package:renk_recetesi/features/oturum/veri/oturum.dart';
import 'package:renk_recetesi/features/oturum/veri/supabase_oturum_deposu.dart';
import 'package:renk_recetesi/features/receteler/receteler_ekrani.dart';

import '../yardimcilar/sahte_bulut.dart';
import '../yardimcilar/test_uygulamasi.dart';

Future<SahteOturumDeposu> _ac(
  WidgetTester tester,
  IkinciAdim durum, {
  Oturum oturum = yoneticiOturumu,
  IkinciAdimHatasi? hata,
}) async {
  final depo = SahteOturumDeposu(oturum: oturum)
    ..ikinciAdimDurumu = durum
    ..ikinciAdimHatasi = hata;
  await tester.pumpWidget(testUygulamasi(oturumDeposu: depo));
  await tester.pumpAndSettle();
  return depo;
}

Finder get _alan => find.widgetWithText(TextField, Metinler.ikinciAdimKod);

void main() {
  testWidgets('kod gerekiyorsa uygulama açılmaz; doğru kodla açılır',
      (tester) async {
    await _ac(tester, IkinciAdim.kodGerekli);
    expect(find.byType(IkinciAdimKodEkrani), findsOneWidget);
    expect(find.byType(RecetelerEkrani), findsNothing);

    // Eksik kod.
    await tester.enterText(_alan, '123');
    await tester.tap(find.text(Metinler.ikinciAdimDogrula));
    await tester.pumpAndSettle();
    expect(find.text(Metinler.ikinciAdimKodEksik), findsOneWidget);

    // Yanlış kod: alan boşalır, hata yazar, uygulama kapalı kalır.
    await tester.enterText(_alan, '000000');
    await tester.pumpAndSettle();
    expect(find.text(Metinler.ikinciAdimYanlisKod), findsOneWidget);
    expect(tester.widget<TextField>(_alan).controller!.text, isEmpty);
    expect(find.byType(RecetelerEkrani), findsNothing);

    // Altıncı hanede kendiliğinden doğrular.
    await tester.enterText(_alan, SahteOturumDeposu.dogruKod);
    await tester.pumpAndSettle();
    expect(find.byType(RecetelerEkrani), findsOneWidget);
  });

  testWidgets('kurulum: anahtar kopyalanır, kodla tamamlanır', (tester) async {
    String? pano;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (cagri) async {
        if (cagri.method == 'Clipboard.setData') {
          pano = (cagri.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    final depo = await _ac(tester, IkinciAdim.kurulumGerekli);
    expect(find.byType(IkinciAdimKurulumEkrani), findsOneWidget);
    expect(depo.kurulumSayisi, 1);
    expect(find.text('ABCD EFGH ABCD EFGH'), findsOneWidget);
    expect(find.text(Metinler.ikinciAdimYenilendi), findsNothing);
    await tester.ensureVisible(find.text(Metinler.kopyala));
    await tester.tap(find.text(Metinler.kopyala));
    await tester.pumpAndSettle();
    expect(pano, 'ABCDEFGHABCDEFGH');

    await tester.enterText(_alan, SahteOturumDeposu.dogruKod);
    await tester.pumpAndSettle();
    expect(find.byType(RecetelerEkrani), findsOneWidget);
  });

  testWidgets('kurulum başlatılamazsa Tekrar dene', (tester) async {
    final depo = await _ac(
      tester,
      IkinciAdim.kurulumGerekli,
      hata: const IkinciAdimHatasi(IkinciAdimHatasiTuru.baglantiYok),
    );
    expect(find.text(Metinler.internetYokBaslik), findsOneWidget);
    expect(find.byIcon(Icons.wifi_off), findsOneWidget);
    depo
      ..ikinciAdimHatasi = null
      ..yarimKurulum = true;
    await tester.tap(find.text(Metinler.tekrarDene));
    await tester.pumpAndSettle();
    expect(find.text(Metinler.ikinciAdimKurBaslik), findsOneWidget);
    // Yarım kalan kurulumun anahtarı geçersiz kaldı: söylenir.
    expect(find.text(Metinler.ikinciAdimYenilendi), findsOneWidget);
  });

  testWidgets('kod ekranından çıkış yapılabilir', (tester) async {
    await _ac(tester, IkinciAdim.kodGerekli);
    await tester.tap(find.text(Metinler.cikisYap));
    await tester.pumpAndSettle();
    expect(find.byType(GirisEkrani), findsOneWidget);
  });

  testWidgets('izleyiciden kod istenmez', (tester) async {
    await _ac(tester, IkinciAdim.kurulumGerekli, oturum: izleyiciOturumu);
    expect(find.byType(RecetelerEkrani), findsOneWidget);
  });

  testWidgets('küçük ekran ve 2× yazıda taşma yok', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 568)
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await _ac(tester, IkinciAdim.kurulumGerekli);
    expect(tester.takeException(), isNull);
  });

  testWidgets('karekod çizilir', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Center(child: Karekod(icerik: 'otpauth://totp/x?secret=ABC')),
    ));
    expect(find.bySemanticsLabel(Metinler.ikinciAdimKarekod), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('sunucu hataları', () {
    expect(
      ikinciAdimHatasiTuru(
          const AuthException('x', code: 'mfa_verification_failed')),
      IkinciAdimHatasiTuru.yanlisKod,
    );
    expect(ikinciAdimHatasiTuru(AuthRetryableFetchException()),
        IkinciAdimHatasiTuru.baglantiYok);
    expect(ikinciAdimHatasiTuru(const AuthException('x', statusCode: '429')),
        IkinciAdimHatasiTuru.cokFazlaDeneme);
  });

  test('kurulum anahtarı günlüğe yazılmaz', () {
    const k = IkinciAdimKurulumu(anahtar: 'GIZLI', adres: 'otpauth://GIZLI');
    expect('$k', isNot(contains('GIZLI')));
  });

  test('oturum güvenli depoda saklanır, silinir; okunamazsa oturum yok',
      () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    FlutterSecureStorage.setMockInitialValues({});
    const saklama = GuvenliOturumSaklama();
    expect(await saklama.hasAccessToken(), isFalse);
    await saklama.persistSession('{"a":1}');
    expect(await saklama.accessToken(), '{"a":1}');
    await saklama.removePersistedSession();
    expect(await saklama.hasAccessToken(), isFalse);
  });
}
