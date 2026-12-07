// Reçete formu — miktarla giriş (K6, docs/TASARIM.md 14.3): parti alanı,
// miktar + birim, canlı phr, uyarılar, parti değişince yeniden hesap ve
// "Geri al", parti silinince phr'ye dönüş, kesin phr'nin korunması.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/router/yonlendirici.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';
import 'package:renk_recetesi/features/receteler/recete_detay_ekrani.dart';
import 'package:renk_recetesi/features/receteler/veri/miktar_hesaplari.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';

import '../yardimcilar/bellek_baz_malzeme_deposu.dart';
import '../yardimcilar/bellek_pigment_deposu.dart';
import '../yardimcilar/bellek_recete_deposu.dart';
import '../yardimcilar/test_uygulamasi.dart';

final _tpr = ornekBazMalzeme(kod: 'TPR', ad: 'TPR');
final _p1 = ornekPigment(kod: 'P001', ad: 'Titan Beyazı');
final _p2 = ornekPigment(kod: 'P002', ad: 'Ultramarin Mavi');
final _p3 = ornekPigment(kod: 'P003', ad: 'Karbon Siyahı');

class _Depolar {
  _Depolar()
      : pigmentler = BellekPigmentDeposu(<Pigment>[_p1, _p2, _p3]),
        bazlar = BellekBazMalzemeDeposu([_tpr]) {
    receteler = BellekReceteDeposu(pigmentler: pigmentler, bazlar: bazlar);
  }

  final BellekPigmentDeposu pigmentler;
  final BellekBazMalzemeDeposu bazlar;
  late final BellekReceteDeposu receteler;
}

Future<void> _ac(
  WidgetTester tester,
  _Depolar d, {
  Size boyut = const Size(400, 2400),
}) async {
  tester.view.physicalSize = boyut;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    testUygulamasi(
      pigmentDeposu: d.pigmentler,
      bazMalzemeDeposu: d.bazlar,
      receteDeposu: d.receteler,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _git(WidgetTester tester, String yol) async {
  final kap = ProviderScope.containerOf(
    tester.element(find.byType(NavigationBar)),
  );
  kap.read(yonlendiriciProvider).go(yol);
  await tester.pumpAndSettle();
}

Finder _alan(String etiket) => find.widgetWithText(TextFormField, etiket);

Finder get _parti => _alan(Metinler.partiMiktari);
Finder get _miktarlar => _alan(Metinler.miktar);
Finder get _oranlar => _alan(Metinler.oran);

String _metin(WidgetTester tester, Finder alan) =>
    tester.widget<TextFormField>(alan).controller!.text;

Future<void> _yaz(WidgetTester tester, Finder alan, String metin) async {
  await tester.ensureVisible(alan);
  await tester.enterText(alan, metin);
  await tester.pump();
}

/// Parti alanına yazar ve "Bitti" ile uygular.
Future<void> _partiYaz(WidgetTester tester, String metin) async {
  await tester.ensureVisible(_parti);
  await tester.tap(_parti);
  await tester.enterText(_parti, metin);
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.pumpAndSettle();
}

Future<void> _sec<T>(WidgetTester tester, String secenek,
    {int sira = 0}) async {
  final acilir = find.byType(DropdownButton<T>).at(sira);
  await tester.ensureVisible(acilir);
  await tester.tap(acilir);
  await tester.pumpAndSettle();
  await tester.tap(find.text(secenek).last);
  await tester.pumpAndSettle();
}

Future<void> _pigmentEkle(WidgetTester tester, String metin) async {
  final buton = find.text(Metinler.pigmentEkle);
  await tester.ensureVisible(buton);
  await tester.tap(buton);
  await tester.pumpAndSettle();
  await tester.tap(
    find.descendant(of: find.byType(BottomSheet), matching: find.text(metin)),
  );
  await tester.pumpAndSettle();
}

Future<void> _kaydet(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(FilledButton, Metinler.kaydet));
  await tester.pumpAndSettle();
}

Future<void> _basligiDoldur(WidgetTester tester) async {
  await _yaz(tester, _alan(Metinler.kod), 'R010');
  await _yaz(tester, _alan(Metinler.renkAdi), 'Lacivert');
  await _sec<RenkAilesi>(tester, 'Mavi');
  await _sec<String>(tester, 'TPR');
}

Future<void> _yeniForm(WidgetTester tester) async {
  await tester.tap(find.text(Metinler.yeniRecete));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
      'partili reçete: g/kg/mg ile yazılır, canlı phr ve toplam, kaydedilir',
      (tester) async {
    final d = _Depolar();
    await _ac(tester, d);
    await _yeniForm(tester);
    await _basligiDoldur(tester);

    expect(find.text(Metinler.phrAciklama), findsOneWidget);
    expect(find.text(Metinler.partiMiktariYardim), findsOneWidget);
    await _partiYaz(tester, '350');

    await _pigmentEkle(tester, 'P001 · Titan Beyazı');
    expect(_miktarlar, findsOneWidget);
    expect(_oranlar, findsNothing);
    await _yaz(tester, _miktarlar.at(0), '1,2');
    await _sec<MiktarBirimi>(tester, 'kg');
    expect(find.text('0,3429 phr'), findsOneWidget);

    // Yeni kalemin birimi en son seçilen (kg); g seçilir.
    await _pigmentEkle(tester, 'P002 · Ultramarin Mavi');
    await _sec<MiktarBirimi>(tester, 'g', sira: 1);
    await _yaz(tester, _miktarlar.at(1), '350');
    expect(find.text('0,1 phr'), findsOneWidget);

    await _pigmentEkle(tester, 'P003 · Karbon Siyahı');
    await _sec<MiktarBirimi>(tester, 'mg', sira: 2);
    await _yaz(tester, _miktarlar.at(2), '800');
    expect(find.text('0,0002 phr'), findsOneWidget);

    expect(find.text('Toplam pigment: 1,551 kg · 0,4431 phr'), findsOneWidget);
    expect(find.text('3 pigment · Toplam karışım: 351,551 kg'), findsOneWidget);

    await _kaydet(tester);
    expect(find.byType(ReceteDetayEkrani), findsOneWidget);
    final kayit = (await d.receteler.izle().first).single;
    expect(kayit.recete.partiMiktariKg, 350);
    expect(kayit.kalemler.map((k) => k.girisMiktari), [1.2, 350, 800]);
    expect(
      kayit.kalemler.map((k) => k.girisBirimi),
      [MiktarBirimi.kg, MiktarBirimi.g, MiktarBirimi.mg],
    );
    expect(kayit.kalemler[1].oranPhr, closeTo(0.1, 1e-15));
    expect(
      kayit.kalemler[0].oranPhr,
      phrHesapla(1.2, MiktarBirimi.kg, 350),
    );
  });

  testWidgets(
      'phr → parti: miktarlar uygun birimde; parti değişince yeniden hesap ve '
      'Geri al; silinince phr\'ye döner, kesin phr korunur', (tester) async {
    final d = _Depolar();
    await _ac(tester, d);
    await _yeniForm(tester);
    await _basligiDoldur(tester);
    await _pigmentEkle(tester, 'P001 · Titan Beyazı');
    await _yaz(tester, _oranlar.at(0), '1,25');
    await _pigmentEkle(tester, 'P003 · Karbon Siyahı');
    await _yaz(tester, _oranlar.at(1), '0,001');

    await _partiYaz(tester, '350');
    // boş → değer: mesaj yok.
    expect(find.byType(SnackBar), findsNothing);
    expect(_metin(tester, _miktarlar.at(0)), '4,375');
    expect(_metin(tester, _miktarlar.at(1)), '3,5');
    expect(find.text('kg'), findsWidgets);

    await _partiYaz(tester, '700');
    expect(_metin(tester, _miktarlar.at(0)), '8,75');
    expect(_metin(tester, _miktarlar.at(1)), '7');
    expect(find.text(Metinler.partiDegisti('700')), findsOneWidget);

    await tester.tap(find.text(Metinler.geriAl));
    await tester.pumpAndSettle();
    expect(_metin(tester, _parti), '350');
    expect(_metin(tester, _miktarlar.at(0)), '4,375');

    await _partiYaz(tester, '');
    expect(find.text(Metinler.partiSilindi), findsOneWidget);
    expect(_metin(tester, _oranlar.at(0)), '1,25');
    expect(_metin(tester, _oranlar.at(1)), '0,001');

    await _kaydet(tester);
    final kayit = (await d.receteler.izle().first).single;
    expect(kayit.recete.partiMiktariKg, isNull);
    expect(kayit.kalemler.map((k) => k.oranPhr), [1.25, 0.001]);
    expect(kayit.kalemler.map((k) => k.girisMiktari), [null, null]);
  });

  testWidgets('yuvarlama birikmez: ara gösterimler yuvarlansa da phr kesin',
      (tester) async {
    final d = _Depolar();
    await _ac(tester, d);
    await _yeniForm(tester);
    await _basligiDoldur(tester);
    await _partiYaz(tester, '350');
    await _pigmentEkle(tester, 'P003 · Karbon Siyahı');
    await _sec<MiktarBirimi>(tester, 'mg');
    await _yaz(tester, _miktarlar.at(0), '800');

    await _partiYaz(tester, '333');
    expect(_metin(tester, _miktarlar.at(0)), '761,1');
    await _partiYaz(tester, '350');
    expect(_metin(tester, _miktarlar.at(0)), '800');
    await _partiYaz(tester, '');
    expect(_metin(tester, _oranlar.at(0)), '0,0002286');

    await _kaydet(tester);
    final kayit = (await d.receteler.izle().first).single;
    expect(
      phrTutarliMi(
        kayit.kalemler.single.oranPhr,
        phrHesapla(800, MiktarBirimi.mg, 350),
      ),
      isTrue,
    );
  });

  testWidgets('uyarılar kaydı engellemez; sınır ve parti hataları',
      (tester) async {
    final d = _Depolar();
    await _ac(tester, d);
    await _yeniForm(tester);
    await _basligiDoldur(tester);

    await _partiYaz(tester, 'abc');
    await _kaydet(tester);
    expect(find.text(Metinler.partiGecersiz), findsOneWidget);
    await _partiYaz(tester, '10001');
    expect(find.text(Metinler.partiCokBuyuk), findsOneWidget);
    await _partiYaz(tester, '350');

    await _pigmentEkle(tester, 'P001 · Titan Beyazı');
    await _sec<MiktarBirimi>(tester, 'kg');
    await _yaz(tester, _miktarlar.at(0), '350');
    expect(
      find.text('100 phr · ${Metinler.miktarCokFazlaUyari}'),
      findsOneWidget,
    );
    await _yaz(tester, _miktarlar.at(0), '3501');
    expect(find.text(Metinler.miktarPartiIcinFazla('3500')), findsOneWidget);
    await _yaz(tester, _miktarlar.at(0), '1,2345');
    expect(find.text(Metinler.oranOndalik), findsOneWidget);
    await _yaz(tester, _miktarlar.at(0), '');
    expect(find.text(Metinler.miktarBos), findsOneWidget);

    await _sec<MiktarBirimi>(tester, 'mg');
    await _yaz(tester, _miktarlar.at(0), '10');
    expect(
      find.text('${Metinler.phrAz} · ${Metinler.miktarCokAzUyari}'),
      findsOneWidget,
    );
    // Birim değişince yazılı sayı aynı kalır, phr yeniden hesaplanır.
    await _sec<MiktarBirimi>(tester, 'g');
    expect(_metin(tester, _miktarlar.at(0)), '10');
    expect(find.text('0,0029 phr'), findsOneWidget);

    await _kaydet(tester);
    final kayit = (await d.receteler.izle().first).single;
    expect(kayit.kalemler.single.girisMiktari, 10);
    expect(kayit.kalemler.single.girisBirimi, MiktarBirimi.g);
  });

  testWidgets(
      'düzenleme: kayıtlı parti ve miktarlarla açılır; dokunmadan kaydetmek '
      'değerleri korur', (tester) async {
    final d = _Depolar();
    final eklenen = await d.receteler.ekle(
      ReceteGirdisi(
        kod: 'R001',
        renkAdi: 'Lacivert',
        renkAilesi: RenkAilesi.mavi,
        bazMalzemeId: _tpr.id,
        partiMiktariKg: 350,
        kalemler: [
          ReceteKalemGirdisi.miktarla(
            pigmentId: _p1.id,
            miktar: 1.2,
            birim: MiktarBirimi.kg,
            partiKg: 350,
          ),
        ],
      ),
    );
    final id = eklenen.recete.id;
    await _ac(tester, d);
    await _git(tester, Yollar.receteDuzenle(id));

    expect(_metin(tester, _parti), '350');
    expect(_metin(tester, _miktarlar.at(0)), '1,2');
    expect(find.text('0,3429 phr'), findsOneWidget);
    await _yaz(tester, _alan(Metinler.renkAdi), 'Gece Mavisi');
    await _kaydet(tester);

    final son = (await d.receteler.getir(id))!;
    expect(son.recete.partiMiktariKg, 350);
    expect(son.kalemler.single.girisMiktari, closeTo(1.2, 1e-12));
    expect(son.kalemler.single.oranPhr, eklenen.kalemler.single.oranPhr);
  });

  testWidgets('parti yazmak kaydedilmemiş değişikliktir', (tester) async {
    final d = _Depolar();
    await _ac(tester, d);
    await _yeniForm(tester);
    await _partiYaz(tester, '350');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text(Metinler.kaydetmedenCikBaslik), findsOneWidget);
  });

  for (final (genislik, olcek) in [(320.0, 1.0), (320.0, 2.0)]) {
    testWidgets('${genislik.toInt()} px, $olcek× yazı: partili form taşmaz',
        (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = olcek;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final d = _Depolar();
      await _ac(tester, d, boyut: Size(genislik, 4000));
      await _yeniForm(tester);
      await _partiYaz(tester, '350');
      await _pigmentEkle(tester, 'P001 · Titan Beyazı');
      await _yaz(tester, _miktarlar.at(0), '350');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // Dar ekranda birim seçici miktar alanının altına iner.
      final miktar = tester.getBottomLeft(_miktarlar.at(0));
      final birim =
          tester.getTopLeft(find.byType(DropdownButton<MiktarBirimi>));
      expect(birim.dy, greaterThanOrEqualTo(miktar.dy - 1));
    });
  }

  testWidgets('parti değişince kalem eklenirse "Geri al" kapanır (UI-2)',
      (tester) async {
    final d = _Depolar();
    await _ac(tester, d);
    await _yeniForm(tester);
    await _basligiDoldur(tester);
    await _partiYaz(tester, '350');
    await _pigmentEkle(tester, 'P001 · Titan Beyazı');
    await _yaz(tester, _miktarlar.at(0), '350');
    await _partiYaz(tester, '700');
    expect(find.text(Metinler.partiDegisti('700')), findsOneWidget);

    await _pigmentEkle(tester, 'P003 · Karbon Siyahı');
    expect(find.byType(SnackBar), findsNothing);
    expect(find.text(Metinler.geriAl), findsNothing);
  });

  testWidgets(
    'iOS: parti alanının dışına dokununca parti uygulanır (UI-3)',
    (tester) async {
      final d = _Depolar();
      await _ac(tester, d);
      await _yeniForm(tester);
      await _basligiDoldur(tester);
      await _pigmentEkle(tester, 'P001 · Titan Beyazı');
      await _yaz(tester, _oranlar.at(0), '1,25');
      await tester.ensureVisible(_parti);
      await tester.tap(_parti);
      await tester.enterText(_parti, '350');
      await tester.pump();
      await tester.tap(find.text(Metinler.phrAciklama));
      await tester.pumpAndSettle();
      expect(_metin(tester, _miktarlar.at(0)), '4,375');
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
      'düzenleme: hesaplanmış kayıtlı miktar birimin ondalığıyla açılır, '
      'dokunmadan kaydetmek kesin phr\'yi korur (UI-4)', (tester) async {
    final d = _Depolar();
    const phr = 1 / 3;
    final eklenen = await d.receteler.ekle(
      ReceteGirdisi(
        kod: 'R001',
        renkAdi: 'Lacivert',
        renkAilesi: RenkAilesi.mavi,
        bazMalzemeId: _tpr.id,
        partiMiktariKg: 350,
        kalemler: [
          ReceteKalemGirdisi(
            pigmentId: _p1.id,
            oranPhr: phr,
            girisMiktari: phr * 350 / 100 * 1000,
            girisBirimi: MiktarBirimi.g,
          ),
        ],
      ),
    );
    final id = eklenen.recete.id;
    await _ac(tester, d);
    await _git(tester, Yollar.receteDuzenle(id));
    expect(_metin(tester, _miktarlar.at(0)), '1166,67');
    await _yaz(tester, _alan(Metinler.renkAdi), 'Gece Mavisi');
    await _kaydet(tester);
    final son = (await d.receteler.getir(id))!;
    expect(son.kalemler.single.oranPhr, phr);
  });

  testWidgets('phr açıklaması ve parti yardımı satır sınırsız (UI-5)',
      (tester) async {
    final d = _Depolar();
    await _ac(tester, d);
    await _yeniForm(tester);
    expect(
      tester.widget<Text>(find.text(Metinler.phrAciklama)).maxLines,
      isNull,
    );
    expect(
      tester.widget<Text>(find.text(Metinler.partiMiktariYardim)).maxLines,
      isNull,
    );
  });
}
