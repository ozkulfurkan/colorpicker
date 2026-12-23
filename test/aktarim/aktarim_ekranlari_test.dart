import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show FontLoader, SystemChannels;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/router/yonlendirici.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/features/aktarim/aktarim_saglayicilari.dart';
import 'package:renk_recetesi/features/aktarim/veri/csv.dart';
import 'package:renk_recetesi/features/aktarim/veri/ice_aktarma.dart';
import 'package:renk_recetesi/features/aktarim/veri/zip.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';

import '../yardimcilar/bellek_aktarim_deposu.dart';
import '../yardimcilar/bellek_baz_malzeme_deposu.dart';
import '../yardimcilar/bellek_pigment_deposu.dart';
import '../yardimcilar/bellek_recete_deposu.dart';
import '../yardimcilar/test_uygulamasi.dart';

SecilenDosya _d(String ad, String metin) =>
    SecilenDosya(ad, Uint8List.fromList(utf8.encode(metin)));

const _pigmentBaslik = 'kod;ad;renk_ailesi;tip;kg_fiyati';
const _receteBaslik = 'kod;renk_adi;renk_ailesi;baz_kod';
const _kalemBaslik = 'recete_kod;pigment_kod;oran_phr';

/// Geçerli + hatalı + zaten var satırları olan üç dosya.
List<SecilenDosya> _ornekDosyalar() => [
      _d(
          'pigmentler.csv',
          '$_pigmentBaslik\n'
              'P1;Titan;Beyaz;Toz;125,50\n'
              'P2;Kırmızı;Kırmızı;Toz;12.5\n'
              'PVAR;Var;Beyaz;Toz;'),
      _d('receteler.csv', '$_receteBaslik\nR1;Bej;Bej;TPR\nR2;Gri;Gri;PVC-X'),
      _d('recete_pigmentleri.csv', '$_kalemBaslik\nR1;P1;1,25\nR2;P1;1'),
    ];

class _Ortam {
  _Ortam() {
    pigmentler = BellekPigmentDeposu([ornekPigment(kod: 'PVAR')]);
    bazlar = BellekBazMalzemeDeposu([ornekBazMalzeme(kod: 'TPR')]);
    receteler = BellekReceteDeposu(pigmentler: pigmentler, bazlar: bazlar);
    depo = BellekAktarimDeposu(
      pigmentler: pigmentler,
      bazlar: bazlar,
      receteler: receteler,
    );
  }

  late final BellekPigmentDeposu pigmentler;
  late final BellekBazMalzemeDeposu bazlar;
  late final BellekReceteDeposu receteler;
  late final BellekAktarimDeposu depo;
  final secici = SahteDosyaSecici();
  final paylasici = SahteDosyaPaylasici();
}

Future<_Ortam> _ac(
  WidgetTester tester,
  String yol, {
  _Ortam? ortam,
  Size boyut = const Size(400, 2400),
}) async {
  final o = ortam ?? _Ortam();
  tester.view.physicalSize = boyut;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    testUygulamasi(
      pigmentDeposu: o.pigmentler,
      bazMalzemeDeposu: o.bazlar,
      receteDeposu: o.receteler,
      aktarimDeposu: o.depo,
      dosyaSecici: o.secici,
      dosyaPaylasici: o.paylasici,
    ),
  );
  await tester.pumpAndSettle();
  ProviderScope.containerOf(tester.element(find.byType(MaterialApp)))
      .read(yonlendiriciProvider)
      .go(yol);
  await tester.pumpAndSettle();
  return o;
}

Future<void> _dokun(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

final _disaAktarButonu = find.widgetWithText(FilledButton, Metinler.disaAktar);

Future<void> _metneDokun(WidgetTester tester, String metin) =>
    _dokun(tester, find.text(metin));

void main() {
  group('Ayarlar (13.1)', () {
    testWidgets('satırlar; İçe ve Dışa aktar sayfaları açılır', (tester) async {
      await _ac(tester, Yollar.ayarlar);
      // Beş ayar satırı + Hesap (TASARIM 15.2).
      expect(find.byType(ListTile), findsNWidgets(6));
      expect(find.text(Metinler.iceAktarAciklama), findsOneWidget);
      expect(find.text(Metinler.disaAktarAciklama), findsOneWidget);
      expect(find.byIcon(Icons.download_outlined), findsOneWidget);
      expect(find.byIcon(Icons.upload_outlined), findsOneWidget);
      for (final t in tester.widgetList<ListTile>(find.byType(ListTile))) {
        expect(t.minTileHeight, 72);
      }
      await _metneDokun(tester, Metinler.iceAktar);
      expect(find.text(Metinler.iceAktarGiris), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await _metneDokun(tester, Metinler.disaAktar);
      expect(find.text(Metinler.disaAktarGiris), findsOneWidget);
    });
  });

  group('İçe aktar', () {
    testWidgets('başlangıç (13.2): metinler, şablon indirilir', (tester) async {
      final o = await _ac(tester, Yollar.iceAktar);
      expect(find.text(Metinler.dosyaPigmentler), findsOneWidget);
      expect(find.text(Metinler.dosyaRecetePigmentleri), findsOneWidget);
      expect(find.text(Metinler.bilmenizGerekenler), findsOneWidget);
      expect(find.text(Metinler.iceAktarKuralBaz), findsOneWidget);
      expect(find.text(Metinler.dosyaSec), findsOneWidget);
      await _metneDokun(tester, Metinler.sablonuIndir);
      final (ad, bayt, mime) = o.paylasici.paylasilanlar.single;
      expect(ad, 'renk-recetesi-sablon.zip');
      expect(mime, zipMime);
      expect(zipAc(bayt).map((c) => c.ad), [
        'pigmentler.csv',
        'receteler.csv',
        'recete_pigmentleri.csv',
        'olcumler.csv',
      ]);
      // Yalnız başlık satırı: örnek veri yok.
      for (final c in zipAc(bayt)) {
        expect(csvOku(c.bayt!).satirlar, isEmpty);
      }
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('şablon hatası SnackBar', (tester) async {
      final o = _Ortam()..paylasici.hata = true;
      await _ac(tester, Yollar.iceAktar, ortam: o);
      await _metneDokun(tester, Metinler.sablonuIndir);
      expect(find.text(Metinler.sablonHazirlanamadi), findsOneWidget);
    });

    testWidgets('seçim iptal: hiçbir şey olmaz', (tester) async {
      final o = await _ac(tester, Yollar.iceAktar);
      await _metneDokun(tester, Metinler.dosyaSec);
      expect(o.secici.cagri, 1);
      expect(find.text(Metinler.iceAktarGiris), findsOneWidget);
    });

    testWidgets('ön izleme → rapor → ekle → sonuç → Reçetelere git',
        (tester) async {
      final o = _Ortam()..secici.secimler.add(_ornekDosyalar());
      await _ac(tester, Yollar.iceAktar, ortam: o);
      await _metneDokun(tester, Metinler.dosyaSec);

      // Seçilen dosyalar ve özet.
      expect(find.text(Metinler.secilenDosyalar), findsOneWidget);
      expect(
        find.text(Metinler.dosyaTurSatir(Metinler.turPigmentler, 3)),
        findsOneWidget,
      );
      expect(find.text('1 eklenecek · 1 zaten var · 1 hatalı'), findsOneWidget);
      expect(find.text('1 eklenecek · 1 hatalı'), findsNWidgets(2));
      // Hatalı satırlar: dosya sırası, Excel satır no, sütun.
      expect(find.text(Metinler.hataliSatirlar(3)), findsOneWidget);
      expect(find.text('pigmentler.csv · Satır 3'), findsOneWidget);
      expect(
        find.text(
          Metinler.sutunNeden('kg_fiyati', Metinler.csvOndalikVirgul),
        ),
        findsOneWidget,
      );
      expect(
        find.text(Metinler.sutunNeden('baz_kod', Metinler.csvBazYok('PVC-X'))),
        findsOneWidget,
      );
      // Ön izlemede hiçbir şey yazılmadı.
      expect(await o.pigmentler.listele(), hasLength(1));

      await _metneDokun(tester, Metinler.raporuKaydet);
      final (ad, bayt, mime) = o.paylasici.paylasilanlar.single;
      expect(ad, 'ice-aktarma-raporu-2026-12-07.csv');
      expect(mime, csvMime);
      final rapor = csvOku(bayt);
      expect(rapor.baslik, ['dosya', 'satir', 'sutun', 'durum', 'neden']);
      expect(
        rapor.satirlar.map((s) => s.hucreler[3]),
        containsAll([Metinler.raporDurumHatali, Metinler.raporDurumAtlandi]),
      );

      await _dokun(tester, find.text(Metinler.kayitlariEkle));
      expect(find.text(Metinler.iceAktarmaTamamlandi), findsOneWidget);
      expect(
        find.text('1 pigment, 1 reçete ve 1 reçete pigmenti eklendi.'),
        findsOneWidget,
      );
      expect(find.text(Metinler.eklenmeyenSatir(4)), findsOneWidget);
      expect(find.text(Metinler.fotograflariDetaydanEkleyin), findsOneWidget);
      expect(find.text(Metinler.raporuKaydet), findsOneWidget);
      expect(
        (await o.pigmentler.listele()).map((p) => p.kod),
        containsAll(['P1', 'PVAR']),
      );

      await _metneDokun(tester, Metinler.recetelereGit);
      expect(find.textContaining('R1'), findsWidgets);
    });

    testWidgets('eklenecek kayıt yok: alt buton gizli, Başka dosya seç kalır',
        (tester) async {
      final o = _Ortam()
        ..secici.secimler.addAll([
          [_d('p.csv', '$_pigmentBaslik\nPVAR;Var;Beyaz;Toz;')],
          null,
        ]);
      await _ac(tester, Yollar.iceAktar, ortam: o);
      await _metneDokun(tester, Metinler.dosyaSec);
      expect(find.text(Metinler.eklenecekKayitYok), findsOneWidget);
      expect(find.text(Metinler.kayitlariEkle), findsNothing);
      expect(find.text('1 zaten var'), findsOneWidget);
      // İptal edilen ikinci seçim ön izlemeyi bozmaz.
      await _metneDokun(tester, Metinler.baskaDosyaSec);
      expect(find.text(Metinler.eklenecekKayitYok), findsOneWidget);
    });

    testWidgets('hiçbir dosya okunamadı (13.4.1)', (tester) async {
      final o = _Ortam()..secici.secimler.add([_d('rapor.csv', 'a;b\n1;2')]);
      await _ac(tester, Yollar.iceAktar, ortam: o);
      await _metneDokun(tester, Metinler.dosyaSec);
      expect(find.text(Metinler.dosyaOkunamadiBaslik), findsOneWidget);
      expect(find.text(Metinler.dosyaTaninmadi), findsOneWidget);
      expect(find.text(Metinler.baskaDosyaSec), findsOneWidget);
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
    });

    testWidgets('uyarı kartları: cihaz, foto, tanınmayan, yalnız kalem',
        (tester) async {
      final o = _Ortam()
        ..secici.secimler.add([
          _d('r.csv',
              '$_receteBaslik;cihaz_l;foto_a;renk\nRX;A;Beyaz;TPR;1;2;3'),
          _d('k.csv', '$_kalemBaslik\nR1;P1;1'),
        ]);
      await _ac(tester, Yollar.iceAktar, ortam: o);
      await _metneDokun(tester, Metinler.dosyaSec);
      expect(find.text(Metinler.cihazSutunlariOkunmadi('cihaz_l')),
          findsOneWidget);
      expect(
          find.text(Metinler.fotoSutunlariOkunmadi('foto_a')), findsOneWidget);
      expect(find.text(Metinler.taninmayanSutunlar('renk')), findsOneWidget);
      expect(find.text(Metinler.yalnizKalemDosyasi), findsNothing);
    });

    testWidgets('yalnız kalem dosyası uyarısı görünür (UI-8)', (tester) async {
      final o = _Ortam()
        ..secici.secimler.add([_d('k.csv', '$_kalemBaslik\nR1;P1;1')]);
      await _ac(tester, Yollar.iceAktar, ortam: o);
      await _metneDokun(tester, Metinler.dosyaSec);
      expect(find.text(Metinler.yalnizKalemDosyasi), findsOneWidget);
    });

    testWidgets('seçici hata atarsa SnackBar (UI-7)', (tester) async {
      final o = _Ortam()..secici.hata = true;
      await _ac(tester, Yollar.iceAktar, ortam: o);
      await _metneDokun(tester, Metinler.dosyaSec);
      expect(find.text(Metinler.csvOkunamadi), findsOneWidget);
      expect(find.text(Metinler.iceAktarGiris), findsOneWidget);
    });

    testWidgets('hiçbir dosya okunamazsa "Dosya okunamadı" duyurulur (UI-7)',
        (tester) async {
      final duyurular = <String>[];
      tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler(
        SystemChannels.accessibility,
        (mesaj) async {
          final veri = (mesaj as Map)['data'] as Map;
          if (veri['message'] is String) duyurular.add(veri['message']);
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger
            .setMockDecodedMessageHandler(SystemChannels.accessibility, null),
      );
      final o = _Ortam()..secici.secimler.add([_d('a.csv', 'x;y\n1;2')]);
      await _ac(tester, Yollar.iceAktar, ortam: o);
      await _metneDokun(tester, Metinler.dosyaSec);
      expect(duyurular, [Metinler.dosyaOkunamadiBaslik]);
    });

    testWidgets('ekleme sürerken rapor ve geri oku pasif (UI-2, UI-3)',
        (tester) async {
      final o = _Ortam()..secici.secimler.add(_ornekDosyalar());
      o.depo.ekleBekle = Completer<void>();
      await _ac(tester, Yollar.ayarlar, ortam: o);
      await _metneDokun(tester, Metinler.iceAktar);
      await _metneDokun(tester, Metinler.dosyaSec);
      final ekle = find.text(Metinler.kayitlariEkle);
      await tester.ensureVisible(ekle);
      await tester.tap(ekle);
      await tester.pump();
      await tester.pump();

      final rapor = tester.widget<TextButton>(
        find.ancestor(
          of: find.text(Metinler.raporuKaydet),
          matching: find.byWidgetPredicate((w) => w is TextButton),
        ),
      );
      expect(rapor.onPressed, isNull);
      expect(find.byType(BackButton), findsNothing);
      final geri = tester.widget<IconButton>(
        find.ancestor(
          of: find.byType(BackButtonIcon),
          matching: find.byType(IconButton),
        ),
      );
      expect(geri.onPressed, isNull);
      await tester.tap(find.byType(BackButtonIcon), warnIfMissed: false);
      await tester.pump();
      expect(find.text(Metinler.secilenDosyalar), findsOneWidget);
      expect(o.paylasici.paylasilanlar, isEmpty);

      o.depo.ekleBekle!.complete();
      await tester.pumpAndSettle();
      expect(find.text(Metinler.iceAktarmaTamamlandi), findsOneWidget);
      expect(find.byType(BackButton), findsOneWidget);
    });

    testWidgets('100\'den fazla hata: ilk 100 ve "ve n hata daha"',
        (tester) async {
      final satirlar = [for (var i = 0; i < 105; i++) 'P$i;;Beyaz;Toz;'];
      final o = _Ortam()
        ..secici.secimler.add([
          _d('p.csv', '$_pigmentBaslik\n${satirlar.join('\n')}'),
        ]);
      await _ac(tester, Yollar.iceAktar, ortam: o);
      await _metneDokun(tester, Metinler.dosyaSec);
      await tester.scrollUntilVisible(
        find.text(Metinler.dahaFazlaHata(5)),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text(Metinler.dahaFazlaHata(5)), findsOneWidget);
      expect(find.text(Metinler.kayitlariEkle), findsNothing);
    });

    testWidgets('ekleme hatası: ön izlemeye dönülür, SnackBar', (tester) async {
      final o = _Ortam()..secici.secimler.add(_ornekDosyalar());
      o.depo.ekleHatasi = true;
      await _ac(tester, Yollar.iceAktar, ortam: o);
      await _metneDokun(tester, Metinler.dosyaSec);
      await _dokun(tester, find.text(Metinler.kayitlariEkle));
      expect(find.text(Metinler.kayitlarEklenemedi), findsOneWidget);
      expect(find.text(Metinler.kayitlariEkle), findsOneWidget);
      expect(await o.pigmentler.listele(), hasLength(1));
    });

    testWidgets('erişilebilirlik: başlıklar, özet ve hata öğesi etiketleri',
        (tester) async {
      final semantik = tester.ensureSemantics();
      final o = _Ortam()..secici.secimler.add(_ornekDosyalar());
      await _ac(tester, Yollar.iceAktar, ortam: o);
      await _metneDokun(tester, Metinler.dosyaSec);
      expect(
        tester.getSemantics(find.text(Metinler.ozet)),
        isSemantics(isHeader: true),
      );
      expect(
        find.bySemanticsLabel(
          'Pigmentler: 1 eklenecek, 1 zaten var, 1 hatalı',
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          'pigmentler.csv, satır 3, '
          'kg_fiyati: ${Metinler.csvOndalikVirgul}',
        ),
        findsOneWidget,
      );
      // UI-5: dosya satırı "ad, tür, n satır".
      expect(
        find.bySemanticsLabel('pigmentler.csv, Pigmentler, 3 satır'),
        findsOneWidget,
      );
      final hata = tester.getSize(
        find
            .ancestor(
              of: find.text('pigmentler.csv · Satır 3'),
              matching: find.byType(ConstrainedBox),
            )
            .first,
      );
      expect(hata.height, greaterThanOrEqualTo(56));
      semantik.dispose();
    });
  });

  group('Dışa aktar (13.7)', () {
    testWidgets('sayılar, yedek ZIP paylaşılır, SnackBar', (tester) async {
      final o = _Ortam();
      await o.receteler.ekle(ReceteGirdisi(
        kod: 'R1',
        renkAdi: 'Bej',
        renkAilesi: RenkAilesi.bej,
        bazMalzemeId: (await o.bazlar.listele()).single.id,
        kalemler: [
          ReceteKalemGirdisi(
            pigmentId: (await o.pigmentler.listele()).single.id,
            oranPhr: 1.5,
          ),
        ],
      ));
      await _ac(tester, Yollar.disaAktar, ortam: o);
      expect(find.text(Metinler.yedekteOlacaklar), findsOneWidget);
      expect(find.bySemanticsLabel('Reçeteler, 1'), findsOneWidget);
      expect(find.text(Metinler.arsivdekilerDahil), findsOneWidget);
      expect(find.text(Metinler.fotograflarYedekteYokBaslik), findsOneWidget);
      expect(find.text(Metinler.yedekMusteriUyari), findsOneWidget);

      await _dokun(tester, _disaAktarButonu);
      final (ad, bayt, mime) = o.paylasici.paylasilanlar.single;
      expect(ad, 'renk-recetesi-yedek-2026-12-07.zip');
      expect(mime, zipMime);
      final csvler = zipAc(bayt);
      expect(csvler, hasLength(5));
      expect(utf8.decode(csvler[3].bayt!), contains('R1;PVAR;1,5'));
      expect(find.text(Metinler.yedekHazirlandi), findsOneWidget);
    });

    testWidgets('web indirme, iptal ve hata iletileri', (tester) async {
      final o = _Ortam();
      await _ac(tester, Yollar.disaAktar, ortam: o);
      o.paylasici.sonuc = PaylasimSonucu.indirildi;
      await _dokun(tester, _disaAktarButonu);
      expect(find.text(Metinler.yedekIndirildi), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      o.paylasici.sonuc = PaylasimSonucu.iptal;
      await _dokun(tester, _disaAktarButonu);
      expect(find.byType(SnackBar), findsNothing);

      o.depo.yedekHatasi = true;
      await _dokun(tester, _disaAktarButonu);
      expect(find.text(Metinler.yedekHazirlanamadi), findsOneWidget);
    });
  });

  group('320 px ve 2,0× yazı (13.8)', () {
    Future<void> denetle(WidgetTester tester, double olcek) async {
      tester.platformDispatcher.textScaleFactorTestValue = olcek;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final o = _Ortam()..secici.secimler.add(_ornekDosyalar());
      await _ac(tester, Yollar.iceAktar, ortam: o, boyut: const Size(320, 568));
      expect(tester.takeException(), isNull);
      await _metneDokun(tester, Metinler.dosyaSec);
      expect(tester.takeException(), isNull);
      await _dokun(tester, find.text(Metinler.kayitlariEkle));
      expect(tester.takeException(), isNull);
      expect(find.text(Metinler.iceAktarmaTamamlandi), findsOneWidget);
      ProviderScope.containerOf(tester.element(find.byType(MaterialApp)))
          .read(yonlendiriciProvider)
          .go(Yollar.disaAktar);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // Dar ekranda sayı adın altına iner.
      await tester.scrollUntilVisible(
        find.text(Metinler.turPigmentler),
        100,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      final ad = tester.getRect(find.text(Metinler.turPigmentler));
      final sayi = tester.getRect(find.text('2').first);
      expect(sayi.top, greaterThanOrEqualTo(ad.bottom - 0.5));
    }

    /// Başlangıç ekranı ve çok dosyalı dosya hatası (UI-8).
    Future<void> baslangicVeHata(WidgetTester tester, double olcek) async {
      tester.platformDispatcher.textScaleFactorTestValue = olcek;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final o = _Ortam()
        ..secici.secimler.add([
          _d('rapor-uzun-bir-dosya-adi-2026.csv', 'a;b\n1;2'),
          _d('baska.csv', 'kod;renk_adi;baz_kod\nR1;A;TPR'),
          SecilenDosya('cok-buyuk.zip', Uint8List(0), cokBuyuk: true),
        ]);
      await _ac(tester, Yollar.iceAktar, ortam: o, boyut: const Size(320, 568));
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.text(Metinler.iceAktarKuralBaz),
        100,
        scrollable: find.byType(Scrollable).last,
      );
      expect(tester.takeException(), isNull);
      await _metneDokun(tester, Metinler.dosyaSec);
      expect(tester.takeException(), isNull);
      expect(find.text(Metinler.dosyaOkunamadiBaslik), findsOneWidget);
      expect(find.textContaining(Metinler.zipCokBuyuk), findsOneWidget);
    }

    testWidgets('320 px, 1,0×', (tester) => denetle(tester, 1.0));

    testWidgets('başlangıç ve dosya hatası: 320 px, 1,0×',
        (tester) => baslangicVeHata(tester, 1.0));

    testWidgets('başlangıç ve dosya hatası: 320 px, 2,0× (Roboto)',
        (tester) async {
      final roboto = await tester.runAsync(_robotoYukle) ?? false;
      if (!roboto) {
        markTestSkipped('Roboto dosyaları bulunamadı');
        return;
      }
      await baslangicVeHata(tester, 2.0);
    });

    testWidgets('320 px, 2,0× (Roboto)', (tester) async {
      final roboto = await tester.runAsync(_robotoYukle) ?? false;
      if (!roboto) {
        markTestSkipped('Roboto dosyaları bulunamadı');
        return;
      }
      await denetle(tester, 2.0);
    });
  });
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
