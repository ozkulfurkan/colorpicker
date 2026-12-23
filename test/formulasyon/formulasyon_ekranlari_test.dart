// "Renk formüle et" ve "Model durumu" ekranları (docs/TASARIM.md 18).
// Bütün veriler uydurmadır.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart' show XFile;
import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/router/yonlendirici.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/features/formulasyon/formul_giris_ekrani.dart';
import 'package:renk_recetesi/features/formulasyon/formul_sonuc_ekrani.dart';
import 'package:renk_recetesi/features/formulasyon/olculen_recete_satiri.dart';
import 'package:renk_recetesi/features/olcumler/veri/olcum.dart';
import 'package:renk_recetesi/features/receteler/recete_formu_ekrani.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';
import 'package:renk_recetesi/features/renk_bul/renk_bul_fotograf_ekrani.dart';

import '../yardimcilar/bellek_baz_malzeme_deposu.dart';
import '../yardimcilar/bellek_hedef_deposu.dart';
import '../yardimcilar/bellek_olcum_deposu.dart';
import '../yardimcilar/bellek_pigment_deposu.dart';
import '../yardimcilar/bellek_recete_deposu.dart';
import '../yardimcilar/sahte_bulut.dart';
import '../yardimcilar/sahte_fotograf_secici.dart';
import '../yardimcilar/test_uygulamasi.dart';
import 'uydurma.dart';

class _Ortam {
  final dunya = UydurmaDunya();
  late final pigmentler = BellekPigmentDeposu(dunya.pigmentler);
  late final bazlar = BellekBazMalzemeDeposu([dunya.baz]);
  late final receteler =
      BellekReceteDeposu(pigmentler: pigmentler, bazlar: bazlar);
  late final hedefler = BellekHedefDeposu(receteler);
  final secici = SahteFotografSecici(
    kaynakSecimiVar: false,
    dosya: XFile.fromData(ornekFotograf(), name: 'uydurma.png'),
  );

  Future<void> doldur(int sayi) async {
    for (final d in dunya.receteler(sayi)) {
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
          lab: d.gecerliOlcum!.lab,
          reflektans: d.gecerliOlcum!.reflektans,
          kosullar: d.gecerliOlcum!.kosullar,
        ),
      ));
    }
  }
}

Future<ProviderContainer> _ac(
  WidgetTester t,
  _Ortam o,
  String yol, {
  Size ekran = const Size(400, 3000),
  double yazi = 1,
  bool izleyici = false,
}) async {
  t.view.physicalSize = ekran;
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = yazi;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  await t.pumpWidget(testUygulamasi(
    pigmentDeposu: o.pigmentler,
    bazMalzemeDeposu: o.bazlar,
    receteDeposu: o.receteler,
    olcumDeposu: BellekOlcumDeposu(o.receteler),
    hedefDeposu: o.hedefler,
    fotografSecici: o.secici,
    oturumDeposu: izleyici ? SahteOturumDeposu(oturum: izleyiciOturumu) : null,
  ));
  await t.pumpAndSettle();
  final kap =
      ProviderScope.containerOf(t.element(find.byType(NavigationBar)));
  kap.read(yonlendiriciProvider).go(yol);
  await t.pumpAndSettle();
  return kap;
}

Future<void> _bas(WidgetTester t, String metin) async {
  await t.ensureVisible(find.text(metin).last);
  await t.pumpAndSettle();
  await t.tap(find.text(metin).last);
  await t.pumpAndSettle();
}

final _sarj = find.byKey(const ValueKey('sarj'));

/// Şarjı ve hedefi (dalga boylarıyla) yazıp "Reçete hesapla"ya basar.
Future<void> _hesapla(WidgetTester t, _Ortam o, Map<int, double> phr) async {
  await t.enterText(_sarj, '100');
  FocusManager.instance.primaryFocus?.unfocus();
  await t.pumpAndSettle();
  await _bas(t, Metinler.dalgaBoyuEkle);
  await t.enterText(
    find.byKey(const ValueKey('olcum-dalga-boyu')),
    [
      for (final v in o.dunya.bas(phr).degerler) (v * 100).toStringAsFixed(4),
    ].join('\n'),
  );
  FocusManager.instance.primaryFocus?.unfocus();
  await t.pumpAndSettle();
  await _bas(t, Metinler.receteHesapla);
}

Future<void> _labYaz(WidgetTester t, String l, String a, String b) async {
  for (final (ad, deger) in [('l', l), ('a', a), ('b', b)]) {
    await t.enterText(find.byKey(ValueKey('olcum-$ad')), deger);
  }
  await t.pump();
}

/// Gerçek karakter genişlikleriyle taşma denetimi için Roboto.
Future<bool> _robotoYukle() async {
  final motor = File(Platform.resolvedExecutable).parent;
  final klasor = Directory('${motor.parent.parent.path}/material_fonts');
  if (!klasor.existsSync()) return false;
  for (final aile in ['Roboto', 'FlutterTest']) {
    final yukleyici = FontLoader(aile);
    for (final ad in ['Regular', 'Medium', 'Bold']) {
      final f = File('${klasor.path}/Roboto-$ad.ttf');
      if (!f.existsSync()) return false;
      yukleyici
          .addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await yukleyici.load();
  }
  return true;
}

const _hedefPhr = {0: 1.6, 2: 0.45, 4: 0.12};

void main() {
  testWidgets('giriş: boş alanlar uyarır, sonuç açılmaz', (t) async {
    final o = _Ortam();
    await _ac(t, o, Yollar.formul);
    expect(find.byType(FormulGirisEkrani), findsOneWidget);
    await _bas(t, Metinler.receteHesapla);
    expect(find.text(Metinler.sarjGirin), findsOneWidget);
    await t.enterText(_sarj, '1.000');
    await t.pump();
    expect(find.text(Metinler.sarjBinlik), findsOneWidget);
    await t.enterText(_sarj, '100');
    await _bas(t, Metinler.receteHesapla);
    expect(find.text(Metinler.hedefGirin), findsOneWidget);
    expect(find.byType(FormulSonucEkrani), findsNothing);
  });

  testWidgets('ölçüm → seçenekler → deneme olarak kaydet (hedef, gramlar)',
      (t) async {
    final o = _Ortam();
    await o.doldur(60);
    await _ac(t, o, Yollar.formul);
    await _bas(t, Metinler.hedefFotografi);
    expect(find.text(Metinler.fotografiKaldir), findsOneWidget);
    await _hesapla(t, o, _hedefPhr);

    expect(find.byType(FormulSonucEkrani), findsOneWidget);
    expect(find.text(Metinler.istenen), findsOneWidget);
    expect(find.text(Metinler.tahmini), findsOneWidget);
    expect(find.text(Metinler.tartilacaklar), findsOneWidget);
    expect(find.textContaining('Basınca beklenen fark'), findsOneWidget);
    expect(find.textContaining('Pigment maliyeti'), findsOneWidget);
    expect(find.text(Metinler.baskaIsikta), findsOneWidget);
    expect(find.byType(OlculenReceteSatiri), findsWidgets);
    expect(find.text(Metinler.dusukHassasiyetBaslik), findsNothing);

    await _bas(t, Metinler.denemeOlarakKaydet);
    expect(find.byType(ReceteFormuEkrani), findsOneWidget);
    await t.enterText(
        find.widgetWithText(TextFormField, Metinler.kod), 'D001');
    await t.enterText(
        find.widgetWithText(TextFormField, Metinler.renkAdi), 'Uydurma deneme');
    await t.ensureVisible(find.byType(DropdownButtonFormField<RenkAilesi>));
    await t.tap(find.byType(DropdownButtonFormField<RenkAilesi>));
    await t.pumpAndSettle();
    await t.tap(find.text('Mavi').last);
    await t.pumpAndSettle();
    await _bas(t, Metinler.kaydet);

    final kayit = (await t.runAsync(() => o.receteler.izle().first))!
        .singleWhere((d) => d.recete.kod == 'D001');
    expect(kayit.recete.durum, ReceteDurumu.deneme);
    expect(kayit.recete.denemeNo, 1);
    expect(kayit.recete.partiMiktariKg, 100);
    expect(kayit.kalemler, isNotEmpty);
    // Hedef: ölçüm değerleriyle saklanır, reçetenin ölçümü değildir.
    expect(kayit.hedef!.renk.reflektans, isNotNull);
    expect(deltaE2000(kayit.hedef!.renk.lab, o.dunya.bas(_hedefPhr).lab()),
        lessThan(0.01));
    expect(kayit.gecerliOlcum, isNull);
    expect(o.hedefler.fotograflar.keys, [kayit.hedef!.id]);
  });

  testWidgets('giriş: yazılan silinmeden önce sorulur', (t) async {
    final kap = await _ac(t, _Ortam(), Yollar.formul);
    await t.enterText(_sarj, '100');
    kap.read(yonlendiriciProvider).go(Yollar.renkBul);
    await t.pumpAndSettle();
    expect(find.byType(FormulGirisEkrani), findsOneWidget);
    expect(find.byType(AlertDialog), findsOneWidget);
  });

  testWidgets('seçili baz arşivlenirse giriş ve model durumu çökmez',
      (t) async {
    final o = _Ortam();
    final kap = await _ac(t, o, Yollar.formul);
    await o.bazlar.arsivle(o.dunya.baz.id);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(find.text(Metinler.etkinBazYok), findsOneWidget);
    kap.read(yonlendiriciProvider).go(Yollar.modelDurumu);
    await t.pumpAndSettle();
    expect(find.text(Metinler.etkinBazYok), findsOneWidget);
  });

  testWidgets('az reçetede öneri yok: nedeni ve en yakın reçeteler',
      (t) async {
    final o = _Ortam();
    await o.doldur(5);
    await _ac(t, o, Yollar.formul);
    await t.enterText(_sarj, '100');
    await _labYaz(t, '50', '10', '-10');
    await _bas(t, Metinler.receteHesapla);
    expect(find.text(Metinler.yeterliVeriYok), findsOneWidget);
    expect(find.byType(OlculenReceteSatiri), findsNWidgets(3));
    expect(find.text(Metinler.denemeOlarakKaydet), findsNothing);
  });

  testWidgets('yalnız fotoğraf varsa eski yaklaşık yöntem açılır', (t) async {
    final o = _Ortam();
    await o.doldur(1);
    await _ac(t, o, Yollar.formul);
    await _bas(t, Metinler.hedefFotografi);
    await _bas(t, Metinler.receteHesapla);
    expect(find.byType(RenkBulFotografEkrani), findsOneWidget);
    expect(find.byType(FormulSonucEkrani), findsNothing);
  });

  testWidgets('izleyici öneriyi görür, kaydedemez', (t) async {
    final o = _Ortam();
    await o.doldur(60);
    await _ac(t, o, Yollar.formul, izleyici: true);
    await _hesapla(t, o, _hedefPhr);
    expect(find.text(Metinler.tartilacaklar), findsOneWidget);
    expect(find.text(Metinler.denemeOlarakKaydet), findsNothing);
  });

  testWidgets('sonuç adresi girdisiz açılırsa girişe döner', (t) async {
    await _ac(t, _Ortam(), Yollar.formulSonuc);
    expect(find.byType(FormulGirisEkrani), findsOneWidget);
  });

  testWidgets('model durumu: doğrulama, eski yöntem, boş baz', (t) async {
    final o = _Ortam();
    await o.doldur(60);
    await _ac(t, o, Yollar.modelDurumu);
    expect(find.text(Metinler.ortancaFark), findsOneWidget);
    expect(find.text(Metinler.onda9Fark), findsOneWidget);
    expect(find.text(Metinler.tutanOran), findsOneWidget);
    expect(find.text(Metinler.eskiYontem), findsOneWidget);
    expect(find.text(Metinler.yeterliVeriYok), findsNothing);
  });

  testWidgets('model durumu: ölçüm yoksa söylenir', (t) async {
    await _ac(t, _Ortam(), Yollar.modelDurumu);
    expect(find.text(Metinler.modelVerisiYok), findsOneWidget);
  });

  // Yüklenen yazı tipi sonraki testlere geçtiği için en sonda.
  testWidgets('320 px, 2,0× yazı (Roboto): taşma yok', (t) async {
    if (!(await t.runAsync(_robotoYukle) ?? false)) {
      markTestSkipped('Roboto dosyaları bulunamadı');
      return;
    }
    final o = _Ortam();
    await o.doldur(60);
    final kap = await _ac(t, o, Yollar.formul,
        ekran: const Size(320, 568), yazi: 2);
    expect(t.takeException(), isNull);
    await _hesapla(t, o, _hedefPhr);
    expect(t.takeException(), isNull);
    await t.scrollUntilVisible(find.text(Metinler.modelDurumu), 200,
        scrollable: find.byType(Scrollable).last);
    expect(t.takeException(), isNull);
    kap.read(yonlendiriciProvider).go(Yollar.modelDurumu);
    await t.pumpAndSettle();
    await t.drag(find.byType(ListView).last, const Offset(0, -1500));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });
}
