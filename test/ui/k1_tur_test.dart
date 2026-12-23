import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:renk_recetesi/app.dart';
import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/router/yonlendirici.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/widgets/hata_durumu.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme.dart';
import 'package:renk_recetesi/features/pigmentler/pigment_formu_ekrani.dart';
import 'package:renk_recetesi/features/pigmentler/sayi_bicimi.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';

import '../yardimcilar/bellek_baz_malzeme_deposu.dart';
import '../yardimcilar/bellek_pigment_deposu.dart';
import '../yardimcilar/test_uygulamasi.dart';

// K1 kapanışı UI test turu (docs/test-raporlari/ui-k1-2026-12-06.md):
// baz malzeme ve Ayarlar ekranlarında eksik kalan denetimler (ekran okuyucu,
// hata akışları, çıkış koruması, kayıt sürerken, geniş ekran, 320 px + 1,3×
// yazı, erişilebilirlik kılavuzları) ve pigment formunda "Kaydediliyor".
// En sondaki `skip: true` testler açık bulguların beklenen davranışıdır;
// bulgu düzeltilince `skip` kaldırılır.

const _uzun = Size(400, 1600);
const _kucukIphone = Size(320, 568);
const _genisWeb = Size(1280, 800);

/// Veritabanının ilk açılıştaki varsayılan 5 kaydı (KARARLAR B9).
List<BazMalzeme> _varsayilanlar() => [
      ornekBazMalzeme(kod: 'TPR', ad: 'TPR', tip: BazMalzemeTipi.tpr),
      ornekBazMalzeme(
        kod: 'PVC-MIK',
        ad: 'PVC Mikrolayt',
        tip: BazMalzemeTipi.pvc_mikrolayt,
      ),
      ornekBazMalzeme(
        kod: 'PVC-AIR',
        ad: 'PVC Airblow',
        tip: BazMalzemeTipi.pvc_airblow,
      ),
      ornekBazMalzeme(kod: 'TPU', ad: 'TPU', tip: BazMalzemeTipi.tpu),
      ornekBazMalzeme(kod: 'DIGER', ad: 'Diğer', tip: BazMalzemeTipi.diger),
    ];

/// Varsayılanlar; TPU arşivde.
List<BazMalzeme> _tpuArsivde() => [
      ..._varsayilanlar().where((b) => b.kod != 'TPU'),
      ornekBazMalzeme(
        kod: 'TPU',
        ad: 'TPU',
        tip: BazMalzemeTipi.tpu,
        arsivlendi: true,
      ),
    ];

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

/// Kaydı bekletebilen ve arşivden çıkarmada hata verebilen baz deposu.
class _BazDeposu extends BellekBazMalzemeDeposu {
  _BazDeposu(super.baslangic);

  /// Verilirse `guncelle` bu tamamlanana kadar bekler.
  Completer<void>? kayitBekletici;

  /// `true` ise `arsivdenCikar` hata atar.
  bool cikarHatasi = false;

  @override
  Future<BazMalzeme> guncelle(
    String id,
    BazMalzemeGirdisi girdi, {
    DateTime? beklenen,
  }) async {
    final bekletici = kayitBekletici;
    if (bekletici != null) await bekletici.future;
    return super.guncelle(id, girdi, beklenen: beklenen);
  }

  @override
  Future<void> arsivdenCikar(String id) async {
    if (cikarHatasi) throw StateError('test: arşivden çıkarma hatası');
    await super.arsivdenCikar(id);
  }
}

/// Kaydı bekletebilen pigment deposu.
class _BekleyenPigmentDeposu extends BellekPigmentDeposu {
  _BekleyenPigmentDeposu(super.baslangic);

  /// Verilirse `guncelle` bu tamamlanana kadar bekler.
  Completer<void>? kayitBekletici;

  @override
  Future<Pigment> guncelle(
    String id,
    PigmentGirdisi girdi, {
    DateTime? beklenen,
  }) async {
    final bekletici = kayitBekletici;
    if (bekletici != null) await bekletici.future;
    return super.guncelle(id, girdi, beklenen: beklenen);
  }
}

/// Uygulamayı açar (Reçeteler sekmesi).
Future<void> _ac(
  WidgetTester tester, {
  Size boyut = _uzun,
  double yaziOlcegi = 1.0,
  BellekBazMalzemeDeposu? bazDeposu,
  BellekPigmentDeposu? pigmentDeposu,
}) async {
  tester.view.physicalSize = boyut;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  if (yaziOlcegi != 1.0) {
    tester.platformDispatcher.textScaleFactorTestValue = yaziOlcegi;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }
  await tester.pumpWidget(
    testUygulamasi(
      pigmentDeposu: pigmentDeposu,
      bazMalzemeDeposu: bazDeposu ?? BellekBazMalzemeDeposu(_varsayilanlar()),
    ),
  );
  await tester.pumpAndSettle();
}

/// Reçeteler → Ayarlar.
Future<void> _ayarlaraGit(WidgetTester tester) async {
  await tester.tap(find.text(Metinler.ayarlar));
  await tester.pumpAndSettle();
}

/// Reçeteler → Ayarlar → Baz malzemeler.
Future<void> _bazListesineGit(WidgetTester tester) async {
  await _ayarlaraGit(tester);
  await tester.tap(find.text(Metinler.bazMalzemeler));
  await tester.pumpAndSettle();
}

/// Alt menüden Pigmentler sekmesine geçer.
Future<void> _pigmentSekmesi(WidgetTester tester) async {
  await tester.tap(
    find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(Metinler.pigmentler),
    ),
  );
  await tester.pumpAndSettle();
}

/// Satıra / bağlantıya kaydırıp dokunur.
Future<void> _dokun(WidgetTester tester, Finder bulucu) async {
  await tester.ensureVisible(bulucu);
  await tester.pumpAndSettle();
  await tester.tap(bulucu);
  await tester.pumpAndSettle();
}

GoRouter _yonlendirici(WidgetTester tester) => ProviderScope.containerOf(
      tester.element(find.byType(RenkRecetesiUygulamasi)),
    ).read(yonlendiriciProvider);

Finder _alan(String etiket) => find.widgetWithText(TextFormField, etiket);

/// Form alanının içindeki `TextField`.
TextField _metinAlani(WidgetTester tester, String etiket) =>
    tester.widget<TextField>(
      find.descendant(of: _alan(etiket), matching: find.byType(TextField)),
    );

Future<void> _yaz(WidgetTester tester, String etiket, String metin) async {
  await tester.ensureVisible(_alan(etiket));
  await tester.enterText(_alan(etiket), metin);
  await tester.pump();
}

/// Açık düzenleme formunda "Arşivle"ye basar ve diyalogda onaylar.
Future<void> _arsivleVeOnayla(WidgetTester tester) async {
  await _dokun(tester, find.text(Metinler.arsivle));
  await tester.tap(
    find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text(Metinler.arsivle),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('Baz malzeme: ekran okuyucu (TASARIM 8.8)', () {
    testWidgets('arşiv bağlantı satırı: buton, '
        '"Arşivlenen baz malzemeler, n baz malzeme"', (tester) async {
      final semantik = tester.ensureSemantics();
      await _ac(tester, bazDeposu: BellekBazMalzemeDeposu(_tpuArsivde()));
      await _bazListesineGit(tester);

      expect(
        tester.getSemantics(find.text(Metinler.arsivlenenBazMalzemeler(1))),
        isSemantics(
          label: Metinler.bazArsivBaglantiEtiketi(1),
          isButton: true,
          hasTapAction: true,
        ),
      );
      semantik.dispose();
    });

    testWidgets('arşiv sayfasındaki satır: buton, etiket "…, arşivde"',
        (tester) async {
      final semantik = tester.ensureSemantics();
      await _ac(tester, bazDeposu: BellekBazMalzemeDeposu(_tpuArsivde()));
      await _bazListesineGit(tester);
      await _dokun(tester, find.text(Metinler.arsivlenenBazMalzemeler(1)));

      expect(
        tester.getSemantics(find.text('TPU · TPU')),
        isSemantics(
          label: 'TPU, TPU, TPU, arşivde',
          isButton: true,
          hasTapAction: true,
        ),
      );
      semantik.dispose();
    });

    testWidgets('Ayarlar satırı tek düğüm: başlık + alt yazı, dokunulabilir',
        (tester) async {
      final semantik = tester.ensureSemantics();
      await _ac(tester);
      await _ayarlaraGit(tester);

      final dugum = tester.getSemantics(find.text(Metinler.bazMalzemeler));
      expect(dugum.label, contains(Metinler.bazMalzemeler));
      expect(dugum.label, contains(Metinler.bazMalzemelerAciklama));
      expect(dugum, isSemantics(hasTapAction: true));
      expect(
        tester.getSize(find.byType(ListTile).first).height,
        greaterThanOrEqualTo(72),
      );
      semantik.dispose();
    });
  });

  group('Baz malzeme: hata akışları (TASARIM 8.5, 8.7)', () {
    testWidgets('arşiv sayfası: yüklenemezse hata durumu, "Tekrar dene" yükler',
        (tester) async {
      final depo = BellekBazMalzemeDeposu(_tpuArsivde())..izleHatasi = true;
      await _ac(tester, bazDeposu: depo);
      _yonlendirici(tester).go(Yollar.bazMalzemeArsiv);
      await tester.pumpAndSettle();

      expect(
        find.widgetWithText(AppBar, Metinler.bazMalzemeArsiviBaslik),
        findsOneWidget,
      );
      expect(find.byType(HataDurumu), findsOneWidget);

      depo.izleHatasi = false;
      await tester.tap(find.text(Metinler.tekrarDene));
      await tester.pumpAndSettle();

      expect(find.byType(HataDurumu), findsNothing);
      expect(find.text('TPU · TPU'), findsOneWidget);
    });

    testWidgets('formda arşivden çıkarma başarısız: form açık kalır',
        (tester) async {
      final depo = _BazDeposu(_tpuArsivde())..cikarHatasi = true;
      await _ac(tester, bazDeposu: depo);
      await _bazListesineGit(tester);
      await _dokun(tester, find.text(Metinler.arsivlenenBazMalzemeler(1)));
      await _dokun(tester, find.text('TPU · TPU'));

      await _dokun(tester, find.text(Metinler.arsivdenCikar));

      expect(
        find.text(Metinler.bazMalzemeArsivdenCikarilamadi),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(AppBar, Metinler.bazMalzemeyiDuzenle),
        findsOneWidget,
      );
      expect(find.text(Metinler.arsivdeBazMalzemeBilgi), findsOneWidget);
      expect(depo.kodla('TPU')!.arsivlendi, isTrue);
    });

    testWidgets('listede "Geri al" başarısız: bilgi çubuğu, kayıt arşivde',
        (tester) async {
      final depo = _BazDeposu(_varsayilanlar())..cikarHatasi = true;
      await _ac(tester, bazDeposu: depo);
      await _bazListesineGit(tester);
      await _dokun(tester, find.text('TPU · TPU'));
      await _arsivleVeOnayla(tester);

      expect(find.text(Metinler.arsivlendi('TPU')), findsOneWidget);
      await tester.tap(find.text(Metinler.geriAl));
      await tester.pumpAndSettle();

      expect(
        find.text(Metinler.bazMalzemeArsivdenCikarilamadi),
        findsOneWidget,
      );
      expect(depo.kodla('TPU')!.arsivlendi, isTrue);
      expect(find.text('TPU · TPU'), findsNothing);
      expect(find.text(Metinler.arsivlenenBazMalzemeler(1)), findsOneWidget);
    });

    testWidgets('kaydedilmemiş değişiklik varsa arşiv onayında uyarı; '
        'Vazgeç girilenleri korur', (tester) async {
      await _ac(tester);
      await _bazListesineGit(tester);
      await _dokun(tester, find.text('TPU · TPU'));
      await _yaz(tester, Metinler.ad, 'TPU Sert');

      await _dokun(tester, find.text(Metinler.arsivle));
      expect(find.text(Metinler.bazArsivleOnayBaslik), findsOneWidget);
      expect(find.text(Metinler.kaydedilmemisUyari), findsOneWidget);

      await tester.tap(find.text(Metinler.vazgec));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('TPU Sert'), findsOneWidget);
    });

    testWidgets('değişiklik yoksa arşiv onayında uyarı yok', (tester) async {
      await _ac(tester);
      await _bazListesineGit(tester);
      await _dokun(tester, find.text('TPU · TPU'));

      await _dokun(tester, find.text(Metinler.arsivle));
      expect(find.text(Metinler.bazArsivleOnayBaslik), findsOneWidget);
      expect(find.text(Metinler.kaydedilmemisUyari), findsNothing);
    });
  });

  group('Baz malzeme formu: adres değişikliği (web geri tuşu, UI-101)', () {
    testWidgets('değişiklik varsa diyalog: Vazgeç formda tutar, Çık çıkar',
        (tester) async {
      await _ac(tester);
      await _bazListesineGit(tester);
      await _dokun(tester, find.text(Metinler.yeniBazMalzeme));
      await tester.enterText(_alan(Metinler.kod), 'EVA');
      await tester.pump();

      // Tarayıcının geri tuşu yönlendiriciye yeni adres olarak gelir.
      _yonlendirici(tester).go(Yollar.bazMalzemeler);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text(Metinler.kaydetmedenCikBaslik), findsOneWidget);

      await tester.tap(find.text(Metinler.vazgec));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(
        find.widgetWithText(AppBar, Metinler.yeniBazMalzeme),
        findsOneWidget,
      );
      expect(find.text('EVA'), findsOneWidget);

      _yonlendirici(tester).go(Yollar.bazMalzemeler);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(find.text(Metinler.cik));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(
        find.widgetWithText(AppBar, Metinler.bazMalzemeler),
        findsOneWidget,
      );
      expect(find.text('TPR · TPR'), findsOneWidget);
    });

    testWidgets('değişiklik yoksa adres değişikliğinde diyalog çıkmaz',
        (tester) async {
      await _ac(tester);
      await _bazListesineGit(tester);
      await _dokun(tester, find.text('TPR · TPR'));

      _yonlendirici(tester).go(Yollar.ayarlar);
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.widgetWithText(AppBar, Metinler.ayarlar), findsOneWidget);
    });
  });

  group('Kayıt sürerken (TASARIM 4.6, 7.4, 8.6)', () {
    testWidgets('baz formu: "Kaydediliyor", alanlar pasif, geri çıkış kilitli',
        (tester) async {
      final semantik = tester.ensureSemantics();
      final bekletici = Completer<void>();
      final depo = _BazDeposu(_varsayilanlar())..kayitBekletici = bekletici;
      await _ac(tester, bazDeposu: depo);
      await _bazListesineGit(tester);
      await _dokun(tester, find.text('TPU · TPU'));
      await _yaz(tester, Metinler.ad, 'TPU Sert');

      await tester.tap(find.widgetWithText(FilledButton, Metinler.kaydet));
      // Bekleme göstergesi dönerken pumpAndSettle bitmez; tek kare yeter.
      await tester.pump();

      expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
          isNull);
      expect(find.text(Metinler.kaydet), findsNothing);
      expect(find.bySemanticsLabel(RegExp(Metinler.kaydediliyor)), findsWidgets);
      expect(_metinAlani(tester, Metinler.ad).enabled, isFalse);
      expect(
        tester
            .widget<DropdownButton<BazMalzemeTipi>>(
              find.byType(DropdownButton<BazMalzemeTipi>),
            )
            .onChanged,
        isNull,
      );

      // Geri oku kayıt sürerken formu kapatmaz, diyalog da açmaz.
      await tester.tap(find.byType(BackButton));
      await tester.pump();
      expect(find.byType(AlertDialog), findsNothing);
      expect(
        find.widgetWithText(AppBar, Metinler.bazMalzemeyiDuzenle),
        findsOneWidget,
      );

      bekletici.complete();
      await tester.pumpAndSettle();
      expect(find.text(Metinler.kaydedildi('TPU')), findsOneWidget);
      expect(find.text('TPU · TPU Sert'), findsOneWidget);
      expect(depo.kodla('TPU')!.ad, 'TPU Sert');
      semantik.dispose();
    });

    testWidgets('pigment formu: "Kaydediliyor", alanlar pasif, geri kilitli',
        (tester) async {
      final semantik = tester.ensureSemantics();
      final bekletici = Completer<void>();
      final depo = _BekleyenPigmentDeposu([_titan])
        ..kayitBekletici = bekletici;
      await _ac(tester, pigmentDeposu: depo);
      await _pigmentSekmesi(tester);
      await _dokun(tester, find.text('P001 · Titan Beyazı'));
      await _yaz(tester, Metinler.ad, 'Titan Beyazı R2');

      await tester.tap(find.widgetWithText(FilledButton, Metinler.kaydet));
      await tester.pump();

      expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
          isNull);
      expect(find.bySemanticsLabel(RegExp(Metinler.kaydediliyor)), findsWidgets);
      expect(_metinAlani(tester, Metinler.kod).enabled, isFalse);
      expect(_metinAlani(tester, Metinler.notlar).enabled, isFalse);

      await tester.tap(find.byType(BackButton));
      await tester.pump();
      expect(find.byType(AlertDialog), findsNothing);
      expect(
        find.widgetWithText(AppBar, Metinler.pigmentiDuzenle),
        findsOneWidget,
      );

      bekletici.complete();
      await tester.pumpAndSettle();
      expect(find.text(Metinler.kaydedildi('P001')), findsOneWidget);
      expect(depo.kodla('P001')!.ad, 'Titan Beyazı R2');
      semantik.dispose();
    });
  });

  group('Baz malzeme formu: odak, klavye, tip listesi (TASARIM 8.6)', () {
    testWidgets('yeni kayıtta odak Kod\'da; Enter sıradaki alana geçer',
        (tester) async {
      await _ac(tester);
      await _bazListesineGit(tester);
      await _dokun(tester, find.text(Metinler.yeniBazMalzeme));

      expect(_metinAlani(tester, Metinler.kod).autofocus, isTrue);
      expect(
        _metinAlani(tester, Metinler.kod).textInputAction,
        TextInputAction.next,
      );
      expect(
        _metinAlani(tester, Metinler.ad).textInputAction,
        TextInputAction.next,
      );
      expect(
        _metinAlani(tester, Metinler.notlar).keyboardType,
        TextInputType.multiline,
      );
      expect(
        _metinAlani(tester, Metinler.notlar).decoration?.helperText,
        Metinler.istegeBagli,
      );
      expect(_metinAlani(tester, Metinler.kod).decoration?.helperText, isNull);
    });

    testWidgets('düzenlemede otomatik odak yok', (tester) async {
      await _ac(tester);
      await _bazListesineGit(tester);
      await _dokun(tester, find.text('TPR · TPR'));

      expect(_metinAlani(tester, Metinler.kod).autofocus, isFalse);
    });

    testWidgets('tip öğeleri B8 sırasıyla, başta seçili değer yok',
        (tester) async {
      await _ac(tester);
      await _bazListesineGit(tester);
      await _dokun(tester, find.text(Metinler.yeniBazMalzeme));

      final acilir = tester.widget<DropdownButton<BazMalzemeTipi>>(
        find.byType(DropdownButton<BazMalzemeTipi>),
      );
      expect(acilir.value, isNull);
      expect(
        [for (final oge in acilir.items!) oge.value],
        const [
          BazMalzemeTipi.tpr,
          BazMalzemeTipi.tr_light,
          BazMalzemeTipi.pvc_mikrolayt,
          BazMalzemeTipi.pvc_airblow,
          BazMalzemeTipi.tpu,
          BazMalzemeTipi.diger,
        ],
      );
      expect(find.text(Metinler.secin), findsOneWidget);
    });
  });

  group('Geniş ekran 1280 px (TASARIM 8.1, 8.8)', () {
    testWidgets('Reçeteler: "Ayarlar" içerik alanının sağ kenarına hizalı',
        (tester) async {
      await _ac(tester, boyut: _genisWeb);
      final buton = find.ancestor(
        of: find.text(Metinler.ayarlar),
        matching: find.bySubtype<TextButton>(),
      );
      // Sağdan boşluk: içerik kenarı (320) + 8.
      expect(tester.getRect(buton).right, moreOrLessEquals(1280 - 320 - 8));
    });

    testWidgets('Ayarlar satırı 640 px alanda ortalı', (tester) async {
      await _ac(tester, boyut: _genisWeb);
      await _ayarlaraGit(tester);

      final satir = tester.getRect(find.byType(ListTile).first);
      expect(satir.left, moreOrLessEquals(320));
      expect(satir.width, moreOrLessEquals(640));
    });

    testWidgets('baz listesi 640 px ortada; FAB içerik alanının sağ kenarında',
        (tester) async {
      await _ac(tester, boyut: _genisWeb);
      await _bazListesineGit(tester);

      final liste = tester.getRect(find.byType(ListView));
      expect(liste.left, moreOrLessEquals(320));
      expect(liste.width, moreOrLessEquals(640));
      final fab = tester.getRect(find.byType(FloatingActionButton));
      expect(fab.right, moreOrLessEquals(liste.right - 16));
    });

    testWidgets('baz formu alanları ve "Kaydet" 640 px alanda, kenar 16',
        (tester) async {
      await _ac(tester, boyut: _genisWeb);
      await _bazListesineGit(tester);
      await _dokun(tester, find.text(Metinler.yeniBazMalzeme));

      final kod = tester.getRect(_alan(Metinler.kod));
      expect(kod.left, moreOrLessEquals(336));
      expect(kod.width, moreOrLessEquals(608));
      final kaydet =
          tester.getRect(find.widgetWithText(FilledButton, Metinler.kaydet));
      expect(kaydet.left, moreOrLessEquals(336));
      expect(kaydet.width, moreOrLessEquals(608));
    });
  });

  group('320x568 ve 1,3× yazı: taşma yok (TASARIM 2, 7.7, 8.8)', () {
    testWidgets('Ayarlar, baz listesi, arşivi ve formu', (tester) async {
      await _ac(
        tester,
        boyut: _kucukIphone,
        yaziOlcegi: 1.3,
        bazDeposu: BellekBazMalzemeDeposu(_tpuArsivde()),
      );
      await _ayarlaraGit(tester);
      expect(tester.takeException(), isNull);
      // Ayarlar satırının alt yazısı kesilmez (8.8).
      final altYazi = tester.widget<Text>(
        find.text(Metinler.bazMalzemelerAciklama),
      );
      expect(altYazi.maxLines, isNull);
      expect(altYazi.overflow, isNull);

      await tester.tap(find.text(Metinler.bazMalzemeler));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await _dokun(tester, find.text(Metinler.arsivlenenBazMalzemeler(1)));
      expect(tester.takeException(), isNull);

      await _dokun(tester, find.text('TPU · TPU'));
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text(Metinler.arsivdenCikar));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await _dokun(tester, find.text(Metinler.yeniBazMalzeme));
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(_alan(Metinler.notlar));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('pigment listesi, arşivi ve yeni pigment formu',
        (tester) async {
      await _ac(
        tester,
        boyut: _kucukIphone,
        yaziOlcegi: 1.3,
        pigmentDeposu: BellekPigmentDeposu([_titan, _ultramarin, _kromArsivde]),
      );
      await _pigmentSekmesi(tester);
      expect(tester.takeException(), isNull);

      await _dokun(tester, find.text(Metinler.arsivlenenPigmentler(1)));
      expect(tester.takeException(), isNull);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      await tester.tap(find.text(Metinler.yeniPigment));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(_alan(Metinler.notlar));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('Erişilebilirlik kılavuzları (48 px, etiket)', () {
    testWidgets('Ayarlar ve baz malzeme listesi (kontrast dahil)',
        (tester) async {
      final semantik = tester.ensureSemantics();
      await _ac(tester, bazDeposu: BellekBazMalzemeDeposu(_tpuArsivde()));

      await _ayarlaraGit(tester);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));

      await tester.tap(find.text(Metinler.bazMalzemeler));
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));

      await _dokun(tester, find.text(Metinler.arsivlenenBazMalzemeler(1)));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      semantik.dispose();
    });

    testWidgets('pigment listesi (stok anahtarlı) ve arşivi', (tester) async {
      final semantik = tester.ensureSemantics();
      await _ac(
        tester,
        pigmentDeposu: BellekPigmentDeposu([_titan, _ultramarin, _kromArsivde]),
      );
      await _pigmentSekmesi(tester);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

      await _dokun(tester, find.text(Metinler.arsivlenenPigmentler(1)));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      semantik.dispose();
    });
  });

  // Bulguların beklenen davranışı. UI-201, UI-206 ve UI-202 (K7) düzeltildi;
  // UI-202'nin ayrıntılı testi test/ui/k7_klavye_test.dart.
  group('Bulgular (UI-201, UI-202, UI-206)', () {
    testWidgets('UI-201: satıra çift dokunuş / çift tıklama formu bir kez açar',
        (tester) async {
      await _ac(tester, pigmentDeposu: BellekPigmentDeposu([_titan]));
      await _pigmentSekmesi(tester);

      await tester.tap(find.text('P001 · Titan Beyazı'));
      await tester.tap(find.text('P001 · Titan Beyazı'));
      await tester.pumpAndSettle();

      expect(
        find.byType(PigmentFormuEkrani, skipOffstage: false),
        findsOneWidget,
      );
    });

    testWidgets('UI-202: yatay iPhone SE (568x320) klavye açıkken form '
        'gövdesinde en az bir alan görünür', (tester) async {
      await _ac(
        tester,
        boyut: const Size(568, 320),
        pigmentDeposu: BellekPigmentDeposu(),
      );
      await _pigmentSekmesi(tester);
      await tester.tap(find.text(Metinler.yeniPigment));
      await tester.pumpAndSettle();

      tester.view.viewInsets = const FakeViewPadding(bottom: 162);
      await tester.pumpAndSettle();

      final govde = tester.getRect(find.byType(SingleChildScrollView).first);
      expect(govde.height, greaterThanOrEqualTo(56));
      final appBar = tester.getRect(find.byType(AppBar));
      final kaydet =
          tester.getRect(find.widgetWithText(FilledButton, Metinler.kaydet));
      expect(kaydet.top, greaterThanOrEqualTo(appBar.bottom));
    });

    test('UI-206: formun yazdığı kg fiyatı formda yeniden okunabilir', () {
      for (final fiyat in [0.0000001, 1e21, 245.5, 0.25]) {
        expect(fiyatCoz(fiyatYaz(fiyat)), fiyat, reason: '$fiyat');
        expect(fiyatYaz(fiyat), isNot(contains('e')), reason: '$fiyat');
      }
    });
  });
}
