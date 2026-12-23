// Renk bul ekranları (docs/TASARIM.md 11): başlangıç, L*a*b* gir,
// fotoğraftan (K3 sihirbazının Bölge + Zemin adımları), sonuçlar, son
// arama, yönlendirme, erişilebilirlik ve dar ekran.

import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/foto/fotograf_pikselleri.dart';
import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/router/yonlendirici.dart';
import 'package:renk_recetesi/core/widgets/secenek_karti.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_saglayicilari.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf.dart';
import 'package:renk_recetesi/features/receteler/recete_detay_ekrani.dart';
import 'package:renk_recetesi/features/receteler/receteler_ekrani.dart';
import 'package:renk_recetesi/features/renk_bul/lab_giris_ekrani.dart';
import 'package:renk_recetesi/features/renk_bul/renk_bul_ekrani.dart';
import 'package:renk_recetesi/features/renk_bul/renk_bul_fotograf_ekrani.dart';
import 'package:renk_recetesi/features/renk_bul/renk_bul_saglayicilari.dart';
import 'package:renk_recetesi/features/renk_bul/renk_bul_sonuc_ekrani.dart';
import 'package:renk_recetesi/features/renk_bul/sonuc_satiri.dart';
import 'package:renk_recetesi/features/renk_bul/veri/renk_bul.dart';

import '../fotograflar/ortak.dart';
import '../yardimcilar/bellek_pigment_deposu.dart';
import '../yardimcilar/sahte_fotograf_secici.dart';

const Lab _hedef = Lab(42.1, 3.2, -28);
const Lab _geceMavisi = Lab(40, 5, -32);
const Lab _kirmizi = Lab(50, 60, 40);

final _beyaz = ZeminDuzeltmesi(
  tur: ZeminTuru.beyaz,
  zemin: const ReferansNoktasi(x: 0.1, y: 0.1, rgb: Srgb(0.9, 0.9, 0.9)),
);

/// Üç fotoğraflı (biri düzeltmesiz) ve bir fotoğrafsız reçete.
Future<Depolar> _arsiv() async {
  final d = Depolar(pigmentListesi: [
    ornekPigment(kod: 'P1'),
    ornekPigment(kod: 'P2', stokta: false),
  ]);
  final r1 = await d.recete(pigmentIdleri: ['id-P1']);
  await d.fotograf(r1, lab: _hedef, duzeltme: _beyaz);
  final r2 = await d.recete(
    kod: 'R002',
    renkAdi: 'Gece Mavisi',
    pigmentIdleri: ['id-P2'],
  );
  await d.fotograf(r2, lab: _geceMavisi);
  final r3 = await d.recete(kod: 'R003', renkAdi: 'Kırmızı');
  await d.fotograf(r3, lab: _kirmizi, duzeltme: _beyaz);
  await d.recete(kod: 'R004', renkAdi: 'Fotoğrafsız');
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

Future<void> _renkBulAc(WidgetTester tester, Depolar d) async {
  await uygulamayiAc(tester, d);
  await git(tester, Yollar.renkBul);
}

Finder get _renkBulButonu =>
    find.widgetWithText(FilledButton, Metinler.renkBulButon);

Future<void> _labGir(
  WidgetTester tester,
  String l,
  String a,
  String b,
) async {
  final alanlar = find.byType(TextField);
  await tester.enterText(alanlar.at(0), l);
  await tester.enterText(alanlar.at(1), a);
  await tester.enterText(alanlar.at(2), b);
  await tester.pumpAndSettle();
}

/// Başlangıç → "L*a*b* gir" → değerler → "Renk bul".
Future<void> _elleAra(
  WidgetTester tester, {
  String l = '42,1',
  String a = '3,2',
  String b = '-28',
}) async {
  await metneDokun(tester, Metinler.labGir);
  expect(find.byType(LabGirisEkrani), findsOneWidget);
  await _labGir(tester, l, a, b);
  await tester.tap(_renkBulButonu);
  await tester.pumpAndSettle();
}

/// Başlangıç → "Fotoğraftan" → (alt sayfa) "Galeriden seç".
Future<void> _fotografSec(WidgetTester tester, Depolar d) async {
  await metneDokun(tester, Metinler.fotograftan);
  if (d.secici.kaynakSecimiVar) {
    await tester.tap(find.text(Metinler.galeridenSec));
    await tester.pumpAndSettle();
  }
}

/// Başlangıç, L*a*b* formu ve sonuçlar taşmasız; dar ekranda ya da büyük
/// yazıda ΔE başlığın altına iner.
Future<void> _darEkranDenetimi(
  WidgetTester tester,
  Size boyut,
  double olcek,
) async {
  final d = await _arsiv();
  tester.platformDispatcher.textScaleFactorTestValue = olcek;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await uygulamayiAc(tester, d);
  tester.view.physicalSize = boyut;
  await tester.pumpAndSettle();
  await git(tester, Yollar.renkBul);
  expect(tester.takeException(), isNull);
  await tester.scrollUntilVisible(find.text(Metinler.labGir), 100,
      scrollable: find.byType(Scrollable).last);
  await metneDokun(tester, Metinler.labGir);
  expect(tester.takeException(), isNull);
  await _labGir(tester, '42,1', '3,2', '-28');
  await tester.tap(_renkBulButonu);
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
  expect(find.text(Metinler.yeniArama), findsOneWidget);
  final dar = boyut.width < 360 || olcek >= 1.5;
  final kaydirma = find
      .descendant(
        of: find.byType(RenkBulSonucEkrani),
        matching: find.byType(Scrollable),
      )
      .first;
  await tester.scrollUntilVisible(
    find.text('R001 · TPR'),
    100,
    scrollable: kaydirma,
  );
  await tester.pumpAndSettle();
  expect(
    find.text('${Metinler.deltaE('0,0')} · ${Metinler.yakinlikCokYakin}'),
    dar ? findsOneWidget : findsNothing,
  );
  expect(
      find.text(Metinler.deltaE('0,0')), dar ? findsNothing : findsOneWidget);
  await tester.scrollUntilVisible(
    find.text(Metinler.fotografsizKarsilastirilmadi(1)),
    100,
    scrollable: kaydirma,
  );
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
  await tester.tap(find.byType(BackButton));
  await tester.pumpAndSettle();
  expect(find.text(Metinler.sonArama), findsOneWidget);
  expect(tester.takeException(), isNull);
}

/// Flutter SDK'daki Roboto'yu yükler (test/ui/k2_tur_test.dart ile aynı).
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
      'Roboto-Bold.ttf'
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

void main() {
  group('başlangıç (11.1)', () {
    testWidgets('fotoğraflı reçete yoksa boş durum; "Reçetelere git"',
        (tester) async {
      final d = Depolar();
      final id = await d.recete();
      await _renkBulAc(tester, d);
      expect(find.text(Metinler.fotografliReceteYokBaslik), findsOneWidget);
      expect(find.text(Metinler.fotografliReceteYokAciklama), findsOneWidget);
      // Sonuç çıkmayacak arama başlatılmasın: arama kartları yok.
      expect(find.text(Metinler.fotograftan), findsNothing);
      expect(find.text(Metinler.labGir), findsNothing);
      expect(find.text(Metinler.renkFormuleEt), findsOneWidget);

      // Arşivlenmiş reçetenin fotoğrafı da sayılmaz.
      await d.fotograf(id);
      await d.receteler.arsivle(id);
      await tester.pumpAndSettle();
      expect(find.text(Metinler.fotograftan), findsNothing);

      await metneDokun(tester, Metinler.recetelereGit);
      expect(find.byType(RecetelerEkrani), findsOneWidget);
    });

    testWidgets('seçenek kartları ve karşılaştırma sayısı; son arama yok',
        (tester) async {
      final anlam = tester.ensureSemantics();
      final d = await _arsiv();
      await _renkBulAc(tester, d);
      expect(find.text(Metinler.renkBulSoru), findsOneWidget);
      expect(find.byType(SecenekKarti), findsNWidgets(3));
      expect(find.text(Metinler.renkBulKarsilastirmaSayisi(3)), findsOneWidget);
      expect(find.text(Metinler.sonArama), findsNothing);
      expect(find.byType(FilledButton), findsNothing);
      expect(
        tester.getSemantics(
            find.widgetWithText(SecenekKarti, Metinler.fotograftan)),
        isSemantics(
          label: '${Metinler.fotograftan}. ${Metinler.fotograftanAciklama}',
          isButton: true,
          hasTapAction: true,
          onTapHint: Metinler.ac,
        ),
      );
      for (final kart in find.byType(SecenekKarti).evaluate()) {
        expect(kart.size!.height, greaterThanOrEqualTo(72));
      }
      anlam.dispose();
    });
  });

  group('L*a*b* gir (11.2)', () {
    testWidgets(
        'L* otomatik odakta; boş basınca hatalar ve ilk hatalı alana odak; '
        'yazdıkça güncellenir', (tester) async {
      final d = await _arsiv();
      await _renkBulAc(tester, d);
      await metneDokun(tester, Metinler.labGir);

      final alanlar = find.byType(TextField);
      expect(
          tester.widget<TextField>(alanlar.at(0)).focusNode!.hasFocus, isTrue);
      expect(find.text(Metinler.labLAraligi), findsOneWidget);
      expect(find.text(Metinler.labAbAraligi), findsNWidgets(2));
      // Önizleme ancak üç değer geçerliyse.
      expect(find.text(Metinler.onizleme), findsNothing);

      // Doğrulama ilk basışta.
      await tester.enterText(alanlar.at(0), '101');
      await tester.pump();
      expect(find.text(Metinler.labLAralik), findsNothing);
      await tester.tap(_renkBulButonu);
      await tester.pumpAndSettle();
      expect(find.text(Metinler.labLAralik), findsOneWidget);
      expect(find.text(Metinler.labDegerGirin('a*')), findsOneWidget);
      expect(find.text(Metinler.labDegerGirin('b*')), findsOneWidget);
      expect(
          tester.widget<TextField>(alanlar.at(0)).focusNode!.hasFocus, isTrue);
      expect(find.byType(LabGirisEkrani), findsOneWidget);

      // Sonra yazdıkça.
      await tester.enterText(alanlar.at(0), '50');
      await tester.enterText(alanlar.at(1), '1,234');
      await tester.enterText(alanlar.at(2), 'x');
      await tester.pumpAndSettle();
      expect(find.text(Metinler.labLAralik), findsNothing);
      expect(find.text(Metinler.labOndalik), findsOneWidget);
      // Harf yazılamaz (süzgeç) → boş.
      expect(find.text(Metinler.labDegerGirin('b*')), findsOneWidget);
      await tester.tap(_renkBulButonu);
      await tester.pumpAndSettle();
      expect(
          tester.widget<TextField>(alanlar.at(1)).focusNode!.hasFocus, isTrue);

      await tester.enterText(alanlar.at(2), '−300');
      await tester.pump();
      expect(find.text(Metinler.labAbAralik('b*')), findsOneWidget);
      // Kaydedilmez, hiçbir arama yazılmadı.
      expect(_kap(tester).read(sonAramaProvider), isNull);
    });

    testWidgets('alanlar en çok 10 karakter alır (G-503)', (tester) async {
      final d = await _arsiv();
      await _renkBulAc(tester, d);
      await metneDokun(tester, Metinler.labGir);
      final alanlar = find.byType(TextField);
      for (var i = 0; i < 3; i++) {
        final alan = tester.widget<TextField>(alanlar.at(i));
        expect(
          alan.inputFormatters!
              .whereType<LengthLimitingTextInputFormatter>()
              .single
              .maxLength,
          10,
        );
      }
      await tester.enterText(alanlar.at(0), '12345678901234');
      await tester.pump();
      expect(
        tester.widget<TextField>(alanlar.at(0)).controller!.text,
        '1234567890',
      );
    });

    testWidgets('önizleme: ekranda gösterilebilir / gösterilemez notu',
        (tester) async {
      final d = await _arsiv();
      await _renkBulAc(tester, d);
      await metneDokun(tester, Metinler.labGir);
      await _labGir(tester, '42,1', '3,2', '-28');
      expect(find.text(Metinler.onizleme), findsOneWidget);
      expect(find.text(Metinler.labOnizlemeNotu), findsOneWidget);
      await _labGir(tester, '50', '127', '−128');
      expect(find.text(Metinler.labEkrandaGosterilemez), findsOneWidget);
      expect(find.text(Metinler.labOnizlemeNotu), findsNothing);
    });

    testWidgets('b*\'de Enter = "Renk bul"; form yığından çıkar',
        (tester) async {
      final d = await _arsiv();
      await _renkBulAc(tester, d);
      await metneDokun(tester, Metinler.labGir);
      await _labGir(tester, '42.1', '+3,2', ' -28 ');
      await tester.showKeyboard(find.byType(TextField).at(2));
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.byType(RenkBulSonucEkrani), findsOneWidget);
      expect(_konum(tester), Yollar.renkBulSonuc);
      expect(_kap(tester).read(sonAramaProvider)!.lab, _hedef);

      // Geri: başlangıç (form değil).
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(RenkBulEkrani), findsOneWidget);
      expect(find.byType(LabGirisEkrani), findsNothing);
    });
  });

  group('sonuçlar (11.4)', () {
    testWidgets(
        'hedef bölümü, yaklaşık kartı, sıralı satırlar, ΔE ve yakınlık, '
        'durum ve düzeltme farkı, alt bilgi', (tester) async {
      final d = await _arsiv();
      await _renkBulAc(tester, d);
      await _elleAra(tester);

      expect(find.text(Metinler.aradiginizRenk), findsOneWidget);
      expect(find.text(Metinler.kaynakElle), findsOneWidget);
      expect(find.text('L* 42,1 · a* 3,2 · b* −28,0'), findsOneWidget);
      // Elle: düzeltme satırı yok.
      expect(find.text(Metinler.duzeltmesiz), findsNothing);
      expect(find.text(Metinler.yaklasikBaslik), findsOneWidget);
      expect(find.text(Metinler.yaklasikGovde), findsOneWidget);
      expect(find.text(Metinler.enYakinReceteler(3)), findsOneWidget);
      expect(find.text(Metinler.yakinReceteYok), findsNothing);

      final satirlar = tester
          .widgetList<SonucSatiri>(find.byType(SonucSatiri))
          .map((s) => s.sonuc.kod)
          .toList();
      expect(satirlar, ['R001', 'R002', 'R003']);

      expect(find.text(Metinler.deltaE('0,0')), findsOneWidget);
      expect(find.text(Metinler.yakinlikCokYakin), findsOneWidget);
      expect(find.text(Metinler.yapilabilirBaslik), findsOneWidget);
      final d2 = labSayiYaz(deltaE2000(_hedef, _geceMavisi));
      expect(find.text(Metinler.deltaE(d2)), findsOneWidget);
      // Elle girilen hedef düzeltilmiş sayılır; R002'nin fotoğrafı
      // düzeltmesiz.
      expect(
        find.text('${Metinler.pigmentEksik} · ${Metinler.duzeltmeFarkli}'),
        findsOneWidget,
      );
      expect(find.text(Metinler.pigmentYok), findsOneWidget);
      expect(find.text(Metinler.yakinlikUzak), findsOneWidget);
      expect(find.text('R001 · TPR'), findsOneWidget);
      expect(find.byIcon(Icons.chevron_right), findsNothing);
      expect(
          find.text(Metinler.fotografsizKarsilastirilmadi(1)), findsOneWidget);
      expect(find.textContaining('düzeltme bilgisi okunamadığı'), findsNothing);
      for (final s in find.byType(SonucSatiri).evaluate()) {
        expect(s.size!.height, greaterThanOrEqualTo(88));
      }
    });

    testWidgets('en yakın bile uzaksa not; okunamayan alt bilgisi',
        (tester) async {
      final d = await _arsiv();
      final bozuk = await d.recete(kod: 'R005', renkAdi: 'Bozuk');
      final f = await d.fotograf(bozuk);
      d.fotograflar.duzeltmeyiBoz(f.id, '{bozuk');
      await _renkBulAc(tester, d);
      await _elleAra(tester, l: '95', a: '-60', b: '90');
      expect(find.text(Metinler.yakinReceteYok), findsOneWidget);
      expect(find.text(Metinler.duzeltmeOkunamadiKarsilastirilmadi(1)),
          findsOneWidget);
    });

    testWidgets('elle girilen değer sRGB dışındaysa not', (tester) async {
      final d = await _arsiv();
      await _renkBulAc(tester, d);
      await _elleAra(tester, l: '50', a: '127', b: '-128');
      expect(find.text(Metinler.labEkrandaGosterilemez), findsOneWidget);
    });

    testWidgets(
        'satıra dokununca detay Renk bul sekmesinde; geri sonuçlara; '
        'sekme değiştirip dönünce sonuçlar durur', (tester) async {
      final d = await _arsiv();
      await _renkBulAc(tester, d);
      await _elleAra(tester);
      await dokun(tester, find.byType(SonucSatiri).first);
      expect(find.byType(ReceteDetayEkrani), findsOneWidget);
      expect(_seciliSekme(tester), 2);
      expect(
        tester.widget<ReceteDetayEkrani>(find.byType(ReceteDetayEkrani)).konum,
        ReceteKonumu.renkBul,
      );

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(RenkBulSonucEkrani), findsOneWidget);

      // Sekme değiştirip dönünce aynı ekran.
      await tester.tap(find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(Metinler.receteler),
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(Metinler.renkBul),
      ));
      await tester.pumpAndSettle();
      expect(find.byType(RenkBulSonucEkrani), findsOneWidget);
    });

    testWidgets(
        'liste canlı: arşivlenen reçete çıkar; hiç kalmazsa "Sonuç yok" ve '
        '"Yeni arama"', (tester) async {
      final d = await _arsiv();
      await _renkBulAc(tester, d);
      await _elleAra(tester);
      final kayitlar = await d.receteler.izle().first;
      final r1 = kayitlar.firstWhere((r) => r.recete.kod == 'R001');
      await d.receteler.arsivle(r1.recete.id);
      await tester.pumpAndSettle();
      expect(find.text(Metinler.enYakinReceteler(2)), findsOneWidget);
      expect(
        tester.widget<SonucSatiri>(find.byType(SonucSatiri).first).sonuc.kod,
        'R002',
      );

      for (final r in kayitlar) {
        if (r.recete.kod != 'R001') await d.receteler.arsivle(r.recete.id);
      }
      await tester.pumpAndSettle();
      expect(find.byType(SonucSatiri), findsNothing);
      expect(find.text(Metinler.sonucYok), findsOneWidget);
      expect(find.text(Metinler.sonucKalmadi), findsOneWidget);
      // Hedef ve uyarı yine görünür.
      expect(find.text(Metinler.aradiginizRenk), findsOneWidget);
      expect(find.text(Metinler.yaklasikBaslik), findsOneWidget);

      await dokun(
          tester, find.widgetWithText(OutlinedButton, Metinler.yeniArama));
      expect(find.byType(RenkBulEkrani), findsOneWidget);
      expect(_kap(tester).read(sonAramaProvider), isNull);
    });
  });

  group('son arama (11.5)', () {
    testWidgets(
        'geri → başlangıçta "Son arama"; dokununca sonuçlar; "Yeni arama" '
        'siler', (tester) async {
      final anlam = tester.ensureSemantics();
      final d = await _arsiv();
      await _renkBulAc(tester, d);
      await _elleAra(tester);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      expect(find.text(Metinler.sonArama), findsOneWidget);
      expect(
        tester.getSemantics(find.byType(SonAramaSatiri)),
        isSemantics(
          label: Metinler.sonAramaEtiketi(
            'L yıldız 42,1; a yıldız 3,2; b yıldız eksi 28,0',
          ),
          isButton: true,
          hasTapAction: true,
        ),
      );
      await metneDokun(tester, Metinler.sonArama);
      expect(find.byType(RenkBulSonucEkrani), findsOneWidget);

      await tester.tap(find.text(Metinler.yeniArama));
      await tester.pumpAndSettle();
      expect(find.byType(RenkBulEkrani), findsOneWidget);
      expect(find.text(Metinler.sonArama), findsNothing);
      anlam.dispose();
    });

    testWidgets(
        'adres doğrudan açılırsa (bellekte hedef / fotoğraf yok) başlangıç',
        (tester) async {
      final d = await _arsiv();
      final kayitlar = await d.receteler.izle().first;
      await uygulamayiAc(tester, d);
      await git(tester, Yollar.renkBulSonuc);
      expect(find.byType(RenkBulEkrani), findsOneWidget);
      expect(_konum(tester), Yollar.renkBul);
      await git(tester, Yollar.renkBulReceteDetay(kayitlar.first.recete.id));
      expect(find.byType(RenkBulEkrani), findsOneWidget);
      await git(tester, Yollar.renkBulFotograf);
      expect(find.byType(RenkBulFotografEkrani), findsNothing);
      expect(find.byType(RenkBulEkrani), findsOneWidget);
    });
  });

  group('fotoğraftan (11.3)', () {
    testWidgets(
        'alt sayfa → 2 adımlı sihirbaz; zemin → "Renk bul"; hiçbir şey '
        'kaydedilmez, fotoğraf bellekten silinir', (tester) async {
      final d = await _arsiv();
      final eklenen = d.fotograflar.ekleCagrisi;
      await _renkBulAc(tester, d);
      await _fotografSec(tester, d);

      expect(find.byType(RenkBulFotografEkrani), findsOneWidget);
      expect(find.text(Metinler.fotograftanRenkBul), findsOneWidget);
      expect(find.text(Metinler.adim(1, 2)), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      expect(_kap(tester).read(renkBulFotografiProvider), isNotNull);

      await tester.tap(find.widgetWithText(FilledButton, Metinler.devam));
      await tester.pumpAndSettle();
      expect(find.text(Metinler.adim(2, 2)), findsOneWidget);
      expect(find.text(Metinler.adimZeminBaslik), findsOneWidget);
      expect(
        tester.widget<FilledButton>(_renkBulButonu).enabled,
        isFalse,
      );

      await tester.tap(find.text(Metinler.beyazZemin));
      await tester.pumpAndSettle();
      await tester.tapAt(fotoNoktasi(tester, 0.1, 0.1));
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(_renkBulButonu).enabled, isTrue);
      await tester.tap(_renkBulButonu);
      await tester.pumpAndSettle();

      expect(find.byType(RenkBulSonucEkrani), findsOneWidget);
      expect(find.text(Metinler.kaynakFotograf), findsOneWidget);
      expect(find.text(Metinler.beyazZemineGoreDuzeltildi), findsOneWidget);
      expect(find.text(Metinler.hedefDuzeltmesizUyari), findsNothing);
      expect(d.fotograflar.ekleCagrisi, eklenen);
      expect(_kap(tester).read(renkBulFotografiProvider), isNull);
      final arama = _kap(tester).read(sonAramaProvider)!;
      expect(arama.kaynak, HedefKaynagi.fotograf);
      expect(arama.zemin, ZeminTuru.beyaz);
      expect(arama.hedef.duzeltme, HedefDuzeltmesi.duzeltmeli);
      // Mavi numune: en yakın mavi reçeteler önce, kırmızı en sonda.
      expect(
        tester.widget<SonucSatiri>(find.byType(SonucSatiri).last).sonuc.kod,
        'R003',
      );

      // Geri: başlangıç (sihirbaz yığında değil).
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(RenkBulEkrani), findsOneWidget);
      expect(find.text(Metinler.sonArama), findsOneWidget);
    });

    testWidgets(
        '"Referans yok" doğrudan düzeltmesiz sonuçlara; düzeltmeli '
        'reçetelerde "Düzeltme farklı"', (tester) async {
      final d = await _arsiv();
      await _renkBulAc(tester, d);
      await _fotografSec(tester, d);
      await tester.tap(find.widgetWithText(FilledButton, Metinler.devam));
      await tester.pumpAndSettle();
      await tester.tap(find.text(Metinler.referansYok));
      await tester.pumpAndSettle();

      expect(find.byType(RenkBulSonucEkrani), findsOneWidget);
      expect(find.text(Metinler.duzeltmesiz), findsOneWidget);
      expect(find.text(Metinler.hedefDuzeltmesizUyari), findsOneWidget);
      final notlar = tester
          .widgetList<SonucSatiri>(find.byType(SonucSatiri))
          .map((s) => (s.sonuc.kod, s.sonuc.duzeltmeUyumsuz));
      expect(notlar, containsAll([('R001', true), ('R002', false)]));
    });

    testWidgets(
        'geri: Adım 2 → Adım 1; Adım 1\'de onaysız çıkış ve fotoğraf '
        'silinir', (tester) async {
      final d = await _arsiv();
      await _renkBulAc(tester, d);
      await _fotografSec(tester, d);
      await tester.tap(find.widgetWithText(FilledButton, Metinler.devam));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text(Metinler.adim(1, 2)), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(RenkBulEkrani), findsOneWidget);
      expect(_kap(tester).read(renkBulFotografiProvider), isNull);
      expect(_kap(tester).read(sonAramaProvider), isNull);
    });

    testWidgets(
        'sihirbaz kapanınca ve arama bitince görüntü önbellekten atılır '
        '(G-502)', (tester) async {
      final d = await _arsiv();
      await _renkBulAc(tester, d);
      await _fotografSec(tester, d);
      final onbellek = PaintingBinding.instance.imageCache;
      var bayt = _kap(tester).read(renkBulFotografiProvider)!.bayt;
      expect(onbellek.containsKey(MemoryImage(bayt)), isTrue);
      // Geri: sihirbaz kapanır.
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(RenkBulEkrani), findsOneWidget);
      expect(onbellek.containsKey(MemoryImage(bayt)), isFalse);

      // Arama biter: sihirbaz fotoğrafı siler.
      await _fotografSec(tester, d);
      bayt = _kap(tester).read(renkBulFotografiProvider)!.bayt;
      expect(onbellek.containsKey(MemoryImage(bayt)), isTrue);
      await tester.tap(find.widgetWithText(FilledButton, Metinler.devam));
      await tester.pumpAndSettle();
      await tester.tap(find.text(Metinler.referansYok));
      await tester.pumpAndSettle();
      expect(find.byType(RenkBulSonucEkrani), findsOneWidget);
      expect(onbellek.containsKey(MemoryImage(bayt)), isFalse);
    });

    test('temizle ve yeni koy önceki görüntüyü önbellekten atar', () {
      TestWidgetsFlutterBinding.ensureInitialized();
      final kap = ProviderContainer();
      addTearDown(kap.dispose);
      final onbellek = PaintingBinding.instance.imageCache;
      Uint8List yer(int n) {
        final b = Uint8List.fromList([n, 1, 2, 3]);
        onbellek.putIfAbsent(
          MemoryImage(b),
          () => OneFrameImageStreamCompleter(Completer<ImageInfo>().future),
        );
        return b;
      }

      final ilk = yer(1);
      final pikseller = FotografPikselleri(
        genislik: 1,
        yukseklik: 1,
        rgb: Uint8List(3),
      );
      final denetci = kap.read(renkBulFotografiProvider.notifier)
        ..koy(RenkBulFotografi(bayt: ilk, pikseller: pikseller));
      expect(onbellek.containsKey(MemoryImage(ilk)), isTrue);
      final ikinci = yer(2);
      denetci.koy(RenkBulFotografi(bayt: ikinci, pikseller: pikseller));
      expect(onbellek.containsKey(MemoryImage(ilk)), isFalse);
      expect(onbellek.containsKey(MemoryImage(ikinci)), isTrue);
      denetci.temizle();
      expect(onbellek.containsKey(MemoryImage(ikinci)), isFalse);
    });

    testWidgets('Enter ile adımlar; zemin hatası adımı geçirmez',
        (tester) async {
      final d = await _arsiv();
      await _renkBulAc(tester, d);
      await _fotografSec(tester, d);
      final alan = tester
          .widget<Focus>(find.byWidgetPredicate(
            (w) => w is Focus && w.focusNode?.debugLabel == 'fotografAlani',
          ))
          .focusNode!;
      alan.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text(Metinler.adim(2, 2)), findsOneWidget);

      // Beyaz zemin + koyu numuneye nokta → hata, sonuçlara geçilmez.
      await tester.tap(find.text(Metinler.beyazZemin));
      await tester.pumpAndSettle();
      await tester.tapAt(fotoNoktasi(tester, 0.5, 0.5));
      await tester.pumpAndSettle();
      await tester.tap(_renkBulButonu);
      await tester.pumpAndSettle();
      expect(find.text(Metinler.zeminCokKoyu), findsOneWidget);
      expect(find.byType(RenkBulFotografEkrani), findsOneWidget);
    });

    testWidgets(
        'web: alt sayfa yok; hazırlama hatası SnackBar, başlangıçta '
        'kalınır', (tester) async {
      final d = await _arsiv();
      d.secici
        ..kaynakSecimiVar = false
        ..dosya = ornekDosya(gecersizBayt());
      await _renkBulAc(tester, d);
      await metneDokun(tester, Metinler.fotograftan);
      expect(find.text(Metinler.galeridenSec), findsNothing);
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.byType(RenkBulEkrani), findsOneWidget);
      expect(find.byType(RenkBulFotografEkrani), findsNothing);
      expect(_kap(tester).read(renkBulFotografiProvider), isNull);
    });

    testWidgets('iptal sessiz', (tester) async {
      final d = await _arsiv();
      d.secici.dosya = null;
      await _renkBulAc(tester, d);
      await _fotografSec(tester, d);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.byType(RenkBulEkrani), findsOneWidget);
    });
  });

  group('erişilebilirlik ve dar ekran (11.6)', () {
    testWidgets('sonuç satırı ve hedef etiketleri; başlıklar', (tester) async {
      final anlam = tester.ensureSemantics();
      final d = await _arsiv();
      await _renkBulAc(tester, d);
      await _elleAra(tester);
      final d2 = labSayiYaz(deltaE2000(_hedef, _geceMavisi));
      expect(
        tester.getSemantics(find.byType(SonucSatiri).at(1)),
        isSemantics(
          label: '2. Gece Mavisi, R002, TPR, delta E $d2, '
              '${yakinlikSozcugu(yakinlikBandi(deltaE2000(_hedef, _geceMavisi)))}, '
              'pigment eksik, düzeltme farklı',
          isButton: true,
          hasTapAction: true,
          onTapHint: Metinler.ac,
        ),
      );
      expect(
        tester.getSemantics(find.text(Metinler.aradiginizRenk)),
        isSemantics(isHeader: true, label: Metinler.aradiginizRenk),
      );
      expect(
        tester.getSemantics(find.text(Metinler.enYakinReceteler(3))),
        isSemantics(isHeader: true, label: Metinler.enYakinReceteler(3)),
      );
      expect(
        find.bySemanticsLabel(
          '${Metinler.kaynakElle}. L yıldız 42,1; a yıldız 3,2; '
          'b yıldız eksi 28,0',
        ),
        findsOneWidget,
      );
      anlam.dispose();
    });

    for (final (boyut, olcek) in [
      (const Size(320, 568), 1.3),
      (const Size(400, 900), 1.0),
    ]) {
      testWidgets(
          '${boyut.width.toInt()} px, $olcek× yazı: taşma yok; ΔE yerleşimi',
          (tester) => _darEkranDenetimi(tester, boyut, olcek));
    }

    // Roboto yüklenir (test yazı tipi her karakteri 1 em çizer); yüklenen
    // yazı tipi sonraki testlere de geçtiği için bu test en sonda.
    testWidgets('320 px, 2,0× yazı (Roboto): taşma yok; ΔE alt satırda',
        (tester) async {
      final roboto = await tester.runAsync(_robotoYukle) ?? false;
      if (!roboto) {
        markTestSkipped('Roboto dosyaları bulunamadı');
        return;
      }
      await _darEkranDenetimi(tester, const Size(320, 568), 2.0);
    });
  });
}
