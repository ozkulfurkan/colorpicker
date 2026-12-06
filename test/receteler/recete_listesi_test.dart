// Reçete listesi, arama, süzgeç çipleri, boş durumlar ve arşiv
// (docs/TASARIM.md 9.2–9.4).

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/widgets/hata_durumu.dart';
import 'package:renk_recetesi/features/receteler/recete_satiri.dart';
import 'package:renk_recetesi/features/receteler/receteler_ekrani.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';

import '../yardimcilar/bellek_baz_malzeme_deposu.dart';
import '../yardimcilar/bellek_pigment_deposu.dart';
import '../yardimcilar/bellek_recete_deposu.dart';
import '../yardimcilar/test_uygulamasi.dart';

final _tpr = ornekBazMalzeme(kod: 'TPR', ad: 'TPR');
final _air = ornekBazMalzeme(
  kod: 'PVC-AIR',
  ad: 'PVC Airblow',
  tip: BazMalzemeTipi.pvc_airblow,
);
final _mik = ornekBazMalzeme(
  kod: 'PVC-MIK',
  ad: 'PVC Mikrolayt',
  tip: BazMalzemeTipi.pvc_mikrolayt,
);
final _p1 = ornekPigment(kod: 'P001');
final _p2 = ornekPigment(kod: 'P002', ad: 'Kırmızı Oksit', stokta: false);

/// Depolar. [receteler] false ise hiç reçete eklenmez; [hepsiArsivde] ise
/// eklenen her reçete arşivlenir.
Future<BellekReceteDeposu> _depo({
  bool receteler = true,
  bool hepsiArsivde = false,
  bool arsivli = true,
}) async {
  final depo = BellekReceteDeposu(
    pigmentler: BellekPigmentDeposu([_p1, _p2]),
    bazlar: BellekBazMalzemeDeposu([_tpr, _air, _mik]),
  );
  if (!receteler) return depo;
  final eklenenler = <ReceteDetayi>[
    await depo.ekle(
      ReceteGirdisi(
        kod: 'R001',
        renkAdi: 'Lacivert Mat',
        renkAilesi: RenkAilesi.mavi,
        bazMalzemeId: _tpr.id,
        musteri: 'İnci Ayakkabı',
        kalemler: [ReceteKalemGirdisi(pigmentId: _p1.id, oranPhr: 1)],
      ),
    ),
    await depo.ekle(
      ReceteGirdisi(
        kod: 'R002',
        renkAdi: 'Kırmızı Parlak',
        renkAilesi: RenkAilesi.kirmizi,
        bazMalzemeId: _air.id,
        durum: ReceteDurumu.onayli,
        kalemler: [
          ReceteKalemGirdisi(pigmentId: _p1.id, oranPhr: 1),
          ReceteKalemGirdisi(pigmentId: _p2.id, oranPhr: 2),
        ],
      ),
    ),
    await depo.ekle(
      ReceteGirdisi(
        kod: 'R003',
        renkAdi: 'Gece Siyahı',
        renkAilesi: RenkAilesi.siyah,
        bazMalzemeId: _tpr.id,
        durum: ReceteDurumu.iptal,
      ),
    ),
  ];
  if (arsivli) {
    final arsiv = await depo.ekle(
      ReceteGirdisi(
        kod: 'R004',
        renkAdi: 'Kar Beyazı',
        renkAilesi: RenkAilesi.beyaz,
        bazMalzemeId: _mik.id,
      ),
    );
    await depo.arsivle(arsiv.recete.id);
  }
  if (hepsiArsivde) {
    for (final d in eklenenler) {
      await depo.arsivle(d.recete.id);
    }
  }
  return depo;
}

Future<void> _ac(WidgetTester tester, BellekReceteDeposu depo) async {
  tester.view.physicalSize = const Size(400, 1200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(testUygulamasi(receteDeposu: depo));
  await tester.pumpAndSettle();
}

List<String> _gorunenKodlar(WidgetTester tester) => [
      for (final s
          in tester.widgetList<ReceteSatiri>(find.byType(ReceteSatiri)))
        s.detay.recete.kod,
    ];

Future<void> _ciptenSec(
  WidgetTester tester,
  String cip,
  String secenek,
) async {
  await tester.tap(find.widgetWithText(FilterChip, cip));
  await tester.pumpAndSettle();
  await tester.tap(
    find.descendant(
      of: find.byType(BottomSheet),
      matching: find.text(secenek),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Satırlar koda göre; alt yazı, durum ve arşiv bağlantısı',
      (tester) async {
    final depo = await _depo();
    await _ac(tester, depo);

    expect(_gorunenKodlar(tester), ['R001', 'R002', 'R003']);
    expect(find.text('Lacivert Mat'), findsOneWidget);
    expect(find.text('R001 · TPR · 1 pigment'), findsOneWidget);
    expect(
      find.text('R002 · PVC Airblow · 2 pigment · Pigment eksik'),
      findsOneWidget,
    );
    expect(find.text('R003 · TPR · 0 pigment'), findsOneWidget);
    expect(find.text('Deneme'), findsOneWidget);
    expect(find.text('İptal'), findsOneWidget);
    expect(find.text('Onaylı'), findsNothing);
    expect(find.text('Kar Beyazı'), findsNothing);
    expect(find.text('Arşivlenen reçeteler (1)'), findsOneWidget);
    expect(find.text(Metinler.yeniRecete), findsOneWidget);
    expect(find.byType(SearchBar), findsOneWidget);

    expect(
      find.bySemanticsLabel(
        'Kırmızı Parlak, R002, PVC Airblow, 2 pigment, pigment eksik',
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('Lacivert Mat, R001, TPR, 1 pigment, Deneme'),
      findsOneWidget,
    );
    expect(tester.getSize(find.byType(ReceteSatiri).first).height,
        greaterThanOrEqualTo(72));
  });

  testWidgets('Arama kod, renk adı ve müşteride; sonuç yok; × temizler',
      (tester) async {
    await _ac(tester, await _depo());

    await tester.enterText(find.byType(SearchBar), 'lacivert');
    await tester.pumpAndSettle();
    expect(_gorunenKodlar(tester), ['R001']);
    // Arama doluyken arşiv bağlantısı gizlenir.
    expect(find.text('Arşivlenen reçeteler (1)'), findsNothing);

    await tester.enterText(find.byType(SearchBar), 'r002');
    await tester.pumpAndSettle();
    expect(_gorunenKodlar(tester), ['R002']);

    await tester.enterText(find.byType(SearchBar), 'İNCİ');
    await tester.pumpAndSettle();
    expect(_gorunenKodlar(tester), ['R001']);

    await tester.enterText(find.byType(SearchBar), 'xyz');
    await tester.pumpAndSettle();
    expect(_gorunenKodlar(tester), isEmpty);
    expect(find.text(Metinler.sonucYok), findsOneWidget);
    expect(find.text(Metinler.aramaSonucYok('xyz')), findsOneWidget);
    expect(find.text(Metinler.filtreleriTemizle), findsNothing);

    await tester.tap(find.byTooltip(Metinler.temizle));
    await tester.pumpAndSettle();
    expect(_gorunenKodlar(tester), ['R001', 'R002', 'R003']);
    expect(find.byTooltip(Metinler.temizle), findsNothing);
    expect(find.text('Arşivlenen reçeteler (1)'), findsOneWidget);
  });

  testWidgets('Baz malzeme çipi: yalnız kullanılan bazlar, tek seçim',
      (tester) async {
    await _ac(tester, await _depo());

    await tester.tap(find.widgetWithText(FilterChip, Metinler.filtreBaz));
    await tester.pumpAndSettle();
    final sayfa = find.byType(BottomSheet);
    expect(sayfa, findsOneWidget);
    final secenekler = [
      for (final t in tester.widgetList<Text>(
        find.descendant(of: sayfa, matching: find.byType(Text)),
      ))
        t.data,
    ];
    // Başlık, Tümü, sonra koda göre: PVC-AIR, TPR. Arşivdeki reçetenin
    // bazı (PVC-MIK) seçenek değildir.
    expect(secenekler, ['Baz malzeme', 'Tümü', 'PVC Airblow', 'TPR']);
    await tester.tap(find.descendant(of: sayfa, matching: find.text('TPR')));
    await tester.pumpAndSettle();

    expect(find.byType(BottomSheet), findsNothing);
    expect(_gorunenKodlar(tester), ['R001', 'R003']);
    expect(find.text('Baz: TPR'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Baz malzeme filtresi, TPR'),
      findsOneWidget,
    );
    expect(find.text('Arşivlenen reçeteler (1)'), findsNothing);

    await _ciptenSec(tester, 'Baz: TPR', Metinler.tumu);
    expect(_gorunenKodlar(tester), ['R001', 'R002', 'R003']);
    expect(find.text(Metinler.filtreBaz), findsOneWidget);
  });

  testWidgets('Renk ailesi çipi: B8 sırasıyla, renk kutucuğuyla',
      (tester) async {
    await _ac(tester, await _depo());

    await tester.tap(find.widgetWithText(FilterChip, Metinler.filtreRenk));
    await tester.pumpAndSettle();
    final sayfa = find.byType(BottomSheet);
    final secenekler = [
      for (final t in tester.widgetList<Text>(
        find.descendant(of: sayfa, matching: find.byType(Text)),
      ))
        t.data,
    ];
    expect(secenekler, ['Renk ailesi', 'Tümü', 'Siyah', 'Kırmızı', 'Mavi']);
    expect(
        find.descendant(of: sayfa, matching: find.text('Beyaz')), findsNothing);

    await tester.tap(find.descendant(of: sayfa, matching: find.text('Mavi')));
    await tester.pumpAndSettle();
    expect(_gorunenKodlar(tester), ['R001']);
    expect(find.text('Renk: Mavi'), findsOneWidget);
  });

  testWidgets('"Şu an yapılabilir" açılıp kapanır; boş reçete sayılmaz',
      (tester) async {
    await _ac(tester, await _depo());

    await tester
        .tap(find.widgetWithText(FilterChip, Metinler.filtreYapilabilir));
    await tester.pumpAndSettle();
    expect(_gorunenKodlar(tester), ['R001']);
    expect(
      tester
          .widget<FilterChip>(
            find.widgetWithText(FilterChip, Metinler.filtreYapilabilir),
          )
          .selected,
      isTrue,
    );

    await tester
        .tap(find.widgetWithText(FilterChip, Metinler.filtreYapilabilir));
    await tester.pumpAndSettle();
    expect(_gorunenKodlar(tester), ['R001', 'R002', 'R003']);
  });

  testWidgets(
      'Filtre sonucu yok: "Filtreleri temizle" arama ve çipleri sıfırlar',
      (tester) async {
    await _ac(tester, await _depo());

    await tester.enterText(find.byType(SearchBar), 'r');
    await _ciptenSec(tester, Metinler.filtreBaz, 'PVC Airblow');
    await tester
        .tap(find.widgetWithText(FilterChip, Metinler.filtreYapilabilir));
    await tester.pumpAndSettle();

    expect(_gorunenKodlar(tester), isEmpty);
    expect(find.text(Metinler.filtreSonucYok), findsOneWidget);
    // Arama ve çipler görünür kalır.
    expect(find.byType(SearchBar), findsOneWidget);
    expect(find.byType(FilterChip), findsNWidgets(3));

    await tester.tap(find.text(Metinler.filtreleriTemizle));
    await tester.pumpAndSettle();
    expect(_gorunenKodlar(tester), ['R001', 'R002', 'R003']);
    expect(find.text('Baz: PVC Airblow'), findsNothing);
    expect(
      tester
          .widget<FilterChip>(
            find.widgetWithText(FilterChip, Metinler.filtreYapilabilir),
          )
          .selected,
      isFalse,
    );
    expect(find.byTooltip(Metinler.temizle), findsNothing);
  });

  testWidgets('Süzgeçler sekme değişince korunur', (tester) async {
    await _ac(tester, await _depo());
    await _ciptenSec(tester, Metinler.filtreBaz, 'TPR');
    await tester.tap(find.byIcon(Icons.palette_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.receipt_long_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Baz: TPR'), findsOneWidget);
    expect(_gorunenKodlar(tester), ['R001', 'R003']);
  });

  testWidgets('Hiç reçete yok: boş durum, arama ve çip yok', (tester) async {
    await _ac(tester, await _depo(receteler: false));

    expect(find.text(Metinler.recetelerBosBaslik), findsOneWidget);
    expect(find.text(Metinler.recetelerBosAciklama), findsOneWidget);
    expect(find.byType(SearchBar), findsNothing);
    expect(find.byType(FilterChip), findsNothing);
    expect(find.text(Metinler.yeniRecete), findsOneWidget);
  });

  testWidgets('Tümü arşivde: "Listede reçete yok" ve arşive giden buton',
      (tester) async {
    await _ac(tester, await _depo(hepsiArsivde: true));

    expect(find.text(Metinler.listedeReceteYokBaslik), findsOneWidget);
    expect(find.byType(SearchBar), findsNothing);
    await tester
        .tap(find.widgetWithText(TextButton, 'Arşivlenen reçeteler (4)'));
    await tester.pumpAndSettle();

    expect(find.text(Metinler.receteArsiviBaslik), findsOneWidget);
    expect(_gorunenKodlar(tester), ['R001', 'R002', 'R003', 'R004']);
  });

  testWidgets('Arşiv sayfası: arşivdeki satırlar, ", arşivde" etiketi',
      (tester) async {
    await _ac(tester, await _depo());

    await tester.tap(find.text('Arşivlenen reçeteler (1)'));
    await tester.pumpAndSettle();

    expect(find.text(Metinler.receteArsiviBaslik), findsOneWidget);
    expect(_gorunenKodlar(tester), ['R004']);
    expect(find.byType(SearchBar), findsNothing);
    expect(find.byType(FloatingActionButton), findsNothing);
    expect(
      find.bySemanticsLabel(
        'Kar Beyazı, R004, PVC Mikrolayt, 0 pigment, Deneme, arşivde',
      ),
      findsOneWidget,
    );

    // Satıra dokununca detay yolu açılır.
    await tester.tap(find.text('Kar Beyazı'));
    await tester.pumpAndSettle();
    // Detayın başlığı reçete kodudur (TASARIM 9.6).
    expect(find.widgetWithText(AppBar, 'R004'), findsOneWidget);
  });

  testWidgets('Boş arşiv sayfası', (tester) async {
    await _ac(tester, await _depo(arsivli: false));
    expect(find.text('Arşivlenen reçeteler (0)'), findsNothing);

    GoRouter.of(tester.element(find.byType(RecetelerEkrani)))
        .go(Yollar.receteArsiv);
    await tester.pumpAndSettle();
    expect(find.text(Metinler.arsivBosBaslik), findsOneWidget);
    expect(find.text(Metinler.receteArsivBosAciklama), findsOneWidget);
  });

  testWidgets('Satır detayı, FAB yeni reçete formunu açar', (tester) async {
    await _ac(tester, await _depo());

    await tester.tap(find.text('Lacivert Mat'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'R001'), findsOneWidget);
    // Detay sekme dalındadır: alt menü görünür.
    expect(find.byType(NavigationBar), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Lacivert Mat'), findsOneWidget);

    await tester.tap(find.text(Metinler.yeniRecete));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, Metinler.yeniRecete), findsOneWidget);
    // Form kök gezgindedir: alt menü yok.
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('Akış hatası: HataDurumu', (tester) async {
    final depo = await _depo()
      ..izleHatasi = true;
    await _ac(tester, depo);
    expect(find.byType(HataDurumu), findsOneWidget);
  });
}
