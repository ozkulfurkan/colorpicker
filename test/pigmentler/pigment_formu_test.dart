import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/yonlendirici.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';

import '../yardimcilar/bellek_pigment_deposu.dart';
import '../yardimcilar/test_uygulamasi.dart';

// Pigment formu: ekle, düzenle, doğrulama, arşivle, arşivden çıkar
// (docs/TASARIM.md 7.4–7.6).

final _titan = ornekPigment(
  kod: 'P001',
  ad: 'Titan Beyazı',
  renkAilesi: RenkAilesi.beyaz,
  tip: PigmentTipi.masterbatch,
  tedarikci: 'Acme',
  kgFiyati: 245.5,
  isiDayanimiC: 220,
);
final _kromArsivde = ornekPigment(
  kod: 'P007',
  ad: 'Krom Sarı',
  renkAilesi: RenkAilesi.sari,
  arsivlendi: true,
);

Future<BellekPigmentDeposu> _pigmentlereGit(
  WidgetTester tester, {
  List<Pigment> pigmentler = const [],
  BellekPigmentDeposu? depo,
}) async {
  // Uzun ekran: formun tamamı kaydırmadan görünsün.
  tester.view.physicalSize = const Size(400, 1600);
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

Future<void> _yeniFormuAc(WidgetTester tester) async {
  await tester.tap(find.text(Metinler.yeniPigment));
  await tester.pumpAndSettle();
}

Finder _alan(String etiket) => find.widgetWithText(TextFormField, etiket);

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

Future<void> _gecerliDoldur(
  WidgetTester tester, {
  String kod = 'p003',
  String ad = 'Ultramarin Mavi',
}) async {
  await _yaz(tester, Metinler.kod, kod);
  await _yaz(tester, Metinler.ad, ad);
  await _sec<RenkAilesi>(tester, 'Mavi');
  await _sec<PigmentTipi>(tester, 'Toz');
}

void main() {
  group('Yeni pigment', () {
    testWidgets('form tam sayfa açılır: başlık, alanlar, alt menü yok',
        (tester) async {
      await _pigmentlereGit(tester);
      await _yeniFormuAc(tester);

      expect(find.widgetWithText(AppBar, Metinler.yeniPigment), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      for (final etiket in [
        Metinler.kod,
        Metinler.ad,
        Metinler.tedarikciIstegeBagli,
        Metinler.kgFiyatiIstegeBagli,
        Metinler.isiDayanimiIstegeBagli,
        Metinler.notlarIstegeBagli,
      ]) {
        expect(_alan(etiket), findsOneWidget, reason: etiket);
      }
      expect(find.text(Metinler.renkAilesi), findsOneWidget);
      expect(find.text(Metinler.tip), findsOneWidget);
      expect(find.text(Metinler.secin), findsNWidgets(2));
      // Stokta var: yeni pigmentte açık.
      final stok = tester.widget<SwitchListTile>(find.byType(SwitchListTile));
      expect(stok.value, isTrue);
      // Arşivle yalnız düzenlemede.
      expect(find.text(Metinler.arsivle), findsNothing);
      expect(find.widgetWithText(FilledButton, Metinler.kaydet), findsOneWidget);
    });

    testWidgets('boş kaydedince zorunlu alan mesajları çıkar', (tester) async {
      final depo = await _pigmentlereGit(tester);
      await _yeniFormuAc(tester);

      await _kaydet(tester);

      expect(find.text(Metinler.kodBos), findsOneWidget);
      expect(find.text(Metinler.adBos), findsOneWidget);
      expect(find.text(Metinler.renkAilesiSecin), findsOneWidget);
      expect(find.text(Metinler.tipSecin), findsOneWidget);
      expect(find.widgetWithText(AppBar, Metinler.yeniPigment), findsOneWidget);
      expect(await depo.listele(arsivlilerDahil: true), isEmpty);

      // İlk basıştan sonra yazdıkça yeniden doğrulanır.
      await _yaz(tester, Metinler.kod, 'P010');
      expect(find.text(Metinler.kodBos), findsNothing);
    });

    testWidgets('fiyat ve sıcaklık doğrulaması', (tester) async {
      await _pigmentlereGit(tester);
      await _yeniFormuAc(tester);
      await _gecerliDoldur(tester);

      await _yaz(tester, Metinler.kgFiyatiIstegeBagli, '12,5,3');
      await _kaydet(tester);
      expect(find.text(Metinler.fiyatGecersiz), findsOneWidget);

      await _yaz(tester, Metinler.kgFiyatiIstegeBagli, 'abc');
      expect(find.text(Metinler.fiyatGecersiz), findsOneWidget);

      await _yaz(tester, Metinler.kgFiyatiIstegeBagli, '-5');
      expect(find.text(Metinler.kgFiyatiGecersiz), findsOneWidget);

      await _yaz(tester, Metinler.kgFiyatiIstegeBagli, '245,50');
      expect(find.text(Metinler.kgFiyatiGecersiz), findsNothing);
      expect(find.text(Metinler.fiyatGecersiz), findsNothing);

      // Isı dayanımı yalnız rakam kabul eder.
      await _yaz(tester, Metinler.isiDayanimiIstegeBagli, 'a2b20');
      final isi = tester.widget<TextFormField>(
        _alan(Metinler.isiDayanimiIstegeBagli),
      );
      expect(isi.controller!.text, '220');
    });

    testWidgets('kaydedilince listeye dönülür, pigment listede görünür',
        (tester) async {
      final depo = await _pigmentlereGit(tester);
      await _yeniFormuAc(tester);
      await _gecerliDoldur(tester);
      await _yaz(tester, Metinler.tedarikciIstegeBagli, 'Acme');
      await _yaz(tester, Metinler.kgFiyatiIstegeBagli, '245,5');
      await _yaz(tester, Metinler.isiDayanimiIstegeBagli, '220');
      await _yaz(tester, Metinler.notlarIstegeBagli, 'Deneme notu');

      await _kaydet(tester);

      expect(find.widgetWithText(AppBar, Metinler.pigmentler), findsOneWidget);
      expect(find.text('P003 · Ultramarin Mavi'), findsOneWidget);
      expect(find.text(Metinler.eklendi('P003')), findsOneWidget);

      final kayit = depo.kodla('P003')!;
      expect(kayit.ad, 'Ultramarin Mavi');
      expect(kayit.renkAilesi, RenkAilesi.mavi);
      expect(kayit.tip, PigmentTipi.toz);
      expect(kayit.tedarikci, 'Acme');
      expect(kayit.kgFiyati, 245.5);
      expect(kayit.isiDayanimiC, 220);
      expect(kayit.notlar, 'Deneme notu');
      expect(kayit.stokta, isTrue);
    });

    testWidgets('kod çakışması "Kod" alanının altında gösterilir',
        (tester) async {
      final depo = await _pigmentlereGit(tester, pigmentler: [_titan]);
      await _yeniFormuAc(tester);
      await _gecerliDoldur(tester, kod: ' p001 ');

      await _kaydet(tester);

      final mesaj = Metinler.kodZatenVar('P001');
      expect(
        find.descendant(of: _alan(Metinler.kod), matching: find.text(mesaj)),
        findsOneWidget,
      );
      expect(find.byType(SnackBar), findsNothing);
      expect(find.widgetWithText(AppBar, Metinler.yeniPigment), findsOneWidget);
      expect(await depo.listele(arsivlilerDahil: true), hasLength(1));

      // Kod değişince hata kalkar ve kayıt yapılır.
      await _yaz(tester, Metinler.kod, 'P002');
      expect(find.text(mesaj), findsNothing);
      await _kaydet(tester);
      expect(find.text(Metinler.eklendi('P002')), findsOneWidget);
    });

    testWidgets('beklenmeyen hata: form açık kalır, bilgi çubuğu çıkar',
        (tester) async {
      final depo = BellekPigmentDeposu()..kayitHatasi = true;
      await _pigmentlereGit(tester, depo: depo);
      await _yeniFormuAc(tester);
      await _gecerliDoldur(tester);

      await _kaydet(tester);

      expect(find.text(Metinler.pigmentKaydedilemedi), findsOneWidget);
      expect(find.widgetWithText(AppBar, Metinler.yeniPigment), findsOneWidget);
      // Girilenler korunur.
      expect(find.text('p003'), findsOneWidget);
    });
  });

  group('Kaydetmeden çıkış', () {
    testWidgets('değişiklik yoksa diyalog çıkmaz', (tester) async {
      await _pigmentlereGit(tester);
      await _yeniFormuAc(tester);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.widgetWithText(AppBar, Metinler.pigmentler), findsOneWidget);
    });

    testWidgets('değişiklik varsa onay sorulur: Vazgeç kalır, Çık çıkar',
        (tester) async {
      await _pigmentlereGit(tester);
      await _yeniFormuAc(tester);
      await _yaz(tester, Metinler.kod, 'P009');

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text(Metinler.kaydetmedenCikBaslik), findsOneWidget);
      expect(find.text(Metinler.kaydetmedenCikAciklama), findsOneWidget);

      await tester.tap(find.text(Metinler.vazgec));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.widgetWithText(AppBar, Metinler.yeniPigment), findsOneWidget);
      expect(find.text('P009'), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text(Metinler.cik));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, Metinler.pigmentler), findsOneWidget);
      expect(find.text(Metinler.pigmentlerBosBaslik), findsOneWidget);
    });
  });

  group('Düzenleme', () {
    testWidgets('alanlar dolu gelir; kaydedince mesaj ve yeni ad',
        (tester) async {
      final depo = await _pigmentlereGit(tester, pigmentler: [_titan]);

      await tester.tap(find.text('P001 · Titan Beyazı'));
      await tester.pumpAndSettle();

      expect(
        find.widgetWithText(AppBar, Metinler.pigmentiDuzenle),
        findsOneWidget,
      );
      expect(find.text('P001'), findsOneWidget);
      expect(find.text('Titan Beyazı'), findsOneWidget);
      expect(find.text('Acme'), findsOneWidget);
      // Fiyat virgülle gösterilir.
      expect(find.text('245,5'), findsOneWidget);
      expect(find.text('220'), findsOneWidget);
      expect(find.text(Metinler.arsivle), findsOneWidget);
      expect(find.text(Metinler.arsivleAciklama), findsOneWidget);
      expect(find.text(Metinler.arsivdePigmentBilgi), findsNothing);

      await _yaz(tester, Metinler.ad, 'Titan Beyazı R2');
      await _kaydet(tester);

      expect(find.text(Metinler.kaydedildi('P001')), findsOneWidget);
      expect(find.text('P001 · Titan Beyazı R2'), findsOneWidget);
      expect(depo.kayit(_titan.id)!.ad, 'Titan Beyazı R2');
      expect(depo.kayit(_titan.id)!.kgFiyati, 245.5);
    });

    testWidgets('arşivle: onay, listeden kalkar, arşivde görünür, Geri al',
        (tester) async {
      final depo = await _pigmentlereGit(tester, pigmentler: [_titan]);
      await tester.tap(find.text('P001 · Titan Beyazı'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text(Metinler.arsivle));
      await tester.tap(find.text(Metinler.arsivle));
      await tester.pumpAndSettle();

      expect(find.text(Metinler.arsivleOnayBaslik), findsOneWidget);
      expect(
        find.text(Metinler.arsivleOnayAciklama('P001', 'Titan Beyazı')),
        findsOneWidget,
      );
      expect(find.text(Metinler.kaydedilmemisUyari), findsNothing);

      // Vazgeç: hiçbir şey değişmez.
      await tester.tap(find.text(Metinler.vazgec));
      await tester.pumpAndSettle();
      expect(depo.kayit(_titan.id)!.arsivlendi, isFalse);

      await tester.tap(find.text(Metinler.arsivle));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text(Metinler.arsivle),
        ),
      );
      await tester.pumpAndSettle();

      expect(depo.kayit(_titan.id)!.arsivlendi, isTrue);
      expect(find.widgetWithText(AppBar, Metinler.pigmentler), findsOneWidget);
      expect(find.text('P001 · Titan Beyazı'), findsNothing);
      expect(find.text(Metinler.arsivlendi('P001')), findsOneWidget);
      expect(find.text(Metinler.listedePigmentYokBaslik), findsOneWidget);

      // Geri al: arşivden çıkar, listeye döner.
      await tester.tap(find.text(Metinler.geriAl));
      await tester.pumpAndSettle();
      expect(depo.kayit(_titan.id)!.arsivlendi, isFalse);
      expect(find.text('P001 · Titan Beyazı'), findsOneWidget);
    });

    testWidgets('arşivlenen pigment arşiv sayfasında görünür', (tester) async {
      await _pigmentlereGit(tester, pigmentler: [_titan]);
      await tester.tap(find.text('P001 · Titan Beyazı'));
      await tester.pumpAndSettle();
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

      await tester.tap(
        find.widgetWithText(TextButton, Metinler.arsivlenenPigmentler(1)),
      );
      await tester.pumpAndSettle();

      expect(
        find.widgetWithText(AppBar, Metinler.arsivlenenPigmentlerBaslik),
        findsOneWidget,
      );
      expect(find.text('P001 · Titan Beyazı'), findsOneWidget);
    });

    testWidgets('kaydedilmemiş değişiklik varsa arşiv onayında uyarı',
        (tester) async {
      await _pigmentlereGit(tester, pigmentler: [_titan]);
      await tester.tap(find.text('P001 · Titan Beyazı'));
      await tester.pumpAndSettle();
      await _yaz(tester, Metinler.ad, 'Başka ad');

      await tester.ensureVisible(find.text(Metinler.arsivle));
      await tester.tap(find.text(Metinler.arsivle));
      await tester.pumpAndSettle();

      expect(find.text(Metinler.kaydedilmemisUyari), findsOneWidget);
    });

    testWidgets('arşivdeki pigment: bilgi kutusu ve "Arşivden çıkar"',
        (tester) async {
      final depo = await _pigmentlereGit(tester, pigmentler: [_kromArsivde]);
      await tester.tap(
        find.widgetWithText(TextButton, Metinler.arsivlenenPigmentler(1)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('P007 · Krom Sarı'));
      await tester.pumpAndSettle();

      expect(
        find.widgetWithText(AppBar, Metinler.pigmentiDuzenle),
        findsOneWidget,
      );
      expect(find.text(Metinler.arsivdePigmentBilgi), findsOneWidget);
      expect(find.text(Metinler.arsivle), findsNothing);
      expect(find.text(Metinler.arsivleAciklama), findsNothing);

      await tester.ensureVisible(find.text(Metinler.arsivdenCikar));
      await tester.tap(find.text(Metinler.arsivdenCikar));
      await tester.pumpAndSettle();

      // Onaysız; arşiv sayfasına dönülür.
      expect(find.byType(AlertDialog), findsNothing);
      expect(depo.kayit(_kromArsivde.id)!.arsivlendi, isFalse);
      expect(
        find.widgetWithText(AppBar, Metinler.arsivlenenPigmentlerBaslik),
        findsOneWidget,
      );
      expect(find.text(Metinler.arsivBosBaslik), findsOneWidget);
      expect(find.text(Metinler.arsivdenCikarildi('P007')), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('P007 · Krom Sarı'), findsOneWidget);
    });
  });

  testWidgets('bilinmeyen kimlik: "Pigment bulunamadı"', (tester) async {
    await _pigmentlereGit(tester, pigmentler: [_titan]);
    final kap = ProviderScope.containerOf(
      tester.element(find.byType(NavigationBar)),
    );
    kap.read(yonlendiriciProvider).go('/pigmentler/olmayan-kimlik');
    await tester.pumpAndSettle();

    expect(find.text(Metinler.pigmentBulunamadiBaslik), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);

    await tester.tap(find.text(Metinler.pigmentlereDon));
    await tester.pumpAndSettle();
    expect(find.text('P001 · Titan Beyazı'), findsOneWidget);
  });
}
