// K2 kapanışı UI test turu (docs/test-raporlari/ui-k2-2026-12-06.md):
// reçete listesi / arama / süzgeçler / arşiv, reçete formu ve reçete detay
// ekranlarında uçtan uca akış, çift dokunuş, çıkış koruması, ekran okuyucu
// etiketleri, erişilebilirlik kılavuzları, dar ekran + büyük yazı ve geniş
// ekran denetimleri (docs/TASARIM.md bölüm 9).
// En sondaki `skip:` testler açık bulguların beklenen davranışıdır; bulgu
// düzeltilince `skip` kaldırılır.

import 'dart:io';

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/router/yonlendirici.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/widgets/arsiv_bilgi_kutusu.dart';
import 'package:renk_recetesi/core/widgets/hata_durumu.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';
import 'package:renk_recetesi/features/receteler/recete_arsiv_ekrani.dart';
import 'package:renk_recetesi/features/receteler/recete_detay_ekrani.dart';
import 'package:renk_recetesi/features/receteler/recete_formu_ekrani.dart';
import 'package:renk_recetesi/features/receteler/recete_satiri.dart';
import 'package:renk_recetesi/features/receteler/receteler_ekrani.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';

import '../yardimcilar/bellek_baz_malzeme_deposu.dart';
import '../yardimcilar/bellek_pigment_deposu.dart';
import '../yardimcilar/bellek_recete_deposu.dart';
import '../yardimcilar/test_uygulamasi.dart';

const _uzun = Size(400, 2400);
const _kucukIphone = Size(320, 568);
const _genisWeb = Size(1280, 800);

final _tpr = ornekBazMalzeme(kod: 'TPR', ad: 'TPR');
final _air = ornekBazMalzeme(
  kod: 'PVC-AIR',
  ad: 'PVC Airblow',
  tip: BazMalzemeTipi.pvc_airblow,
);
final _p1 = ornekPigment(kod: 'P001', ad: 'Ultramarin Mavi');
final _p2 = ornekPigment(kod: 'P002', ad: 'Titan Beyazı', stokta: false);
final _p3 = ornekPigment(kod: 'P003', ad: 'Karbon Siyahı');

class _Depolar {
  _Depolar({List<Pigment>? pigmentler})
      : pigmentler = BellekPigmentDeposu(pigmentler ?? [_p1, _p2, _p3]),
        bazlar = BellekBazMalzemeDeposu([_tpr, _air]) {
    receteler = BellekReceteDeposu(pigmentler: this.pigmentler, bazlar: bazlar);
  }

  final BellekPigmentDeposu pigmentler;
  final BellekBazMalzemeDeposu bazlar;
  late final BellekReceteDeposu receteler;

  Future<String> ekle({
    String kod = 'R001',
    String renkAdi = 'Lacivert Mat',
    RenkAilesi renkAilesi = RenkAilesi.mavi,
    String? bazId,
    ReceteDurumu durum = ReceteDurumu.deneme,
    List<(Pigment, double)> kalemler = const [],
    String? musteri,
    DateTime? tarih,
    double? numune,
    String? notlar,
    bool arsivde = false,
  }) async {
    final d = await receteler.ekle(
      ReceteGirdisi(
        kod: kod,
        renkAdi: renkAdi,
        renkAilesi: renkAilesi,
        bazMalzemeId: bazId ?? _tpr.id,
        durum: durum,
        musteri: musteri,
        tarih: tarih,
        numuneKalinligiMm: numune,
        notlar: notlar,
        kalemler: [
          for (final (p, phr) in kalemler)
            ReceteKalemGirdisi(pigmentId: p.id, oranPhr: phr),
        ],
      ),
    );
    if (arsivde) await receteler.arsivle(d.recete.id);
    return d.recete.id;
  }

  /// Liste, arşiv ve detay için tipik veri: iki etkin, bir arşivli reçete.
  Future<String> tipik() async {
    final id = await ekle(
      kalemler: [(_p1, 1.25), (_p2, 2.5)],
      musteri: 'Örnek Ayakkabı',
      tarih: DateTime.utc(2026, 12, 6),
      numune: 2.5,
      notlar: 'Parlak yüzey.',
    );
    await ekle(
      kod: 'R002',
      renkAdi: 'Kırmızı Parlak',
      renkAilesi: RenkAilesi.kirmizi,
      bazId: _air.id,
      durum: ReceteDurumu.onayli,
      kalemler: [(_p3, 0.5)],
    );
    await ekle(
      kod: 'R003',
      renkAdi: 'Kar Beyazı',
      renkAilesi: RenkAilesi.beyaz,
      arsivde: true,
    );
    return id;
  }
}

Future<void> _ac(
  WidgetTester tester,
  _Depolar d, {
  Size boyut = _uzun,
  double? yaziOlcegi,
}) async {
  tester.view.physicalSize = boyut;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  if (yaziOlcegi != null) {
    tester.platformDispatcher.textScaleFactorTestValue = yaziOlcegi;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }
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
    tester.element(find.byType(Scaffold).first),
  );
  kap.read(yonlendiriciProvider).go(yol);
  await tester.pumpAndSettle();
}

Future<void> _dokun(WidgetTester tester, Finder bulucu) async {
  await tester.ensureVisible(bulucu);
  await tester.pumpAndSettle();
  await tester.tap(bulucu);
  await tester.pumpAndSettle();
}

Finder _alan(String etiket) => find.widgetWithText(TextFormField, etiket);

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

Finder _sayfada(Finder bulucu) =>
    find.descendant(of: find.byType(BottomSheet), matching: bulucu);

Future<void> _pigmentEkle(WidgetTester tester, String metin) async {
  await _dokun(tester, find.text(Metinler.pigmentEkle));
  await tester.tap(_sayfada(find.text(metin)));
  await tester.pumpAndSettle();
}

Future<void> _kaydet(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(FilledButton, Metinler.kaydet));
  await tester.pumpAndSettle();
}

Future<void> _geri(WidgetTester tester) async {
  await tester.tap(find.byType(BackButton));
  await tester.pumpAndSettle();
}

Finder _ekranda<T>() => find.byType(T, skipOffstage: false);

Finder get _miktarAlani => find.widgetWithText(TextField, Metinler.bazMiktari);

/// Flutter SDK'daki Roboto dosyalarını "Roboto" ailesi olarak yükler; test
/// yazı tipi her karakteri 1 em çizdiği için taşma denetimini gerçek
/// genişliklerle yapmaya yarar. Dosyalar bulunamazsa `false`.
Future<bool> _robotoYukle() async {
  // flutter_tester: <FLUTTER_ROOT>/bin/cache/artifacts/engine/<plt>/...
  final motor = File(Platform.resolvedExecutable).parent;
  final klasor = Directory(
    '${motor.parent.parent.path}${Platform.pathSeparator}material_fonts',
  );
  if (!klasor.existsSync()) return false;
  final dosyalar = [
    for (final ad in [
      'Roboto-Regular.ttf',
      'Roboto-Medium.ttf',
      'Roboto-Bold.ttf'
    ])
      File('${klasor.path}${Platform.pathSeparator}$ad'),
  ].where((f) => f.existsSync()).toList();
  if (dosyalar.isEmpty) return false;
  // Uygulama yazı ailesi vermez (platform varsayılanı); testte varsayılan
  // aile "FlutterTest"tir. Roboto ikisine de yüklenir.
  for (final aile in ['Roboto', 'FlutterTest']) {
    final yukleyici = FontLoader(aile);
    for (final f in dosyalar) {
      yukleyici
          .addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await yukleyici.load();
  }
  return true;
}

void main() {
  group('Uçtan uca akış (TASARIM 9.3–9.6)', () {
    testWidgets(
        'yeni → detay → düzenle → arşivle → arşivden çıkar → listeye dönüş',
        (tester) async {
      final d = _Depolar();
      await _ac(tester, d);
      expect(find.text(Metinler.recetelerBosBaslik), findsOneWidget);

      // Yeni reçete: FAB → form (3 dokunuşta formdayız: 1).
      await _dokun(tester, find.text(Metinler.yeniRecete));
      expect(find.byType(ReceteFormuEkrani), findsOneWidget);
      await _yaz(tester, _alan(Metinler.kod), 'r010');
      await _yaz(tester, _alan(Metinler.renkAdi), 'Lacivert Mat');
      await _sec<RenkAilesi>(tester, 'Mavi');
      await _sec<String>(tester, 'TPR');
      await _pigmentEkle(tester, 'P001 · Ultramarin Mavi');
      await _yaz(tester, _alan(Metinler.oran), '1,25');
      await _kaydet(tester);

      // Form yeni reçetenin detayıyla değişir.
      expect(find.byType(ReceteDetayEkrani), findsOneWidget);
      expect(_ekranda<ReceteFormuEkrani>(), findsNothing);
      expect(find.text('R010'), findsWidgets);
      expect(find.text(Metinler.eklendi('R010')), findsOneWidget);

      // Miktar hesabı (kg, K6).
      await _yaz(tester, _miktarAlani, '1000');
      // Kalem satırı ve (tek kalem olduğu için) toplam satırı.
      expect(find.text('12,5 kg'), findsNWidgets(2));

      // Düzenle → kaydet → detaya dönüş; girilen miktar sayfada korunur.
      await _dokun(tester, find.text(Metinler.duzenleButonu));
      expect(find.text(Metinler.receteyiDuzenle), findsOneWidget);
      await _yaz(tester, _alan(Metinler.renkAdi), 'Lacivert Parlak');
      await _kaydet(tester);
      expect(find.byType(ReceteDetayEkrani), findsOneWidget);
      expect(find.text('Lacivert Parlak'), findsOneWidget);
      expect(find.text(Metinler.kaydedildi('R010')), findsOneWidget);
      expect(find.text('12,5 kg'), findsNWidgets(2));

      // Arşivle → onay → liste; liste boş, arşive giden buton.
      await _dokun(tester, find.text(Metinler.arsivle));
      expect(find.text(Metinler.receteArsivleOnayBaslik), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.text(Metinler.arsivle),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(RecetelerEkrani), findsOneWidget);
      expect(find.byType(ReceteDetayEkrani), findsNothing);
      expect(find.text(Metinler.arsivlendi('R010')), findsOneWidget);
      expect(find.text(Metinler.listedeReceteYokBaslik), findsOneWidget);

      // Arşiv → detay (arşiv hâli) → arşivden çıkar → sayfada kalınır.
      await _dokun(tester, find.text(Metinler.arsivlenenReceteler(1)));
      expect(find.byType(ReceteArsivEkrani), findsOneWidget);
      await _dokun(tester, find.text('Lacivert Parlak'));
      expect(find.byType(ArsivBilgiKutusu), findsOneWidget);
      await _dokun(tester, find.text(Metinler.arsivdenCikar));
      expect(find.byType(ArsivBilgiKutusu), findsNothing);
      expect(find.text(Metinler.arsivle), findsOneWidget);
      expect(find.text(Metinler.arsivdenCikarildi('R010')), findsOneWidget);

      // Geri: arşiv (artık boş) → liste (reçete geri geldi).
      await _geri(tester);
      expect(find.byType(ReceteArsivEkrani), findsOneWidget);
      expect(find.text(Metinler.arsivBosBaslik), findsOneWidget);
      await _geri(tester);
      expect(find.byType(RecetelerEkrani), findsOneWidget);
      expect(find.byType(ReceteSatiri), findsOneWidget);
    });

    testWidgets('yeni reçete kaydından sonra geri listeye döner',
        (tester) async {
      final d = _Depolar();
      await _ac(tester, d);
      await _dokun(tester, find.text(Metinler.yeniRecete));
      await _yaz(tester, _alan(Metinler.kod), 'R020');
      await _yaz(tester, _alan(Metinler.renkAdi), 'Gri');
      await _sec<RenkAilesi>(tester, 'Gri');
      await _sec<String>(tester, 'TPR');
      await _kaydet(tester);
      expect(find.byType(ReceteDetayEkrani), findsOneWidget);

      await _geri(tester);
      expect(find.byType(RecetelerEkrani), findsOneWidget);
      expect(_ekranda<ReceteFormuEkrani>(), findsNothing);
      expect(_ekranda<ReceteDetayEkrani>(), findsNothing);
    });

    testWidgets('detayda Arşivle onayında "Vazgeç" hiçbir şey değiştirmez',
        (tester) async {
      final d = _Depolar();
      final id = await d.ekle(kalemler: [(_p1, 1)]);
      await _ac(tester, d);
      await _git(tester, Yollar.receteDetay(id));

      await _dokun(tester, find.text(Metinler.arsivle));
      await tester.tap(find.text(Metinler.vazgec));
      await tester.pumpAndSettle();
      expect(find.byType(ReceteDetayEkrani), findsOneWidget);
      expect((await d.receteler.getir(id))!.recete.arsivlendi, isFalse);
    });

    testWidgets('arşivle bilgi çubuğundaki "Geri al" reçeteyi listeye getirir',
        (tester) async {
      final d = _Depolar();
      await d.ekle(kalemler: [(_p1, 1)]);
      await _ac(tester, d);
      await _dokun(tester, find.text('Lacivert Mat'));
      await _dokun(tester, find.text(Metinler.arsivle));
      await tester.tap(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.text(Metinler.arsivle),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ReceteSatiri), findsNothing);

      await tester.tap(find.text(Metinler.geriAl));
      await tester.pumpAndSettle();
      expect(find.byType(ReceteSatiri), findsOneWidget);
    });
  });

  group('Çift dokunuş (UI-201 kalıbı reçetelerde)', () {
    Future<void> ciftDokun(WidgetTester tester, Finder bulucu) async {
      await tester.ensureVisible(bulucu);
      await tester.pumpAndSettle();
      await tester.tap(bulucu);
      await tester.tap(bulucu);
      await tester.pumpAndSettle();
    }

    testWidgets('satır, FAB, arşiv bağlantısı ve Düzenle bir kez açar',
        (tester) async {
      final d = _Depolar();
      await d.tipik();
      await _ac(tester, d);

      await ciftDokun(tester, find.text('Lacivert Mat'));
      expect(_ekranda<ReceteDetayEkrani>(), findsOneWidget);

      await ciftDokun(tester, find.text(Metinler.duzenleButonu));
      expect(_ekranda<ReceteFormuEkrani>(), findsOneWidget);
      await _geri(tester);
      await _geri(tester);
      expect(find.byType(RecetelerEkrani), findsOneWidget);

      await ciftDokun(tester, find.text(Metinler.yeniRecete));
      expect(_ekranda<ReceteFormuEkrani>(), findsOneWidget);
      await _geri(tester);

      await ciftDokun(tester, find.text(Metinler.arsivlenenReceteler(1)));
      expect(_ekranda<ReceteArsivEkrani>(), findsOneWidget);
      await ciftDokun(tester, find.text('Kar Beyazı'));
      expect(_ekranda<ReceteDetayEkrani>(), findsOneWidget);
    });
  });

  group('Çıkış koruması (TASARIM 7.4, 9.5.4)', () {
    testWidgets('yalnız kalem eklemek de değişiktir: Vazgeç korur, Çık atar',
        (tester) async {
      final d = _Depolar();
      final id = await d.ekle(kalemler: [(_p1, 1)]);
      await _ac(tester, d);
      await _git(tester, Yollar.receteDetay(id));
      await _dokun(tester, find.text(Metinler.duzenleButonu));

      await _pigmentEkle(tester, 'P003 · Karbon Siyahı');
      await _geri(tester);
      expect(find.text(Metinler.kaydetmedenCikBaslik), findsOneWidget);
      await tester.tap(find.text(Metinler.vazgec));
      await tester.pumpAndSettle();
      expect(find.byType(ReceteFormuEkrani), findsOneWidget);
      expect(find.textContaining('P003 · Karbon Siyahı'), findsOneWidget);

      await _geri(tester);
      await tester.tap(find.text(Metinler.cik));
      await tester.pumpAndSettle();
      expect(find.byType(ReceteDetayEkrani), findsOneWidget);
      expect((await d.receteler.getir(id))!.kalemler, hasLength(1));
    });

    testWidgets('kalemi kaldırıp "Geri al" ile geri koyunca soru sorulmaz',
        (tester) async {
      final d = _Depolar();
      final id = await d.ekle(kalemler: [(_p1, 1)]);
      await _ac(tester, d);
      await _git(tester, Yollar.receteDetay(id));
      await _dokun(tester, find.text(Metinler.duzenleButonu));

      await _dokun(tester, find.text(Metinler.kaldir));
      await tester.tap(find.text(Metinler.geriAl));
      await tester.pumpAndSettle();
      await _geri(tester);
      expect(find.text(Metinler.kaydetmedenCikBaslik), findsNothing);
      expect(find.byType(ReceteDetayEkrani), findsOneWidget);
    });

    testWidgets('web adres değişikliği (onExit): değişiklik varsa sorulur',
        (tester) async {
      final d = _Depolar();
      await _ac(tester, d);
      await _dokun(tester, find.text(Metinler.yeniRecete));
      await _yaz(tester, _alan(Metinler.kod), 'R030');

      final kap = ProviderScope.containerOf(
        tester.element(find.byType(ReceteFormuEkrani)),
      );
      kap.read(yonlendiriciProvider).go(Yollar.pigmentler);
      await tester.pumpAndSettle();
      expect(find.text(Metinler.kaydetmedenCikBaslik), findsOneWidget);
      await tester.tap(find.text(Metinler.vazgec));
      await tester.pumpAndSettle();
      expect(find.byType(ReceteFormuEkrani), findsOneWidget);
      expect(find.text('R030'), findsOneWidget);
    });
  });

  group('Ekran okuyucu etiketleri (TASARIM 9.7)', () {
    testWidgets('liste: satır, çipler, arşiv bağlantısı', (tester) async {
      final semantik = tester.ensureSemantics();
      final d = _Depolar();
      await d.tipik();
      await _ac(tester, d);

      expect(
        tester.getSemantics(find.byType(ReceteSatiri).first),
        matchesSemantics(
          label: 'Lacivert Mat, R001, TPR, 2 pigment, Deneme, pigment eksik',
          isButton: true,
          hasTapAction: true,
          onTapHint: Metinler.ac,
        ),
      );
      expect(
        find.bySemanticsLabel(Metinler.filtreBazEtiketi(Metinler.tumu)),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(Metinler.filtreRenkEtiketi(Metinler.tumu)),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(Metinler.filtreYapilabilirEtiketi),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(Metinler.receteArsivBaglantiEtiketi(1)),
        findsOneWidget,
      );
      semantik.dispose();
    });

    testWidgets('detay: kalem satırı ve toplam satırı miktar/phr okur',
        (tester) async {
      final semantik = tester.ensureSemantics();
      final d = _Depolar();
      final id = await d.tipik();
      await _ac(tester, d);
      await _git(tester, Yollar.receteDetay(id));
      await _yaz(tester, _miktarAlani, '1000');

      expect(
        find.bySemanticsLabel('P001 Ultramarin Mavi, 12,5 kilogram, 1,25 phr'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          'P002 Titan Beyazı, 25 kilogram, 2,5 phr, stokta yok',
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          'Toplam pigment, 2 pigment, 37,5 kilogram, 3,75 phr',
        ),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Müşteri\nÖrnek Ayakkabı'), findsOneWidget);
      semantik.dispose();
    });

    testWidgets('form: kalem kartı, Kaldır, Durum grubu, tarih',
        (tester) async {
      final semantik = tester.ensureSemantics();
      final d = _Depolar();
      final id = await d.tipik();
      await _ac(tester, d);
      await _git(tester, Yollar.receteDuzenle(id));

      expect(
        find.bySemanticsLabel(
          RegExp(
              '^${Metinler.kalemKartiEtiketi('P002', 'Titan Beyazı', 'stokta yok')}'),
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(Metinler.kalemiKaldirEtiketi('P001')),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel(RegExp('^Durum')), findsWidgets);
      expect(
        find.bySemanticsLabel(RegExp('^Tarih, 06\\.12\\.2026')),
        findsOneWidget,
      );
      semantik.dispose();
    });
  });

  group('Erişilebilirlik kılavuzları (48 px, etiket, kontrast)', () {
    testWidgets('liste, süzgeç alt sayfası ve arşiv', (tester) async {
      final semantik = tester.ensureSemantics();
      final d = _Depolar();
      await d.tipik();
      await _ac(tester, d);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));

      await tester.tap(find.widgetWithText(FilterChip, Metinler.filtreRenk));
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await tester.tap(_sayfada(find.text('Mavi')));
      await tester.pumpAndSettle();
      // Seçili çip (secondaryContainer zemin) kontrastı.
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantik.dispose();
    });

    testWidgets('arşiv sayfası', (tester) async {
      final semantik = tester.ensureSemantics();
      final d = _Depolar();
      await d.tipik();
      await _ac(tester, d);
      await _dokun(tester, find.text(Metinler.arsivlenenReceteler(1)));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantik.dispose();
    });

    testWidgets('detay (miktar girilmiş) ve arşiv hâli', (tester) async {
      final semantik = tester.ensureSemantics();
      final d = _Depolar();
      final id = await d.tipik();
      await _ac(tester, d);
      await _git(tester, Yollar.receteDetay(id));
      await _yaz(tester, _miktarAlani, '1000');
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));

      await d.receteler.arsivle(id);
      await tester.pumpAndSettle();
      expect(find.byType(ArsivBilgiKutusu), findsOneWidget);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantik.dispose();
    });

    testWidgets('form (kalemli) ve pigment seçim alt sayfası', (tester) async {
      final semantik = tester.ensureSemantics();
      final d = _Depolar();
      final id = await d.tipik();
      await _ac(tester, d);
      await _git(tester, Yollar.receteDuzenle(id));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));

      await _dokun(tester, find.text(Metinler.pigmentEkle));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      semantik.dispose();
    });
  });

  // Test yazı tipi (FlutterTest) her karakteri 1 em çizer; Roboto'dan ~%80
  // geniştir. Bu grup TASARIM'ın istediği 1,3× için yeterli; 2,0× için
  // aşağıdaki Roboto grubuna bakın.
  group('Dar ekran (320x568) ve 1,3× yazı: taşma yok (test yazı tipi)', () {
    testWidgets('liste, süzgeç alt sayfası, arşiv', (tester) async {
      final d = _Depolar();
      await d.tipik();
      await _ac(tester, d, boyut: _kucukIphone, yaziOlcegi: 1.3);
      expect(tester.takeException(), isNull);

      await _dokun(tester, find.widgetWithText(FilterChip, Metinler.filtreBaz));
      expect(tester.takeException(), isNull);
      await tester.tap(_sayfada(find.text('PVC Airblow')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(ReceteSatiri), findsOneWidget);
      // Seçili çip etiketi alt satıra kayar, kesilmez.
      expect(
          find.text(Metinler.filtreBazSecili('PVC Airblow')), findsOneWidget);
    });

    testWidgets('form: tüm alanlar, kalem kartı, pigment alt sayfası',
        (tester) async {
      final d = _Depolar();
      final id = await d.tipik();
      await _ac(tester, d, boyut: _kucukIphone, yaziOlcegi: 1.3);
      await _git(tester, Yollar.receteDuzenle(id));
      expect(tester.takeException(), isNull);
      for (final etiket in [
        Metinler.durum,
        Metinler.pigmentEkle,
        Metinler.kaldir,
        Metinler.notlar,
      ]) {
        await tester.ensureVisible(find.text(etiket).first);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: etiket);
      }
      await _dokun(tester, find.text(Metinler.pigmentEkle));
      expect(tester.takeException(), isNull);
    });

    testWidgets('detay: miktar girilmiş, bilgiler', (tester) async {
      final d = _Depolar();
      final id = await d.tipik();
      await _ac(tester, d, boyut: _kucukIphone, yaziOlcegi: 1.3);
      await _git(tester, Yollar.receteDetay(id));
      await _yaz(tester, _miktarAlani, '1234,5');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text(Metinler.arsivle));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  // Flutter SDK'daki Roboto yüklenir. Tema ailesinden okunan metinler
  // (başlıklar, gövde, SegmentedButton) Roboto ile çizilir; buton temaları
  // aile vermediği için TextButton/FilledButton metinleri test yazı tipinde
  // kalır (bu yüzden 2,0× form denetimi burada yok, rapordaki hesaba bakın).
  group('Gerçek yazı tipi (Roboto): taşma ve satır kırılması', () {
    testWidgets('320x568, 2,0×: liste ve detay (10 000 kg) taşmaz',
        (tester) async {
      final roboto = await tester.runAsync(_robotoYukle) ?? false;
      if (!roboto) {
        markTestSkipped('Roboto dosyaları bulunamadı');
        return;
      }
      final d = _Depolar();
      final id = await d.tipik();
      await _ac(tester, d, boyut: _kucukIphone, yaziOlcegi: 2.0);
      expect(tester.takeException(), isNull, reason: 'liste');

      await _git(tester, Yollar.receteDetay(id));
      await _yaz(tester, _miktarAlani, '10000');
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(Metinler.toplamKarisim));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'detay');
    });

    testWidgets(
        'UI-301: 375 px ve 1,3× yazıda Durum bölümlerinin metni kelime '
        'ortasından bölünmez', (tester) async {
      final roboto = await tester.runAsync(_robotoYukle) ?? false;
      if (!roboto) {
        markTestSkipped('Roboto dosyaları bulunamadı');
        return;
      }
      final d = _Depolar();
      await _ac(tester, d, boyut: const Size(375, 667), yaziOlcegi: 1.3);
      await _dokun(tester, find.text(Metinler.yeniRecete));
      await tester.ensureVisible(find.byType(SegmentedButton<ReceteDurumu>));
      await tester.pumpAndSettle();

      // Tek satır yüksekliği: bölüm metinlerinden en kısası ("İptal").
      final tekSatir = tester.getSize(find.text('İptal')).height;
      for (final metin in ['Onaylı', 'Deneme', 'İptal']) {
        expect(
          tester.getSize(find.text(metin)).height,
          moreOrLessEquals(tekSatir),
          reason: metin,
        );
      }
    });
  });

  group('UI-306: 320 px ve 2,0× yazıda kalem kartı başlığı', () {
    testWidgets('"Kaldır" adın altına iner; ad kart genişliğinde, kesilmez '
        '(Roboto)', (tester) async {
      final roboto = await tester.runAsync(_robotoYukle) ?? false;
      if (!roboto) {
        markTestSkipped('Roboto dosyaları bulunamadı');
        return;
      }
      final d = _Depolar();
      final id = await d.tipik();
      await _ac(tester, d, boyut: _kucukIphone, yaziOlcegi: 2.0);
      await _git(tester, Yollar.receteDuzenle(id));
      final ad = find.text('P001 · Ultramarin Mavi');
      await tester.ensureVisible(ad);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final kaldir = find.ancestor(
        of: find.bySemanticsLabel(Metinler.kalemiKaldirEtiketi('P001')),
        matching: find.byType(TextButton),
      );
      final adKutusu = tester.getRect(ad);
      expect(tester.getRect(kaldir).top,
          greaterThanOrEqualTo(adKutusu.bottom - 0.5));
      // Ad, kart iç genişliğinin (320 − 2×16 kenar − 2×16 kart dolgusu) tamamını
      // kullanır; 2 satıra sığar, "…" ile kesilmez.
      expect(adKutusu.width, greaterThan(200));
      final paragraf = tester.renderObject<RenderParagraph>(ad);
      expect(paragraf.didExceedMaxLines, isFalse);
    });
  });

  group('UI-301: Durum bölümleri 320 px ve 1,0× yazıda', () {
    testWidgets('"Deneme" tek satırda kalır (Roboto)', (tester) async {
      final roboto = await tester.runAsync(_robotoYukle) ?? false;
      if (!roboto) {
        markTestSkipped('Roboto dosyaları bulunamadı');
        return;
      }
      final d = _Depolar();
      await _ac(tester, d, boyut: _kucukIphone, yaziOlcegi: 1.0);
      await _dokun(tester, find.text(Metinler.yeniRecete));
      await tester.ensureVisible(find.byType(SegmentedButton<ReceteDurumu>));
      await tester.pumpAndSettle();
      final tekSatir = tester.getSize(find.text('İptal')).height;
      for (final metin in ['Onaylı', 'Deneme', 'İptal']) {
        expect(
          tester.getSize(find.text(metin)).height,
          moreOrLessEquals(tekSatir),
          reason: metin,
        );
      }
      expect(tester.takeException(), isNull);
    });
  });

  group('Geniş web (1280 px): 640 px içerik alanı', () {
    testWidgets('liste, FAB ve detay', (tester) async {
      final d = _Depolar();
      await d.tipik();
      await _ac(tester, d, boyut: _genisWeb);

      final satir = tester.getRect(find.byType(ReceteSatiri).first);
      expect(satir.left, moreOrLessEquals(320));
      expect(satir.width, moreOrLessEquals(640));
      final fab = tester.getRect(find.byType(FloatingActionButton));
      expect(fab.right, moreOrLessEquals(960 - 16));

      await _dokun(tester, find.text('Lacivert Mat'));
      final miktar = tester.getRect(_miktarAlani);
      expect(miktar.left, moreOrLessEquals(336));
      expect(miktar.width, moreOrLessEquals(608));
      final duzenle = tester.getRect(find.text(Metinler.duzenleButonu));
      expect(duzenle.right, lessThanOrEqualTo(960));
      expect(duzenle.right, greaterThan(900));
    });

    testWidgets('form alanları ve Kaydet 640 px alanda', (tester) async {
      final d = _Depolar();
      await _ac(tester, d, boyut: _genisWeb);
      await _dokun(tester, find.text(Metinler.yeniRecete));

      final kod = tester.getRect(_alan(Metinler.kod));
      expect(kod.left, moreOrLessEquals(336));
      expect(kod.width, moreOrLessEquals(608));
      final kaydet =
          tester.getRect(find.widgetWithText(FilledButton, Metinler.kaydet));
      expect(kaydet.left, moreOrLessEquals(336));
      expect(kaydet.width, moreOrLessEquals(608));
    });
  });

  group('Hata ve yeniden deneme', () {
    testWidgets('liste akış hatası: HataDurumu, Tekrar dene sonrası liste',
        (tester) async {
      final d = _Depolar();
      await d.tipik();
      d.receteler.izleHatasi = true;
      await _ac(tester, d);
      expect(find.byType(HataDurumu), findsOneWidget);

      d.receteler.izleHatasi = false;
      await tester.tap(find.text(Metinler.tekrarDene));
      await tester.pumpAndSettle();
      expect(find.byType(ReceteSatiri), findsNWidgets(2));
    });
  });

  // K2'de düzeltilen bulgular (UI-302 – UI-305).
  group('Bulgular (UI-302 – UI-305)', () {
    testWidgets(
        'UI-302: süzgeç alt sayfasında zaten seçili seçeneğe dokunmak da '
        'sayfayı kapatır', (tester) async {
      final d = _Depolar();
      await d.tipik();
      await _ac(tester, d);
      await tester.tap(find.widgetWithText(FilterChip, Metinler.filtreBaz));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);

      await tester.tap(_sayfada(find.text(Metinler.tumu)));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
    });

    testWidgets(
        'UI-303: Tarih alanı ekran okuyucuda dokunulabilir, "Tarih seç" '
        'ipuçlu ve tarihi bir kez okur', (tester) async {
      final semantik = tester.ensureSemantics();
      final d = _Depolar();
      final id = await d.tipik();
      await _ac(tester, d);
      await _git(tester, Yollar.receteDuzenle(id));

      final dugum = tester.getSemantics(
        find.bySemanticsLabel(
            RegExp('^${Metinler.tarihEtiketi('06.12.2026')}')),
      );
      expect(
        dugum,
        isSemantics(
          isTextField: true,
          hasTapAction: true,
          onTapHint: Metinler.tarihSec,
          // "×" bu düğümde "Tarihi temizle" eylemi.
          customActions: const [
            CustomSemanticsAction(label: Metinler.tarihiTemizle),
          ],
        ),
      );
      expect(
        RegExp('06\\.12\\.2026')
            .allMatches('${dugum.label} ${dugum.value}')
            .length,
        1,
      );
      semantik.dispose();
    });

    testWidgets(
        'UI-303: "Tarihi temizle" eylemi tarihi siler; klavyede Enter seçiciyi '
        'açar', (tester) async {
      final semantik = tester.ensureSemantics();
      final d = _Depolar();
      final id = await d.tipik();
      await _ac(tester, d);
      await _git(tester, Yollar.receteDuzenle(id));

      final tarih = find.bySemanticsLabel(
          RegExp('^${Metinler.tarihEtiketi('06.12.2026')}'));
      await tester.ensureVisible(tarih);
      await tester.pumpAndSettle();

      // Ekran okuyucu dokunuşu tarih seçiciyi açar.
      tester.semantics.tap(find.semantics
          .byLabel(RegExp('^${Metinler.tarihEtiketi('06.12.2026')}')));
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsOneWidget);
      Navigator.of(tester.element(find.byType(DatePickerDialog))).pop();
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsNothing);

      tester.semantics.customAction(
        find.semantics
            .byLabel(RegExp('^${Metinler.tarihEtiketi('06.12.2026')}')),
        const CustomSemanticsAction(label: Metinler.tarihiTemizle),
      );
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel(RegExp('^${Metinler.tarihEtiketi(null)}')),
        findsOneWidget,
      );

      // Web klavyesi: alan odak alır, Enter tarih seçiciyi açar.
      final kutu = find.ancestor(
        of: _alan(Metinler.tarih),
        matching: find.byType(InkWell),
      );
      tester.widget<InkWell>(kutu.first).focusNode!.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsOneWidget);
      semantik.dispose();
    });

    testWidgets(
        'UI-304: kalem kartında pigment adı bir kez, oran alanı "Oran, phr"; '
        '"Durum" bir kez; "Toplam karışım" kilogram okunur', (tester) async {
      final semantik = tester.ensureSemantics();
      final d = _Depolar();
      final id = await d.tipik();
      await _ac(tester, d);
      await _git(tester, Yollar.receteDuzenle(id));

      expect(
        find.bySemanticsLabel(RegExp('P001 · Ultramarin Mavi')),
        findsNothing,
        reason: 'kart etiketi "Pigment: P001 Ultramarin Mavi" yeterli',
      );
      expect(find.bySemanticsLabel(RegExp(r'Oran, phr')), findsNWidgets(2));
      expect(find.bySemanticsLabel(Metinler.durum), findsOneWidget);

      await _git(tester, Yollar.receteDetay(id));
      await _yaz(tester, _miktarAlani, '1000');
      expect(
        find.bySemanticsLabel(RegExp('${Metinler.toplamKarisim}.*kilogram')),
        findsOneWidget,
      );
      semantik.dispose();
    });

    // Proje müdürü kararı: süzgeç "Tümü"ye döner (adı göstermek yerine).
    testWidgets(
        'UI-305: seçili baz artık etkin reçetede yoksa baz süzgeci "Tümü"ye '
        'döner', (tester) async {
      final d = _Depolar();
      await d.tipik();
      await _ac(tester, d);
      await tester.tap(find.widgetWithText(FilterChip, Metinler.filtreBaz));
      await tester.pumpAndSettle();
      await tester.tap(_sayfada(find.text('PVC Airblow')));
      await tester.pumpAndSettle();
      expect(
          find.text(Metinler.filtreBazSecili('PVC Airblow')), findsOneWidget);

      // PVC Airblow'lu tek reçete (R002) başka yerden arşivlenir.
      final r002 = (await d.receteler.izle().first)
          .firstWhere((r) => r.recete.kod == 'R002');
      await d.receteler.arsivle(r002.recete.id);
      await tester.pumpAndSettle();

      expect(find.text(Metinler.sonucYok), findsNothing);
      expect(
          find.text(Metinler.filtreBazSecili('PVC Airblow')), findsNothing);
      expect(find.widgetWithText(FilterChip, Metinler.filtreBaz),
          findsOneWidget);
      expect(find.byType(ReceteSatiri), findsOneWidget);
    });
  });
}
