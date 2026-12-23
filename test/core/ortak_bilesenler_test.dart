import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/theme/uygulama_temasi.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/core/widgets/bos_durum.dart';
import 'package:renk_recetesi/core/widgets/hata_durumu.dart';
import 'package:renk_recetesi/core/widgets/icerik_alani.dart';
import 'package:renk_recetesi/core/widgets/yukleniyor.dart';

// Ortak bileşenler: docs/TASARIM.md 4.4, 4.5, 4.6
// (UI test raporu 2026-12-05: UI-02, UI-05, UI-06).

Future<void> _goster(WidgetTester tester, Widget bilesen) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: UygulamaTemasi.acik,
      home: Scaffold(body: bilesen),
    ),
  );
}

final _renkler = UygulamaTemasi.acik.colorScheme;

void main() {
  group('BosDurum', () {
    testWidgets('başlık ekran okuyucuya başlık olarak bildirilir (UI-06)',
        (tester) async {
      final semantik = tester.ensureSemantics();
      await _goster(
        tester,
        const BosDurum(
          ikon: Icons.receipt_long_outlined,
          baslik: 'Başlık',
          aciklama: 'Açıklama',
        ),
      );

      expect(
        tester.getSemantics(find.text('Başlık')),
        isSemantics(isHeader: true, label: 'Başlık'),
      );
      semantik.dispose();
    });

    testWidgets('açıklama kesilmez; satır sınırı ve "…" yok (UI-02)',
        (tester) async {
      await _goster(
        tester,
        const BosDurum(
          ikon: Icons.colorize_outlined,
          baslik: Metinler.fotografliReceteYokBaslik,
          aciklama: Metinler.fotografliReceteYokAciklama,
        ),
      );

      final aciklama =
          tester.widget<Text>(find.text(Metinler.fotografliReceteYokAciklama));
      expect(aciklama.maxLines, isNull);
      expect(aciklama.overflow, isNull);
    });

    test('Renk bul açıklaması 320 px / 1,3× yazıda 3 satıra sığacak kısalıkta',
        () {
      // 256 px alan, 20,8 px yazı: satıra ~24 karakter (rapor UI-02).
      expect(Metinler.fotografliReceteYokAciklama.length, lessThanOrEqualTo(72));
    });
  });

  group('HataDurumu (UI-05)', () {
    testWidgets('ikon, başlık, varsayılan açıklama ve renkler TASARIM 4.5',
        (tester) async {
      await _goster(tester, const HataDurumu());

      final ikon = tester.widget<Icon>(find.byIcon(Icons.error_outline));
      expect(ikon.size, 48);
      expect(ikon.color, _renkler.error);
      expect(find.text(Metinler.hataBaslik), findsOneWidget);
      expect(find.text(Metinler.hataAciklama), findsOneWidget);
      expect(find.text(Metinler.tekrarDene), findsNothing,
          reason: 'Geri çağrı verilmezse buton yok');
    });

    testWidgets('internet yoksa kendi ikonu ve metni (15.4)', (tester) async {
      await _goster(
        tester,
        HataDurumu(hata: BaglantiYokHatasi(), aciklama: 'başka'),
      );
      expect(find.byIcon(Icons.wifi_off), findsOneWidget);
      expect(find.text(Metinler.internetYokBaslik), findsOneWidget);
      expect(find.text(Metinler.internetYokAciklama), findsOneWidget);
      expect(find.text('başka'), findsNothing);
    });

    testWidgets('"Tekrar dene" butonuna dokununca geri çağrı çalışır',
        (tester) async {
      var sayac = 0;
      await _goster(tester, HataDurumu(tekrarDene: () => sayac++));

      expect(find.byIcon(Icons.refresh), findsOneWidget);
      await tester.tap(find.text(Metinler.tekrarDene));
      await tester.pump();
      expect(sayac, 1);
    });

    testWidgets(
        'UI-105: "Tekrar dene"ye basınca buton pasifleşir, bekleme '
        'göstergesi en az 600 ms görünür; ikinci basış yok sayılır',
        (tester) async {
      var sayac = 0;
      await _goster(tester, HataDurumu(tekrarDene: () => sayac++));

      await tester.tap(find.text(Metinler.tekrarDene));
      await tester.pump();
      expect(sayac, 1);
      expect(find.text(Metinler.tekrarDene), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(tester.widget<OutlinedButton>(find.byType(OutlinedButton)).enabled,
          isFalse);
      await tester.tap(find.byType(OutlinedButton), warnIfMissed: false);
      expect(sayac, 1);

      await tester.pump(HataDurumu.enAzBekleme);
      expect(find.text(Metinler.tekrarDene), findsOneWidget,
          reason: 'Yeniden deneme yine başarısızsa buton geri gelir');
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('UI-105: ekran yeniden yüklüyorsa (yeniliyor) bekleme sürer',
        (tester) async {
      final semantik = tester.ensureSemantics();
      await _goster(
        tester,
        HataDurumu(tekrarDene: () {}, yeniliyor: true),
      );
      await tester.pump(const Duration(seconds: 2));
      expect(find.text(Metinler.tekrarDene), findsNothing);
      expect(find.bySemanticsLabel(Metinler.yukleniyor), findsOneWidget);
      semantik.dispose();
    });

    testWidgets('özel açıklama gösterilir ve başlık başlık olarak bildirilir',
        (tester) async {
      final semantik = tester.ensureSemantics();
      await _goster(
        tester,
        const HataDurumu(aciklama: 'Reçeteler yüklenemedi.'),
      );

      expect(find.text('Reçeteler yüklenemedi.'), findsOneWidget);
      expect(find.text(Metinler.hataAciklama), findsNothing);
      expect(
        tester.getSemantics(find.text(Metinler.hataBaslik)),
        isSemantics(isHeader: true),
      );
      semantik.dispose();
    });
  });

  group('Yukleniyor (UI-05)', () {
    testWidgets('UI-104: ilk 300 ms boş, sonra gösterge görünür',
        (tester) async {
      await _goster(tester, const Yukleniyor());
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text(Metinler.yukleniyor), findsNothing);
      await tester.pump(const Duration(milliseconds: 299));
      expect(find.text(Metinler.yukleniyor), findsNothing);
      await tester.pump(const Duration(milliseconds: 1));
      expect(find.text(Metinler.yukleniyor), findsOneWidget);
    });

    testWidgets('gösterge ve altında "Yükleniyor…" metni', (tester) async {
      await _goster(tester, const Yukleniyor());
      await tester.pump(Yukleniyor.gecikme);

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      final metin = tester.widget<Text>(find.text(Metinler.yukleniyor));
      expect(metin.style?.fontSize, 16);
      expect(metin.style?.color, _renkler.onSurfaceVariant);

      final gosterge =
          tester.getRect(find.byType(CircularProgressIndicator));
      final yazi = tester.getRect(find.text(Metinler.yukleniyor));
      expect(yazi.top - gosterge.bottom, moreOrLessEquals(16));
    });
  });

  group('IcerikAlani kenar boşluğu (UI-04)', () {
    test('dar ekranda 0, geniş ekranda 640 px alanın sol kenarı', () {
      expect(IcerikAlani.kenarBoslugu(320), 0);
      expect(IcerikAlani.kenarBoslugu(640), 0);
      expect(IcerikAlani.kenarBoslugu(1280), 320);
    });
  });
}
