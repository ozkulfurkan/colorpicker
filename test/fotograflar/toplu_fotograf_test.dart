// Toplu fotoğraf (docs/TASARIM.md 17.8). Veriler uydurmadır.

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/router/yonlendirici.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_secici.dart';
import 'package:renk_recetesi/features/fotograflar/toplu_fotograf.dart';
import 'package:renk_recetesi/features/fotograflar/toplu_fotograf_ekrani.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';

import '../yardimcilar/bellek_baz_malzeme_deposu.dart';
import '../yardimcilar/bellek_fotograf_deposu.dart';
import '../yardimcilar/bellek_pigment_deposu.dart';
import '../yardimcilar/bellek_recete_deposu.dart';
import '../yardimcilar/sahte_fotograf_secici.dart';
import '../yardimcilar/test_uygulamasi.dart';

final _baz = ornekBazMalzeme(kod: 'TPR', ad: 'TPR');

/// Test ortamında `XFile.fromData` ad taşımaz.
class _Dosya extends XFile {
  _Dosya(this._ad, this._bayt) : super.fromData(_bayt);
  final String _ad;
  final Uint8List _bayt;
  @override
  String get name => _ad;
  @override
  Future<int> length() async => _bayt.length;
  @override
  Future<Uint8List> readAsBytes() async => _bayt;
}

class _Ortam {
  _Ortam() {
    receteler = BellekReceteDeposu(
      pigmentler: BellekPigmentDeposu([]),
      bazlar: BellekBazMalzemeDeposu([_baz]),
    );
    fotograflar = BellekFotografDeposu(receteler: receteler);
  }
  late final BellekReceteDeposu receteler;
  late final BellekFotografDeposu fotograflar;
  final secici = SahteFotografSecici(kaynakSecimiVar: false);

  Future<ReceteDetayi> ekle(String kod) => receteler.ekle(ReceteGirdisi(
        kod: kod,
        renkAdi: 'Uydurma $kod',
        renkAilesi: RenkAilesi.mavi,
        bazMalzemeId: _baz.id,
        kalemler: const [],
      ));

  int sayi(ReceteDetayi d) =>
      fotograflar.receteFotograflari(d.recete.id).length;
}

Future<void> _ac(
  WidgetTester t,
  _Ortam o, {
  Size ekran = const Size(400, 1000),
  double yazi = 1,
}) async {
  t.view.physicalSize = ekran;
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = yazi;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  await t.pumpWidget(testUygulamasi(
    bazMalzemeDeposu: BellekBazMalzemeDeposu([_baz]),
    receteDeposu: o.receteler,
    fotografDeposu: o.fotograflar,
    fotografSecici: o.secici,
  ));
  await t.pumpAndSettle();
  ProviderScope.containerOf(t.element(find.byType(NavigationBar)))
      .read(yonlendiriciProvider)
      .go(Yollar.topluFotograf);
  await t.pumpAndSettle();
}

Future<void> _bas(WidgetTester t, String metin) async {
  await t.ensureVisible(find.text(metin).last);
  await t.tap(find.text(metin).last);
  await t.pumpAndSettle();
}

void main() {
  final png = ornekFotograf();

  test('dosya adı: uzantı, büyük-küçük harf, Türkçe harf, "(2)"; benzer kod '
      'eşleşmez', () async {
    final o = _Ortam();
    final m = {
      for (final k in ['MAVI-01', 'SEKER.2'])
        k: await o.ekle(k),
    };
    String? bul(String ad) => dosyaAdiylaEslesen(ad, m)?.recete.kod;
    expect(bul('MAVI-01.jpg'), 'MAVI-01');
    expect(bul('mavi-01 (2).JPEG'), 'MAVI-01');
    expect(bul('Şeker.2.png'), 'SEKER.2');
    expect(bul('MAVI-012.jpg'), isNull);
    expect(bul('MAVI-01_2.jpg'), isNull);
    expect(bul('image_picker_1A2B.jpg'), isNull);
  });

  testWidgets('eşleşen kendiliğinden, kalan listeden; bozuk dosya nedeniyle '
      'görünür; hepsi yüklenir', (t) async {
    final o = _Ortam();
    final r1 = await o.ekle('MAVI-01');
    final r2 = await o.ekle('MAVI-02');
    o.secici.dosyalar = [
      _Dosya('mavi-01.png', png),
      _Dosya('IMG_4.png', png),
      _Dosya('belge.pdf', Uint8List.fromList([1, 2, 3])),
    ];
    await _ac(t, o);
    await _bas(t, Metinler.fotograflariSec);
    expect(
      find.text(Metinler.topluOzet(hazir: 1, secilecek: 1, hatali: 1)),
      findsOneWidget,
    );
    expect(find.text(Metinler.dosyaTuruDesteklenmiyor), findsOneWidget);
    expect(find.text('MAVI-01 · Uydurma MAVI-01'), findsOneWidget);

    await _bas(t, Metinler.receteSecin);
    expect(find.text(Metinler.topluHangiRecete), findsOneWidget);
    await t.enterText(find.byType(TextField), '02');
    await t.pumpAndSettle();
    await _bas(t, 'MAVI-02 · Uydurma MAVI-02');
    await _bas(t, Metinler.topluYukle(2));
    expect(find.text(Metinler.topluYuklendi(2)), findsOneWidget);
    expect(o.sayi(r1), 1);
    expect(o.sayi(r2), 1);
    expect(
      find.text(Metinler.topluOzet(hatali: 1, yuklenen: 2)),
      findsOneWidget,
    );
    // Artık kaybolacak iş yok: geri sormadan çıkar.
    await t.tap(find.byType(BackButtonIcon));
    await t.pumpAndSettle();
    expect(find.text(Metinler.fotografCikBaslik), findsNothing);
  });

  testWidgets('bağlantı koparsa durur, kalanlar bekler; yeniden deneme çift '
      'kayıt üretmez', (t) async {
    final o = _Ortam();
    final r = [for (var i = 1; i < 4; i++) await o.ekle('R$i')];
    o.secici.dosyalar = [for (var i = 1; i < 4; i++) _Dosya('R$i.png', png)];
    await _ac(t, o);
    await _bas(t, Metinler.fotograflariSec);
    o.fotograflar.ekleHatasi = BaglantiYokHatasi();
    await _bas(t, Metinler.topluYukle(3));
    expect(o.fotograflar.ekleCagrisi, 1);
    expect(find.text(BaglantiYokHatasi().mesaj), findsWidgets);

    o.fotograflar.ekleHatasi = null;
    await _bas(t, Metinler.topluYukle(3));
    for (final d in r) {
      expect(o.sayi(d), 1);
    }
  });

  testWidgets('yüklenmemiş fotoğraf varken geri sorar; yükleme sırasında '
      'çıkınca kalanlar yüklenmez', (t) async {
    final o = _Ortam();
    await o.ekle('R1');
    await o.ekle('R2');
    o.secici.dosyalar = [_Dosya('R1.png', png), _Dosya('R2.png', png)];
    await _ac(t, o);
    await _bas(t, Metinler.fotograflariSec);
    await t.tap(find.byType(BackButtonIcon));
    await t.pumpAndSettle();
    expect(find.text(Metinler.topluCikAciklama), findsOneWidget);
    await _bas(t, Metinler.vazgec);

    final kapi = o.fotograflar.ekleKapisi = Completer<void>();
    await t.tap(find.text(Metinler.topluYukle(2)));
    await t.pump();
    await t.tap(find.byType(BackButtonIcon));
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text(Metinler.cik));
    await t.pump(const Duration(seconds: 1));
    kapi.complete();
    await t.pumpAndSettle();
    expect(o.fotograflar.ekleCagrisi, 1);
    expect(find.byType(TopluFotografEkrani), findsNothing);
  });

  testWidgets('iOS: dosyalar ya da galeri sorulur; iptal sessiz', (t) async {
    final o = _Ortam();
    o.secici.kaynakSecimiVar = true;
    await _ac(t, o);
    await _bas(t, Metinler.fotograflariSec);
    await _bas(t, Metinler.galeridenSec);
    expect(o.secici.sonDosyalardan, isFalse);
    await _bas(t, Metinler.fotograflariSec);
    await _bas(t, Metinler.dosyalardanSec);
    expect(o.secici.sonDosyalardan, isTrue);
    expect(find.text(Metinler.topluGiris), findsOneWidget);
  });

  testWidgets('320 px ve 2,0× yazıda taşma yok', (t) async {
    final o = _Ortam();
    await o.ekle('R1');
    o.secici.dosyalar = [
      _Dosya('R1.png', png),
      _Dosya('çok uzun bir dosya adı kartela fotoğrafı 12.png', png),
    ];
    await _ac(t, o, ekran: const Size(320, 568), yazi: 2);
    await _bas(t, Metinler.fotograflariSec);
    expect(t.takeException(), isNull);
    await t.scrollUntilVisible(find.text(Metinler.receteSecin), 80,
        scrollable: find.byType(Scrollable).last);
    await t.drag(find.byType(Scrollable).last, const Offset(0, -150));
    await t.pumpAndSettle();
    await _bas(t, Metinler.receteSecin);
    expect(find.text(Metinler.topluHangiRecete), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
