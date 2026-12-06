import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:renk_recetesi/app.dart';
import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/router/yonlendirici.dart';
import 'package:renk_recetesi/core/veri/girdi_sinirlari.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/features/ayarlar/ayarlar_ekrani.dart';
import 'package:renk_recetesi/features/baz_malzemeler/baz_malzeme_formu_ekrani.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme.dart';
import 'package:renk_recetesi/features/pigmentler/pigment_formu_ekrani.dart';

import '../yardimcilar/bellek_baz_malzeme_deposu.dart';
import '../yardimcilar/bellek_pigment_deposu.dart';
import '../yardimcilar/test_uygulamasi.dart';

// K1 kapanışı düzeltmeleri: UI-201 (çift dokunuşta tek gezinme), UI-203
// ("Arşivden çıkar" kaydedilmemiş uyarısı), girdi sınırları formda
// (B-201, G-201..G-204, UI-206, UI-207).

final _titan = ornekPigment(
  kod: 'P001',
  ad: 'Titan Beyazı',
  renkAilesi: RenkAilesi.beyaz,
);
final _kromArsivde = ornekPigment(
  kod: 'P007',
  ad: 'Krom Sarı',
  renkAilesi: RenkAilesi.sari,
  arsivlendi: true,
);

List<BazMalzeme> _bazlar({bool tpuArsivde = false}) => [
      ornekBazMalzeme(kod: 'TPR', ad: 'TPR', tip: BazMalzemeTipi.tpr),
      ornekBazMalzeme(
        kod: 'TPU',
        ad: 'TPU',
        tip: BazMalzemeTipi.tpu,
        arsivlendi: tpuArsivde,
      ),
    ];

Future<void> _ac(
  WidgetTester tester, {
  BellekPigmentDeposu? pigmentDeposu,
  BellekBazMalzemeDeposu? bazDeposu,
}) async {
  tester.view.physicalSize = const Size(400, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    testUygulamasi(
      pigmentDeposu: pigmentDeposu,
      bazMalzemeDeposu: bazDeposu ?? BellekBazMalzemeDeposu(_bazlar()),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _pigmentSekmesi(WidgetTester tester) async {
  await tester.tap(
    find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(Metinler.pigmentler),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _bazListesineGit(WidgetTester tester) async {
  await tester.tap(find.text(Metinler.ayarlar));
  await tester.pumpAndSettle();
  await tester.tap(find.text(Metinler.bazMalzemeler));
  await tester.pumpAndSettle();
}

Future<void> _dokun(WidgetTester tester, Finder bulucu) async {
  await tester.ensureVisible(bulucu);
  await tester.pumpAndSettle();
  await tester.tap(bulucu);
  await tester.pumpAndSettle();
}

GoRouter _yonlendirici(WidgetTester tester) => ProviderScope.containerOf(
      tester.element(find.byType(RenkRecetesiUygulamasi)),
    ).read(yonlendiriciProvider);

Finder _alan(String etiket) => find.widgetWithText(TextFormField, etiket);

TextField _metinAlani(WidgetTester tester, String etiket) =>
    tester.widget<TextField>(
      find.descendant(of: _alan(etiket), matching: find.byType(TextField)),
    );

Future<void> _yaz(WidgetTester tester, String etiket, String metin) async {
  await tester.ensureVisible(_alan(etiket));
  await tester.enterText(_alan(etiket), metin);
  await tester.pump();
}

Future<void> _sec<T>(WidgetTester tester, String secenek) async {
  final acilir = find.byType(DropdownButton<T>);
  await tester.ensureVisible(acilir);
  await tester.tap(acilir);
  await tester.pumpAndSettle();
  await tester.tap(find.text(secenek).last);
  await tester.pumpAndSettle();
}

Future<void> _kaydet(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(FilledButton, Metinler.kaydet));
  await tester.pumpAndSettle();
}

/// Yeni pigment formunu açar ve zorunlu alanları doldurur.
Future<void> _yeniPigmentDoldur(WidgetTester tester, {String kod = 'P003'}) async {
  await tester.tap(find.text(Metinler.yeniPigment));
  await tester.pumpAndSettle();
  await _yaz(tester, Metinler.kod, kod);
  await _yaz(tester, Metinler.ad, 'Ultramarin Mavi');
  await _sec<RenkAilesi>(tester, 'Mavi');
  await _sec<PigmentTipi>(tester, 'Toz');
}

Finder _diyalogButonu(String metin) => find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text(metin),
    );

void main() {
  group('UI-201: çift dokunuşta tek gezinme', () {
    testWidgets('pigment "Yeni pigment" çift dokunuş: tek form', (tester) async {
      await _ac(tester, pigmentDeposu: BellekPigmentDeposu([_titan]));
      await _pigmentSekmesi(tester);

      await tester.tap(find.text(Metinler.yeniPigment));
      await tester.tap(find.text(Metinler.yeniPigment));
      await tester.pumpAndSettle();

      expect(
        find.byType(PigmentFormuEkrani, skipOffstage: false),
        findsOneWidget,
      );
      // Tek geri ile listeye dönülür.
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, Metinler.pigmentler), findsOneWidget);
      expect(find.byType(PigmentFormuEkrani, skipOffstage: false), findsNothing);
    });

    testWidgets('baz satırı ve Ayarlar butonu çift dokunuş: tek sayfa',
        (tester) async {
      await _ac(tester);

      await tester.tap(find.text(Metinler.ayarlar));
      await tester.tap(find.text(Metinler.ayarlar));
      await tester.pumpAndSettle();
      expect(find.byType(AyarlarEkrani, skipOffstage: false), findsOneWidget);

      await tester.tap(find.text(Metinler.bazMalzemeler));
      await tester.pumpAndSettle();
      await tester.tap(find.text('TPR · TPR'));
      await tester.tap(find.text('TPR · TPR'));
      await tester.pumpAndSettle();
      expect(
        find.byType(BazMalzemeFormuEkrani, skipOffstage: false),
        findsOneWidget,
      );
    });

    testWidgets('form kapanınca aynı satır yeniden açılabilir', (tester) async {
      await _ac(tester, pigmentDeposu: BellekPigmentDeposu([_titan]));
      await _pigmentSekmesi(tester);

      await tester.tap(find.text('P001 · Titan Beyazı'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      await tester.tap(find.text('P001 · Titan Beyazı'));
      await tester.pumpAndSettle();
      expect(
        find.widgetWithText(AppBar, Metinler.pigmentiDuzenle),
        findsOneWidget,
      );
    });

    testWidgets('form sonuç bildirmeden kaldırılınca (web geri tuşu / go) '
        'kilit kalkar', (tester) async {
      await _ac(tester, pigmentDeposu: BellekPigmentDeposu([_titan]));
      await _pigmentSekmesi(tester);

      await tester.tap(find.text('P001 · Titan Beyazı'));
      await tester.pumpAndSettle();
      expect(find.byType(PigmentFormuEkrani), findsOneWidget);

      _yonlendirici(tester).go(Yollar.pigmentler);
      await tester.pumpAndSettle();
      expect(find.byType(PigmentFormuEkrani, skipOffstage: false), findsNothing);

      await tester.tap(find.text('P001 · Titan Beyazı'));
      await tester.pumpAndSettle();
      expect(find.byType(PigmentFormuEkrani), findsOneWidget);
    });
  });

  group('UI-203: "Arşivden çıkar" kaydedilmemiş değişikliği sorar', () {
    testWidgets('pigment: değişiklik varsa onay; Vazgeç formda tutar, '
        'onay arşivden çıkarır', (tester) async {
      final depo = BellekPigmentDeposu([_kromArsivde]);
      await _ac(tester, pigmentDeposu: depo);
      await _pigmentSekmesi(tester);
      await _dokun(
        tester,
        find.widgetWithText(TextButton, Metinler.arsivlenenPigmentler(1)),
      );
      await _dokun(tester, find.text('P007 · Krom Sarı'));
      await _yaz(tester, Metinler.ad, 'Krom Sarı 2');

      await _dokun(tester, find.text(Metinler.arsivdenCikar));
      expect(find.text(Metinler.arsivdenCikarOnayBaslik), findsOneWidget);
      expect(find.text(Metinler.kaydedilmemisUyari), findsOneWidget);

      await tester.tap(find.text(Metinler.vazgec));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Krom Sarı 2'), findsOneWidget);
      expect(depo.kayit(_kromArsivde.id)!.arsivlendi, isTrue);

      await _dokun(tester, find.text(Metinler.arsivdenCikar));
      await tester.tap(_diyalogButonu(Metinler.arsivdenCikar));
      await tester.pumpAndSettle();
      expect(depo.kayit(_kromArsivde.id)!.arsivlendi, isFalse);
      expect(find.text(Metinler.arsivdenCikarildi('P007')), findsOneWidget);
    });

    testWidgets('baz: değişiklik varsa onay, yoksa onaysız', (tester) async {
      final depo = BellekBazMalzemeDeposu(_bazlar(tpuArsivde: true));
      await _ac(tester, bazDeposu: depo);
      await _bazListesineGit(tester);
      await _dokun(tester, find.text(Metinler.arsivlenenBazMalzemeler(1)));
      await _dokun(tester, find.text('TPU · TPU'));
      await _yaz(tester, Metinler.ad, 'TPU Sert');

      await _dokun(tester, find.text(Metinler.arsivdenCikar));
      expect(find.text(Metinler.bazArsivdenCikarOnayBaslik), findsOneWidget);
      expect(find.text(Metinler.kaydedilmemisUyari), findsOneWidget);
      await tester.tap(find.text(Metinler.vazgec));
      await tester.pumpAndSettle();
      expect(depo.kodla('TPU')!.arsivlendi, isTrue);

      // Değişiklik geri alınınca onay sorulmaz.
      await _yaz(tester, Metinler.ad, 'TPU');
      await _dokun(tester, find.text(Metinler.arsivdenCikar));
      expect(find.byType(AlertDialog), findsNothing);
      expect(depo.kodla('TPU')!.arsivlendi, isFalse);
    });
  });

  group('Girdi sınırları formda', () {
    testWidgets('metin alanlarında maxLength, sayaç yok', (tester) async {
      await _ac(tester, pigmentDeposu: BellekPigmentDeposu());
      await _pigmentSekmesi(tester);
      await tester.tap(find.text(Metinler.yeniPigment));
      await tester.pumpAndSettle();

      expect(_metinAlani(tester, Metinler.kod).maxLength, 20);
      expect(_metinAlani(tester, Metinler.ad).maxLength, 80);
      expect(_metinAlani(tester, Metinler.tedarikci).maxLength, 80);
      expect(_metinAlani(tester, Metinler.notlar).maxLength, 2000);
      expect(find.text('0/20'), findsNothing);

      await _yaz(tester, Metinler.kod, 'A' * 30);
      expect(_metinAlani(tester, Metinler.kod).controller!.text, 'A' * 20);

      // Isı dayanımı en çok 3 hane.
      await _yaz(tester, Metinler.isiDayanimi, '12345');
      expect(
        _metinAlani(tester, Metinler.isiDayanimi).controller!.text,
        '123',
      );
    });

    testWidgets('baz formunda maxLength', (tester) async {
      await _ac(tester);
      await _bazListesineGit(tester);
      await tester.tap(find.text(Metinler.yeniBazMalzeme));
      await tester.pumpAndSettle();

      expect(_metinAlani(tester, Metinler.kod).maxLength, 20);
      expect(_metinAlani(tester, Metinler.ad).maxLength, 80);
      expect(_metinAlani(tester, Metinler.notlar).maxLength, 2000);
    });

    testWidgets('pigment kodu: iç boşluk hata, Türkçe harf ASCII kaydedilir',
        (tester) async {
      final depo = BellekPigmentDeposu();
      await _ac(tester, pigmentDeposu: depo);
      await _pigmentSekmesi(tester);
      await _yeniPigmentDoldur(tester, kod: 'P 003');

      await _kaydet(tester);
      expect(find.text(Metinler.kodGecersiz), findsOneWidget);
      expect(await depo.listele(arsivlilerDahil: true), isEmpty);

      await _yaz(tester, Metinler.kod, 'pş-03');
      await tester.pumpAndSettle();
      expect(find.text(Metinler.kodGecersiz), findsNothing);
      await _kaydet(tester);

      expect(depo.kodla('PS-03'), isNotNull);
      expect(find.text(Metinler.eklendi('PS-03')), findsOneWidget);
    });

    testWidgets('baz kodu: izinsiz karakter hata', (tester) async {
      final depo = BellekBazMalzemeDeposu(_bazlar());
      await _ac(tester, bazDeposu: depo);
      await _bazListesineGit(tester);
      await tester.tap(find.text(Metinler.yeniBazMalzeme));
      await tester.pumpAndSettle();
      await _yaz(tester, Metinler.kod, 'EVA/1');
      await _yaz(tester, Metinler.ad, 'EVA');
      await _sec<BazMalzemeTipi>(tester, 'Diğer');

      await _kaydet(tester);
      expect(find.text(Metinler.kodGecersiz), findsOneWidget);
      expect(depo.kodla('EVA/1'), isNull);
    });

    testWidgets('kg fiyatı: üst sınır ve en çok 2 ondalık; ısı 0–500',
        (tester) async {
      final depo = BellekPigmentDeposu();
      await _ac(tester, pigmentDeposu: depo);
      await _pigmentSekmesi(tester);
      await _yeniPigmentDoldur(tester);

      await _yaz(tester, Metinler.kgFiyati, '1000000,01');
      await _kaydet(tester);
      expect(find.text(Metinler.kgFiyatiSinirDisi), findsOneWidget);

      await _yaz(tester, Metinler.kgFiyati, '12,345');
      await tester.pumpAndSettle();
      expect(find.text(Metinler.kgFiyatiOndalik), findsOneWidget);

      await _yaz(tester, Metinler.kgFiyati, '1000000');
      await tester.pumpAndSettle();
      expect(find.text(Metinler.kgFiyatiSinirDisi), findsNothing);
      expect(find.text(Metinler.kgFiyatiOndalik), findsNothing);

      await _yaz(tester, Metinler.isiDayanimi, '501');
      await tester.pumpAndSettle();
      expect(find.text(Metinler.isiDayanimiSinirDisi), findsOneWidget);
      expect(await depo.listele(arsivlilerDahil: true), isEmpty);

      await _yaz(tester, Metinler.isiDayanimi, '500');
      await _kaydet(tester);
      final kayit = depo.kodla('P003')!;
      expect(kayit.kgFiyati, GirdiSinirlari.kgFiyatiEnCok);
      expect(kayit.isiDayanimiC, 500);
    });

    testWidgets('kayıtlı fiyat 2 ondalıktan fazlaysa, değişmedikçe form '
        'kaydı engellemez (UI-206)', (tester) async {
      final pigment = ornekPigment(kod: 'P001', ad: 'Eski', kgFiyati: 0.125);
      final depo = BellekPigmentDeposu([pigment]);
      await _ac(tester, pigmentDeposu: depo);
      await _pigmentSekmesi(tester);
      await tester.tap(find.text('P001 · Eski'));
      await tester.pumpAndSettle();

      expect(
        _metinAlani(tester, Metinler.kgFiyati).controller!.text,
        '0,125',
      );
      await _yaz(tester, Metinler.ad, 'Yeni');
      await _kaydet(tester);

      expect(depo.kayit(pigment.id)!.ad, 'Yeni');
      expect(depo.kayit(pigment.id)!.kgFiyati, 0.125);
    });

    testWidgets('uzun ad formda hata gösterir', (tester) async {
      final depo = BellekPigmentDeposu();
      await _ac(tester, pigmentDeposu: depo);
      await _pigmentSekmesi(tester);
      await _yeniPigmentDoldur(tester);
      // maxLength yazmayı keser; yapıştırılan metin de 80'de kalır.
      await _yaz(tester, Metinler.ad, 'a' * 100);
      expect(
        _metinAlani(tester, Metinler.ad).controller!.text,
        hasLength(80),
      );
      await _kaydet(tester);
      expect(depo.kodla('P003')!.ad, hasLength(80));
    });
  });
}
