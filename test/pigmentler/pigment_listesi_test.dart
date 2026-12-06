import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/widgets/bos_durum.dart';
import 'package:renk_recetesi/core/widgets/hata_durumu.dart';
import 'package:renk_recetesi/features/pigmentler/pigment_liste_satiri.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';

import '../yardimcilar/bellek_pigment_deposu.dart';
import '../yardimcilar/test_uygulamasi.dart';

// Pigment listesi, stok anahtarı ve arşiv sayfası (docs/TASARIM.md 7.1–7.3).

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

/// Uygulamayı açar ve Pigmentler sekmesine geçer.
Future<BellekPigmentDeposu> _pigmentlereGit(
  WidgetTester tester, {
  List<Pigment> pigmentler = const [],
  BellekPigmentDeposu? depo,
}) async {
  tester.view.physicalSize = const Size(400, 900);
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

void main() {
  group('Pigment listesi', () {
    testWidgets('hiç pigment yokken boş durum ve FAB görünür', (tester) async {
      await _pigmentlereGit(tester);

      expect(find.text(Metinler.pigmentlerBosBaslik), findsOneWidget);
      expect(find.text(Metinler.pigmentlerBosAciklama), findsOneWidget);
      expect(
        find.widgetWithText(FloatingActionButton, Metinler.yeniPigment),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.add), findsOneWidget);
      // Boş durumda buton yok (FAB var); arşiv bağlantısı da yok.
      expect(
        find.descendant(
          of: find.byType(BosDurum),
          matching: find.byType(TextButton),
        ),
        findsNothing,
      );
      expect(find.textContaining('Arşivlenen pigmentler'), findsNothing);
    });

    testWidgets('etkin pigmentler koda göre sıralı, arşivliler gizli',
        (tester) async {
      await _pigmentlereGit(
        tester,
        pigmentler: [_ultramarin, _kromArsivde, _titan],
      );

      final titan = find.text('P001 · Titan Beyazı');
      final ultramarin = find.text('P003 · Ultramarin Mavi');
      expect(titan, findsOneWidget);
      expect(ultramarin, findsOneWidget);
      expect(
        tester.getTopLeft(titan).dy,
        lessThan(tester.getTopLeft(ultramarin).dy),
      );
      expect(find.text('P007 · Krom Sarı'), findsNothing);

      // Alt yazı: renk ailesi · tip · tedarikçi (boşsa atlanır).
      expect(find.text('Beyaz · Masterbatch'), findsOneWidget);
      expect(find.text('Mavi · Toz · Acme'), findsOneWidget);

      // Arşiv bağlantısı sonda, sayıyla.
      final baglanti = find.text(Metinler.arsivlenenPigmentler(1));
      expect(baglanti, findsOneWidget);
      expect(
        tester.getTopLeft(baglanti).dy,
        greaterThan(tester.getTopLeft(ultramarin).dy),
      );
      expect(find.text(Metinler.stokta), findsNWidgets(2));
    });

    testWidgets('satır 72 px, stok bölgesi en az 48 px', (tester) async {
      await _pigmentlereGit(tester, pigmentler: [_titan]);

      final satir = tester.getSize(find.byType(PigmentListeSatiri));
      expect(satir.height, greaterThanOrEqualTo(72));
      final anahtar = tester.getSize(_anahtar('P001'));
      expect(anahtar.height, greaterThanOrEqualTo(48));
    });

    testWidgets('arşiv bağlantısı arşiv sayfasını açar; alt menü görünür',
        (tester) async {
      await _pigmentlereGit(tester, pigmentler: [_titan, _kromArsivde]);

      await tester.tap(find.text(Metinler.arsivlenenPigmentler(1)));
      await tester.pumpAndSettle();

      expect(
        find.widgetWithText(AppBar, Metinler.arsivlenenPigmentlerBaslik),
        findsOneWidget,
      );
      expect(find.text('P007 · Krom Sarı'), findsOneWidget);
      expect(find.text('P001 · Titan Beyazı'), findsNothing);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsNothing);
      // Arşiv biçimi: anahtar yok, chevron var.
      expect(find.byType(Switch), findsNothing);
      expect(find.byIcon(Icons.chevron_right), findsOneWidget);
    });

    testWidgets('etkin yok, arşivde var: "Listede pigment yok" ve arşiv butonu',
        (tester) async {
      await _pigmentlereGit(tester, pigmentler: [_kromArsivde]);

      expect(find.text(Metinler.listedePigmentYokBaslik), findsOneWidget);
      expect(find.text(Metinler.listedePigmentYokAciklama), findsOneWidget);
      final buton = find.widgetWithText(
        TextButton,
        Metinler.arsivlenenPigmentler(1),
      );
      expect(buton, findsOneWidget);

      await tester.tap(buton);
      await tester.pumpAndSettle();
      expect(find.text('P007 · Krom Sarı'), findsOneWidget);
    });

    testWidgets('veri yüklenemezse hata durumu; "Tekrar dene" yeniden yükler',
        (tester) async {
      final depo = BellekPigmentDeposu([_titan])..izleHatasi = true;
      await _pigmentlereGit(tester, depo: depo);

      expect(find.byType(HataDurumu), findsOneWidget);
      expect(find.text(Metinler.hataAciklama), findsOneWidget);

      depo.izleHatasi = false;
      await tester.tap(find.text(Metinler.tekrarDene));
      await tester.pumpAndSettle();

      expect(find.byType(HataDurumu), findsNothing);
      expect(find.text('P001 · Titan Beyazı'), findsOneWidget);
    });
  });

  group('Stok anahtarı', () {
    testWidgets('anahtar hemen kaydedilir; metin "Yok" olur', (tester) async {
      final depo = await _pigmentlereGit(tester, pigmentler: [_titan]);

      await tester.tap(_anahtar('P001'));
      await tester.pumpAndSettle();

      expect(depo.kayit(_titan.id)!.stokta, isFalse);
      expect(tester.widget<Switch>(_anahtar('P001')).value, isFalse);
      expect(find.text(Metinler.stokYok), findsOneWidget);
      // Başarıda bilgi çubuğu yok.
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('metne dokunmak da stoku değiştirir', (tester) async {
      final depo = await _pigmentlereGit(tester, pigmentler: [_titan]);

      await tester.tap(find.text(Metinler.stokta));
      await tester.pumpAndSettle();

      expect(depo.kayit(_titan.id)!.stokta, isFalse);
      expect(find.text(Metinler.stokYok), findsOneWidget);
    });

    testWidgets('iyimser: kayıt sürerken anahtar döner, ikinci basış yok sayılır',
        (tester) async {
      final depo = BellekPigmentDeposu([_titan]);
      final bekletici = Completer<void>();
      depo.stokBekletici = bekletici;
      await _pigmentlereGit(tester, depo: depo);

      await tester.tap(_anahtar('P001'));
      await tester.pump();
      expect(tester.widget<Switch>(_anahtar('P001')).value, isFalse);
      expect(depo.kayit(_titan.id)!.stokta, isTrue, reason: 'kayıt sürüyor');

      await tester.tap(_anahtar('P001'));
      await tester.pump();
      expect(depo.stokCagrisi, 1);

      bekletici.complete();
      await tester.pumpAndSettle();
      expect(depo.kayit(_titan.id)!.stokta, isFalse);
      expect(tester.widget<Switch>(_anahtar('P001')).value, isFalse);
    });

    testWidgets('kayıt başarısızsa anahtar geri döner ve bilgi çubuğu çıkar',
        (tester) async {
      final depo = BellekPigmentDeposu([_titan])..stokHatasi = true;
      await _pigmentlereGit(tester, depo: depo);

      await tester.tap(_anahtar('P001'));
      await tester.pumpAndSettle();

      expect(tester.widget<Switch>(_anahtar('P001')).value, isTrue);
      expect(find.text(Metinler.stokta), findsOneWidget);
      expect(find.text(Metinler.stokKaydedilemedi), findsOneWidget);
    });

    testWidgets('ekran okuyucu: stok bölgesi ve satır gövdesi etiketleri',
        (tester) async {
      final semantik = tester.ensureSemantics();
      await _pigmentlereGit(tester, pigmentler: [_ultramarin]);

      expect(
        find.bySemanticsLabel(Metinler.stokEtiketi('P003', 'Ultramarin Mavi')),
        findsWidgets,
      );
      expect(
        find.bySemanticsLabel('P003, Ultramarin Mavi, Mavi · Toz · Acme'),
        findsWidgets,
      );
      semantik.dispose();
    });
  });

  group('Yardımcılar', () {
    test('alt yazı boş tedarikçiyi atlar', () {
      expect(pigmentAltYazisi(_titan), 'Beyaz · Masterbatch');
      expect(pigmentAltYazisi(_ultramarin), 'Mavi · Toz · Acme');
    });

    test('satır etiketi arşivde ise "arşivde" ile biter', () {
      expect(
        Metinler.pigmentSatiriEtiketi('P007', 'Krom Sarı', 'Sarı · Toz',
            arsivde: true),
        'P007, Krom Sarı, Sarı · Toz, arşivde',
      );
    });
  });
}
