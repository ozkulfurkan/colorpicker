import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart' show XFile;
import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/router/yonlendirici.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/features/formulasyon/formul_sonuc_ekrani.dart';
import 'package:renk_recetesi/features/olcumler/veri/olcum.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';

import '../formulasyon/uydurma.dart';
import 'bellek_baz_malzeme_deposu.dart';
import 'bellek_hedef_deposu.dart';
import 'bellek_pigment_deposu.dart';
import 'bellek_recete_deposu.dart';
import 'sahte_fotograf_secici.dart';
import 'test_uygulamasi.dart';

/// Hedef → öneri → 1. deneme → ölçüm → düzeltme → 2. deneme → ölçüm → onay.
///
/// Aynı akış widget testinde (küçük Android, iPhone, web boyutlarında) ve
/// `integration_test/` ile gerçek telefon öykünücüsünde çalışır. Ekran boyutu
/// çağırandan gelir. Bütün veriler uydurmadır.
Future<void> butunAkis(WidgetTester t) async {
  const istenen = {0: 1.6, 2: 0.45, 4: 0.12};
  final dunya = UydurmaDunya();
  final pigmentler = BellekPigmentDeposu(dunya.pigmentler);
  final bazlar = BellekBazMalzemeDeposu([dunya.baz]);
  final receteler =
      BellekReceteDeposu(pigmentler: pigmentler, bazlar: bazlar);
  final hedefler = BellekHedefDeposu(receteler);
  for (final d in dunya.receteler(60)) {
    await receteler.ekle(ReceteGirdisi(
      kod: d.recete.kod,
      renkAdi: d.recete.renkAdi,
      renkAilesi: d.recete.renkAilesi,
      bazMalzemeId: d.recete.bazMalzemeId,
      kalemler: [
        for (final k in d.kalemler)
          ReceteKalemGirdisi(pigmentId: k.pigment.id, oranPhr: k.oranPhr),
      ],
      olcum: OlcumGirdisi(
        reflektans: d.gecerliOlcum!.reflektans,
        kosullar: d.gecerliOlcum!.kosullar,
      ),
    ));
  }

  await t.pumpWidget(testUygulamasi(
    pigmentDeposu: pigmentler,
    bazMalzemeDeposu: bazlar,
    receteDeposu: receteler,
    hedefDeposu: hedefler,
    fotografSecici: SahteFotografSecici(
      dosya: XFile.fromData(ornekFotograf(), name: 'uydurma.png'),
    ),
  ));
  await t.pumpAndSettle();
  ProviderScope.containerOf(t.element(find.byType(NavigationBar)))
      .read(yonlendiriciProvider)
      .go(Yollar.formul);
  await t.pumpAndSettle();

  // Hedef: fotoğraf + cihazın dalga boyları.
  await _yaz(t, find.byKey(const ValueKey('sarj')), '100');
  await _bas(t, Metinler.hedefFotografi);
  await _bas(t, Metinler.kameraIleCek);
  // Tarayıcıda ve telefonda dosya gerçekten eşzamansız okunur.
  await _bekle(t, find.text(Metinler.fotografiKaldir));
  expect(find.text(Metinler.fotografiKaldir), findsOneWidget);
  await _dalgaBoyuYaz(t, dunya.bas(istenen));
  await _bas(t, Metinler.receteHesapla);
  await _bekle(t, find.text(Metinler.denemeOlarakKaydet));
  expect(find.byType(FormulSonucEkrani), findsOneWidget);

  // 1. deneme.
  await _bas(t, Metinler.denemeOlarakKaydet);
  await _yaz(t, find.widgetWithText(TextFormField, Metinler.kod), 'D001');
  await _yaz(
      t, find.widgetWithText(TextFormField, Metinler.renkAdi), 'Uydurma');
  await _basBul(t, find.byType(DropdownButtonFormField<RenkAilesi>));
  await _bas(t, 'Mavi');
  await _bas(t, Metinler.kaydet);
  final d1 = await _oku(t, receteler, 'D001');
  expect(d1.hedef, isNotNull);
  expect(hedefler.fotograflar.keys, [d1.hedef!.id]);

  // Bu partide pigmentlerin gücü farklı: ilk deneme tutmaz.
  Reflektans basilan(ReceteDetayi d) => dunya.bas({
        for (final k in d.kalemler)
          int.parse(k.pigment.id.substring(1)): k.oranPhr *
              switch (k.pigment.id) {
                'p0' => 0.9,
                'p2' => 0.75,
                'p4' => 1.4,
                _ => 1.0,
              },
      });
  await _olc(t, basilan(d1));
  expect(find.text(Metinler.denemeTutmadi), findsOneWidget);

  // Düzelt, 2. deneme, ölç, onayla.
  await _bas(t, Metinler.denemeyiDuzelt);
  await _bekle(t, find.text(Metinler.yeniSarj));
  await _bas(t, Metinler.yeniSarj);
  await _bas(t, Metinler.sonrakiDenemeKaydet(2));
  await _bas(t, Metinler.kaydet);
  final d2 = await _oku(t, receteler, 'D001-2');
  expect(d2.recete.denemeNo, 2);
  await _olc(t, basilan(d2));
  final fark = deltaE2000(d2.hedef!.renk.lab, basilan(d2).lab());
  expect(fark, lessThan(2));
  await _bas(t, Metinler.onayla);
  expect((await _oku(t, receteler, 'D001-2')).recete.durum,
      ReceteDurumu.onayli);
  expect((await _oku(t, receteler, 'D001')).recete.durum,
      ReceteDurumu.deneme);
}

Future<ReceteDetayi> _oku(
  WidgetTester t,
  BellekReceteDeposu depo,
  String kod,
) async =>
    (await t.runAsync(() => depo.izle().first))!
        .singleWhere((d) => d.recete.kod == kod);

Future<void> _olc(WidgetTester t, Reflektans r) async {
  await _bas(t, Metinler.olcumEkle);
  await _dalgaBoyuYaz(t, r);
  await _bas(t, Metinler.kaydet);
}

Future<void> _dalgaBoyuYaz(WidgetTester t, Reflektans r) async {
  await _bas(t, Metinler.dalgaBoyuEkle);
  await _yaz(
    t,
    find.byKey(const ValueKey('olcum-dalga-boyu')),
    [for (final v in r.degerler) (v * 100).toStringAsFixed(4)].join('\n'),
  );
}

Future<void> _yaz(WidgetTester t, Finder alan, String metin) async {
  await _goster(t, alan);
  await t.enterText(alan, metin);
  FocusManager.instance.primaryFocus?.unfocus();
  await t.pumpAndSettle();
}

/// Gerçek telefonda model hesabı ve dosya okuma kare çizmeden sürer;
/// `pumpAndSettle` onları beklemez.
Future<void> _bekle(WidgetTester t, Finder f) async {
  for (var i = 0; i < 200 && f.evaluate().isEmpty; i++) {
    await t
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await t.pumpAndSettle();
  }
  expect(f, findsWidgets);
}

Future<void> _bas(WidgetTester t, String metin) =>
    _basBul(t, find.text(metin));

Future<void> _basBul(WidgetTester t, Finder f) async {
  await _goster(t, f);
  if (f.hitTestable().evaluate().isEmpty &&
      find.byType(SnackBar).evaluate().isNotEmpty) {
    // Bilgi çubuğu düğmenin üstünde: kapanmasını bekler.
    await t.pump(const Duration(seconds: 10));
    await t.pumpAndSettle();
  }
  expect(f.hitTestable(), findsWidgets);
  await t.tap(f.hitTestable().last);
  await t.pumpAndSettle();
}

/// Liste tembel kurulur: önce kaydırarak bulur, sonra görünür yapar.
Future<void> _goster(WidgetTester t, Finder f) async {
  for (final adim in [300.0, -300.0]) {
    if (f.evaluate().isNotEmpty) break;
    try {
      await t.scrollUntilVisible(f, adim,
          scrollable: _dikey.last, maxScrolls: 30);
    } on StateError {
      // Bu yönde yok; ters yön denenir.
    }
  }
  expect(f, findsWidgets);
  await t.ensureVisible(f.last);
  await t.pumpAndSettle();
  expect(t.takeException(), isNull);
}

final _dikey = find.byWidgetPredicate(
  (w) => w is Scrollable && w.axisDirection == AxisDirection.down &&
      w.physics is! NeverScrollableScrollPhysics,
);
