// Fotoğraf ekleme (docs/TASARIM.md 10.2–10.6, 10.9, 10.10): kaynak seçimi,
// hazırlama hataları, üç adımlı sihirbaz (bölge → zemin → sonuç), geri ve
// çıkış koruması, klavye ve ekran okuyucu ile taşıma, kaydetme.

import 'dart:async';
import 'dart:io';

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/widgets/renk_kutucugu.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_alani.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_ekle_ekrani.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_secici.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf.dart';
import 'package:renk_recetesi/features/receteler/recete_detay_ekrani.dart';

import '../yardimcilar/sahte_fotograf_secici.dart';
import 'ortak.dart';

Finder get _sihirbaz => find.byType(FotografEkleEkrani);

/// Detayı açar ve galeriden örnek fotoğrafı seçip sihirbaza girer.
Future<(Depolar, String)> _sihirbaziAc(
  WidgetTester tester, {
  Depolar? depolar,
  Uint8List? bayt,
}) async {
  final d = depolar ?? Depolar();
  if (bayt != null) d.secici.dosya = ornekDosya(bayt);
  final id = await d.recete();
  await detayiAc(tester, d, id);
  await fotografSec(tester, d);
  expect(_sihirbaz, findsOneWidget);
  return (d, id);
}

Future<void> _devam(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(FilledButton, Metinler.devam));
  await tester.pumpAndSettle();
}

Future<void> _zeminSec(
    WidgetTester tester, String tur, double x, double y) async {
  await tester.tap(find.text(tur));
  await tester.pumpAndSettle();
  await tester.tapAt(fotoNoktasi(tester, x, y));
  await tester.pumpAndSettle();
}

FocusNode _alanOdagi(WidgetTester tester) => tester
    .widget<Focus>(find.byWidgetPredicate(
      (w) => w is Focus && w.focusNode?.debugLabel == 'fotografAlani',
    ))
    .focusNode!;

void main() {
  group('kaynak seçimi (10.2)', () {
    testWidgets('alt sayfa: kamera ve galeri; iptal sessiz', (tester) async {
      final d = Depolar()..secici.dosya = null;
      final id = await d.recete();
      await detayiAc(tester, d, id);
      await metneDokun(tester, Metinler.fotografEkle);
      expect(find.text(Metinler.kameraIleCek), findsOneWidget);
      expect(find.text(Metinler.galeridenSec), findsOneWidget);
      await tester.tap(find.text(Metinler.kameraIleCek));
      await tester.pumpAndSettle();
      expect(d.secici.secimler, [FotografKaynagi.kamera]);
      // İptal: mesaj yok, detayda kalınır.
      expect(find.byType(SnackBar), findsNothing);
      expect(find.byType(ReceteDetayEkrani), findsOneWidget);
      expect(_sihirbaz, findsNothing);
    });

    testWidgets('kamerası olmayan cihazda yalnız galeri', (tester) async {
      final d = Depolar()..secici.kameraVar = false;
      final id = await d.recete();
      await detayiAc(tester, d, id);
      await metneDokun(tester, Metinler.fotografEkle);
      expect(find.text(Metinler.kameraIleCek), findsNothing);
      expect(find.text(Metinler.galeridenSec), findsOneWidget);
    });

    testWidgets('web: alt sayfa yok, dosya seçici doğrudan açılır',
        (tester) async {
      final d = Depolar()..secici.kaynakSecimiVar = false;
      final id = await d.recete();
      await detayiAc(tester, d, id);
      await metneDokun(tester, Metinler.fotografEkle);
      expect(find.text(Metinler.galeridenSec), findsNothing);
      expect(d.secici.secimler, [FotografKaynagi.galeri]);
      expect(_sihirbaz, findsOneWidget);
    });

    testWidgets('kamera izni yok: diyalog, "Ayarları aç"', (tester) async {
      final d = Depolar()..secici.kameraIzniYok = true;
      final id = await d.recete();
      await detayiAc(tester, d, id);
      await metneDokun(tester, Metinler.fotografEkle);
      await tester.tap(find.text(Metinler.kameraIleCek));
      await tester.pumpAndSettle();
      expect(find.text(Metinler.kameraIzniBaslik), findsOneWidget);
      expect(find.text(Metinler.kameraIzniAciklama), findsOneWidget);
      await tester.tap(find.text(Metinler.ayarlariAc));
      await tester.pumpAndSettle();
      expect(d.secici.ayarlarAcildi, 1);
      expect(_sihirbaz, findsNothing);
    });
  });

  testWidgets('G-404: galeri izni yok: "Fotoğraf izni gerekli", "Ayarları aç"',
      (tester) async {
    final d = Depolar()..secici.galeriIzniYok = true;
    final id = await d.recete();
    await detayiAc(tester, d, id);
    await metneDokun(tester, Metinler.fotografEkle);
    await tester.tap(find.text(Metinler.galeridenSec));
    await tester.pumpAndSettle();
    expect(find.text(Metinler.galeriIzniBaslik), findsOneWidget);
    expect(find.text(Metinler.galeriIzniAciklama), findsOneWidget);
    await tester.tap(find.text(Metinler.ayarlariAc));
    await tester.pumpAndSettle();
    expect(d.secici.ayarlarAcildi, 1);
    expect(_sihirbaz, findsNothing);
  });

  test('G-404: seçici tam meta veri (Fotoğraflar arşivi izni) istemez', () {
    final kaynak = File('lib/features/fotograflar/fotograf_secici.dart')
        .readAsStringSync();
    expect(kaynak, contains('requestFullMetadata: false'));
    expect(kaynak, isNot(contains('requestFullMetadata: true')));
    expect(kaynak, contains("'photo_access_denied'"));
  });

  group('hazırlama hataları (10.9)', () {
    Future<void> hataBekle(
      WidgetTester tester,
      void Function(SahteFotografSecici) kur,
      String mesaj,
    ) async {
      final d = Depolar();
      kur(d.secici);
      final id = await d.recete();
      await detayiAc(tester, d, id);
      await fotografSec(tester, d);
      expect(find.text(mesaj), findsOneWidget);
      expect(_sihirbaz, findsNothing);
      expect(find.byType(ReceteDetayEkrani), findsOneWidget);
      // Buton yeniden kullanılabilir.
      final buton = tester.widget<OutlinedButton>(find.ancestor(
        of: find.text(Metinler.fotografEkle),
        matching: find.byWidgetPredicate((w) => w is OutlinedButton),
      ));
      expect(buton.onPressed, isNotNull);
    }

    testWidgets('30 MB üstü dosya', (tester) async {
      await hataBekle(
        tester,
        (s) => s.dosya = XFile.fromData(
          Uint8List(30 * 1024 * 1024 + 1),
          name: 'buyuk.jpg',
        ),
        Metinler.dosyaCokBuyuk,
      );
    });

    testWidgets('desteklenmeyen tür (GIF)', (tester) async {
      final gif = Uint8List.fromList(
        img.encodeGif(img.Image(width: 500, height: 500)),
      );
      await hataBekle(
        tester,
        (s) => s.dosya = ornekDosya(gif),
        Metinler.dosyaTuruDesteklenmiyor,
      );
    });

    testWidgets('bozuk dosya', (tester) async {
      await hataBekle(
        tester,
        (s) => s.dosya = ornekDosya(gecersizBayt()),
        Metinler.fotografAcilamadi,
      );
    });

    testWidgets('çok küçük fotoğraf', (tester) async {
      await hataBekle(
        tester,
        (s) =>
            s.dosya = ornekDosya(ornekFotograf(genislik: 300, yukseklik: 300)),
        Metinler.fotografCokKucuk,
      );
    });

    testWidgets('seçici hatası', (tester) async {
      await hataBekle(
        tester,
        (s) => s.hataVer = true,
        Metinler.fotografAcilamadi,
      );
    });
  });

  group('Adım 1 — numune bölgesi (10.4)', () {
    testWidgets(
        'başlık ve talimat; varsayılan Orta kutu ortada; dokunma ve '
        'sürükleme taşır; karışık bölge uyarısı', (tester) async {
      final anlam = tester.ensureSemantics();
      await _sihirbaziAc(tester);
      expect(find.text(Metinler.adim(1, 3)), findsOneWidget);
      expect(find.text(Metinler.adimBolgeBaslik), findsOneWidget);
      expect(find.text(Metinler.adimBolgeTalimat), findsOneWidget);
      expect(find.text(Metinler.secilenBolgeRengi), findsOneWidget);
      expect(find.text(Metinler.duzeltmedenOnce), findsOneWidget);
      expect(alanEtiketi(tester), Metinler.bolgeEtiketi(50, 50, Metinler.orta));
      // Kutu düz numunede: uyarı yok, Devam açık.
      expect(find.text(Metinler.bolgeKarisik), findsNothing);
      expect(butonEtkin(tester, Metinler.devam), isTrue);
      // L*a*b* sayısı bu adımda yok.
      expect(find.textContaining('L* '), findsNothing);

      // Önizleme rengi numunenin rengi (40, 60, 160).
      final onizleme = tester
          .widgetList<RenkKutucugu>(find.byType(RenkKutucugu))
          .single
          .renk!;
      expect((onizleme.b * 255).round(), closeTo(160, 3));

      // Dokunma: kutunun merkezi oraya gelir; numune kenarında karışık.
      await tester.tapAt(fotoNoktasi(tester, 0.3, 0.5));
      await tester.pumpAndSettle();
      expect(alanEtiketi(tester), Metinler.bolgeEtiketi(30, 50, Metinler.orta));
      expect(find.text(Metinler.bolgeKarisik), findsOneWidget);
      expect(butonEtkin(tester, Metinler.devam), isTrue);

      // Sürükleme: parmağın hareketi kadar (sağa ~0,2 genişlik).
      final w = tester.getSize(find.byType(FotografGorunumu)).width;
      await tester.dragFrom(
        fotoNoktasi(tester, 0.9, 0.9),
        Offset(w * 0.2, 0),
      );
      await tester.pumpAndSettle();
      expect(alanEtiketi(tester), Metinler.bolgeEtiketi(50, 50, Metinler.orta));
      expect(find.text(Metinler.bolgeKarisik), findsNothing);

      // Boyut: merkez korunur.
      await tester.tap(find.text(Metinler.buyuk));
      await tester.pumpAndSettle();
      expect(
          alanEtiketi(tester), Metinler.bolgeEtiketi(50, 50, Metinler.buyuk));
      // Kutu fotoğraf dışına taşmaz: köşeye dokunulunca içeri itilir.
      await tester.tapAt(fotoNoktasi(tester, 0, 0));
      await tester.pumpAndSettle();
      // Büyük: kenar 100 px → merkez en az (50/480, 50/400).
      expect(
          alanEtiketi(tester), Metinler.bolgeEtiketi(10, 13, Metinler.buyuk));
      anlam.dispose();
    });

    testWidgets('çok parlak bölge uyarısı (önce gelir)', (tester) async {
      await _sihirbaziAc(
        tester,
        bayt: ornekFotograf(numune: const [255, 255, 255]),
      );
      expect(find.text(Metinler.bolgeCokParlak), findsOneWidget);
      expect(find.text(Metinler.bolgeKarisik), findsNothing);
      expect(butonEtkin(tester, Metinler.devam), isTrue);
    });
  });

  group('Adım 2 — zemin (10.5)', () {
    testWidgets(
        'Devam türü seçip zemine dokununca açılır; çok koyu hatası tür '
        'değişince kaybolur; geçerli zemin → sonuç, kaydet', (tester) async {
      final anlam = tester.ensureSemantics();
      final (d, id) = await _sihirbaziAc(tester);
      await _devam(tester);
      expect(find.text(Metinler.adim(2, 3)), findsOneWidget);
      expect(find.text(Metinler.adimZeminBaslik), findsOneWidget);
      expect(find.text(Metinler.zeminIpucu), findsOneWidget);
      expect(find.text(Metinler.referansYok), findsOneWidget);
      expect(alanEtiketi(tester), Metinler.zeminNoktaKonulmadi);
      expect(butonEtkin(tester, Metinler.devam), isFalse);

      // Varsayılan tür yok: yalnız dokunma yetmez.
      await tester.tapAt(fotoNoktasi(tester, 0.5, 0.5));
      await tester.pumpAndSettle();
      expect(alanEtiketi(tester), Metinler.zeminNoktaEtiketi(50, 50));
      expect(find.text(Metinler.zeminEtiket), findsOneWidget);
      expect(butonEtkin(tester, Metinler.devam), isFalse);

      // Beyaz zemin + koyu numuneye dokunuldu → çok koyu.
      await tester.tap(find.text(Metinler.beyazZemin));
      await tester.pumpAndSettle();
      expect(butonEtkin(tester, Metinler.devam), isTrue);
      await _devam(tester);
      expect(find.text(Metinler.adim(2, 3)), findsOneWidget);
      expect(find.text(Metinler.zeminCokKoyu), findsOneWidget);
      // Tür değişince hata kaybolur.
      await tester.tap(find.text(Metinler.griZemin));
      await tester.pumpAndSettle();
      expect(find.text(Metinler.zeminCokKoyu), findsNothing);

      // Geçerli zemin: beyaz zemin, köşedeki boş zemine dokunma.
      await _zeminSec(tester, Metinler.beyazZemin, 0.05, 0.08);
      await _devam(tester);
      expect(find.text(Metinler.adim(3, 3)), findsOneWidget);
      expect(find.text(Metinler.adimSonucBaslik), findsOneWidget);
      expect(find.text(Metinler.fotoLabBaslik), findsOneWidget);
      expect(find.text(Metinler.beyazZemineGoreDuzeltildi), findsOneWidget);
      expect(find.text(Metinler.duzeltmesizUyari), findsNothing);
      expect(find.text(Metinler.ilkFotografAna), findsOneWidget);
      expect(find.byType(SwitchListTile), findsNothing);
      expect(find.text(Metinler.fotoCihazNotu), findsOneWidget);
      expect(find.text('L*'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp(r'^Foto L\*a\*b\* yaklaşık: L yıldız')),
        findsOneWidget,
      );
      // Sonuç kutusu 160 px, fotoğraf bu adımda yok.
      expect(
        tester
            .widgetList<RenkKutucugu>(find.byType(RenkKutucugu))
            .where((k) => k.boyut == 160),
        hasLength(1),
      );
      expect(find.byType(FotografGorunumu), findsNothing);

      await tester.tap(find.widgetWithText(FilledButton, Metinler.kaydet));
      await tester.pumpAndSettle();
      expect(_sihirbaz, findsNothing);
      expect(find.byType(ReceteDetayEkrani), findsOneWidget);
      expect(find.text(Metinler.fotografEklendi), findsOneWidget);

      final liste = await fotograflariOku(tester, d, id);
      expect(liste, hasLength(1));
      final f = liste.single;
      expect(f.ana, isTrue);
      final z = f.duzeltme as ZeminDuzeltmesi;
      expect(z.tur, ZeminTuru.beyaz);
      expect(z.zemin.x, closeTo(0.05, 0.01));
      // Numune rengi zemine göre düzeltildi; koyu mavi kalır.
      expect(f.fotoLab.b, lessThan(-20));
      expect(f.fotoLab.l, lessThan(50));
      expect(f.bolge.gen, closeTo(60 / 480, 1e-9));

      // Detay: 160 px renk kutusu, değerler, şerit ve "Ana" rozeti.
      expect(find.text(Metinler.fotoLabBaslik), findsOneWidget);
      expect(find.text(Metinler.fotograflar(1)), findsOneWidget);
      expect(find.text(Metinler.anaRozet), findsOneWidget);
      expect(find.text(Metinler.renkAilesiRengiNotu), findsNothing);
      anlam.dispose();
    });

    testWidgets('"Referans yok": düzeltmesiz sonuç; geri gelince Adım 2 boş',
        (tester) async {
      final (d, id) = await _sihirbaziAc(tester);
      await _devam(tester);
      await _zeminSec(tester, Metinler.griZemin, 0.05, 0.08);
      await tester.tap(find.text(Metinler.referansYok));
      await tester.pumpAndSettle();
      expect(find.text(Metinler.adim(3, 3)), findsOneWidget);
      expect(find.text(Metinler.duzeltmesiz), findsOneWidget);
      expect(find.text(Metinler.duzeltmesizUyari), findsOneWidget);

      // Geri: Adım 2 boş açılır.
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text(Metinler.adim(2, 3)), findsOneWidget);
      expect(butonEtkin(tester, Metinler.devam), isFalse);
      expect(find.text(Metinler.zeminEtiket), findsNothing);

      await tester.tap(find.text(Metinler.referansYok));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, Metinler.kaydet));
      await tester.pumpAndSettle();
      final f = (await fotograflariOku(tester, d, id)).single;
      expect(f.duzeltme, const Duzeltmesiz());
      // Detayda düzeltmesiz satırı.
      expect(find.text(Metinler.duzeltmesiz), findsOneWidget);
    });

    testWidgets('zemin çok parlak hatası', (tester) async {
      await _sihirbaziAc(
        tester,
        bayt: ornekFotograf(zemin: const [253, 253, 253]),
      );
      await _devam(tester);
      await _zeminSec(tester, Metinler.beyazZemin, 0.05, 0.08);
      await _devam(tester);
      expect(find.text(Metinler.zeminCokParlak), findsOneWidget);
      expect(find.text(Metinler.adim(2, 3)), findsOneWidget);
      // Noktayı taşımak hatayı kaldırır.
      await tester.tapAt(fotoNoktasi(tester, 0.9, 0.9));
      await tester.pumpAndSettle();
      expect(find.text(Metinler.zeminCokParlak), findsNothing);
    });
  });

  group('geri, çıkış, kaydetme (10.3, 10.6)', () {
    testWidgets('geri önceki adıma; Adım 1\'de soru, Vazgeç / Çık',
        (tester) async {
      final (d, id) = await _sihirbaziAc(tester);
      await _devam(tester);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text(Metinler.adim(1, 3)), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text(Metinler.fotografCikBaslik), findsOneWidget);
      expect(find.text(Metinler.fotografCikAciklama), findsOneWidget);
      await tester.tap(find.text(Metinler.vazgec));
      await tester.pumpAndSettle();
      expect(_sihirbaz, findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text(Metinler.cik));
      await tester.pumpAndSettle();
      expect(_sihirbaz, findsNothing);
      expect(find.byType(ReceteDetayEkrani), findsOneWidget);
      expect(await fotograflariOku(tester, d, id), isEmpty);
      expect(find.text(Metinler.fotografEklendi), findsNothing);
    });

    testWidgets('adres değişikliği (web geri) de sorar', (tester) async {
      final (_, id) = await _sihirbaziAc(tester);
      await git(tester, Yollar.receteDetay(id));
      expect(find.text(Metinler.fotografCikBaslik), findsOneWidget);
      await tester.tap(find.text(Metinler.vazgec));
      await tester.pumpAndSettle();
      expect(_sihirbaz, findsOneWidget);
    });

    testWidgets('ikinci fotoğrafta "Ana fotoğraf yap" anahtarı',
        (tester) async {
      final d = Depolar();
      final id = await d.recete();
      final ilk = await d.fotograf(id);
      await detayiAc(tester, d, id);
      await fotografSec(tester, d);
      await _devam(tester);
      await tester.tap(find.text(Metinler.referansYok));
      await tester.pumpAndSettle();
      expect(find.text(Metinler.ilkFotografAna), findsNothing);
      expect(find.text(Metinler.anaFotografYap), findsOneWidget);
      final anahtar =
          tester.widget<SwitchListTile>(find.byType(SwitchListTile));
      expect(anahtar.value, isFalse);
      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, Metinler.kaydet));
      await tester.pumpAndSettle();
      final liste = await fotograflariOku(tester, d, id);
      expect(liste, hasLength(2));
      expect(liste.first.ana, isTrue);
      expect(liste.first.id, isNot(ilk.id));
      expect(find.text(Metinler.fotograflar(2)), findsOneWidget);
    });

    testWidgets('kaydetme hatası: SnackBar, adımda kalınır', (tester) async {
      final d = Depolar()..fotograflar.kayitHatasi = true;
      await _sihirbaziAc(tester, depolar: d);
      await _devam(tester);
      await tester.tap(find.text(Metinler.referansYok));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, Metinler.kaydet));
      await tester.pumpAndSettle();
      expect(find.text(Metinler.fotografKaydedilemedi), findsOneWidget);
      expect(_sihirbaz, findsOneWidget);
      expect(find.text(Metinler.adim(3, 3)), findsOneWidget);
      expect(butonEtkin(tester, Metinler.kaydet), isTrue);
    });

    testWidgets('K8: yüzdeli ilerleme; bağlantı hatası "Tekrar dene" ile '
        'aynı kimlikle yeniden kaydeder (TASARIM 15.5)', (tester) async {
      final d = Depolar();
      final kapi = Completer<void>();
      d.fotograflar
        ..ekleKapisi = kapi
        ..ekleHatasi = BaglantiYokHatasi();
      await _sihirbaziAc(tester, depolar: d);
      await _devam(tester);
      await tester.tap(find.text(Metinler.referansYok));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, Metinler.kaydet));
      await tester.pump();
      expect(find.text(Metinler.fotografYukleniyor(40)), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);

      kapi.complete();
      await tester.pumpAndSettle();
      expect(find.text(Metinler.fotografYuklenemedi), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(_sihirbaz, findsOneWidget);
      expect(find.text(Metinler.adim(3, 3)), findsOneWidget);

      // Bağlantı geldi: "Tekrar dene" kaydeder, detaya dönülür.
      d.fotograflar.ekleHatasi = null;
      await tester.tap(find.text(Metinler.tekrarDene));
      await tester.pumpAndSettle();
      expect(_sihirbaz, findsNothing);
      expect(d.fotograflar.ekleCagrisi, 2);
    });

    testWidgets(
        'K8: yükleme sırasında geri "Yükleme durdurulsun mu?"; Devam et '
        'sürdürür, Durdur çıkar ve fotoğraf kaydedilmez (TASARIM 15.5)',
        (tester) async {
      final d = Depolar();
      final kapi = Completer<void>();
      d.fotograflar.ekleKapisi = kapi;
      await _sihirbaziAc(tester, depolar: d);
      await _devam(tester);
      await tester.tap(find.text(Metinler.referansYok));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, Metinler.kaydet));
      await tester.pump();

      await tester.tap(find.byType(BackButton));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text(Metinler.yuklemeDurdurulsunMu), findsOneWidget);
      expect(find.text(Metinler.fotografKaydedilmez), findsOneWidget);
      await tester.tap(find.text(Metinler.devamEt));
      await tester.pump(const Duration(milliseconds: 500));
      expect(_sihirbaz, findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text(Metinler.durdur));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(_sihirbaz, findsNothing);

      kapi.complete();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      final idler = await tester.runAsync(() async =>
          (await d.receteler.izle().first).map((r) => r.recete.id).toList());
      final f = await tester.runAsync(
          () => d.fotograflar.receteFotograflariniIzle(idler!.single).first);
      expect(f, isEmpty);
    });

    testWidgets('adres doğrudan açılırsa (bellekte fotoğraf yok) detaya döner',
        (tester) async {
      final d = Depolar();
      final id = await d.recete();
      await uygulamayiAc(tester, d);
      await git(tester, Yollar.fotografEkle(id));
      expect(_sihirbaz, findsNothing);
      expect(find.byType(ReceteDetayEkrani), findsOneWidget);
    });
  });

  group('klavye ve ekran okuyucu (10.10)', () {
    testWidgets('oklar %2, Shift + ok %10, Enter = Devam; Adım 2 ilk ok merkez',
        (tester) async {
      final anlam = tester.ensureSemantics();
      await _sihirbaziAc(tester);
      _alanOdagi(tester).requestFocus();
      await tester.pumpAndSettle();
      // Odakta 2 px çerçeve.
      expect(
        tester.widget<FotografGorunumu>(find.byType(FotografGorunumu)).odakta,
        isTrue,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      // 400 × 0,02 = 8 px → 8 / 480.
      expect(alanEtiketi(tester), Metinler.bolgeEtiketi(52, 50, Metinler.orta));
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pumpAndSettle();
      // 40 px / 400.
      expect(alanEtiketi(tester), Metinler.bolgeEtiketi(52, 60, Metinler.orta));

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text(Metinler.adim(2, 3)), findsOneWidget);

      _alanOdagi(tester).requestFocus();
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(alanEtiketi(tester), Metinler.zeminNoktaEtiketi(50, 50));
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(alanEtiketi(tester), Metinler.zeminNoktaEtiketi(48, 50));
      // Devam pasifken Enter etkisiz.
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text(Metinler.adim(2, 3)), findsOneWidget);
      anlam.dispose();
    });

    testWidgets('ekran okuyucu özel eylemleri ve "Düğmelerle taşı"',
        (tester) async {
      final anlam = tester.ensureSemantics();
      await _sihirbaziAc(tester);
      final bulucu = find.bySemanticsLabel(RegExp(r'^Numune bölgesi'));
      final dugum = tester.getSemantics(bulucu);
      expect(
        dugum,
        isSemantics(
          label: Metinler.bolgeEtiketi(50, 50, Metinler.orta),
          isLiveRegion: true,
          customActions: const [
            CustomSemanticsAction(label: Metinler.yukariTasi),
            CustomSemanticsAction(label: Metinler.asagiTasi),
            CustomSemanticsAction(label: Metinler.solaTasi),
            CustomSemanticsAction(label: Metinler.sagaTasi),
          ],
        ),
      );
      dugum.owner!.performAction(
        dugum.id,
        SemanticsAction.customAction,
        CustomSemanticsAction.getIdentifier(
          const CustomSemanticsAction(label: Metinler.yukariTasi),
        ),
      );
      await tester.pumpAndSettle();
      expect(alanEtiketi(tester), Metinler.bolgeEtiketi(50, 48, Metinler.orta));

      // Yön düğmeleri varsayılan kapalı.
      expect(find.text(Metinler.saga), findsNothing);
      await metneDokun(tester, Metinler.dugmelerleTasi);
      expect(find.text(Metinler.dugmeleriGizle), findsOneWidget);
      for (final m in [
        Metinler.yukari,
        Metinler.asagi,
        Metinler.sola,
        Metinler.saga,
      ]) {
        expect(
          tester.getSize(find.widgetWithText(OutlinedButton, m)).height,
          greaterThanOrEqualTo(48),
        );
      }
      await metneDokun(tester, Metinler.saga);
      expect(alanEtiketi(tester), Metinler.bolgeEtiketi(52, 48, Metinler.orta));
      // Sihirbaz boyunca açık kalır.
      await _devam(tester);
      expect(find.text(Metinler.dugmeleriGizle), findsOneWidget);
      await metneDokun(tester, Metinler.asagi);
      expect(alanEtiketi(tester), Metinler.zeminNoktaEtiketi(50, 50));
      anlam.dispose();
    });
  });
}
