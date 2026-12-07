// Reçete detay (docs/TASARIM.md 9.6, 9.7): başlık ve bilgiler,
// yapılabilirlik kartı, baz malzeme miktarı → gram listesi, arşivle /
// arşivden çıkar, bulunamadı, canlı güncelleme.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/router/yonlendirici.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/widgets/arsiv_bilgi_kutusu.dart';
import 'package:renk_recetesi/core/widgets/hata_durumu.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';
import 'package:renk_recetesi/features/receteler/recete_detay_ekrani.dart';
import 'package:renk_recetesi/features/receteler/recete_formu_ekrani.dart';
import 'package:renk_recetesi/features/receteler/receteler_ekrani.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';

import '../yardimcilar/bellek_baz_malzeme_deposu.dart';
import '../yardimcilar/bellek_pigment_deposu.dart';
import '../yardimcilar/bellek_recete_deposu.dart';
import '../yardimcilar/test_uygulamasi.dart';

final _tpr = ornekBazMalzeme(kod: 'TPR', ad: 'TPR');
final _p1 = ornekPigment(kod: 'P001', ad: 'Ultramarin Mavi');
final _p2 = ornekPigment(kod: 'P002', ad: 'Titan Beyazı', stokta: false);
final _p3 = ornekPigment(kod: 'P003', ad: 'Karbon Siyahı');

class _Depolar {
  _Depolar()
      : pigmentler = BellekPigmentDeposu([_p1, _p2, _p3]),
        bazlar = BellekBazMalzemeDeposu([_tpr]) {
    receteler = BellekReceteDeposu(pigmentler: pigmentler, bazlar: bazlar);
  }

  final BellekPigmentDeposu pigmentler;
  final BellekBazMalzemeDeposu bazlar;
  late final BellekReceteDeposu receteler;

  Future<String> ekle({
    String kod = 'R001',
    String renkAdi = 'Lacivert Mat',
    RenkAilesi renkAilesi = RenkAilesi.mavi,
    ReceteDurumu durum = ReceteDurumu.deneme,
    List<(Pigment, double)> kalemler = const [],
    String? musteri,
    DateTime? tarih,
    double? numune,
    String? notlar,
  }) async {
    final d = await receteler.ekle(
      ReceteGirdisi(
        kod: kod,
        renkAdi: renkAdi,
        renkAilesi: renkAilesi,
        bazMalzemeId: _tpr.id,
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
    return d.recete.id;
  }
}

Future<void> _uygulamayiAc(WidgetTester tester, _Depolar d) async {
  tester.view.physicalSize = const Size(400, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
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
    tester.element(find.byType(NavigationBar)),
  );
  kap.read(yonlendiriciProvider).go(yol);
  await tester.pumpAndSettle();
}

/// Uygulamayı açar ve reçetenin detayına doğrudan gider.
Future<void> _detayiAc(WidgetTester tester, _Depolar d, String id) async {
  await _uygulamayiAc(tester, d);
  await _git(tester, Yollar.receteDetay(id));
  expect(find.byType(ReceteDetayEkrani), findsOneWidget);
}

Finder get _miktarAlani => find.byType(TextField);

/// Kalem/toplam miktar metni ("12,5 g", "1,2 kg", "800 mg").
final RegExp _miktarDeseni = RegExp(r'\d (mg|g|kg)$');

Future<void> _miktarYaz(WidgetTester tester, String metin) async {
  await tester.ensureVisible(_miktarAlani);
  await tester.enterText(_miktarAlani, metin);
  await tester.pump();
}

Future<void> _dokun(WidgetTester tester, String metin) async {
  final bulucu = find.text(metin);
  await tester.ensureVisible(bulucu);
  await tester.tap(bulucu);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
      'başlık kod, Düzenle, renk notu, ad, baz · durum, kalemler ve '
      'bilgiler; boş bilgi gösterilmez', (tester) async {
    final d = _Depolar();
    final id = await d.ekle(
      kalemler: [(_p1, 1.25), (_p3, 2.5)],
      musteri: 'Örnek Ayakkabı',
      tarih: DateTime.utc(2026, 12, 6),
      numune: 2.5,
    );
    await _detayiAc(tester, d, id);

    expect(
      find.descendant(of: find.byType(AppBar), matching: find.text('R001')),
      findsOneWidget,
    );
    expect(find.text(Metinler.duzenleButonu), findsOneWidget);
    expect(find.text(Metinler.renkAilesiRengiNotu), findsOneWidget);
    expect(find.text('Lacivert Mat'), findsOneWidget);
    expect(find.text('TPR · Deneme'), findsOneWidget);
    expect(find.text(Metinler.yapilabilirBaslik), findsOneWidget);
    expect(find.text(Metinler.yapilabilirAciklama), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(ReceteDetayEkrani),
        matching: find.text(Metinler.pigmentlerBaslik),
      ),
      findsOneWidget,
    );
    expect(find.text('P001 · Ultramarin Mavi'), findsOneWidget);
    expect(find.text('1,25 phr'), findsOneWidget);
    expect(find.text('2,5 phr'), findsOneWidget);
    expect(find.text(Metinler.toplamPigment(2)), findsOneWidget);
    expect(find.text('3,75 phr'), findsOneWidget);
    // Miktar boşken miktar ve toplam karışım yok.
    expect(find.textContaining(_miktarDeseni), findsNothing);
    expect(find.text(Metinler.phrAciklama), findsOneWidget);
    expect(find.text(Metinler.toplamKarisim), findsNothing);
    expect(find.text(Metinler.bazMiktariYardim), findsOneWidget);

    expect(find.text(Metinler.bilgiler), findsOneWidget);
    expect(find.text('Mavi'), findsOneWidget);
    expect(find.text('Örnek Ayakkabı'), findsOneWidget);
    expect(find.text('06.12.2026'), findsOneWidget);
    expect(find.text('2,5 mm'), findsOneWidget);
    expect(find.text(Metinler.notlar), findsNothing);
    expect(find.text(Metinler.arsivle), findsOneWidget);
    expect(find.text(Metinler.receteArsivleAciklama), findsOneWidget);
    expect(find.byType(ArsivBilgiKutusu), findsNothing);
  });

  testWidgets(
      'baz (kg) girilince miktarlar uygun birimde, toplam ve toplam karışım; '
      'boşaltınca gizlenir', (tester) async {
    final d = _Depolar();
    final id = await d.ekle(kalemler: [(_p1, 1.25), (_p3, 2.5)]);
    await _detayiAc(tester, d, id);

    await _miktarYaz(tester, '350');
    expect(find.text('4,375 kg'), findsOneWidget);
    expect(find.text('8,75 kg'), findsOneWidget);
    expect(find.text('13,125 kg'), findsOneWidget);
    expect(find.text('1,25 phr'), findsOneWidget);
    expect(find.text(Metinler.toplamKarisim), findsOneWidget);
    expect(find.text('363,125 kg'), findsOneWidget);
    expect(
      find.bySemanticsLabel('P001 Ultramarin Mavi, 4,375 kilogram, 1,25 phr'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        'Toplam pigment, 2 pigment, 13,125 kilogram, 3,75 phr',
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('Toplam karışım, 363,125 kilogram'),
      findsOneWidget,
    );

    // Nokta da ondalıktır; binlik ayırıcı yok. 1 kg → gram.
    await _miktarYaz(tester, '1.000');
    expect(find.text('12,5 g'), findsOneWidget); // 1,25 phr × 1 kg
    expect(find.text('25 g'), findsOneWidget);
    expect(find.text('1,038 kg'), findsOneWidget); // toplam karışım

    await _miktarYaz(tester, '');
    expect(find.textContaining(_miktarDeseni), findsNothing);
    expect(find.text(Metinler.toplamKarisim), findsNothing);
  });

  testWidgets(
      '0,1 mg altı "< 0,1 mg"; toplam yuvarlanmamış miktarlardan '
      'hesaplanır', (tester) async {
    final d = _Depolar();
    final id = await d.ekle(kalemler: [(_p1, 0.001), (_p3, 0.001)]);
    await _detayiAc(tester, d, id);

    await _miktarYaz(tester, '0,001');
    // Her satır 0,01 mg; toplam 0,02 mg da 0,1 altında.
    expect(find.text(Metinler.mgAz), findsNWidgets(3));
    expect(
      find.bySemanticsLabel(
        'P001 Ultramarin Mavi, 0,1 miligramdan az, 0,001 phr',
      ),
      findsOneWidget,
    );

    await _miktarYaz(tester, '0,005');
    // Satırlar 0,05 mg ("< 0,1 mg"); toplam 0,1 mg.
    expect(find.text(Metinler.mgAz), findsNWidgets(2));
    expect(find.text('0,1 mg'), findsOneWidget);
  });

  testWidgets('geçersiz miktarda hata gösterilir ve miktar sütunu gizlenir',
      (tester) async {
    final d = _Depolar();
    final id = await d.ekle(kalemler: [(_p1, 1.25)]);
    await _detayiAc(tester, d, id);

    for (final (metin, hata) in [
      ('1,2,3', Metinler.partiGecersiz),
      ('0', Metinler.miktarSifirdanBuyuk),
      ('-5', Metinler.miktarSifirdanBuyuk),
      ('10000,5', Metinler.partiCokBuyuk),
      ('1,2345', Metinler.oranOndalik),
    ]) {
      await _miktarYaz(tester, metin);
      expect(find.text(hata), findsOneWidget, reason: metin);
      expect(find.textContaining(_miktarDeseni), findsNothing, reason: metin);
      expect(find.text(Metinler.toplamKarisim), findsNothing, reason: metin);
    }
    // Harf yazılamaz (yalnız rakam, virgül, nokta, eksi).
    await _miktarYaz(tester, 'abc');
    expect(tester.widget<TextField>(_miktarAlani).controller!.text, isEmpty);

    await _miktarYaz(tester, '10000');
    expect(find.text(Metinler.partiCokBuyuk), findsNothing);
    // Tek kalem: satır ve toplam aynı.
    expect(find.text('125 kg'), findsNWidgets(2));
  });

  testWidgets(
      'partili reçete: alan kayıtlı partiyle dolu, kalemler yazıldığı gibi; '
      'başka baz yazılınca ölçeklenir (14.4)', (tester) async {
    final d = _Depolar();
    final kayit = await d.receteler.ekle(
      ReceteGirdisi(
        kod: 'R001',
        renkAdi: 'Lacivert Mat',
        renkAilesi: RenkAilesi.mavi,
        bazMalzemeId: _tpr.id,
        partiMiktariKg: 350,
        kalemler: [
          for (final (p, m, b) in [
            (_p1, 1.2, MiktarBirimi.kg),
            (_p2, 350.0, MiktarBirimi.g),
            (_p3, 800.0, MiktarBirimi.mg),
          ])
            ReceteKalemGirdisi.miktarla(
              pigmentId: p.id,
              miktar: m,
              birim: b,
              partiKg: 350,
            ),
        ],
      ),
    );
    await _detayiAc(tester, d, kayit.recete.id);

    expect(tester.widget<TextField>(_miktarAlani).controller!.text, '350');
    expect(find.text(Metinler.detayPartiYardim('350')), findsOneWidget);
    expect(find.text('1,2 kg'), findsOneWidget);
    expect(find.text('0,3429 phr'), findsOneWidget);
    expect(find.text('350 g'), findsOneWidget);
    expect(find.text('0,1 phr'), findsOneWidget);
    expect(find.text('800 mg'), findsOneWidget);
    expect(find.text('0,0002 phr'), findsOneWidget);
    expect(find.text('1,551 kg'), findsOneWidget);
    expect(find.text('0,4431 phr'), findsOneWidget);
    expect(find.text('351,551 kg'), findsOneWidget);
    expect(
      find.bySemanticsLabel('P002 Titan Beyazı, 350 gram, 0,1 phr, stokta yok'),
      findsOneWidget,
    );

    await _miktarYaz(tester, '700');
    expect(find.text('2,4 kg'), findsOneWidget);
    expect(find.text('700 g'), findsOneWidget);
    // Birim yuvarlamadan sonra uygun birimle (B4): 1600 mg → "1,6 g".
    expect(find.text('1,6 g'), findsOneWidget);

    await _miktarYaz(tester, '100');
    expect(find.text('342,86 g'), findsOneWidget); // 0,343 kg değil

    // 500 kg: 1714,29 g → kg; 1142,9 mg → g (B4, UI-6).
    await _miktarYaz(tester, '500');
    expect(find.text('1,714 kg'), findsOneWidget);
    expect(find.text('500 g'), findsOneWidget);
    expect(find.text('1,14 g'), findsOneWidget);

    await _miktarYaz(tester, '');
    expect(find.textContaining(_miktarDeseni), findsNothing);
    expect(find.text('0,3429 phr'), findsOneWidget);
  });

  testWidgets(
      'eksik pigmentler kartta tek tek yazılır; stok değişince sayfa '
      'güncellenir', (tester) async {
    final d = _Depolar();
    final id = await d.ekle(kalemler: [(_p1, 1), (_p2, 1), (_p3, 1)]);
    await d.pigmentler.arsivle(_p3.id);
    await _detayiAc(tester, d, id);

    expect(find.text(Metinler.yapilamazBaslik), findsOneWidget);
    expect(
      find.text(Metinler.eksikStokta('P002', 'Titan Beyazı')),
      findsOneWidget,
    );
    expect(
      find.text(Metinler.eksikArsivde('P003', 'Karbon Siyahı')),
      findsOneWidget,
    );
    expect(find.text(Metinler.stoktaYok), findsOneWidget);
    expect(find.text(Metinler.kalemArsivde), findsOneWidget);
    expect(
      find.bySemanticsLabel('P002 Titan Beyazı, 1 phr, stokta yok'),
      findsOneWidget,
    );

    await d.pigmentler.stokDegistir(_p2.id, stokta: true);
    await tester.pumpAndSettle();
    expect(
      find.text(Metinler.eksikStokta('P002', 'Titan Beyazı')),
      findsNothing,
    );
    expect(find.text(Metinler.stoktaYok), findsNothing);
    expect(find.text(Metinler.yapilamazBaslik), findsOneWidget);

    await d.pigmentler.arsivdenCikar(_p3.id);
    await tester.pumpAndSettle();
    expect(find.text(Metinler.yapilabilirBaslik), findsOneWidget);
    expect(find.text(Metinler.yapilabilirAciklama), findsOneWidget);
  });

  testWidgets('girilen miktar canlı güncellemede korunur', (tester) async {
    final d = _Depolar();
    final id = await d.ekle(kalemler: [(_p1, 1.25), (_p2, 2.5)]);
    await _detayiAc(tester, d, id);
    await _miktarYaz(tester, '1000');
    expect(find.text(Metinler.stoktaYok), findsOneWidget);

    await d.pigmentler.stokDegistir(_p2.id, stokta: true);
    await tester.pumpAndSettle();
    expect(find.text(Metinler.stoktaYok), findsNothing);
    expect(find.text('37,5 kg'), findsOneWidget);
  });

  testWidgets(
      'boş reçete: "Pigment eklenmemiş", pigment yok metni; miktar alanı ve '
      'toplam yok', (tester) async {
    final d = _Depolar();
    final id = await d.ekle();
    await _detayiAc(tester, d, id);

    expect(find.text(Metinler.kalemYokBaslik), findsOneWidget);
    expect(find.text(Metinler.kalemYokAciklama), findsOneWidget);
    expect(find.text(Metinler.yapilabilirBaslik), findsNothing);
    expect(find.text(Metinler.detayKalemYok), findsOneWidget);
    expect(find.text(Metinler.detayKalemYokAciklama), findsOneWidget);
    expect(_miktarAlani, findsNothing);
    expect(find.text(Metinler.toplamPigment(0)), findsNothing);
  });

  testWidgets('"Diğer" renk ailesinde "Renk bilgisi yok", not gösterilmez',
      (tester) async {
    final d = _Depolar();
    final id = await d.ekle(renkAilesi: RenkAilesi.diger);
    await _detayiAc(tester, d, id);

    expect(find.text(Metinler.renkBilgisiYok), findsOneWidget);
    expect(find.text(Metinler.renkAilesiRengiNotu), findsNothing);
    expect(find.text('TPR · Deneme'), findsOneWidget);
  });

  testWidgets(
      'Arşivle: Vazgeç bir şey yapmaz; onayda listeye dönülür, mesaj ve '
      'Geri al', (tester) async {
    final d = _Depolar();
    final id = await d.ekle(kalemler: [(_p1, 1)]);
    await _uygulamayiAc(tester, d);
    await _dokun(tester, 'Lacivert Mat');
    expect(find.byType(ReceteDetayEkrani), findsOneWidget);

    await _dokun(tester, Metinler.arsivle);
    expect(find.text(Metinler.receteArsivleOnayBaslik), findsOneWidget);
    expect(
      find.text(Metinler.receteArsivleOnayAciklama('R001', 'Lacivert Mat')),
      findsOneWidget,
    );
    await tester.tap(find.text(Metinler.vazgec));
    await tester.pumpAndSettle();
    expect((await d.receteler.getir(id))!.recete.arsivlendi, isFalse);
    expect(find.byType(ReceteDetayEkrani), findsOneWidget);

    await _dokun(tester, Metinler.arsivle);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text(Metinler.arsivle),
      ),
    );
    await tester.pumpAndSettle();
    expect((await d.receteler.getir(id))!.recete.arsivlendi, isTrue);
    expect(find.byType(ReceteDetayEkrani), findsNothing);
    expect(find.byType(RecetelerEkrani), findsOneWidget);
    expect(find.text('R001 arşivlendi.'), findsOneWidget);

    await tester.tap(find.text(Metinler.geriAl));
    await tester.pumpAndSettle();
    expect((await d.receteler.getir(id))!.recete.arsivlendi, isFalse);
  });

  testWidgets('Arşivle hata verirse mesaj çıkar, sayfada kalınır',
      (tester) async {
    final d = _Depolar();
    final id = await d.ekle(kalemler: [(_p1, 1)]);
    await _detayiAc(tester, d, id);
    d.receteler.arsivHatasi = true;

    await _dokun(tester, Metinler.arsivle);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text(Metinler.arsivle),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(Metinler.receteArsivlenemedi), findsOneWidget);
    expect(find.byType(ReceteDetayEkrani), findsOneWidget);
    expect(find.text(Metinler.arsivle), findsOneWidget);
  });

  testWidgets(
      'arşivdeki reçete: bilgi kutusu; Arşivden çıkar sayfada kalır, '
      'miktar hesabı çalışır', (tester) async {
    final d = _Depolar();
    final id = await d.ekle(kalemler: [(_p1, 1.25)]);
    await d.receteler.arsivle(id);
    await _detayiAc(tester, d, id);

    expect(find.text(Metinler.arsivdeReceteBilgi), findsOneWidget);
    expect(find.text(Metinler.arsivle), findsNothing);
    expect(find.text(Metinler.receteArsivleAciklama), findsNothing);
    expect(find.text(Metinler.duzenleButonu), findsOneWidget);
    await _miktarYaz(tester, '1000');
    expect(find.text('12,5 kg'), findsNWidgets(2)); // satır + toplam

    await _dokun(tester, Metinler.arsivdenCikar);
    expect((await d.receteler.getir(id))!.recete.arsivlendi, isFalse);
    expect(find.byType(ReceteDetayEkrani), findsOneWidget);
    expect(find.text(Metinler.arsivdeReceteBilgi), findsNothing);
    expect(find.text(Metinler.arsivle), findsOneWidget);
    expect(find.text('R001 arşivden çıkarıldı.'), findsOneWidget);
    expect(find.text('12,5 kg'), findsNWidgets(2)); // satır + toplam
  });

  testWidgets('Arşivden çıkar hata verirse mesaj çıkar', (tester) async {
    final d = _Depolar();
    final id = await d.ekle();
    await d.receteler.arsivle(id);
    await _detayiAc(tester, d, id);
    d.receteler.arsivHatasi = true;

    await _dokun(tester, Metinler.arsivdenCikar);
    expect(find.text(Metinler.receteArsivdenCikarilamadi), findsOneWidget);
    expect(find.text(Metinler.arsivdeReceteBilgi), findsOneWidget);
  });

  testWidgets('Düzenle formu açar', (tester) async {
    final d = _Depolar();
    final id = await d.ekle(kalemler: [(_p1, 1)]);
    await _detayiAc(tester, d, id);

    await tester.tap(find.text(Metinler.duzenleButonu));
    await tester.pumpAndSettle();
    expect(find.byType(ReceteFormuEkrani), findsOneWidget);
    expect(find.text(Metinler.receteyiDuzenle), findsOneWidget);
  });

  testWidgets('bulunamadı: başlık "Reçete", Düzenle yok, Reçetelere dön',
      (tester) async {
    final d = _Depolar();
    await _uygulamayiAc(tester, d);
    await _git(tester, Yollar.receteDetay('olmayan'));

    expect(find.text(Metinler.receteBulunamadiBaslik), findsOneWidget);
    expect(find.text(Metinler.receteBulunamadiAciklama), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text(Metinler.recete),
      ),
      findsOneWidget,
    );
    expect(find.text(Metinler.duzenleButonu), findsNothing);

    await tester.tap(find.text(Metinler.recetelereDon));
    await tester.pumpAndSettle();
    expect(find.byType(RecetelerEkrani), findsOneWidget);
  });

  testWidgets('akış hatası: hata durumu, Düzenle yok', (tester) async {
    final d = _Depolar();
    final id = await d.ekle();
    d.receteler.izleHatasi = true;
    await _uygulamayiAc(tester, d);
    await _git(tester, Yollar.receteDetay(id));

    expect(find.byType(HataDurumu), findsOneWidget);
    expect(find.text(Metinler.duzenleButonu), findsNothing);
  });

  testWidgets('dar ekran ve 1,3× yazıda taşma yok; bilgiler alt alta',
      (tester) async {
    final d = _Depolar();
    final id = await d.ekle(
      renkAdi: 'Çok Uzun Bir Renk Adı Lacivert Mat Parlak',
      kalemler: [(_p1, 1.25), (_p2, 999.999)],
      musteri: 'Örnek Ayakkabı Sanayi ve Ticaret',
      notlar: 'Uzun bir not satırı; kesilmeden tamamı görünmeli.',
    );
    tester.view.physicalSize = const Size(320, 3000);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      testUygulamasi(
        pigmentDeposu: d.pigmentler,
        bazMalzemeDeposu: d.bazlar,
        receteDeposu: d.receteler,
      ),
    );
    await tester.pumpAndSettle();
    await _git(tester, Yollar.receteDetay(id));
    await _miktarYaz(tester, '10000');

    expect(tester.takeException(), isNull);
    // Dar ekranda miktar ve phr adın altında tek satır (14.7).
    expect(find.text('99999,9 kg · 999,999 phr'), findsOneWidget);
    final etiket = tester.getTopLeft(find.text(Metinler.musteri));
    final deger = tester.getTopLeft(
      find.text('Örnek Ayakkabı Sanayi ve Ticaret'),
    );
    expect(deger.dy, greaterThan(etiket.dy));
    expect(deger.dx, etiket.dx);
  });

  Future<String> partiliEkle(_Depolar d, double parti) async {
    final kayit = await d.receteler.ekle(
      ReceteGirdisi(
        kod: 'R001',
        renkAdi: 'Lacivert Mat',
        renkAilesi: RenkAilesi.mavi,
        bazMalzemeId: _tpr.id,
        partiMiktariKg: parti,
        kalemler: [
          ReceteKalemGirdisi.miktarla(
            pigmentId: _p1.id,
            miktar: 350,
            birim: MiktarBirimi.g,
            partiKg: parti,
          ),
        ],
      ),
    );
    return kayit.recete.id;
  }

  Future<void> partiyiDegistir(_Depolar d, String id, double parti) async {
    await d.receteler.guncelle(
      id,
      ReceteGirdisi(
        kod: 'R001',
        renkAdi: 'Lacivert Mat',
        renkAilesi: RenkAilesi.mavi,
        bazMalzemeId: _tpr.id,
        partiMiktariKg: parti,
        kalemler: [
          ReceteKalemGirdisi.miktarla(
            pigmentId: _p1.id,
            miktar: 350,
            birim: MiktarBirimi.g,
            partiKg: parti,
          ),
        ],
      ),
    );
  }

  testWidgets(
      'kayıtlı parti değişince alan yeni partiyle dolar; elle yazılan '
      'değer korunur (UI-1)', (tester) async {
    final d = _Depolar();
    final id = await partiliEkle(d, 350);
    await _detayiAc(tester, d, id);
    expect(tester.widget<TextField>(_miktarAlani).controller!.text, '350');

    await partiyiDegistir(d, id, 500);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(_miktarAlani).controller!.text, '500');
    expect(find.text(Metinler.detayPartiYardim('500')), findsOneWidget);
    expect(find.text('350 g'), findsWidgets);

    await _miktarYaz(tester, '700');
    await partiyiDegistir(d, id, 600);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(_miktarAlani).controller!.text, '700');
  });

  testWidgets(
      'kayıtlı hesaplanmış miktar birimin ondalığıyla, yazılan olduğu gibi '
      '(UI-4)', (tester) async {
    final d = _Depolar();
    const phr = 1 / 3;
    final kayit = await d.receteler.ekle(
      ReceteGirdisi(
        kod: 'R001',
        renkAdi: 'Lacivert Mat',
        renkAilesi: RenkAilesi.mavi,
        bazMalzemeId: _tpr.id,
        partiMiktariKg: 350,
        kalemler: [
          // Hesaplanmış: 1166,666… g.
          ReceteKalemGirdisi(
            pigmentId: _p1.id,
            oranPhr: phr,
            girisMiktari: phr * 350 / 100 * 1000,
            girisBirimi: MiktarBirimi.g,
          ),
          ReceteKalemGirdisi.miktarla(
            pigmentId: _p3.id,
            miktar: 12.345,
            birim: MiktarBirimi.g,
            partiKg: 350,
          ),
        ],
      ),
    );
    await _detayiAc(tester, d, kayit.recete.id);
    expect(find.text('1166,67 g'), findsOneWidget);
    expect(find.text('12,345 g'), findsOneWidget);
  });

  testWidgets(
    'iOS: baz alanının dışına dokununca klavye kapanır (UI-3)',
    (tester) async {
      final d = _Depolar();
      final id = await d.ekle(kalemler: [(_p1, 1)]);
      await _detayiAc(tester, d, id);
      await tester.tap(_miktarAlani);
      await tester.pump();
      final odak = tester.widget<EditableText>(find.byType(EditableText));
      expect(odak.focusNode.hasFocus, isTrue);
      await tester.tap(find.text(Metinler.phrAciklama));
      await tester.pump();
      expect(odak.focusNode.hasFocus, isFalse);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
      'baz alanı: ekran okuyucu "kilogram" der, en çok 15 karakter, '
      'yardım metni kesilmez (UI-5, UI-8, G-704)', (tester) async {
    final semantik = tester.ensureSemantics();
    final d = _Depolar();
    final id = await d.ekle(kalemler: [(_p1, 1)]);
    await _detayiAc(tester, d, id);
    expect(
      find.bySemanticsLabel(RegExp('Baz malzeme miktarı, kilogram')),
      findsOneWidget,
    );
    await _miktarYaz(tester, '12345678901234567890');
    expect(
      tester.widget<TextField>(_miktarAlani).controller!.text,
      '123456789012345',
    );
    expect(
      tester.widget<Text>(find.text(Metinler.phrAciklama)).maxLines,
      isNull,
    );
    expect(
      tester.widget<Text>(find.text(Metinler.bazMiktariYardim)).maxLines,
      isNull,
    );
    semantik.dispose();
  });
}
