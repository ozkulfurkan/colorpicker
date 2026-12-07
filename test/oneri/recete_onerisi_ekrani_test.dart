// K4½ "Reçete öner" ekranları (docs/TASARIM.md 12): Sonuçlar'daki giriş,
// baz seçimi alt sayfası, öneri ekranı, önerili reçete formu, yönlendirme,
// yetersiz veri, erişilebilirlik ve dar ekran.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/router/yonlendirici.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/widgets/arsiv_bilgi_kutusu.dart';
import 'package:renk_recetesi/features/baz_malzemeler/baz_malzeme_saglayicilari.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf.dart';
import 'package:renk_recetesi/features/oneri/baz_secimi.dart';
import 'package:renk_recetesi/features/oneri/kaynak_satiri.dart';
import 'package:renk_recetesi/features/oneri/oneri_saglayicilari.dart';
import 'package:renk_recetesi/features/oneri/recete_onerisi_ekrani.dart';
import 'package:renk_recetesi/features/oneri/veri/recete_onerisi.dart';
import 'package:renk_recetesi/features/receteler/recete_detay_ekrani.dart';
import 'package:renk_recetesi/features/receteler/recete_formu_ekrani.dart';
import 'package:renk_recetesi/features/receteler/veri/recete_hesaplari.dart';
import 'package:renk_recetesi/features/renk_bul/renk_bul_ekrani.dart';
import 'package:renk_recetesi/features/renk_bul/renk_bul_saglayicilari.dart';
import 'package:renk_recetesi/features/renk_bul/renk_bul_sonuc_ekrani.dart';
import 'package:renk_recetesi/features/renk_bul/sonuc_satiri.dart';
import 'package:renk_recetesi/features/renk_bul/veri/renk_bul.dart';

import '../fotograflar/ortak.dart';
import '../yardimcilar/bellek_baz_malzeme_deposu.dart';
import '../yardimcilar/bellek_pigment_deposu.dart';

const Lab _lacivert = Lab(40, 5, -32);
const Lab _geceMavisi = Lab(45, 1, -24);
const Lab _gokMavisi = Lab(52, -3, -30);
const Lab _koyu = Lab(30, 8, -35);

/// R014 ile R022'nin XYZ'deki tam ortası: öneri bu ikisinin %50–%50
/// karışımıdır (dış değer değil).
final Lab _ortadaki = Xyz(
  (_lacivert.xyz.x + _geceMavisi.xyz.x) / 2,
  (_lacivert.xyz.y + _geceMavisi.xyz.y) / 2,
  (_lacivert.xyz.z + _geceMavisi.xyz.z) / 2,
).lab;

/// Kaynakların kapsadığı alanın çok dışında (kırmızı).
const Lab _kirmizi = Lab(50, 60, 40);

final _beyaz = ZeminDuzeltmesi(
  tur: ZeminTuru.beyaz,
  zemin: const ReferansNoktasi(x: 0.1, y: 0.1, rgb: Srgb(0.9, 0.9, 0.9)),
);

final _pvc = ornekBazMalzeme(kod: 'PVC-MIK', ad: 'PVC Mikrolayt');
final _tpu = ornekBazMalzeme(kod: 'TPU', ad: 'TPU');

/// TPR'de dört düzeltilmiş fotoğraflı reçete, PVC'de bir, TPU'da hiç.
Future<Depolar> _arsiv({bool tprIkiden = true}) async {
  final d = Depolar(
    pigmentListesi: [
      ornekPigment(kod: 'P003', ad: 'Ultramarin Mavi'),
      ornekPigment(kod: 'P011', ad: 'Titan Beyazı', stokta: false),
      ornekPigment(kod: 'P007', ad: 'Kadmiyum Sarı'),
    ],
    ekBazlar: [_pvc, _tpu],
  );
  final r1 = await d.recete(
    kod: 'R014',
    renkAdi: 'Lacivert Mat',
    kalemler: {'id-P003': 1.5, 'id-P011': 2.0},
  );
  await d.fotograf(r1, lab: _lacivert, duzeltme: _beyaz);
  if (tprIkiden) {
    final r2 = await d.recete(
      kod: 'R022',
      renkAdi: 'Gece Mavisi',
      kalemler: {'id-P003': 1.0, 'id-P007': 0.5},
    );
    await d.fotograf(r2, lab: _geceMavisi, duzeltme: _beyaz);
    final r3 = await d.recete(
      kod: 'R031',
      renkAdi: 'Gök Mavisi',
      kalemler: {'id-P011': 3.0},
    );
    await d.fotograf(r3, lab: _gokMavisi, duzeltme: _beyaz);
    final r4 = await d.recete(
      kod: 'R040',
      renkAdi: 'Koyu Lacivert',
      kalemler: {'id-P003': 2.5},
    );
    await d.fotograf(r4, lab: _koyu, duzeltme: _beyaz);
  }
  final r5 = await d.recete(
    kod: 'R050',
    renkAdi: 'PVC Mavi',
    bazMalzemeId: _pvc.id,
    kalemler: {'id-P003': 1.0},
  );
  await d.fotograf(r5, lab: _lacivert, duzeltme: _beyaz);
  return d;
}

ProviderContainer _kap(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));

String _konum(WidgetTester tester) => _kap(tester)
    .read(yonlendiriciProvider)
    .routerDelegate
    .currentConfiguration
    .uri
    .path;

int _seciliSekme(WidgetTester tester) =>
    tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;

/// Bellekteki son arama ile Sonuçlar ekranını açar.
Future<void> _sonuclariAc(
  WidgetTester tester,
  Depolar d, {
  Lab? hedef,
  RenkBulAramasi? arama,
}) async {
  await uygulamayiAc(tester, d);
  _kap(tester)
      .read(sonAramaProvider.notifier)
      .koy(arama ?? RenkBulAramasi.elle(hedef ?? _ortadaki));
  await git(tester, Yollar.renkBulSonuc);
  expect(find.byType(RenkBulSonucEkrani), findsOneWidget);
}

Finder get _girisButonu => find.text(Metinler.buRengeReceteOner);

Finder _sayfada(Finder bulucu) =>
    find.descendant(of: find.byType(BazSecimiSayfasi), matching: bulucu);

Future<void> _altSayfayiAc(WidgetTester tester) async {
  await dokun(tester, _girisButonu);
  expect(find.byType(BazSecimiSayfasi), findsOneWidget);
}

/// Sonuçlar → alt sayfa → TPR.
Future<void> _oneriyiAc(
  WidgetTester tester,
  Depolar d, {
  Lab? hedef,
  RenkBulAramasi? arama,
}) async {
  await _sonuclariAc(tester, d, hedef: hedef, arama: arama);
  await _altSayfayiAc(tester);
  await tester.tap(_sayfada(find.text('TPR')));
  await tester.pumpAndSettle();
  expect(find.byType(ReceteOnerisiEkrani), findsOneWidget);
}

/// Depodaki verilerle motorun beklenen önerisi.
Future<ReceteOnerisi> _beklenen(
  WidgetTester tester,
  Depolar d,
  RenkBulHedefi hedef,
) async {
  final sonuc = await tester.runAsync(() async {
    final receteler = await d.receteler.izle().first;
    final fotolar = await d.fotograflar.anaFotolariIzle().first;
    return receteOner(
      hedef: hedef,
      bazMalzemeId: tpr.id,
      receteler: receteler,
      anaFotolar: fotolar,
    );
  });
  return sonuc! as ReceteOnerisi;
}

Finder get _kaydetButonu =>
    find.widgetWithText(FilledButton, Metinler.receteOlarakKaydet);

/// Flutter SDK'daki Roboto'yu yükler (test/renk_bul ile aynı).
Future<bool> _robotoYukle() async {
  final motor = File(Platform.resolvedExecutable).parent;
  final klasor = Directory(
    '${motor.parent.parent.path}${Platform.pathSeparator}material_fonts',
  );
  if (!klasor.existsSync()) return false;
  final dosyalar = [
    for (final ad in [
      'Roboto-Regular.ttf',
      'Roboto-Medium.ttf',
      'Roboto-Bold.ttf',
    ])
      File('${klasor.path}${Platform.pathSeparator}$ad'),
  ].where((f) => f.existsSync()).toList();
  if (dosyalar.isEmpty) return false;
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

ListTile _oge(WidgetTester tester, String ad) => tester.widget<ListTile>(
      find.ancestor(
          of: _sayfada(find.text(ad)), matching: find.byType(ListTile)),
    );

void main() {
  group('Giriş — Sonuçlar ekranı (12.1)', () {
    testWidgets('sonuç varken buton ve açıklama görünür; FilledButton yok',
        (tester) async {
      final d = await _arsiv();
      await _sonuclariAc(tester, d);
      expect(_girisButonu, findsOneWidget);
      expect(find.text(Metinler.oneriGirisAciklama), findsOneWidget);
      expect(find.byIcon(Icons.science_outlined), findsOneWidget);
      expect(find.byType(FilledButton), findsNothing);
      // Hedefin altında, "yaklaşık" kartının üstünde.
      expect(
        tester.getTopLeft(_girisButonu).dy,
        lessThan(tester.getTopLeft(find.text(Metinler.yaklasikBaslik)).dy),
      );
      expect(
        tester
            .getSize(find.ancestor(
              of: _girisButonu,
              matching: find.byWidgetPredicate((w) => w is OutlinedButton),
            ))
            .height,
        greaterThanOrEqualTo(48),
      );
    });

    testWidgets('"Sonuç yok" durumunda gizlenir', (tester) async {
      final d = Depolar();
      await d.recete(kod: 'R001');
      await _sonuclariAc(tester, d, hedef: _lacivert);
      expect(find.text(Metinler.sonucYok), findsOneWidget);
      expect(_girisButonu, findsNothing);
      expect(find.text(Metinler.oneriGirisAciklama), findsNothing);
    });

    testWidgets('ekran okuyucu: buton etiketi ve ipucu', (tester) async {
      final tutamac = tester.ensureSemantics();
      final d = await _arsiv();
      await _sonuclariAc(tester, d);
      expect(
        tester.getSemantics(_girisButonu),
        isSemantics(
          label: Metinler.buRengeReceteOner,
          onTapHint: Metinler.oneriGirisIpucu,
          isButton: true,
          hasTapAction: true,
        ),
      );
      tutamac.dispose();
    });
  });

  group('Baz seçimi alt sayfası (12.2)', () {
    testWidgets('etkin bazlar koda göre; n ≥ 2 etkin, n < 2 pasif ve gerekçeli',
        (tester) async {
      final d = await _arsiv();
      await _sonuclariAc(tester, d);
      await _altSayfayiAc(tester);

      expect(_sayfada(find.text(Metinler.oneriBazSoru)), findsOneWidget);
      expect(_sayfada(find.text(Metinler.oneriBazAciklama)), findsOneWidget);
      expect(_sayfada(find.text(Metinler.oneriHicBazUygunDegil)), findsNothing);

      // Sıra: PVC-MIK, TPR, TPU (kod).
      final pvcY = tester.getTopLeft(_sayfada(find.text('PVC Mikrolayt'))).dy;
      final tprY = tester.getTopLeft(_sayfada(find.text('TPR'))).dy;
      final tpuY = tester.getTopLeft(_sayfada(find.text('TPU'))).dy;
      expect(pvcY, lessThan(tprY));
      expect(tprY, lessThan(tpuY));

      expect(_oge(tester, 'TPR').enabled, isTrue);
      expect(_sayfada(find.text('4 fotoğraflı reçete')), findsOneWidget);
      expect(_oge(tester, 'PVC Mikrolayt').enabled, isFalse);
      expect(
        _sayfada(find.text('1 fotoğraflı reçete · en az 2 gerekir')),
        findsOneWidget,
      );
      expect(_oge(tester, 'TPU').enabled, isFalse);
      expect(
        _sayfada(find.text('Fotoğraflı reçete yok · en az 2 gerekir')),
        findsOneWidget,
      );
      expect(_sayfada(find.byIcon(Icons.chevron_right)), findsOneWidget);
      expect(
        tester
            .getSize(find.ancestor(
              of: _sayfada(find.text('TPR')),
              matching: find.byType(ListTile),
            ))
            .height,
        greaterThanOrEqualTo(64),
      );

      // Pasif öğe hiçbir şey yapmaz.
      await tester.tap(_sayfada(find.text('PVC Mikrolayt')));
      await tester.pumpAndSettle();
      expect(find.byType(BazSecimiSayfasi), findsOneWidget);
      expect(_kap(tester).read(oneriSecimiProvider), isNull);

      // Etkin öğe: sayfa kapanır, baz belleğe yazılır, öneri açılır.
      await tester.tap(_sayfada(find.text('TPR')));
      await tester.pumpAndSettle();
      expect(find.byType(BazSecimiSayfasi), findsNothing);
      expect(find.byType(ReceteOnerisiEkrani), findsOneWidget);
      expect(_seciliSekme(tester), 2);
      final secim = _kap(tester).read(oneriSecimiProvider)!;
      expect(secim.baz.id, tpr.id);
      expect(secim.arama.lab, _ortadaki);
    });

    testWidgets(
        'pasif bazın alt yazısı tam opak onSurfaceVariant (≥ 4,5:1, UI-1); '
        'başlık soluk', (tester) async {
      final d = await _arsiv();
      await _sonuclariAc(tester, d);
      await _altSayfayiAc(tester);
      final renkler =
          Theme.of(tester.element(find.byType(BazSecimiSayfasi))).colorScheme;
      Color renk(String metin) => tester
          .widget<RichText>(find
              .descendant(
                of: _sayfada(find.text(metin)),
                matching: find.byType(RichText),
              )
              .first)
          .text
          .style!
          .color!;
      double oran(Color a, Color b) {
        final la = a.computeLuminance(), lb = b.computeLuminance();
        final (u, k) = la > lb ? (la, lb) : (lb, la);
        return (u + 0.05) / (k + 0.05);
      }

      final altYazi = renk('1 fotoğraflı reçete · en az 2 gerekir');
      expect(altYazi, renkler.onSurfaceVariant);
      expect(altYazi.a, 1.0);
      expect(oran(altYazi, renkler.surface), greaterThanOrEqualTo(4.5));
      expect(
        renk('Fotoğraflı reçete yok · en az 2 gerekir'),
        renkler.onSurfaceVariant,
      );
      // Başlık soluk (pasif), dokunma pasif.
      expect(renk('PVC Mikrolayt').a, lessThan(1.0));
      expect(_oge(tester, 'PVC Mikrolayt').enabled, isFalse);
    });

    testWidgets('arşivli baz listelenmez; kapatılırsa öneri açılmaz',
        (tester) async {
      final d = await _arsiv();
      await d.bazlar.arsivle(_tpu.id);
      await _sonuclariAc(tester, d);
      await _altSayfayiAc(tester);
      expect(_sayfada(find.text('TPU')), findsNothing);
      await tester.tapAt(const Offset(200, 20));
      await tester.pumpAndSettle();
      expect(find.byType(BazSecimiSayfasi), findsNothing);
      expect(find.byType(ReceteOnerisiEkrani), findsNothing);
      expect(_kap(tester).read(oneriSecimiProvider), isNull);
    });

    testWidgets('hiçbir baz uygun değilse açıklama; buton yok', (tester) async {
      final d = await _arsiv(tprIkiden: false);
      await _sonuclariAc(tester, d);
      await _altSayfayiAc(tester);
      expect(
          _sayfada(find.text(Metinler.oneriHicBazUygunDegil)), findsOneWidget);
      expect(_oge(tester, 'TPR').enabled, isFalse);
      expect(_sayfada(find.byType(OutlinedButton)), findsNothing);
      expect(_sayfada(find.byType(FilledButton)), findsNothing);
    });

    testWidgets('etkin baz malzeme yoksa "Baz malzeme yok"', (tester) async {
      final d = await _arsiv();
      for (final b in [tpr, _pvc, _tpu]) {
        await d.bazlar.arsivle(b.id);
      }
      await _sonuclariAc(tester, d);
      await _altSayfayiAc(tester);
      expect(_sayfada(find.text(Metinler.bazMalzemeYokBaslik)), findsOneWidget);
      expect(
        _sayfada(find.text(Metinler.bazMalzemeYokAciklama)),
        findsOneWidget,
      );
      expect(_sayfada(find.byIcon(Icons.palette_outlined)), findsOneWidget);
      expect(_sayfada(find.byType(ListTile)), findsNothing);
    });

    Future<void> sayfayiTekBasina(
      WidgetTester tester,
      AsyncValue<Map<String, int>> sayilar,
    ) async {
      await tester.pumpWidget(ProviderScope(
        overrides: [
          tumBazMalzemelerProvider.overrideWith((ref) => Stream.value([tpr])),
          oneriAdaySayilariProvider.overrideWith((ref) => sayilar),
        ],
        child: const MaterialApp(home: Scaffold(body: BazSecimiSayfasi())),
      ));
      await tester.pump(const Duration(milliseconds: 400));
    }

    testWidgets('sayım okunurken "Yükleniyor"', (tester) async {
      await sayfayiTekBasina(tester, const AsyncLoading());
      expect(find.text(Metinler.yukleniyor), findsOneWidget);
      expect(find.byType(ListTile), findsNothing);
    });

    testWidgets('sayım okunamazsa hata ve "Tekrar dene"', (tester) async {
      await sayfayiTekBasina(
        tester,
        AsyncError<Map<String, int>>(StateError('x'), StackTrace.empty),
      );
      expect(find.text(Metinler.hataBaslik), findsOneWidget);
      expect(find.text(Metinler.tekrarDene), findsOneWidget);
    });

    testWidgets('ekran okuyucu: etkin ve pasif öğe etiketleri', (tester) async {
      final tutamac = tester.ensureSemantics();
      final d = await _arsiv();
      await _sonuclariAc(tester, d);
      await _altSayfayiAc(tester);
      expect(
        tester.getSemantics(find
            .ancestor(
              of: _sayfada(find.text('TPR')),
              matching: find.byType(Semantics),
            )
            .first),
        isSemantics(
          label: 'TPR, 4 fotoğraflı reçete',
          onTapHint: Metinler.oneriHesapla,
          hasTapAction: true,
          isButton: true,
          isEnabled: true,
        ),
      );
      expect(
        tester.getSemantics(find
            .ancestor(
              of: _sayfada(find.text('PVC Mikrolayt')),
              matching: find.byType(Semantics),
            )
            .first),
        isSemantics(
          label: 'PVC Mikrolayt, 1 fotoğraflı reçete, en az 2 gerekir',
          isEnabled: false,
        ),
      );
      expect(
        tester.getSemantics(_sayfada(find.text(Metinler.oneriBazSoru))),
        isSemantics(isHeader: true),
      );
      tutamac.dispose();
    });
  });

  group('Reçete önerisi ekranı (12.3)', () {
    testWidgets('uyarı, renkler, ΔE, güven, pigmentler, kaynaklar ve kaydet',
        (tester) async {
      final d = await _arsiv();
      await _oneriyiAc(tester, d);
      final beklenen = await _beklenen(
        tester,
        d,
        RenkBulAramasi.elle(_ortadaki).hedef,
      );
      expect(beklenen.disDeger, isFalse);

      expect(find.text(Metinler.receteOnerisi), findsOneWidget);
      expect(find.text(Metinler.oneriDeneyselBaslik), findsOneWidget);
      expect(find.text(Metinler.oneriDeneyselGovde), findsOneWidget);
      expect(find.text('TPR için'), findsOneWidget);
      expect(find.text(Metinler.aradiginiz), findsOneWidget);
      expect(find.text(Metinler.tahmini), findsOneWidget);
      final dE = deltaESayisi(beklenen.tahminiDeltaE);
      final yakinlik = yakinlikSozcugu(yakinlikBandi(beklenen.tahminiDeltaE));
      expect(find.text(Metinler.tahminiFark(dE, yakinlik)), findsOneWidget);
      expect(
        find.text(Metinler.guven(guvenSozcugu(beklenen.guven))),
        findsOneWidget,
      );
      expect(find.text(guvenAciklamasi(beklenen.guven)), findsOneWidget);
      expect(find.text(Metinler.oneriHedefDuzeltmesiz), findsNothing);
      expect(find.text(Metinler.disDegerBaslik), findsNothing);

      // İki renk kutusu yan yana, eşit genişlikte.
      final kutular = find.descendant(
        of: find.byType(ReceteOnerisiEkrani),
        matching: find.byWidgetPredicate(
          (w) => w is Container && w.constraints?.maxHeight == 96,
        ),
      );
      expect(kutular, findsNWidgets(2));
      final sol = tester.getRect(kutular.at(0));
      final sag = tester.getRect(kutular.at(1));
      expect(sol.top, sag.top);
      expect(sol.width, moreOrLessEquals(sag.width));

      // R014 + R022 yarı yarıya: P003 1,25; P011 1; P007 0,25.
      expect(find.text('P003 · Ultramarin Mavi'), findsOneWidget);
      expect(find.text('1,25 phr'), findsOneWidget);
      expect(find.text('P011 · Titan Beyazı'), findsOneWidget);
      expect(find.text('1 phr'), findsOneWidget);
      expect(find.text(Metinler.stoktaYok), findsOneWidget);
      expect(find.text('P007 · Kadmiyum Sarı'), findsOneWidget);
      expect(find.text('0,25 phr'), findsOneWidget);
      expect(find.text(Metinler.toplamPigment(3)), findsOneWidget);
      expect(find.text('2,5 phr'), findsOneWidget);
      expect(find.text(Metinler.arsivdeAktarilmaz), findsNothing);
      expect(find.text(Metinler.oneriArsivliNot), findsNothing);
      // Sıra: phr büyükten küçüğe.
      expect(
        tester.getTopLeft(find.text('P003 · Ultramarin Mavi')).dy,
        lessThan(tester.getTopLeft(find.text('P011 · Titan Beyazı')).dy),
      );
      expect(
        tester.getTopLeft(find.text('P011 · Titan Beyazı')).dy,
        lessThan(tester.getTopLeft(find.text('P007 · Kadmiyum Sarı')).dy),
      );

      // Kaynaklar: yalnız ağırlığı olanlar, yüzde önde.
      expect(find.text(Metinler.kaynakReceteler), findsOneWidget);
      expect(find.text(Metinler.kaynakRecetelerAciklama), findsOneWidget);
      expect(find.byType(KaynakSatiri), findsNWidgets(2));
      expect(find.text('Lacivert Mat'), findsOneWidget);
      expect(find.text('Gece Mavisi'), findsOneWidget);
      expect(find.text('Gök Mavisi'), findsNothing);
      expect(find.text('%50'), findsNWidgets(2));
      final r014 =
          beklenen.kaynaklar.firstWhere((k) => k.detay.recete.kod == 'R014');
      expect(
        find.text('R014 · ${Metinler.deltaE(deltaESayisi(r014.deltaE))}'),
        findsOneWidget,
      );
      expect(
        tester.getSize(find.byType(KaynakSatiri).first).height,
        greaterThanOrEqualTo(72),
      );

      expect(_kaydetButonu, findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(_seciliSekme(tester), 2);
    });

    testWidgets('öneri canlı değil: veri değişince sayılar değişmez',
        (tester) async {
      final d = await _arsiv();
      await _oneriyiAc(tester, d);
      expect(find.text('1,25 phr'), findsOneWidget);
      final id = (await tester.runAsync(() => d.receteler.izle().first))!
          .firstWhere((r) => r.recete.kod == 'R022')
          .recete
          .id;
      await tester.runAsync(() => d.receteler.arsivle(id));
      await tester.pumpAndSettle();
      expect(find.text('1,25 phr'), findsOneWidget);
      expect(find.text('Gece Mavisi'), findsOneWidget);
    });

    testWidgets('arşivli pigment: "aktarılmaz" notu ve liste altı açıklama',
        (tester) async {
      final d = await _arsiv();
      await d.pigmentler.arsivle('id-P007');
      await _oneriyiAc(tester, d);
      expect(find.text(Metinler.arsivdeAktarilmaz), findsOneWidget);
      expect(find.text(Metinler.oneriArsivliNot), findsOneWidget);
      // Toplam arşivliyi de sayar.
      expect(find.text(Metinler.toplamPigment(3)), findsOneWidget);
      expect(find.text('2,5 phr'), findsOneWidget);
    });

    testWidgets('dış değer kartı ve düşük güven', (tester) async {
      final d = await _arsiv();
      await _oneriyiAc(tester, d, hedef: _kirmizi);
      final beklenen =
          await _beklenen(tester, d, RenkBulAramasi.elle(_kirmizi).hedef);
      expect(beklenen.disDeger, isTrue);
      expect(find.text(Metinler.disDegerBaslik), findsOneWidget);
      expect(find.text(Metinler.disDegerGovde), findsOneWidget);
      expect(find.byIcon(Icons.info_outline), findsOneWidget);
      expect(
        find.text(Metinler.guven(Metinler.guvenDusuk)),
        findsOneWidget,
      );
      expect(find.text(Metinler.guvenDusukAciklama), findsOneWidget);
    });

    testWidgets('hedef düzeltmesizse not satırı', (tester) async {
      final d = await _arsiv();
      await _oneriyiAc(
        tester,
        d,
        arama: RenkBulAramasi.fotograf(_ortadaki, zemin: null),
      );
      expect(find.text(Metinler.oneriHedefDuzeltmesiz), findsOneWidget);
      expect(find.text(Metinler.guven(Metinler.guvenIyi)), findsNothing);
    });

    testWidgets('kaynak satırı detayı Renk bul sekmesinde açar; geri öneriye',
        (tester) async {
      final d = await _arsiv();
      await _oneriyiAc(tester, d);
      await dokun(tester, find.text('Lacivert Mat'));
      expect(find.byType(ReceteDetayEkrani), findsOneWidget);
      expect(_seciliSekme(tester), 2);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(ReceteOnerisiEkrani), findsOneWidget);
      expect(find.text('1,25 phr'), findsOneWidget);
    });

    testWidgets('geri oku Sonuçlar\'a döner', (tester) async {
      final d = await _arsiv();
      await _oneriyiAc(tester, d);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(RenkBulSonucEkrani), findsOneWidget);
      expect(_konum(tester), Yollar.renkBulSonuc);
    });

    testWidgets('ekran okuyucu etiketleri', (tester) async {
      final tutamac = tester.ensureSemantics();
      final d = await _arsiv();
      await _oneriyiAc(tester, d);
      final beklenen = await _beklenen(
        tester,
        d,
        RenkBulAramasi.elle(_ortadaki).hedef,
      );
      final dE = deltaESayisi(beklenen.tahminiDeltaE);
      final yakinlik = yakinlikSozcugu(yakinlikBandi(beklenen.tahminiDeltaE));
      final guven = guvenSozcugu(beklenen.guven);
      expect(
        find.bySemanticsLabel(Metinler.renkKarsilastirmaEtiketi(dE, yakinlik)),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          Metinler.guvenEtiketi(guven, guvenAciklamasi(beklenen.guven)),
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('P011 Titan Beyazı, 1 phr, stokta yok'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('Toplam pigment, 3 pigment, 2,5 phr'),
        findsOneWidget,
      );
      final r014 =
          beklenen.kaynaklar.firstWhere((k) => k.detay.recete.kod == 'R014');
      expect(
        tester.getSemantics(find.ancestor(
          of: find.text('Lacivert Mat'),
          matching: find.byType(KaynakSatiri),
        )),
        isSemantics(
          label: 'Lacivert Mat, R014, yüzde 50, '
              'delta E ${deltaESayisi(r014.deltaE)}',
          onTapHint: Metinler.ac,
          isButton: true,
        ),
      );
      expect(
        tester.getSemantics(find.text(Metinler.onerilenPigmentler)),
        isSemantics(isHeader: true),
      );
      expect(
        tester.getSemantics(find.text(Metinler.kaynakReceteler)),
        isSemantics(isHeader: true),
      );
      tutamac.dispose();
    });
  });

  group('Yetersiz veri (12.5)', () {
    testWidgets('boş durum, kaydet çubuğu yok; "Sonuçlara dön"',
        (tester) async {
      final d = await _arsiv();
      final arama = RenkBulAramasi.elle(_ortadaki);
      await _sonuclariAc(tester, d, arama: arama);
      final kap = _kap(tester);
      kap
          .read(oneriSecimiProvider.notifier)
          .koy(OneriSecimi(arama: arama, baz: _pvc));
      kap.read(yonlendiriciProvider).push(Yollar.renkBulOneri);
      await tester.pumpAndSettle();
      expect(find.byType(ReceteOnerisiEkrani), findsOneWidget);
      expect(find.text(Metinler.oneriYetersizBaslik), findsOneWidget);
      expect(
        find.text(Metinler.oneriYetersizAciklama('PVC Mikrolayt')),
        findsOneWidget,
      );
      expect(find.text(Metinler.oneriDeneyselBaslik), findsNothing);
      expect(_kaydetButonu, findsNothing);
      await metneDokun(tester, Metinler.sonuclaraDon);
      expect(find.byType(RenkBulSonucEkrani), findsOneWidget);
    });
  });

  group('Yönlendirme', () {
    test('öneri yolları Sonuçlar altında (UI-2)', () {
      expect(Yollar.renkBulOneri, '/renk-bul/sonuc/oneri');
      expect(Yollar.renkBulOneriKaydet, '/renk-bul/sonuc/oneri/kaydet');
      expect(
        Yollar.renkBulOneriReceteDetay('a b'),
        '/renk-bul/sonuc/oneri/recete/a%20b',
      );
      expect(ReceteKonumu.oneri.ust, Yollar.renkBulOneri);
    });

    testWidgets('bellek boşken /renk-bul/sonuc/oneri başlangıca döner',
        (tester) async {
      final d = await _arsiv();
      await uygulamayiAc(tester, d);
      await git(tester, Yollar.renkBulOneri);
      expect(_konum(tester), Yollar.renkBul);
      expect(find.byType(RenkBulEkrani), findsOneWidget);
      await git(tester, Yollar.renkBulOneriKaydet);
      expect(_konum(tester), Yollar.renkBul);
      await git(tester, Yollar.renkBulOneriReceteDetay('id-x'));
      expect(_konum(tester), Yollar.renkBul);
    });

    testWidgets('seçim var ama son arama yoksa öneri başlangıca döner (G-501)',
        (tester) async {
      final d = await _arsiv();
      await uygulamayiAc(tester, d);
      _kap(tester).read(oneriSecimiProvider.notifier).koy(OneriSecimi(
            arama: RenkBulAramasi.elle(_ortadaki),
            baz: tpr,
          ));
      await git(tester, Yollar.renkBulOneri);
      expect(_konum(tester), Yollar.renkBul);
      expect(find.byType(ReceteOnerisiEkrani), findsNothing);
    });

    testWidgets(
        '"Yeni arama" öneri belleğini siler; yeni aramadan sonra öneri '
        'adresi başlangıca döner (backend-1, UI-3)', (tester) async {
      final d = await _arsiv();
      await _oneriyiAc(tester, d);
      await dokun(tester, _kaydetButonu);
      final kap = _kap(tester);
      expect(kap.read(oneriFormuProvider), isNotNull);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(RenkBulSonucEkrani), findsOneWidget);
      await dokun(tester, find.text(Metinler.yeniArama).first);
      expect(_konum(tester), Yollar.renkBul);
      expect(kap.read(oneriSecimiProvider), isNull);
      expect(kap.read(oneriFormuProvider), isNull);

      // Yeni arama: öneri adresi eski seçimle açılmaz.
      kap.read(sonAramaProvider.notifier).koy(RenkBulAramasi.elle(_lacivert));
      await git(tester, Yollar.renkBulOneri);
      expect(_konum(tester), Yollar.renkBul);
      await git(tester, Yollar.renkBulOneriKaydet);
      expect(_konum(tester), Yollar.renkBul);
    });

    testWidgets('her yeni son arama öneri belleğini siler', (tester) async {
      final d = await _arsiv();
      await _oneriyiAc(tester, d);
      final kap = _kap(tester);
      kap.read(oneriFormuProvider.notifier).koy(const OneriFormu(
            degerler: OneriFormDegerleri(
              bazMalzemeId: 'b',
              kalemler: [],
              arsivliCikarilan: [],
            ),
            notlar: '',
          ));
      expect(kap.read(oneriSecimiProvider), isNotNull);
      kap.read(sonAramaProvider.notifier).koy(RenkBulAramasi.elle(_lacivert));
      expect(kap.read(oneriSecimiProvider), isNull);
      expect(kap.read(oneriFormuProvider), isNull);
    });

    testWidgets(
        'doğrudan adresle açılan öneriden geri ve "Sonuçlara dön" '
        'Sonuçlar\'a gider (UI-2)', (tester) async {
      final d = await _arsiv();
      final arama = RenkBulAramasi.elle(_ortadaki);
      await uygulamayiAc(tester, d);
      final kap = _kap(tester);
      kap.read(sonAramaProvider.notifier).koy(arama);
      kap
          .read(oneriSecimiProvider.notifier)
          .koy(OneriSecimi(arama: arama, baz: tpr));
      await git(tester, Yollar.renkBulOneri);
      expect(find.byType(ReceteOnerisiEkrani), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(RenkBulSonucEkrani), findsOneWidget);
      expect(_konum(tester), Yollar.renkBulSonuc);

      // Yetersiz veri: "Sonuçlara dön" de Sonuçlar'a.
      kap
          .read(oneriSecimiProvider.notifier)
          .koy(OneriSecimi(arama: arama, baz: _pvc));
      await git(tester, Yollar.renkBulOneri);
      expect(find.text(Metinler.oneriYetersizBaslik), findsOneWidget);
      await metneDokun(tester, Metinler.sonuclaraDon);
      expect(find.byType(RenkBulSonucEkrani), findsOneWidget);
      expect(_konum(tester), Yollar.renkBulSonuc);
    });

    testWidgets('kaynak detayından geri öneriye döner', (tester) async {
      final d = await _arsiv();
      await _oneriyiAc(tester, d);
      await dokun(tester, find.byType(KaynakSatiri).first);
      expect(find.byType(ReceteDetayEkrani), findsOneWidget);
      expect(
        GoRouterState.of(tester.element(find.byType(ReceteDetayEkrani)))
            .uri
            .path,
        startsWith('/renk-bul/sonuc/oneri/recete/'),
      );
      expect(_seciliSekme(tester), 2);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(ReceteOnerisiEkrani), findsOneWidget);
    });
  });

  group('Reçete olarak kaydet — önerili form (12.4)', () {
    TextFormField alan(WidgetTester tester, String etiket) =>
        tester.widget<TextFormField>(find.ancestor(
          of: find.text(etiket),
          matching: find.byType(TextFormField),
        ));

    testWidgets('form öneriyle dolu; değişmeden geri dönülürse soru yok',
        (tester) async {
      final d = await _arsiv();
      await d.pigmentler.arsivle('id-P007');
      await _oneriyiAc(tester, d);
      await dokun(tester, _kaydetButonu);

      expect(find.byType(ReceteFormuEkrani), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.text(Metinler.yeniRecete), findsOneWidget);
      expect(find.text(Metinler.oneriFormBilgi), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(ArsivBilgiKutusu),
          matching: find.byIcon(Icons.science_outlined),
        ),
        findsOneWidget,
      );
      expect(alan(tester, Metinler.kod).controller!.text, isEmpty);
      expect(alan(tester, Metinler.renkAdi).controller!.text, isEmpty);
      // Baz TPR seçili, durum Deneme.
      expect(
        tester
            .widget<DropdownButton<String>>(find.byType(DropdownButton<String>))
            .value,
        tpr.id,
      );
      expect(
        tester
            .widget<DropdownButton<RenkAilesi>>(
              find.byType(DropdownButton<RenkAilesi>),
            )
            .value,
        isNull,
      );
      // Kalemler: arşivli P007 hariç, öneri sırasıyla.
      expect(find.text('1,25'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('0,25'), findsNothing);
      // Notlar.
      final notlar = find.byWidgetPredicate(
        (w) =>
            w is EditableText &&
            w.controller.text.startsWith('Deneysel öneri (Renk bul, '),
      );
      expect(notlar, findsOneWidget);
      final notMetni = tester.widget<EditableText>(notlar).controller.text;
      expect(notMetni, contains('Hedef: '));
      expect(notMetni, contains('(elle girildi)'));
      // Ağırlıklar eşit (yuvarlanınca); sıra motorun ağırlık sırası.
      expect(
        notMetni,
        anyOf(
          contains('Kaynaklar: R014 %50, R022 %50'),
          contains('Kaynaklar: R022 %50, R014 %50'),
        ),
      );
      expect(
          notMetni, contains('Arşivli olduğu için eklenmedi: P007 0,25 phr'));

      // Değişiklik yok: geri soru sormadan öneriye döner.
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(ReceteOnerisiEkrani), findsOneWidget);
    });

    testWidgets(
        'parti boş gelir; yazılınca miktarlar önerilen phr\'den uygun birimde '
        '(14.5); öneri ekranında phr açıklaması', (tester) async {
      final d = await _arsiv();
      await _oneriyiAc(tester, d);
      expect(find.text(Metinler.phrAciklama), findsOneWidget);
      await dokun(tester, _kaydetButonu);

      final parti = find.ancestor(
        of: find.text(Metinler.partiMiktari),
        matching: find.byType(TextFormField),
      );
      expect(tester.widget<TextFormField>(parti).controller!.text, isEmpty);
      expect(find.text('1,25'), findsOneWidget);

      await tester.ensureVisible(parti);
      await tester.tap(parti);
      await tester.enterText(parti, '350');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      final miktarlar = find.ancestor(
        of: find.text(Metinler.miktar),
        matching: find.byType(TextFormField),
      );
      expect(
        [
          for (final e in miktarlar.evaluate())
            (e.widget as TextFormField).controller!.text,
        ],
        ['4,375', '3,5', '875'],
      );
      expect(find.byType(SnackBar), findsNothing);
      // Parti yazmak değişikliktir: geri soru sorar.
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
    });

    testWidgets(
        'kaydedince Reçeteler sekmesinde detay açılır, mesaj çıkar; '
        'durum deneme, kalemler ve notlar kaydedilir', (tester) async {
      final d = await _arsiv();
      await _oneriyiAc(tester, d);
      await dokun(tester, _kaydetButonu);

      final kod = find.ancestor(
        of: find.text(Metinler.kod),
        matching: find.byType(TextFormField),
      );
      await tester.enterText(kod, 'r100');
      final renkAdi = find.ancestor(
        of: find.text(Metinler.renkAdi),
        matching: find.byType(TextFormField),
      );
      await tester.enterText(renkAdi, 'Deneme Lacivert');
      await tester.pump();
      final aile = find.byType(DropdownButton<RenkAilesi>);
      await tester.ensureVisible(aile);
      await tester.tap(aile);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mavi').last);
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilledButton, Metinler.kaydet));
      await tester.pumpAndSettle();

      expect(find.byType(ReceteDetayEkrani), findsOneWidget);
      expect(_konum(tester), startsWith('/receteler/'));
      expect(_seciliSekme(tester), 0);
      expect(find.text(Metinler.eklendi('R100')), findsOneWidget);

      final kayit = (await tester.runAsync(() => d.receteler.izle().first))!
          .firstWhere((r) => r.recete.kod == 'R100');
      expect(kayit.recete.durum, ReceteDurumu.deneme);
      expect(kayit.recete.bazMalzemeId, tpr.id);
      expect(kayit.recete.renkAilesi, RenkAilesi.mavi);
      expect(
        [for (final k in kayit.kalemler) (k.pigment.kod, k.oranPhr)],
        [('P003', 1.25), ('P011', 1.0), ('P007', 0.25)],
      );
      expect(kayit.recete.notlar, startsWith('Deneysel öneri (Renk bul, '));

      // Önerili form bir kez kaydedilir (UI-4).
      expect(_kap(tester).read(oneriFormuProvider), isNull);

      // Renk bul sekmesinin yığını yerinde kalır.
      await tester.tap(find.text(Metinler.renkBul).last);
      await tester.pumpAndSettle();
      expect(find.byType(ReceteOnerisiEkrani), findsOneWidget);

      // Kaydet adresi yeniden açılırsa form öneriyle dolmaz: öneriye döner.
      await git(tester, Yollar.renkBulOneriKaydet);
      expect(_konum(tester), Yollar.renkBulOneri);
      expect(find.byType(ReceteFormuEkrani), findsNothing);
      expect(find.byType(ReceteOnerisiEkrani), findsOneWidget);
    });

    testWidgets('değiştirilen formdan geri dönülürse soru çıkar',
        (tester) async {
      final d = await _arsiv();
      await _oneriyiAc(tester, d);
      await dokun(tester, _kaydetButonu);
      final kod = find.ancestor(
        of: find.text(Metinler.kod),
        matching: find.byType(TextFormField),
      );
      await tester.enterText(kod, 'R101');
      await tester.pump();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
    });
  });

  group('Notlar ve biçim (birim)', () {
    test('yüzde: tam sayı, yüzde işareti önde, %1 altı', () {
      expect(Metinler.yuzde(45), '%45');
      expect(Metinler.yuzde(1), '%1');
      expect(Metinler.yuzde(0), '< %1');
      expect(Metinler.yuzdeEtiketi(0), 'yüzde birden az');
      expect(Metinler.yuzdeEtiketi(20), 'yüzde 20');
    });

    testWidgets(
        'kaynak yüzdeleri: satır ve not aynı dağıtımı gösterir '
        '(1/3 üçlü → %34 %33 %33; 0,995/0,005 → %100 ve "< %1")',
        (tester) async {
      final d = await _arsiv();
      final o = await _beklenen(
        tester,
        d,
        RenkBulAramasi.elle(_ortadaki).hedef,
      );
      ReceteOnerisi agirlikla(List<double> w) => ReceteOnerisi(
            hedef: o.hedef,
            bazMalzemeId: o.bazMalzemeId,
            adaySayisi: o.adaySayisi,
            kaynaklar: [
              for (var i = 0; i < w.length; i++)
                OneriKaynagi(
                  detay: o.kaynaklar[i].detay,
                  fotoLab: o.kaynaklar[i].fotoLab,
                  deltaE: o.kaynaklar[i].deltaE,
                  agirlik: w[i],
                ),
            ],
            kalemler: o.kalemler,
            tahminiLab: o.tahminiLab,
            tahminiDeltaE: o.tahminiDeltaE,
            uyumHatasi: o.uyumHatasi,
            disDeger: o.disDeger,
            guven: o.guven,
            hedefDuzeltmesiz: o.hedefDuzeltmesiz,
            uyarilar: o.uyarilar,
          );

      Future<List<String>> satirlar(ReceteOnerisi oneri) async {
        final kaynaklar = oneri.agirlikliKaynaklar;
        final yuzdeler = oneri.kaynakYuzdeleri;
        await tester.pumpWidget(MaterialApp(
          home: Scaffold(
            body: Column(children: [
              for (var i = 0; i < kaynaklar.length; i++)
                KaynakSatiri(
                  kaynak: kaynaklar[i],
                  yuzde: yuzdeler[i],
                  onTap: () {},
                ),
            ]),
          ),
        ));
        return [
          for (final k in kaynaklar)
            tester
                .widget<Text>(find.descendant(
                  of: find.byWidgetPredicate(
                      (w) => w is KaynakSatiri && w.kaynak == k),
                  matching: find.byWidgetPredicate(
                      (w) => w is Text && (w.data ?? '').contains('%')),
                ))
                .data!,
        ];
      }

      String notKaynaklari(ReceteOnerisi oneri) => oneriNotuOlustur(
            oneri,
            RenkBulAramasi.elle(_ortadaki),
            DateTime(2026, 12, 7),
          ).split('\n').firstWhere((s) => s.startsWith('Kaynaklar: '));

      final kod = [for (final k in o.kaynaklar) k.detay.recete.kod];

      final ucEsit = agirlikla([1 / 3, 1 / 3, 1 / 3]);
      expect(await satirlar(ucEsit), ['%34', '%33', '%33']);
      expect(
        notKaynaklari(ucEsit),
        'Kaynaklar: ${kod[0]} %34, ${kod[1]} %33, ${kod[2]} %33',
      );

      final kucuk = agirlikla([0.995, 0.005]);
      expect(await satirlar(kucuk), ['%100', '< %1']);
      expect(
        notKaynaklari(kucuk),
        'Kaynaklar: ${kod[0]} %100, ${kod[1]} < %1',
      );
    });

    test('güven eşiğinin değeri ekrandaki ΔE ile aynı (backend-2)', () {
      for (final x in [2.04, 2.05, 2.06, 4.94, 4.95, 4.96, 5.04, 0.0]) {
        expect(
          deltaESayisi(x),
          deltaESayisi(gosterilenDeltaE(x)),
          reason: '$x',
        );
        expect(
          double.parse(deltaESayisi(x).replaceAll(',', '.')),
          gosterilenDeltaE(x),
          reason: '$x',
        );
      }
    });

    test('fotoğraflı reçete sayısı ve baz alt yazısı', () {
      expect(Metinler.fotografliReceteSayisi(0), 'Fotoğraflı reçete yok');
      expect(Metinler.fotografliReceteSayisi(14), '14 fotoğraflı reçete');
      expect(
        Metinler.oneriBazAltYazi(1, etkin: false),
        '1 fotoğraflı reçete · en az 2 gerekir',
      );
      expect(Metinler.oneriBazAltYazi(9, etkin: true), '9 fotoğraflı reçete');
    });

    test('oneriNotu: beş satırlık kalıp, dış değer eki', () {
      final metin = Metinler.oneriNotu(
        tarih: '06.12.2026',
        hedefLab: 'L* 42,1 · a* 3,2 · b* −28,0',
        hedefKaynak: 'fotoğraftan, beyaz zemine göre düzeltildi',
        tahminiLab: 'L* 43,0 · a* 2,8 · b* −26,9',
        deltaE: '1,8',
        guvenDuzeyi: 'Orta',
        disDeger: true,
        kaynaklar: ['R014 %45', 'R022 %35', 'R031 %20'],
        arsivliler: ['P007 0,2 phr'],
      );
      expect(
        metin,
        'Deneysel öneri (Renk bul, 06.12.2026).\n'
        'Hedef: L* 42,1 · a* 3,2 · b* −28,0 '
        '(fotoğraftan, beyaz zemine göre düzeltildi)\n'
        'Tahmini: L* 43,0 · a* 2,8 · b* −26,9 · ΔE 1,8 · Güven: Orta · '
        'Dış değer\n'
        'Kaynaklar: R014 %45, R022 %35, R031 %20\n'
        'Arşivli olduğu için eklenmedi: P007 0,2 phr',
      );
    });

    test('oneriNotuOlustur: hedef kaynağı, tarih, arşivsiz son satır yok', () {
      final oneri = ReceteOnerisi(
        hedef: RenkBulAramasi.elle(_lacivert).hedef,
        bazMalzemeId: tpr.id,
        adaySayisi: 2,
        kaynaklar: const [],
        kalemler: const [],
        tahminiLab: _lacivert,
        tahminiDeltaE: 0,
        uyumHatasi: 0,
        disDeger: false,
        guven: OneriGuveni.iyi,
        hedefDuzeltmesiz: false,
        uyarilar: const [],
      );
      final gun = DateTime(2026, 12, 6);
      final elle = oneriNotuOlustur(oneri, RenkBulAramasi.elle(_lacivert), gun);
      final satirlar = elle.split('\n');
      expect(satirlar, hasLength(4));
      expect(satirlar[0], 'Deneysel öneri (Renk bul, 06.12.2026).');
      expect(satirlar[1], 'Hedef: L* 40,0 · a* 5,0 · b* −32,0 (elle girildi)');
      expect(
        satirlar[2],
        'Tahmini: L* 40,0 · a* 5,0 · b* −32,0 · ΔE 0,0 · Güven: İyi',
      );
      expect(
        oneriNotuOlustur(
          oneri,
          RenkBulAramasi.fotograf(_lacivert, zemin: ZeminTuru.gri),
          gun,
        ).split('\n')[1],
        endsWith('(fotoğraftan, gri zemine göre düzeltildi)'),
      );
      expect(
        oneriNotuOlustur(
          oneri,
          RenkBulAramasi.fotograf(_lacivert, zemin: null),
          gun,
        ).split('\n')[1],
        endsWith('(fotoğraftan, düzeltmesiz)'),
      );
    });

    test('phr biçimi formla aynı (3 ondalık, gereksiz sıfırsız)', () {
      expect(phrYaz(1.312), '1,312');
      expect(phrYaz(2.45), '2,45');
    });
  });

  group('Erişilebilirlik ve dar ekran (12.6)', () {
    Future<void> darEkran(WidgetTester tester, double olcek) async {
      final d = await _arsiv();
      await d.pigmentler.arsivle('id-P007');
      tester.platformDispatcher.textScaleFactorTestValue = olcek;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await uygulamayiAc(tester, d);
      tester.view.physicalSize = const Size(320, 2400);
      await tester.pumpAndSettle();
      _kap(tester)
          .read(sonAramaProvider.notifier)
          .koy(RenkBulAramasi.elle(_ortadaki));
      await git(tester, Yollar.renkBulSonuc);
      expect(tester.takeException(), isNull);
      await _altSayfayiAc(tester);
      expect(tester.takeException(), isNull);
      await tester.tap(_sayfada(find.text('TPR')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(ReceteOnerisiEkrani), findsOneWidget);
      // Kutular 320 px'te de yan yana.
      final kutular = find.descendant(
        of: find.byType(ReceteOnerisiEkrani),
        matching: find.byWidgetPredicate(
          (w) => w is Container && w.constraints?.maxHeight == 96,
        ),
      );
      expect(
        tester.getRect(kutular.at(0)).top,
        tester.getRect(kutular.at(1)).top,
      );
      // phr ve yüzde adın altına iner.
      expect(
        tester.getTopLeft(find.text('1,25 phr')).dy,
        greaterThan(tester.getTopLeft(find.text('P003 · Ultramarin Mavi')).dy),
      );
      // Sayfanın sonuna kadar kaydırınca da taşma yok.
      await tester.scrollUntilVisible(
        find.text('Lacivert Mat'),
        200,
        scrollable: find.descendant(
          of: find.byType(ReceteOnerisiEkrani),
          matching: find.byType(Scrollable),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.textContaining('%50 · R014 · ΔE'), findsOneWidget);
      await dokun(tester, _kaydetButonu);
      expect(tester.takeException(), isNull);
      expect(find.text(Metinler.oneriFormBilgi), findsOneWidget);
    }

    testWidgets('320 px, 1.0× yazı: taşma yok', (tester) async {
      await darEkran(tester, 1.0);
    });

    // Roboto yüklenir (test yazı tipi her karakteri 1 em çizer); yüklenen
    // yazı tipi sonraki testlere de geçtiği için bu test en sonda.
    testWidgets('320 px, 2,0× yazı (Roboto): taşma yok', (tester) async {
      final roboto = await tester.runAsync(_robotoYukle) ?? false;
      if (!roboto) {
        markTestSkipped('Roboto dosyaları bulunamadı');
        return;
      }
      await darEkran(tester, 2.0);
    });
  });
}
