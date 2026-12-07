// "Buluta taşı" kartı ve ekranı (K8 G, TASARIM 15.6).

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/veri/veritabani.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/drift_baz_malzeme_deposu.dart';
import 'package:renk_recetesi/features/aktarim/aktarim_saglayicilari.dart';
import 'package:renk_recetesi/features/oturum/veri/oturum.dart';
import 'package:renk_recetesi/features/tasima/buluta_tasi_ekrani.dart';
import 'package:renk_recetesi/features/tasima/veri/drift_tasima_kaynagi.dart';
import 'package:renk_recetesi/features/tasima/veri/tasima_deposu.dart';

import '../yardimcilar/bellek_aktarim_deposu.dart';
import '../yardimcilar/bellek_tasima_hedefi.dart';
import '../yardimcilar/sahte_bulut.dart';
import '../yardimcilar/test_uygulamasi.dart';

const _yerelVeri = YerelVeri(
  bazlar: [
    {
      'id': 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
      'kod': 'OZEL',
      'ad': 'Özel',
      'tip': 'diger',
      'arsivlendi': false,
    },
  ],
);

Future<void> _ac(
  WidgetTester tester, {
  TasimaKaynagi? kaynak,
  TasimaHedefi? hedef,
  Oturum oturum = yoneticiOturumu,
  SahteDosyaPaylasici? paylasici,
}) async {
  tester.view.physicalSize = const Size(400, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(testUygulamasi(
    tasimaKaynagi: kaynak ?? SahteTasimaKaynagi(_yerelVeri),
    tasimaHedefi: hedef ?? BellekTasimaHedefi(),
    oturumDeposu: SahteOturumDeposu(oturum: oturum),
    dosyaPaylasici: paylasici,
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('yöneticide taşınacak veri varsa kart çıkar; Kapat gizler',
      (tester) async {
    await _ac(tester);
    expect(find.text(Metinler.tasimaKartBaslik), findsOneWidget);
    await tester.tap(find.text(Metinler.kapat));
    await tester.pumpAndSettle();
    expect(find.text(Metinler.tasimaKartBaslik), findsNothing);
  });

  testWidgets('izleyicide kart yok', (tester) async {
    await _ac(tester, oturum: izleyiciOturumu);
    expect(find.text(Metinler.tasimaKartBaslik), findsNothing);
  });

  testWidgets('bulutta hepsi varsa kart yok', (tester) async {
    final hedef = BellekTasimaHedefi()
      ..bazEkle('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', 'OZEL');
    await _ac(tester, hedef: hedef);
    expect(find.text(Metinler.tasimaKartBaslik), findsNothing);
  });

  testWidgets(
      'ekran: yedek alınmadan taşınmaz; yedek → taşı → sonuç özeti '
      '(Drift bellek içi → bellek hedefi)', (tester) async {
    final db = Veritabani(NativeDatabase.memory());
    addTearDown(db.close);
    final hedef = BellekTasimaHedefi();
    for (final (i, kod) in ['TPR', 'PVC-MIK', 'PVC-AIR', 'TPU', 'DIGER']
        .indexed) {
      hedef.bazEkle('00000000-0000-4000-8000-00000000000$i', kod);
    }
    await tester.runAsync(() => DriftBazMalzemeDeposu(db).ekle(
          BazMalzemeGirdisi(
              kod: 'OZEL', ad: 'Özel', tip: BazMalzemeTipi.diger),
          id: 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
        ));
    final paylasici = SahteDosyaPaylasici();
    await tester.runAsync(() async {
      await _ac(tester,
          kaynak: DriftTasimaKaynagi(db), hedef: hedef, paylasici: paylasici);
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pumpAndSettle();
    expect(find.text(Metinler.tasimaKartBaslik), findsOneWidget);

    await tester.tap(find.text(Metinler.bulutaTasi));
    await tester.pumpAndSettle();
    expect(find.byType(BulutaTasiEkrani), findsOneWidget);
    final tasi = find.widgetWithText(FilledButton, Metinler.bulutaTasi);
    expect(tester.widget<FilledButton>(tasi).onPressed, isNull);

    await tester.runAsync(() async {
      await tester.tap(find.text(Metinler.yedegiIndir));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pumpAndSettle();
    expect(paylasici.paylasilanlar.single.$3, zipMime);
    expect(tester.widget<FilledButton>(tasi).onPressed, isNotNull);

    await tester.runAsync(() async {
      await tester.tap(tasi);
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pumpAndSettle();
    expect(find.text(Metinler.tasimaTamamlandi), findsOneWidget);
    expect(find.text(Metinler.yerelSilinmedi), findsOneWidget);
    expect(hedef.bazlar.containsKey('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'),
        isTrue);

    await tester.tap(find.text(Metinler.recetelereDon));
    await tester.pumpAndSettle();
    expect(find.text(Metinler.tasimaKartBaslik), findsNothing);
  });

  testWidgets('taşıma hatası: SnackBar, ekran kalır, yeniden denenebilir',
      (tester) async {
    final hedef = BellekTasimaHedefi(hataCagrisi: 1);
    await _ac(tester, hedef: hedef);
    await tester.tap(find.text(Metinler.bulutaTasi));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Metinler.yedegiIndir));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, Metinler.bulutaTasi));
    await tester.pumpAndSettle();
    expect(find.text(Metinler.tasimaYaridaKaldi), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, Metinler.bulutaTasi));
    await tester.pumpAndSettle();
    expect(find.text(Metinler.tasimaTamamlandi), findsOneWidget);
  });
}
