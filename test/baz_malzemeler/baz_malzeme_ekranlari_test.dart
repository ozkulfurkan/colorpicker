import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:renk_recetesi/app.dart';
import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/yonlendirici.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/widgets/hata_durumu.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme.dart';

import '../yardimcilar/bellek_baz_malzeme_deposu.dart';
import '../yardimcilar/test_uygulamasi.dart';

// Ayarlar ve baz malzeme ekranları (docs/TASARIM.md 8): giriş noktası,
// liste, arşiv, form (ekle / düzenle / doğrulama / arşivle / arşivden çıkar).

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

Future<void> _uygulamayiAc(
  WidgetTester tester,
  BellekBazMalzemeDeposu depo,
) async {
  // Uzun ekran: liste ve formun tamamı kaydırmadan görünsün.
  tester.view.physicalSize = const Size(400, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(testUygulamasi(bazMalzemeDeposu: depo));
  await tester.pumpAndSettle();
}

/// Reçeteler → Ayarlar → Baz malzemeler.
Future<BellekBazMalzemeDeposu> _bazMalzemelereGit(
  WidgetTester tester, {
  List<BazMalzeme>? kayitlar,
  BellekBazMalzemeDeposu? depo,
}) async {
  final kullanilan =
      depo ?? BellekBazMalzemeDeposu(kayitlar ?? _varsayilanlar());
  await _uygulamayiAc(tester, kullanilan);
  await tester.tap(find.text(Metinler.ayarlar));
  await tester.pumpAndSettle();
  await tester.tap(find.text(Metinler.bazMalzemeler));
  await tester.pumpAndSettle();
  return kullanilan;
}

GoRouter _yonlendirici(WidgetTester tester) => ProviderScope.containerOf(
      tester.element(find.byType(RenkRecetesiUygulamasi)),
    ).read(yonlendiriciProvider);

Finder _alan(String etiket) => find.widgetWithText(TextFormField, etiket);

Future<void> _yaz(WidgetTester tester, String etiket, String metin) async {
  await tester.ensureVisible(_alan(etiket));
  await tester.enterText(_alan(etiket), metin);
  await tester.pump();
}

Future<void> _tipSec(WidgetTester tester, String tipAdi) async {
  final acilir = find.byType(DropdownButton<BazMalzemeTipi>);
  await tester.ensureVisible(acilir);
  await tester.tap(acilir);
  await tester.pumpAndSettle();
  await tester.tap(find.text(tipAdi).last);
  await tester.pumpAndSettle();
}

Future<void> _kaydet(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(FilledButton, Metinler.kaydet));
  await tester.pumpAndSettle();
}

Future<void> _yeniFormuAc(WidgetTester tester) async {
  await tester.tap(find.text(Metinler.yeniBazMalzeme));
  await tester.pumpAndSettle();
}

void main() {
  group('Ayarlar girişi (TASARIM 8.1, 8.2)', () {
    testWidgets('Reçeteler AppBar\'ındaki "Ayarlar" Ayarlar\'ı açar; '
        'alt menü görünmez', (tester) async {
      await _uygulamayiAc(tester, BellekBazMalzemeDeposu());

      // TextButton.icon bir TextButton alt sınıfı döndürür.
      final buton = find.ancestor(
        of: find.text(Metinler.ayarlar),
        matching: find.bySubtype<TextButton>(),
      );
      expect(buton, findsOneWidget);
      expect(
        find.descendant(of: find.byType(AppBar), matching: buton),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: buton,
          matching: find.byIcon(Icons.settings_outlined),
        ),
        findsOneWidget,
      );
      final boyut = tester.getSize(buton);
      expect(boyut.height, greaterThanOrEqualTo(48));
      expect(boyut.width, greaterThanOrEqualTo(48));

      await tester.tap(buton);
      await tester.pumpAndSettle();

      expect(find.widgetWithText(AppBar, Metinler.ayarlar), findsOneWidget);
      expect(find.text(Metinler.bazMalzemeler), findsOneWidget);
      expect(find.text(Metinler.bazMalzemelerAciklama), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.byType(ListTile), findsNWidgets(6),
          reason: 'Baz malzemeler, Ölçüm koşulları, Toplu fotoğraf, İçe aktar, Dışa aktar (TASARIM 13.1) '
              've Hesap (15.2)');

      // Geri oku Reçeteler'e döner, alt menü yeniden görünür.
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.text(Metinler.recetelerBosBaslik), findsOneWidget);
    });

    testWidgets('diğer sekmelerde Ayarlar butonu yok', (tester) async {
      await _uygulamayiAc(tester, BellekBazMalzemeDeposu());
      for (final sekme in [Metinler.pigmentler, Metinler.renkBul]) {
        await tester.tap(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text(sekme),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(Metinler.ayarlar), findsNothing, reason: sekme);
      }
    });

    testWidgets('adres elle yazıldıysa Ayarlar\'ın geri oku Reçeteler\'e gider',
        (tester) async {
      await _uygulamayiAc(tester, BellekBazMalzemeDeposu());
      _yonlendirici(tester).go('/ayarlar');
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, Metinler.ayarlar), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, Metinler.receteler), findsOneWidget);
    });
  });

  group('Baz malzeme listesi (TASARIM 8.3, 8.4)', () {
    testWidgets('varsayılan 5 kayıt koda göre; alt menü yok, FAB var',
        (tester) async {
      await _bazMalzemelereGit(tester);

      expect(
        find.widgetWithText(AppBar, Metinler.bazMalzemeler),
        findsOneWidget,
      );
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.text(Metinler.yeniBazMalzeme), findsOneWidget);

      const sira = [
        'DIGER · Diğer',
        'PVC-AIR · PVC Airblow',
        'PVC-MIK · PVC Mikrolayt',
        'TPR · TPR',
        'TPU · TPU',
      ];
      var oncekiY = -1.0;
      for (final baslik in sira) {
        expect(find.text(baslik), findsOneWidget, reason: baslik);
        final y = tester.getTopLeft(find.text(baslik)).dy;
        expect(y, greaterThan(oncekiY), reason: baslik);
        oncekiY = y;
      }
      // Alt yazı: tip adı.
      expect(find.text('PVC Airblow'), findsWidgets);
      // Arşivde kayıt yok: bağlantı satırı yok.
      expect(find.textContaining('Arşivlenen baz malzemeler'), findsNothing);
    });

    testWidgets('satır ekran okuyucu etiketi "<kod>, <ad>, <tip adı>"',
        (tester) async {
      final semantik = tester.ensureSemantics();
      await _bazMalzemelereGit(tester);
      const etiket = 'PVC-MIK, PVC Mikrolayt, PVC Mikrolayt';
      expect(
        tester.getSemantics(find.text('PVC-MIK · PVC Mikrolayt')),
        isSemantics(
          label: etiket,
          isButton: true,
          hasTapAction: true,
        ),
      );
      semantik.dispose();
    });

    testWidgets('hiç kayıt yoksa boş durum', (tester) async {
      await _bazMalzemelereGit(tester, kayitlar: const []);
      expect(find.text(Metinler.bazMalzemelerBosBaslik), findsOneWidget);
      expect(find.text(Metinler.bazMalzemelerBosAciklama), findsOneWidget);
    });

    testWidgets('yüklenemezse hata durumu; "Tekrar dene" yükler',
        (tester) async {
      final depo = BellekBazMalzemeDeposu(_varsayilanlar())..izleHatasi = true;
      await _bazMalzemelereGit(tester, depo: depo);
      expect(find.byType(HataDurumu), findsOneWidget);

      depo.izleHatasi = false;
      await tester.tap(find.text(Metinler.tekrarDene));
      await tester.pumpAndSettle();
      expect(find.text('TPR · TPR'), findsOneWidget);
    });
  });

  group('Baz malzeme formu (TASARIM 8.6)', () {
    testWidgets('boş kaydedince zorunlu alan mesajları çıkar', (tester) async {
      await _bazMalzemelereGit(tester);
      await _yeniFormuAc(tester);

      expect(
        find.widgetWithText(AppBar, Metinler.yeniBazMalzeme),
        findsOneWidget,
      );
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.text(Metinler.arsivle), findsNothing);

      await _kaydet(tester);
      expect(find.text(Metinler.kodBos), findsOneWidget);
      expect(find.text(Metinler.adBos), findsOneWidget);
      expect(find.text(Metinler.tipSecin), findsOneWidget);
      expect(
        find.widgetWithText(AppBar, Metinler.yeniBazMalzeme),
        findsOneWidget,
      );
    });

    testWidgets('ekle: kod büyük harfe çevrilir, listeye dönülür, mesaj',
        (tester) async {
      final depo = await _bazMalzemelereGit(tester);
      await _yeniFormuAc(tester);

      await _yaz(tester, Metinler.kod, ' eva ');
      await _yaz(tester, Metinler.ad, 'EVA Köpük');
      await _tipSec(tester, 'Diğer');
      await _yaz(tester, Metinler.notlar, 'Deneme notu');
      await _kaydet(tester);

      expect(find.widgetWithText(AppBar, Metinler.bazMalzemeler), findsOneWidget);
      expect(find.text('EVA · EVA Köpük'), findsOneWidget);
      expect(find.text(Metinler.eklendi('EVA')), findsOneWidget);
      final eklenen = depo.kodla('EVA')!;
      expect(eklenen.tip, BazMalzemeTipi.diger);
      expect(eklenen.notlar, 'Deneme notu');
    });

    testWidgets('kod çakışması "Kod" alanının altında gösterilir',
        (tester) async {
      final depo = await _bazMalzemelereGit(tester);
      await _yeniFormuAc(tester);

      await _yaz(tester, Metinler.kod, 'tpr');
      await _yaz(tester, Metinler.ad, 'TPR 2');
      await _tipSec(tester, 'TPR');
      await _kaydet(tester);

      expect(find.text(Metinler.kodZatenVar('TPR')), findsOneWidget);
      expect(
        find.widgetWithText(AppBar, Metinler.yeniBazMalzeme),
        findsOneWidget,
      );
      expect(depo.kodla('TPR')!.ad, 'TPR');
    });

    testWidgets('beklenmeyen hata: form açık kalır, bilgi çubuğu çıkar',
        (tester) async {
      final depo = BellekBazMalzemeDeposu(_varsayilanlar())..kayitHatasi = true;
      await _bazMalzemelereGit(tester, depo: depo);
      await _yeniFormuAc(tester);
      await _yaz(tester, Metinler.kod, 'EVA');
      await _yaz(tester, Metinler.ad, 'EVA');
      await _tipSec(tester, 'Diğer');
      await _kaydet(tester);

      expect(find.text(Metinler.bazMalzemeKaydedilemedi), findsOneWidget);
      expect(
        find.widgetWithText(AppBar, Metinler.yeniBazMalzeme),
        findsOneWidget,
      );
    });

    testWidgets('düzenle: alanlar dolu gelir, kaydedince mesaj', (tester) async {
      final depo = await _bazMalzemelereGit(tester);
      await tester.tap(find.text('PVC-MIK · PVC Mikrolayt'));
      await tester.pumpAndSettle();

      expect(
        find.widgetWithText(AppBar, Metinler.bazMalzemeyiDuzenle),
        findsOneWidget,
      );
      expect(find.text('PVC-MIK'), findsOneWidget);
      expect(find.text(Metinler.bazArsivleAciklama), findsOneWidget);

      await _yaz(tester, Metinler.ad, 'PVC Mikrolayt Sert');
      await _kaydet(tester);

      expect(find.text(Metinler.kaydedildi('PVC-MIK')), findsOneWidget);
      expect(find.text('PVC-MIK · PVC Mikrolayt Sert'), findsOneWidget);
      expect(depo.kodla('PVC-MIK')!.ad, 'PVC Mikrolayt Sert');
    });

    testWidgets('değişiklik varsa geri çıkışta tek onay diyaloğu',
        (tester) async {
      await _bazMalzemelereGit(tester);
      await _yeniFormuAc(tester);
      await _yaz(tester, Metinler.kod, 'EVA');

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text(Metinler.kaydetmedenCikBaslik), findsOneWidget);

      await tester.tap(find.text(Metinler.cik));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.widgetWithText(AppBar, Metinler.bazMalzemeler), findsOneWidget);
    });
  });

  group('Arşivle ve arşivden çıkar (TASARIM 8.5, 8.7)', () {
    testWidgets('arşivle: onay, listeden kalkar, Geri al geri getirir',
        (tester) async {
      final depo = await _bazMalzemelereGit(tester);
      await tester.tap(find.text('TPU · TPU'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text(Metinler.arsivle));
      await tester.tap(find.text(Metinler.arsivle));
      await tester.pumpAndSettle();
      expect(find.text(Metinler.bazArsivleOnayBaslik), findsOneWidget);
      expect(
        find.text(Metinler.bazArsivleOnayAciklama('TPU', 'TPU')),
        findsOneWidget,
      );
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text(Metinler.arsivle),
        ),
      );
      await tester.pumpAndSettle();

      expect(depo.kodla('TPU')!.arsivlendi, isTrue);
      expect(find.text('TPU · TPU'), findsNothing);
      expect(find.text(Metinler.arsivlendi('TPU')), findsOneWidget);
      expect(find.text(Metinler.arsivlenenBazMalzemeler(1)), findsOneWidget);

      await tester.tap(find.text(Metinler.geriAl));
      await tester.pumpAndSettle();
      expect(depo.kodla('TPU')!.arsivlendi, isFalse);
      expect(find.text('TPU · TPU'), findsOneWidget);
    });

    testWidgets('arşivleme başarısız: form açık kalır, bilgi çubuğu çıkar',
        (tester) async {
      final depo = BellekBazMalzemeDeposu(_varsayilanlar())
        ..arsivleHatasi = true;
      await _bazMalzemelereGit(tester, depo: depo);
      await tester.tap(find.text('TPU · TPU'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(Metinler.arsivle));
      await tester.tap(find.text(Metinler.arsivle));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text(Metinler.arsivle),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(Metinler.bazMalzemeArsivlenemedi), findsOneWidget);
      expect(
        find.widgetWithText(AppBar, Metinler.bazMalzemeyiDuzenle),
        findsOneWidget,
      );
      expect(depo.kodla('TPU')!.arsivlendi, isFalse);
    });

    testWidgets('arşiv sayfası ve arşivden çıkar (onaysız)', (tester) async {
      final kayitlar = [
        ..._varsayilanlar().where((b) => b.kod != 'TPU'),
        ornekBazMalzeme(
          kod: 'TPU',
          ad: 'TPU',
          tip: BazMalzemeTipi.tpu,
          arsivlendi: true,
        ),
      ];
      final depo = await _bazMalzemelereGit(tester, kayitlar: kayitlar);

      expect(find.text('TPU · TPU'), findsNothing);
      await tester.tap(find.text(Metinler.arsivlenenBazMalzemeler(1)));
      await tester.pumpAndSettle();

      expect(
        find.widgetWithText(AppBar, Metinler.bazMalzemeArsiviBaslik),
        findsOneWidget,
      );
      await tester.tap(find.text('TPU · TPU'));
      await tester.pumpAndSettle();

      expect(find.text(Metinler.arsivdeBazMalzemeBilgi), findsOneWidget);
      expect(find.text(Metinler.arsivle), findsNothing);
      await tester.ensureVisible(find.text(Metinler.arsivdenCikar));
      await tester.tap(find.text(Metinler.arsivdenCikar));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(depo.kodla('TPU')!.arsivlendi, isFalse);
      expect(
        find.widgetWithText(AppBar, Metinler.bazMalzemeArsiviBaslik),
        findsOneWidget,
      );
      expect(find.text(Metinler.arsivBosBaslik), findsOneWidget);
      expect(find.text(Metinler.bazArsivBosAciklama), findsOneWidget);
      expect(find.text(Metinler.arsivdenCikarildi('TPU')), findsOneWidget);
    });

    testWidgets('tümü arşivdeyse liste boş durumu arşive götürür',
        (tester) async {
      await _bazMalzemelereGit(
        tester,
        kayitlar: [
          ornekBazMalzeme(kod: 'TPR', arsivlendi: true),
        ],
      );
      expect(find.text(Metinler.listedeBazMalzemeYokBaslik), findsOneWidget);
      await tester.tap(
        find.widgetWithText(TextButton, Metinler.arsivlenenBazMalzemeler(1)),
      );
      await tester.pumpAndSettle();
      expect(
        find.widgetWithText(AppBar, Metinler.bazMalzemeArsiviBaslik),
        findsOneWidget,
      );
    });
  });

  testWidgets('bilinmeyen kimlik: "Baz malzeme bulunamadı", başlık '
      '"Baz malzeme" (UI-106)', (tester) async {
    await _bazMalzemelereGit(tester);
    _yonlendirici(tester).go('/ayarlar/baz-malzemeler/olmayan-kimlik');
    await tester.pumpAndSettle();

    expect(find.text(Metinler.bazMalzemeBulunamadiBaslik), findsOneWidget);
    expect(find.widgetWithText(AppBar, Metinler.bazMalzeme), findsOneWidget);
    expect(find.text(Metinler.bazMalzemeyiDuzenle), findsNothing);
    expect(find.widgetWithText(FilledButton, Metinler.kaydet), findsNothing);

    await tester.tap(find.text(Metinler.bazMalzemelereDon));
    await tester.pumpAndSettle();
    expect(find.text('TPR · TPR'), findsOneWidget);
  });
}
