// Reçete detayının K3 hâli (docs/TASARIM.md 10.1), fotoğraf detayı (10.7),
// ana fotoğraf ve arşivleme (10.8), hatalar (10.9) ve liste satırının
// renk kutusu.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/widgets/renk_kutucugu.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_alani.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_detay_ekrani.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_saglayicilari.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf.dart';
import 'package:renk_recetesi/features/receteler/recete_detay_ekrani.dart';
import 'package:renk_recetesi/features/receteler/recete_satiri.dart';

import 'ortak.dart';

const _zemin = ZeminDuzeltmesi(
  tur: ZeminTuru.beyaz,
  zemin: ReferansNoktasi(x: 0.05, y: 0.08, rgb: Srgb(0.92, 0.92, 0.92)),
);

Iterable<RenkKutucugu> _kutucuklar(WidgetTester tester) =>
    tester.widgetList<RenkKutucugu>(find.byType(RenkKutucugu));

Finder _seritOgesi(String etiket) => find.bySemanticsLabel(etiket);

void main() {
  group('reçete detayı (10.1)', () {
    testWidgets(
        'fotoğrafsız: 96 px renk ailesi kutusu, "Henüz fotoğraf yok", '
        'Fotoğraf ekle ve ipucu', (tester) async {
      final d = Depolar();
      final id = await d.recete();
      await detayiAc(tester, d, id);
      expect(find.byType(ReceteDetayEkrani), findsOneWidget);
      final kutu = _kutucuklar(tester).single;
      expect(kutu.aile, RenkAilesi.mavi);
      expect(kutu.boyut, 96);
      expect(find.text(Metinler.renkAilesiRengiNotu), findsOneWidget);
      expect(find.text(Metinler.fotograflar(0)), findsOneWidget);
      expect(find.text(Metinler.fotografYok), findsOneWidget);
      expect(find.text(Metinler.fotografEkle), findsOneWidget);
      expect(find.text(Metinler.fotografIpucu), findsOneWidget);
      expect(find.text(Metinler.fotoLabBaslik), findsNothing);
      // Ana iş okumak: FilledButton yok.
      expect(find.byType(FilledButton), findsNothing);
      // "Fotoğraf ekle" 48 px.
      expect(
        tester
            .getSize(find.ancestor(
              of: find.text(Metinler.fotografEkle),
              matching: find.byWidgetPredicate((w) => w is OutlinedButton),
            ))
            .height,
        greaterThanOrEqualTo(48),
      );
    });

    testWidgets(
        'ana fotoğraf: 160 px Foto L*a*b* rengi ve değerleri, renk notu yok; '
        'şerit ana ilk, rozet, etiketler', (tester) async {
      final anlam = tester.ensureSemantics();
      final d = Depolar();
      final id = await d.recete();
      await d.fotograf(id,
          lab: const Lab(42.1, 3.2, -28),
          duzeltme: _zemin,
          cekim: DateTime.utc(2026, 11, 1, 10));
      await d.fotograf(id,
          lab: const Lab(70, 0, 0), cekim: DateTime.utc(2026, 12, 2, 10));
      await detayiAc(tester, d, id);

      final kutu = _kutucuklar(tester).firstWhere((k) => k.boyut == 160);
      expect(kutu.renk, labRengi(const Lab(42.1, 3.2, -28)));
      expect(find.text(Metinler.renkAilesiRengiNotu), findsNothing);
      expect(find.text(Metinler.fotoLabBaslik), findsOneWidget);
      expect(find.text('L* 42,1 · a* 3,2 · b* −28,0'), findsOneWidget);
      // Zemine göre düzeltilmişse "Düzeltmesiz" satırı yok.
      expect(find.text(Metinler.duzeltmesiz), findsNothing);
      expect(
        find.bySemanticsLabel(
          'Foto L*a*b* yaklaşık: L yıldız 42,1; a yıldız 3,2; '
          'b yıldız eksi 28,0',
        ),
        findsOneWidget,
      );
      // Cihaz değeri hiçbir yerde yok.
      expect(find.textContaining('Cihaz L'), findsNothing);

      expect(find.text(Metinler.fotograflar(2)), findsOneWidget);
      expect(find.text(Metinler.anaRozet), findsOneWidget);
      // Ana ilk (daha eski olsa da), sonra yeniden eskiye.
      expect(
          _seritOgesi('Fotoğraf 1, 01.11.2026, ana fotoğraf'), findsOneWidget);
      expect(_seritOgesi('Fotoğraf 2, 02.12.2026'), findsOneWidget);
      final oge = tester.getSemantics(_seritOgesi('Fotoğraf 2, 02.12.2026'));
      expect(
        oge,
        isSemantics(isButton: true, hasTapAction: true, onTapHint: 'Aç'),
      );
      expect(tester.getSize(_seritOgesi('Fotoğraf 2, 02.12.2026')),
          const Size(96, 96));
      anlam.dispose();
    });

    testWidgets('düzeltmesiz ana fotoğrafta "Düzeltmesiz" satırı',
        (tester) async {
      final d = Depolar();
      final id = await d.recete();
      await d.fotograf(id);
      await detayiAc(tester, d, id);
      expect(find.text(Metinler.duzeltmesiz), findsOneWidget);
    });

    testWidgets(
        'liste satırı ana fotoğraf rengini, yoksa aile rengini kullanır',
        (tester) async {
      final d = Depolar();
      final r1 = await d.recete();
      await d.recete(
          kod: 'R002', renkAdi: 'Kırmızı', renkAilesi: RenkAilesi.kirmizi);
      await d.fotograf(r1, lab: const Lab(30, 10, -40));
      await uygulamayiAc(tester, d);
      final satirlar = tester.widgetList<ReceteSatiri>(
        find.byType(ReceteSatiri),
      );
      expect(satirlar, hasLength(2));
      final kutular = _kutucuklar(tester).toList();
      expect(kutular, hasLength(2));
      expect(kutular[0].renk, labRengi(const Lab(30, 10, -40)));
      expect(kutular[0].aile, isNull);
      expect(kutular[1].aile, RenkAilesi.kirmizi);
    });
  });

  group('fotoğraf detayı (10.7, 10.8)', () {
    testWidgets(
        'şeritten açılır; işaretli fotoğraf, değerler, düzeltme, tarih; ana '
        'fotoğraf arşivlenemez', (tester) async {
      final anlam = tester.ensureSemantics();
      final d = Depolar();
      final id = await d.recete();
      await d.fotograf(id, duzeltme: _zemin);
      await detayiAc(tester, d, id);
      await dokun(tester, _seritOgesi('Fotoğraf 1, 01.12.2026, ana fotoğraf'));
      expect(find.byType(FotografDetayEkrani), findsOneWidget);
      expect(find.text(Metinler.fotografBaslik), findsOneWidget);
      final gorunum =
          tester.widget<FotografGorunumu>(find.byType(FotografGorunumu));
      expect(gorunum.genislik, 480);
      expect(gorunum.yukseklik, 400);
      expect(gorunum.bolge!.gen, 0.2);
      expect(gorunum.zemin, (0.05, 0.08));
      expect(find.bySemanticsLabel(Metinler.numuneFotografiEtiketi),
          findsOneWidget);
      expect(find.text(Metinler.zeminEtiket), findsOneWidget);
      expect(find.text('L* 42,1 · a* 3,2 · b* −28,0'), findsOneWidget);
      expect(find.text(Metinler.beyazZemineGoreDuzeltildi), findsOneWidget);
      expect(find.text(Metinler.cekimTarihi), findsOneWidget);
      expect(find.text('01.12.2026'), findsOneWidget);
      expect(find.text(Metinler.anaFotograf), findsOneWidget);
      expect(find.text(Metinler.anaFotografYap), findsNothing);
      expect(find.text(Metinler.fotografArsivle), findsNothing);
      expect(find.text(Metinler.anaArsivlenemez), findsOneWidget);
      expect(find.byType(FilledButton), findsNothing);
      anlam.dispose();
    });

    testWidgets('"Ana fotoğraf yap" onaysız; detay rengi değişir',
        (tester) async {
      final d = Depolar();
      final id = await d.recete();
      await d.fotograf(id, lab: const Lab(40, 0, -20));
      final ikinci = await d.fotograf(id, lab: const Lab(80, 5, 5));
      await detayiAc(tester, d, id);
      await git(tester, Yollar.fotografDetay(id, ikinci.id));
      expect(find.text(Metinler.fotografArsivle), findsOneWidget);
      expect(find.text(Metinler.fotografArsivleAciklama), findsOneWidget);
      await metneDokun(tester, Metinler.anaFotografYap);
      expect(find.text(Metinler.anaFotografDegisti), findsOneWidget);
      expect(find.text(Metinler.anaFotograf), findsOneWidget);
      expect(find.text(Metinler.fotografArsivle), findsNothing);

      await git(tester, Yollar.receteDetay(id));
      final kutu = _kutucuklar(tester).firstWhere((k) => k.boyut == 160);
      expect(kutu.renk, labRengi(const Lab(80, 5, 5)));
    });

    testWidgets('ana yapılamazsa hata mesajı', (tester) async {
      final d = Depolar();
      final id = await d.recete();
      await d.fotograf(id);
      final ikinci = await d.fotograf(id);
      d.fotograflar.degisiklikHatasi = true;
      await detayiAc(tester, d, id);
      await git(tester, Yollar.fotografDetay(id, ikinci.id));
      await metneDokun(tester, Metinler.anaFotografYap);
      expect(find.text(Metinler.anaFotografDegistirilemedi), findsOneWidget);
      expect(find.text(Metinler.anaFotografYap), findsOneWidget);
    });

    testWidgets('arşivle: onaysız, detaya döner, "Geri al" geri getirir',
        (tester) async {
      final anlam = tester.ensureSemantics();
      final d = Depolar();
      final id = await d.recete();
      await d.fotograf(id, cekim: DateTime.utc(2026, 11, 1, 10));
      await d.fotograf(id, cekim: DateTime.utc(2026, 12, 2, 10));
      await detayiAc(tester, d, id);
      await dokun(tester, _seritOgesi('Fotoğraf 2, 02.12.2026'));
      expect(find.byType(FotografDetayEkrani), findsOneWidget);
      await metneDokun(tester, Metinler.fotografArsivle);
      expect(find.byType(FotografDetayEkrani), findsNothing);
      expect(find.byType(ReceteDetayEkrani), findsOneWidget);
      expect(find.text(Metinler.fotografArsivlendi), findsOneWidget);
      expect(find.text(Metinler.fotograflar(1)), findsOneWidget);
      expect(d.fotograflar.receteFotograflari(id), hasLength(1));

      await tester.tap(find.text(Metinler.geriAl));
      await tester.pumpAndSettle();
      expect(find.text(Metinler.fotograflar(2)), findsOneWidget);
      expect(d.fotograflar.receteFotograflari(id), hasLength(2));
      anlam.dispose();
    });

    testWidgets('arşivlenemezse SnackBar, sayfada kalınır', (tester) async {
      final d = Depolar();
      final id = await d.recete();
      await d.fotograf(id);
      final ikinci = await d.fotograf(id);
      d.fotograflar.degisiklikHatasi = true;
      await detayiAc(tester, d, id);
      await git(tester, Yollar.fotografDetay(id, ikinci.id));
      await metneDokun(tester, Metinler.fotografArsivle);
      expect(find.text(Metinler.fotografArsivlenemedi), findsOneWidget);
      expect(find.byType(FotografDetayEkrani), findsOneWidget);
    });

    testWidgets('bulunamadı: yok ya da başka reçetenin; "Reçeteye dön"',
        (tester) async {
      final d = Depolar();
      final r1 = await d.recete();
      final r2 = await d.recete(kod: 'R002');
      final baska = await d.fotograf(r2);
      await uygulamayiAc(tester, d);
      for (final yol in [
        Yollar.fotografDetay(r1, 'yok'),
        Yollar.fotografDetay(r1, baska.id),
      ]) {
        await git(tester, yol);
        expect(find.text(Metinler.fotografBulunamadiBaslik), findsOneWidget);
        expect(find.text(Metinler.fotografBulunamadiAciklama), findsOneWidget);
        expect(find.byIcon(Icons.search_off), findsOneWidget);
      }
      await metneDokun(tester, Metinler.receteyeDon);
      expect(find.byType(ReceteDetayEkrani), findsOneWidget);
    });

    testWidgets(
        'dosya okunamazsa simge ve "Fotoğraf yüklenemedi" (15.5); '
        'değerler yine görünür', (tester) async {
      final d = Depolar();
      final id = await d.recete();
      final f = await d.fotograf(id);
      d.fotograflar.baytHatasi = true;
      await detayiAc(tester, d, id);
      // Şeritte de kırık görsel simgesi ve metin.
      expect(find.byIcon(Icons.broken_image_outlined), findsOneWidget);
      expect(find.text(Metinler.fotografGosterilemedi), findsOneWidget);
      await git(tester, Yollar.fotografDetay(id, f.id));
      expect(find.text(Metinler.fotografGosterilemedi), findsOneWidget);
      expect(find.byIcon(Icons.broken_image_outlined), findsOneWidget);
      expect(find.text('L* 42,1 · a* 3,2 · b* −28,0'), findsOneWidget);
    });
  });
}
