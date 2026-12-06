// Reçete formu: yeni kayıt, düzenleme, doğrulama, pigment kalemleri,
// çift dokunuş (docs/TASARIM.md 9.5).

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/router/yonlendirici.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';
import 'package:renk_recetesi/features/receteler/recete_detay_ekrani.dart';
import 'package:renk_recetesi/features/receteler/recete_formu_ekrani.dart';
import 'package:renk_recetesi/features/receteler/receteler_ekrani.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';

import '../yardimcilar/bellek_baz_malzeme_deposu.dart';
import '../yardimcilar/bellek_pigment_deposu.dart';
import '../yardimcilar/bellek_recete_deposu.dart';
import '../yardimcilar/test_uygulamasi.dart';

final _tpr = ornekBazMalzeme(kod: 'TPR', ad: 'TPR');
final _eskiBaz = ornekBazMalzeme(
  kod: 'ESKI',
  ad: 'Eski Baz',
  tip: BazMalzemeTipi.diger,
  arsivlendi: true,
);
final _p1 = ornekPigment(kod: 'P001', ad: 'Ultramarin Mavi');
final _p2 = ornekPigment(kod: 'P002', ad: 'Titan Beyazı', stokta: false);
final _p9 = ornekPigment(kod: 'P009', ad: 'Krom Sarı', arsivlendi: true);

class _Depolar {
  _Depolar(this.pigmentler, this.bazlar)
      : receteler = BellekReceteDeposu(pigmentler: pigmentler, bazlar: bazlar);

  final BellekPigmentDeposu pigmentler;
  final BellekBazMalzemeDeposu bazlar;
  final BellekReceteDeposu receteler;
}

_Depolar _depolar({
  List<Pigment>? pigmentler,
  List<BazMalzeme>? bazlar,
}) =>
    _Depolar(
      BellekPigmentDeposu(pigmentler ?? [_p1, _p2, _p9]),
      BellekBazMalzemeDeposu(bazlar ?? [_tpr, _eskiBaz]),
    );

Future<void> _ac(WidgetTester tester, _Depolar d) async {
  // Uzun ekran: formun tamamı ve açılır menüler kaydırmadan sığsın.
  tester.view.physicalSize = const Size(400, 2400);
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

Future<void> _yeniFormuAc(WidgetTester tester) async {
  await tester.tap(find.text(Metinler.yeniRecete));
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

Finder get _oranlar => find.widgetWithText(TextFormField, Metinler.oran);

String _metin(WidgetTester tester, Finder alan) =>
    tester.widget<TextFormField>(alan).controller!.text;

Future<void> _yaz(WidgetTester tester, Finder alan, String metin) async {
  await tester.ensureVisible(alan);
  await tester.enterText(alan, metin);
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

Future<void> _sayfayiAc(WidgetTester tester) async {
  // `OutlinedButton.icon` alt sınıf üretir; metne dokunulur.
  final buton = find.text(Metinler.pigmentEkle);
  await tester.ensureVisible(buton);
  await tester.tap(buton);
  await tester.pumpAndSettle();
}

Finder _sayfada(Finder bulucu) =>
    find.descendant(of: find.byType(BottomSheet), matching: bulucu);

Future<void> _pigmentEkle(WidgetTester tester, String metin) async {
  await _sayfayiAc(tester);
  await tester.tap(_sayfada(find.text(metin)));
  await tester.pumpAndSettle();
}

Future<void> _kaydet(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(FilledButton, Metinler.kaydet));
  await tester.pumpAndSettle();
}

/// Zorunlu başlık alanlarını doldurur.
Future<void> _basligiDoldur(WidgetTester tester, {String kod = 'r010'}) async {
  await _yaz(tester, _alan(Metinler.kod), kod);
  await _yaz(tester, _alan(Metinler.renkAdi), 'Lacivert Mat');
  await _sec<RenkAilesi>(tester, 'Mavi');
  await _sec<String>(tester, 'TPR');
}

void main() {
  group('Yeni reçete', () {
    testWidgets(
        'başlık ve iki kalemle kaydedilir; detaya geçilir, mesaj çıkar, '
        'geri listeye döner', (tester) async {
      final d = _depolar();
      await _ac(tester, d);
      await _yeniFormuAc(tester);

      expect(find.byType(ReceteFormuEkrani), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.text(Metinler.henuzPigmentYok), findsOneWidget);
      // Varsayılanlar: durum Deneme, tarih bugün.
      expect(
        tester
            .widget<SegmentedButton<ReceteDurumu>>(
              find.byType(SegmentedButton<ReceteDurumu>),
            )
            .selected,
        {ReceteDurumu.deneme},
      );
      final bugun = DateTime.now();
      String iki(int s) => s.toString().padLeft(2, '0');
      expect(
        _metin(tester, _alan(Metinler.tarih)),
        '${iki(bugun.day)}.${iki(bugun.month)}.${bugun.year}',
      );

      await _basligiDoldur(tester);
      await tester.tap(find.text('Onaylı'));
      await tester.pumpAndSettle();

      await _pigmentEkle(tester, 'P001 · Ultramarin Mavi');
      await _yaz(tester, _oranlar.at(0), '1,5');
      await _pigmentEkle(tester, 'P002 · Titan Beyazı');
      // Stokta olmayan pigment seçilebilir; kartta not görünür.
      expect(find.text(Metinler.stoktaYok), findsOneWidget);
      await _yaz(tester, _oranlar.at(1), '2.25');
      expect(find.text('Toplam: 3,75 phr · 2 pigment'), findsOneWidget);
      await _yaz(tester, _alan(Metinler.numuneKalinligi), '2,5');

      await _kaydet(tester);

      expect(find.byType(ReceteFormuEkrani), findsNothing);
      expect(find.byType(ReceteDetayEkrani), findsOneWidget);
      expect(find.text('R010 eklendi.'), findsOneWidget);

      final kayit = (await d.receteler.izle().first).single;
      expect(kayit.recete.kod, 'R010');
      expect(kayit.recete.renkAdi, 'Lacivert Mat');
      expect(kayit.recete.renkAilesi, RenkAilesi.mavi);
      expect(kayit.recete.bazMalzemeId, _tpr.id);
      expect(kayit.recete.durum, ReceteDurumu.onayli);
      expect(kayit.recete.numuneKalinligiMm, 2.5);
      expect(kayit.recete.musteri, isNull);
      expect(
        kayit.recete.tarih,
        DateTime.utc(bugun.year, bugun.month, bugun.day),
      );
      expect(kayit.kalemler.map((k) => k.pigment.kod), ['P001', 'P002']);
      expect(kayit.kalemler.map((k) => k.oranPhr), [1.5, 2.25]);
      expect(kayit.kalemler.map((k) => k.sira), [0, 1]);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(RecetelerEkrani), findsOneWidget);
      expect(find.text('Lacivert Mat'), findsOneWidget);
    });

    testWidgets('kalemsiz (boş) reçete kaydedilebilir', (tester) async {
      final d = _depolar();
      await _ac(tester, d);
      await _yeniFormuAc(tester);
      await _basligiDoldur(tester);
      await _kaydet(tester);

      expect(find.byType(ReceteFormuEkrani), findsNothing);
      final kayit = (await d.receteler.izle().first).single;
      expect(kayit.kalemler, isEmpty);
      expect(kayit.recete.durum, ReceteDurumu.deneme);
    });

    testWidgets('arşivli baz malzeme seçeneklerde yok', (tester) async {
      await _ac(tester, _depolar());
      await _yeniFormuAc(tester);
      final acilir = find.byType(DropdownButton<String>);
      await tester.ensureVisible(acilir);
      await tester.tap(acilir);
      await tester.pumpAndSettle();
      expect(find.text('TPR'), findsWidgets);
      expect(find.textContaining('Eski Baz'), findsNothing);
    });

    testWidgets('etkin baz yoksa alan pasif ve yardım metni görünür',
        (tester) async {
      await _ac(tester, _depolar(bazlar: [_eskiBaz]));
      await _yeniFormuAc(tester);
      expect(find.text(Metinler.bazYokYardim), findsOneWidget);
      expect(
        tester
            .widget<DropdownButton<String>>(find.byType(DropdownButton<String>))
            .onChanged,
        isNull,
      );
    });

    testWidgets('pigment başka sekmede arşivlenince SnackBar (9.5.3)',
        (tester) async {
      final d = _depolar();
      await _ac(tester, d);
      await _yeniFormuAc(tester);
      await _basligiDoldur(tester);
      await _pigmentEkle(tester, 'P001 · Ultramarin Mavi');
      await _yaz(tester, _oranlar.first, '1');
      await d.pigmentler.arsivle(_p1.id);
      await tester.pumpAndSettle();
      await _kaydet(tester);

      expect(find.byType(ReceteFormuEkrani), findsOneWidget);
      expect(find.text(Metinler.kalemArsivli('P001')), findsOneWidget);
      expect(await d.receteler.izle().first, isEmpty);
    });

    testWidgets('kod çakışması Kod alanının altında gösterilir',
        (tester) async {
      final d = _depolar();
      await d.receteler.ekle(
        ReceteGirdisi(
          kod: 'R001',
          renkAdi: 'Var olan',
          renkAilesi: RenkAilesi.gri,
          bazMalzemeId: _tpr.id,
        ),
      );
      await _ac(tester, d);
      await _yeniFormuAc(tester);
      await _basligiDoldur(tester, kod: 'r001');
      await _kaydet(tester);

      expect(find.byType(ReceteFormuEkrani), findsOneWidget);
      expect(find.text(Metinler.kodZatenVar('R001')), findsOneWidget);
    });

    testWidgets('değişiklik varsa geri basınca onay sorulur', (tester) async {
      await _ac(tester, _depolar());
      await _yeniFormuAc(tester);
      await _yaz(tester, _alan(Metinler.kod), 'R5');
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text(Metinler.kaydetmedenCikBaslik), findsOneWidget);
      await tester.tap(find.text(Metinler.cik));
      await tester.pumpAndSettle();
      expect(find.byType(ReceteFormuEkrani), findsNothing);
      expect(find.byType(RecetelerEkrani), findsOneWidget);
    });
  });

  group('Doğrulama', () {
    testWidgets('boş kaydedince zorunlu alan mesajları çıkar, kayıt yok',
        (tester) async {
      final d = _depolar();
      await _ac(tester, d);
      await _yeniFormuAc(tester);
      await _kaydet(tester);

      expect(find.text(Metinler.kodBos), findsOneWidget);
      expect(find.text(Metinler.renkAdiBos), findsOneWidget);
      expect(find.text(Metinler.renkAilesiSecin), findsOneWidget);
      expect(find.text(Metinler.bazMalzemeSecin), findsOneWidget);
      expect(d.receteler.ekleCagrisi, 0);
      expect(find.byType(ReceteFormuEkrani), findsOneWidget);
    });

    testWidgets('oran: boş, sayı değil, sıfır, ondalık, 1000 sınırı',
        (tester) async {
      final d = _depolar();
      await _ac(tester, d);
      await _yeniFormuAc(tester);
      await _basligiDoldur(tester);
      await _pigmentEkle(tester, 'P001 · Ultramarin Mavi');
      await _kaydet(tester);
      expect(find.text(Metinler.oranBos), findsOneWidget);

      final durumlar = {
        'abc': Metinler.oranGecersiz,
        '1,2,3': Metinler.oranGecersiz,
        '0': Metinler.oranSifirdanBuyuk,
        '-2': Metinler.oranSifirdanBuyuk,
        '1,2345': Metinler.oranOndalik,
        '1000,5': Metinler.oranCokBuyuk,
        '1001': Metinler.oranCokBuyuk,
      };
      for (final MapEntry(key: girdi, value: mesaj) in durumlar.entries) {
        await _yaz(tester, _oranlar.at(0), girdi);
        expect(find.text(mesaj), findsOneWidget, reason: girdi);
      }
      // Sınırın kendisi ve 3 ondalık geçerli.
      for (final girdi in ['1000', '0,125', '2.5']) {
        await _yaz(tester, _oranlar.at(0), girdi);
        for (final mesaj in durumlar.values.toSet()) {
          expect(find.text(mesaj), findsNothing, reason: girdi);
        }
      }
      expect(d.receteler.ekleCagrisi, 0);
    });

    testWidgets('numune kalınlığı: sayı değil, aralık, 2 ondalık',
        (tester) async {
      final d = _depolar();
      await _ac(tester, d);
      await _yeniFormuAc(tester);
      await _basligiDoldur(tester);
      final alan = _alan(Metinler.numuneKalinligi);
      await _yaz(tester, alan, 'x');
      await _kaydet(tester);
      expect(find.text(Metinler.kalinlikGecersiz), findsOneWidget);

      await _yaz(tester, alan, '60');
      expect(find.text(Metinler.kalinlikAralik), findsOneWidget);
      await _yaz(tester, alan, '0');
      expect(find.text(Metinler.kalinlikAralik), findsOneWidget);
      await _yaz(tester, alan, '2,555');
      expect(find.text(Metinler.kalinlikOndalik), findsOneWidget);
      await _yaz(tester, alan, '50');
      // Hata metni yardım metnine geçerken kısa bir geçiş oynar.
      await tester.pumpAndSettle();
      expect(find.text(Metinler.kalinlikAralik), findsNothing);
      expect(find.text(Metinler.kalinlikOndalik), findsNothing);
      expect(d.receteler.ekleCagrisi, 0);

      await _kaydet(tester);
      expect(d.receteler.ekleCagrisi, 1);
      expect(
        (await d.receteler.izle().first).single.recete.numuneKalinligiMm,
        50,
      );
    });
  });

  group('Pigment kalemleri', () {
    testWidgets('arşivli pigment seçim listesinde yok; stoksuz seçilebilir',
        (tester) async {
      await _ac(tester, _depolar());
      await _yeniFormuAc(tester);
      await _sayfayiAc(tester);

      expect(_sayfada(find.text(Metinler.pigmentSecin)), findsOneWidget);
      expect(_sayfada(find.text('P001 · Ultramarin Mavi')), findsOneWidget);
      expect(_sayfada(find.text('P002 · Titan Beyazı')), findsOneWidget);
      expect(_sayfada(find.text(Metinler.stoktaYok)), findsOneWidget);
      expect(_sayfada(find.textContaining('P009')), findsNothing);
      // 8'den az seçenek: arama kutusu yok.
      expect(_sayfada(find.byType(SearchBar)), findsNothing);
    });

    testWidgets('seçilebilecek pigment yoksa boş durum', (tester) async {
      await _ac(tester, _depolar(pigmentler: [_p9]));
      await _yeniFormuAc(tester);
      await _sayfayiAc(tester);
      expect(
        _sayfada(find.text(Metinler.secilebilirPigmentYokBaslik)),
        findsOneWidget,
      );
    });

    testWidgets('aynı pigment iki kez eklenemez: listede "Reçetede var", pasif',
        (tester) async {
      await _ac(tester, _depolar());
      await _yeniFormuAc(tester);
      await _pigmentEkle(tester, 'P001 · Ultramarin Mavi');
      expect(_oranlar, findsOneWidget);

      await _sayfayiAc(tester);
      expect(_sayfada(find.text(Metinler.recetedeVar)), findsOneWidget);
      final secenek = tester.widget<ListTile>(
        _sayfada(
          find.ancestor(
            of: find.text('P001 · Ultramarin Mavi'),
            matching: find.byType(ListTile),
          ),
        ),
      );
      expect(secenek.enabled, isFalse);
      await tester.tap(
        _sayfada(find.text('P001 · Ultramarin Mavi')),
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();
      // Sayfa açık kalır; dışına dokunup kapatılır.
      expect(find.byType(BottomSheet), findsOneWidget);
      await tester.tapAt(const Offset(200, 20));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      expect(_oranlar, findsOneWidget);
    });

    testWidgets('Kaldır kartı kaldırır; "Geri al" aynı yere geri koyar',
        (tester) async {
      await _ac(tester, _depolar());
      await _yeniFormuAc(tester);
      await _pigmentEkle(tester, 'P001 · Ultramarin Mavi');
      await _yaz(tester, _oranlar.at(0), '1');
      await _pigmentEkle(tester, 'P002 · Titan Beyazı');
      await _yaz(tester, _oranlar.at(1), '2');

      final kaldir = find.text(Metinler.kaldir);
      await tester.ensureVisible(kaldir.first);
      await tester.tap(kaldir.first);
      await tester.pumpAndSettle();
      expect(_oranlar, findsOneWidget);
      expect(find.text('P001 kaldırıldı.'), findsOneWidget);
      expect(find.text('Toplam: 2 phr · 1 pigment'), findsOneWidget);

      await tester.tap(find.text(Metinler.geriAl));
      await tester.pumpAndSettle();
      expect(_oranlar, findsNWidgets(2));
      expect(_metin(tester, _oranlar.at(0)), '1');
      expect(find.text('Toplam: 3 phr · 2 pigment'), findsOneWidget);
    });
  });

  group('Düzenleme', () {
    testWidgets(
        'alanlar dolu gelir; arşivli pigment ve baz kalır; kaydedince '
        'detaya dönülür', (tester) async {
      final p3 = ornekPigment(kod: 'P003', ad: 'Kırmızı Oksit');
      final pvc = ornekBazMalzeme(kod: 'PVC', ad: 'PVC Mikrolayt');
      final d = _depolar(pigmentler: [_p1, _p2, p3], bazlar: [_tpr, pvc]);
      final eklenen = await d.receteler.ekle(
        ReceteGirdisi(
          kod: 'R001',
          renkAdi: 'Lacivert Mat',
          renkAilesi: RenkAilesi.mavi,
          bazMalzemeId: pvc.id,
          durum: ReceteDurumu.onayli,
          numuneKalinligiMm: 2.5,
          musteri: 'İnci Ayakkabı',
          kalemler: [
            ReceteKalemGirdisi(pigmentId: _p1.id, oranPhr: 1.25),
            ReceteKalemGirdisi(pigmentId: p3.id, oranPhr: 2.5),
          ],
        ),
      );
      await d.pigmentler.arsivle(p3.id);
      await d.bazlar.arsivle(pvc.id);
      final id = eklenen.recete.id;

      await _ac(tester, d);
      await _git(tester, Yollar.receteDuzenle(id));

      expect(find.text(Metinler.receteyiDuzenle), findsOneWidget);
      expect(_metin(tester, _alan(Metinler.kod)), 'R001');
      expect(_metin(tester, _alan(Metinler.renkAdi)), 'Lacivert Mat');
      expect(_metin(tester, _alan(Metinler.musteri)), 'İnci Ayakkabı');
      expect(_metin(tester, _alan(Metinler.numuneKalinligi)), '2,5');
      expect(_metin(tester, _oranlar.at(0)), '1,25');
      expect(_metin(tester, _oranlar.at(1)), '2,5');
      expect(find.text(Metinler.kalemArsivNotu), findsOneWidget);
      expect(find.text('PVC Mikrolayt (arşivde)'), findsOneWidget);
      expect(find.text('Toplam: 3,75 phr · 2 pigment'), findsOneWidget);
      expect(
        tester
            .widget<SegmentedButton<ReceteDurumu>>(
              find.byType(SegmentedButton<ReceteDurumu>),
            )
            .selected,
        {ReceteDurumu.onayli},
      );

      await _yaz(tester, _alan(Metinler.renkAdi), 'Gece Mavisi');
      await _yaz(tester, _oranlar.at(0), '1,5');
      await _kaydet(tester);

      expect(find.byType(ReceteFormuEkrani), findsNothing);
      expect(find.byType(ReceteDetayEkrani), findsOneWidget);
      expect(find.text('R001 kaydedildi.'), findsOneWidget);
      expect(d.receteler.guncelleCagrisi, 1);

      final son = (await d.receteler.getir(id))!;
      expect(son.recete.renkAdi, 'Gece Mavisi');
      expect(son.recete.bazMalzemeId, pvc.id);
      expect(son.kalemler.map((k) => k.pigment.kod), ['P001', 'P003']);
      expect(son.kalemler.map((k) => k.oranPhr), [1.5, 2.5]);
      expect(son.kalemler.last.pigment.arsivlendi, isTrue);
    });

    testWidgets('kalem kaldırılıp kaydedilince reçeteden çıkar',
        (tester) async {
      final d = _depolar();
      final eklenen = await d.receteler.ekle(
        ReceteGirdisi(
          kod: 'R002',
          renkAdi: 'Beyaz',
          renkAilesi: RenkAilesi.beyaz,
          bazMalzemeId: _tpr.id,
          kalemler: [
            ReceteKalemGirdisi(pigmentId: _p1.id, oranPhr: 1),
            ReceteKalemGirdisi(pigmentId: _p2.id, oranPhr: 2),
          ],
        ),
      );
      await _ac(tester, d);
      await _git(tester, Yollar.receteDuzenle(eklenen.recete.id));

      final kaldir = find.text(Metinler.kaldir);
      await tester.ensureVisible(kaldir.last);
      await tester.tap(kaldir.last);
      await tester.pumpAndSettle();
      await _kaydet(tester);

      final son = (await d.receteler.getir(eklenen.recete.id))!;
      expect(son.kalemler.map((k) => k.pigment.kod), ['P001']);
    });

    testWidgets('bilinmeyen kimlik: "Reçete bulunamadı", Kaydet yok',
        (tester) async {
      await _ac(tester, _depolar());
      await _git(tester, Yollar.receteDuzenle('olmayan-kimlik'));

      expect(find.text(Metinler.receteBulunamadiBaslik), findsOneWidget);
      expect(find.widgetWithText(FilledButton, Metinler.kaydet), findsNothing);

      await tester.tap(find.text(Metinler.recetelereDon));
      await tester.pumpAndSettle();
      expect(find.byType(RecetelerEkrani), findsOneWidget);
    });
  });

  testWidgets('Kaydet çift dokunuşta tek kayıt yapar', (tester) async {
    final d = _depolar();
    await _ac(tester, d);
    await _yeniFormuAc(tester);
    await _basligiDoldur(tester);
    await _pigmentEkle(tester, 'P001 · Ultramarin Mavi');
    await _yaz(tester, _oranlar.at(0), '1');

    final kaydet = find.widgetWithText(FilledButton, Metinler.kaydet);
    await tester.tap(kaydet);
    await tester.tap(kaydet, warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(d.receteler.ekleCagrisi, 1);
    expect(await d.receteler.izle().first, hasLength(1));
    expect(find.byType(ReceteDetayEkrani), findsOneWidget);
  });
}
