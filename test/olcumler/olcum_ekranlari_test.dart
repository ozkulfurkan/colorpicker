// Cihaz ölçümü ekranları: form bölümü, detay, ölçüm ekle, hızlı giriş,
// Eksikler, varsayılan koşullar (docs/TASARIM.md 17).

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/router/yonlendirici.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/features/olcumler/veri/olcum.dart';
import 'package:renk_recetesi/features/receteler/recete_formu_ekrani.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';

import '../yardimcilar/bellek_baz_malzeme_deposu.dart';
import '../yardimcilar/bellek_olcum_deposu.dart';
import '../yardimcilar/bellek_pigment_deposu.dart';
import '../yardimcilar/bellek_recete_deposu.dart';
import '../yardimcilar/sahte_bulut.dart';
import '../yardimcilar/test_uygulamasi.dart';

final _tpr = ornekBazMalzeme(kod: 'TPR', ad: 'TPR');
final _light = ornekBazMalzeme(
  kod: 'TR-LIGHT',
  ad: 'TR Light',
  tip: BazMalzemeTipi.tr_light,
);
final _p1 = ornekPigment(kod: 'P001', ad: 'Ultramarin Mavi');
final _p2 = ornekPigment(kod: 'P002', ad: 'Titan Beyazı');

class _Ortam {
  _Ortam() {
    receteler = BellekReceteDeposu(
      pigmentler: pigmentler,
      bazlar: BellekBazMalzemeDeposu([_tpr, _light]),
    );
    olcumler = BellekOlcumDeposu(receteler);
  }

  final pigmentler = BellekPigmentDeposu([_p1, _p2]);
  final bazlar = BellekBazMalzemeDeposu([_tpr, _light]);
  late final BellekReceteDeposu receteler;
  late final BellekOlcumDeposu olcumler;

  Future<ReceteDetayi> ekle(String kod, {OlcumGirdisi? olcum, String? baz}) =>
      receteler.ekle(ReceteGirdisi(
        kod: kod,
        renkAdi: 'Uydurma $kod',
        renkAilesi: RenkAilesi.mavi,
        bazMalzemeId: baz ?? _tpr.id,
        musteri: 'Uydurma müşteri',
        partiMiktariKg: 350,
        kalemler: [
          ReceteKalemGirdisi.miktarla(
            pigmentId: _p1.id,
            miktar: 700,
            birim: MiktarBirimi.g,
            partiKg: 350,
          ),
        ],
        olcum: olcum,
      ));
}

Future<ProviderContainer> _ac(
  WidgetTester tester,
  _Ortam o, {
  String? yol,
  Size ekran = const Size(400, 3000),
  double yazi = 1,
  bool izleyici = false,
}) async {
  tester.view.physicalSize = ekran;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = yazi;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(testUygulamasi(
    pigmentDeposu: o.pigmentler,
    bazMalzemeDeposu: o.bazlar,
    receteDeposu: o.receteler,
    olcumDeposu: o.olcumler,
    oturumDeposu: izleyici ? SahteOturumDeposu(oturum: izleyiciOturumu) : null,
  ));
  await tester.pumpAndSettle();
  final kap = ProviderScope.containerOf(
    tester.element(find.byType(NavigationBar)),
  );
  if (yol != null) {
    kap.read(yonlendiriciProvider).go(yol);
    await tester.pumpAndSettle();
  }
  return kap;
}

Finder _lab(String ad) => find.byKey(ValueKey('olcum-$ad'));

Future<void> _labYaz(WidgetTester t, String l, String a, String b) async {
  await t.enterText(_lab('l'), l);
  await t.enterText(_lab('a'), a);
  await t.enterText(_lab('b'), b);
  await t.pump();
}

Future<void> _bas(WidgetTester t, String metin) async {
  await t.ensureVisible(find.text(metin).last);
  await t.tap(find.text(metin).last);
  await t.pumpAndSettle();
}

void main() {
  group('reçete formu', () {
    testWidgets('yeni reçete ölçümüyle kaydedilir ve geçerli olur', (t) async {
      final o = _Ortam();
      final kaynak = await o.ekle('R001');
      await _ac(t, o, yol: Yollar.receteYeniKopya(kaynak.recete.id));
      await t.enterText(
        find.widgetWithText(TextFormField, Metinler.kod),
        'R002',
      );
      await _labYaz(t, '42,5', '-3,25', '−12');
      await _bas(t, Metinler.kaydet);
      final yeni = (await o.receteler.izle().first)
          .firstWhere((d) => d.recete.kod == 'R002');
      expect(yeni.gecerliOlcum!.lab, const Lab(42.5, -3.25, -12));
      expect(yeni.gecerliOlcum!.kosullar, const OlcumKosullari());
      expect(find.text(Metinler.cihazLabBaslik), findsOneWidget);
      expect(find.text('L* 42,5 · a* −3,3 · b* −12,0'), findsOneWidget);
    });

    testWidgets('ölçüm yazılmazsa reçete ölçümsüz kaydedilir', (t) async {
      final o = _Ortam();
      final k = await o.ekle('R001');
      await _ac(t, o, yol: Yollar.receteYeniKopya(k.recete.id));
      await t.enterText(
          find.widgetWithText(TextFormField, Metinler.kod), 'R002');
      await _bas(t, Metinler.kaydet);
      expect(o.receteler.olcumler, isEmpty);
      expect(await o.receteler.izle().first, hasLength(2));
    });

    testWidgets('eksik değer kaydettirmez', (t) async {
      final o = _Ortam();
      final k = await o.ekle('R001');
      await _ac(t, o, yol: Yollar.receteDuzenle(k.recete.id));
      await t.enterText(_lab('l'), '42');
      await _bas(t, Metinler.kaydet);
      expect(find.text(Metinler.labDegerGirin('a*')), findsOneWidget);
      expect(o.receteler.guncelleCagrisi, 0);
    });

    testWidgets('dalga boyu yapıştırılınca ön izleme ve fark uyarısı',
        (t) async {
      final o = _Ortam();
      final k = await o.ekle('R001');
      await _ac(t, o, yol: Yollar.receteDuzenle(k.recete.id));
      await _bas(t, Metinler.dalgaBoyuEkle);
      await t.enterText(
        find.byKey(const ValueKey('olcum-dalga-boyu')),
        List.filled(31, '50,0').join('\n'),
      );
      await t.pump();
      expect(
        find.text(Metinler.dalgaBoyuOkundu(31, 400, 700, 10, yuzde: true)),
        findsOneWidget,
      );
      expect(find.text(Metinler.hesaplananLab('L* 76,1 · a* 0,0 · b* 0,0')),
          findsOneWidget);
      await _labYaz(t, '70', '0', '0');
      expect(find.textContaining('dalga boyundan hesaplanan'), findsOneWidget);
      await _bas(t, Metinler.kaydet);
      final olcum = o.receteler.olcumler[k.recete.id]!.single;
      expect(olcum.lab.l, closeTo(76.07, 0.01));
      expect(olcum.cihazinLab, const Lab(70, 0, 0));
      expect(olcum.reflektans!.degerler.first, 0.5);
    });

    testWidgets('dokunulmayan ölçüm yeniden yazılmaz; boşaltılamaz', (t) async {
      final o = _Ortam();
      final k =
          await o.ekle('R001', olcum: const OlcumGirdisi(lab: Lab(40, 1, 2)));
      final zaman = o.receteler.olcumler[k.recete.id]!.single;
      await _ac(t, o, yol: Yollar.receteDuzenle(k.recete.id));
      await _bas(t, Metinler.kaydet);
      expect(o.receteler.olcumler[k.recete.id]!.single, same(zaman));

      await _bas(t, Metinler.duzenleButonu);
      await _labYaz(t, '', '', '');
      await _bas(t, Metinler.kaydet);
      expect(find.text(Metinler.olcumSilinemez), findsOneWidget);
      expect(o.receteler.olcumler[k.recete.id]!.single.lab, zaman.lab);
    });

    testWidgets('köpüren bazda yoğunluk öne çıkar', (t) async {
      final o = _Ortam();
      final k = await o.ekle('R001', baz: _light.id);
      final n = await o.ekle('R002');
      final kap = await _ac(t, o, yol: Yollar.receteDuzenle(k.recete.id));
      expect(find.text(Metinler.yogunlukOnemliYardim), findsOneWidget);
      kap.read(yonlendiriciProvider).go(Yollar.receteDuzenle(n.recete.id));
      await t.pumpAndSettle();
      expect(find.text(Metinler.yogunluk), findsNothing);
      await _bas(t, Metinler.olcumKosullari);
      expect(find.text(Metinler.yogunluk), findsWidgets);
    });

    testWidgets('farklı koşul uyarılır', (t) async {
      final o = _Ortam();
      final k = await o.ekle('R001');
      await _ac(t, o, yol: Yollar.receteDuzenle(k.recete.id));
      await _labYaz(t, '42', '0', '0');
      expect(find.text(Metinler.kosulFarkliUyari), findsNothing);
      await _bas(t, Metinler.olcumKosullari);
      await _bas(t, 'D65');
      await _bas(t, 'TL84');
      expect(find.text(Metinler.kosulFarkliUyari), findsOneWidget);
    });
  });

  group('hızlı giriş', () {
    testWidgets('aynı baz ve parti; kalan alanlar boş', (t) async {
      final o = _Ortam();
      final k = await o.ekle('R001', baz: _light.id);
      await _ac(t, o, yol: Yollar.receteDetay(k.recete.id));
      await _bas(t, Metinler.ayniBazlaYeni);
      expect(find.byType(ReceteFormuEkrani), findsOneWidget);
      expect(find.text('TR Light'), findsWidgets);
      expect(find.widgetWithText(TextFormField, '350'), findsOneWidget);
      expect(find.text(Metinler.henuzPigmentYok), findsOneWidget);
      expect(find.text('Uydurma R001'), findsNothing);
    });

    testWidgets('kopya pigmentleri ve bilgileri taşır, kod ve ölçüm taşınmaz',
        (t) async {
      final o = _Ortam();
      final k =
          await o.ekle('R001', olcum: const OlcumGirdisi(lab: Lab(40, 1, 2)));
      await _ac(t, o, yol: Yollar.receteDetay(k.recete.id));
      await _bas(t, Metinler.buReceteden);
      expect(find.text(Metinler.kopyaBilgi('R001')), findsOneWidget);
      expect(find.widgetWithText(TextFormField, '700'), findsOneWidget);
      expect(
        find.widgetWithText(TextFormField, 'Uydurma müşteri'),
        findsOneWidget,
      );
      expect(find.widgetWithText(TextFormField, 'R001'), findsNothing);
      expect(t.widget<TextField>(_lab('l')).controller!.text, isEmpty);
    });
  });

  group('detay', () {
    testWidgets('ölçüm eklenir, geçerli değiştirilir, arşivlenir', (t) async {
      final o = _Ortam();
      final k =
          await o.ekle('R001', olcum: const OlcumGirdisi(lab: Lab(40, 1, 2)));
      await _ac(t, o, yol: Yollar.receteDetay(k.recete.id));
      await _bas(t, Metinler.olcumEkle);
      await _labYaz(t, '45', '1', '2');
      await _bas(t, Metinler.kaydet);
      expect(find.text(Metinler.digerOlcumler), findsOneWidget);
      expect(find.textContaining('Geçerli ölçüme göre ΔE'), findsOneWidget);
      var liste = o.receteler.olcumler[k.recete.id]!;
      expect(liste.firstWhere((x) => x.gecerli).lab.l, 40);

      final menuler = find.byTooltip(RegExp('Ölçüm seçenekleri'));
      await t.ensureVisible(menuler.last);
      await t.tap(menuler.last);
      await t.pumpAndSettle();
      await _bas(t, Metinler.gecerliYap);
      liste = o.receteler.olcumler[k.recete.id]!;
      expect(liste.firstWhere((x) => x.gecerli).lab.l, 45);

      await t.tap(menuler.first);
      await t.pumpAndSettle();
      await _bas(t, Metinler.olcumArsivle);
      await _bas(t, Metinler.arsivle);
      expect(o.receteler.olcumler[k.recete.id]!.single.lab.l, 40);
      expect(o.receteler.olcumler[k.recete.id]!.single.gecerli, isTrue);
    });

    testWidgets('kayıt hatasında form ve yazılanlar durur', (t) async {
      final o = _Ortam();
      final k = await o.ekle('R001');
      await _ac(t, o, yol: ReceteKonumu.receteler.olcum(k.recete.id));
      o.olcumler.yazmaHatasi = true;
      await _labYaz(t, '45', '1', '2');
      await _bas(t, Metinler.kaydet);
      expect(t.widget<TextField>(_lab('l')).controller!.text, '45');
      o.olcumler.yazmaHatasi = false;
      await _bas(t, Metinler.kaydet);
      expect(o.receteler.olcumler[k.recete.id], hasLength(1));
    });

    testWidgets('izleyici görür, değiştiremez', (t) async {
      final o = _Ortam();
      final k =
          await o.ekle('R001', olcum: const OlcumGirdisi(lab: Lab(40, 1, 2)));
      await _ac(t, o, yol: Yollar.receteDetay(k.recete.id), izleyici: true);
      expect(find.text(Metinler.cihazLabBaslik), findsOneWidget);
      expect(find.text(Metinler.olcumEkle), findsNothing);
      expect(find.byTooltip(RegExp('Ölçüm seçenekleri')), findsNothing);
      expect(find.text(Metinler.ayniBazlaYeni), findsNothing);
    });
  });

  group('Eksikler', () {
    testWidgets('sayaç, süzgeç ve reçeteye gidiş', (t) async {
      final o = _Ortam();
      final hazir =
          await o.ekle('R001', olcum: const OlcumGirdisi(lab: Lab(40, 1, 2)));
      o.receteler.anaFotografIdYaz(hazir.recete.id, 'f1');
      await o.ekle('R002');
      final u =
          await o.ekle('R003', olcum: const OlcumGirdisi(lab: Lab(41, 1, 2)));
      expect(u.gecerliOlcum, isNotNull);
      await _ac(t, o);
      await _bas(t, Metinler.hazirSayaci(3, 1));
      expect(find.textContaining('R001'), findsNothing);
      expect(find.text('Fotoğraf yok · Ölçüm yok'), findsOneWidget);
      await _bas(t, 'Ölçüm yok (1)');
      expect(find.textContaining('R003'), findsNothing);
      await _bas(t, 'R002 · Uydurma R002');
      expect(find.text(Metinler.olcumEkle), findsOneWidget);
    });

    testWidgets('izleyici sayaç görmez ve sayfaya giremez', (t) async {
      final o = _Ortam();
      await o.ekle('R001');
      await _ac(t, o, yol: Yollar.receteEksikler, izleyici: true);
      expect(find.text(Metinler.eksikler), findsNothing);
      expect(find.text(Metinler.hazirSayaci(1, 0)), findsNothing);
    });
  });

  testWidgets('Ayarlar: varsayılan koşullar yeni ölçüme gelir', (t) async {
    final o = _Ortam();
    final k = await o.ekle('R001');
    final kap = await _ac(t, o, yol: Yollar.ayarlar);
    await _bas(t, Metinler.olcumKosullari);
    await _bas(t, '10°');
    await _bas(t, '2°');
    await t.enterText(
        find.widgetWithText(TextField, Metinler.cihazAdi), 'Deneme cihazı');
    await _bas(t, Metinler.kaydet);
    expect(o.olcumler.varsayilan.kosullar.gozlemci, 2);
    kap
        .read(yonlendiriciProvider)
        .go(ReceteKonumu.receteler.olcum(k.recete.id));
    await t.pumpAndSettle();
    expect(find.text('D65 · 2° · SCI · 3 tekrar'), findsOneWidget);
  });

  for (final (ad, ekran, yazi) in const [
    ('320 px', Size(320, 568), 1.0),
    ('375 px, 2× yazı', Size(375, 667), 2.0),
    ('yatay', Size(667, 375), 1.3),
  ]) {
    testWidgets('taşma yok: $ad', (t) async {
      final o = _Ortam();
      final k = await o.ekle(
        'R001',
        baz: _light.id,
        olcum: OlcumGirdisi(
          lab: const Lab(40, -100.55, 100.55),
          reflektans: Reflektans(
            baslangicNm: 400,
            adimNm: 10,
            degerler: List.filled(31, 0.4),
          ),
        ),
      );
      final kap = await _ac(t, o,
          yol: Yollar.receteDuzenle(k.recete.id), ekran: ekran, yazi: yazi);
      for (final yol in [
        Yollar.receteDetay(k.recete.id),
        ReceteKonumu.receteler.olcum(k.recete.id),
        Yollar.receteEksikler,
        Yollar.olcumKosullari,
      ]) {
        expect(t.takeException(), isNull);
        kap.read(yonlendiriciProvider).go(yol);
        await t.pumpAndSettle();
      }
      expect(t.takeException(), isNull);
    });
  }
}
