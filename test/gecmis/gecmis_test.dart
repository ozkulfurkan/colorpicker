import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme.dart';
import 'package:renk_recetesi/features/gecmis/gecmis_ekrani.dart';
import 'package:renk_recetesi/features/gecmis/veri/gecmis.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';

import '../yardimcilar/bellek_baz_malzeme_deposu.dart';
import '../yardimcilar/bellek_pigment_deposu.dart';
import '../yardimcilar/bellek_recete_deposu.dart';
import '../yardimcilar/sahte_bulut.dart';
import '../yardimcilar/sahte_gecmis_deposu.dart';
import '../yardimcilar/test_uygulamasi.dart';

GecmisKaydi _kayit(
  int id,
  int islemNo,
  String tablo,
  GecmisIslemi islem, {
  Map<String, Object?> eski = const {},
  Map<String, Object?> yeni = const {},
  String? kim = 'yonetici@ornek.test',
  int? dakika,
}) =>
    GecmisKaydi(
      id: id,
      zaman: DateTime.utc(2026, 12, 7, 10, dakika ?? islemNo),
      islemNo: islemNo,
      kim: kim,
      tablo: tablo,
      islem: islem,
      eski: eski,
      yeni: yeni,
    );

final _kayitlar = [
  _kayit(5, 3, 'recete', GecmisIslemi.degisiklik,
      eski: {'arsivlendi': false}, yeni: {'arsivlendi': true}, kim: null),
  _kayit(4, 2, 'recete_kalem', GecmisIslemi.silme, eski: {
    'pigment_kod': 'P2',
    'oran_phr': 1.5,
    'giris_miktari': null,
    'giris_birimi': null,
  }),
  _kayit(3, 2, 'recete_kalem', GecmisIslemi.degisiklik, eski: {
    'pigment_kod': 'P1',
    'oran_phr': 0.1,
    'giris_miktari': 350,
    'giris_birimi': 'g',
  }, yeni: {
    'pigment_kod': 'P1',
    'oran_phr': 0.11,
    'giris_miktari': 1.2,
    'giris_birimi': 'kg',
  }),
  _kayit(2, 2, 'recete', GecmisIslemi.degisiklik, eski: {
    'renk_adi': 'Kırmızı',
    'musteri': null,
    'parti_miktari_kg': 350,
    'tarih': '2026-12-01',
    'durum': 'deneme',
    'baz_malzeme_id': 'x',
    'baz_kod': 'TPR',
  }, yeni: {
    'renk_adi': 'Koyu kırmızı',
    'musteri': 'Örnek AŞ',
    'parti_miktari_kg': 400.5,
    'tarih': '2026-12-07',
    'durum': 'onayli',
    'baz_malzeme_id': 'y',
    'baz_kod': 'TPU',
  }),
  _kayit(1, 1, 'recete', GecmisIslemi.ekleme, yeni: {'kod': 'R1'}),
];

void main() {
  test('cihaz ölçümü sade Türkçe anlatılır', () {
    List<String> satirlar(List<GecmisKaydi> k) =>
        [for (final o in gecmisOlaylari(k)) ...o.satirlar];
    expect(
      satirlar([
        _kayit(2, 1, 'cihaz_olcum', GecmisIslemi.degisiklik,
            eski: {'gecerli': false}, yeni: {'gecerli': true}),
        _kayit(1, 1, 'cihaz_olcum', GecmisIslemi.ekleme,
            yeni: {'l': 42.51, 'a': -3.2, 'b': 8, 'gecerli': false}),
      ]),
      ['Cihaz ölçümü eklendi: L* 42,5 · a* −3,2 · b* 8'],
    );
    expect(
      satirlar([
        _kayit(4, 2, 'cihaz_olcum', GecmisIslemi.degisiklik,
            eski: {'gecerli': false}, yeni: {'gecerli': true}),
        _kayit(3, 2, 'cihaz_olcum', GecmisIslemi.degisiklik,
            eski: {'gecerli': true}, yeni: {'gecerli': false}),
      ]),
      [Metinler.gecmisGecerliOlcum],
    );
    expect(
      satirlar([
        _kayit(5, 3, 'cihaz_olcum', GecmisIslemi.degisiklik,
            eski: {'l': 1}, yeni: {'l': 2}),
        _kayit(6, 4, 'cihaz_olcum', GecmisIslemi.degisiklik,
            eski: {'arsivlendi': false, 'gecerli': true},
            yeni: {'arsivlendi': true, 'gecerli': false}),
      ]),
      [Metinler.gecmisOlcumDegisti, Metinler.gecmisOlcumArsivlendi],
    );
  });

  test('kaydetme başına tek olay, sade Türkçe satırlar', () {
    final olaylar = gecmisOlaylari(_kayitlar);
    expect(olaylar, hasLength(3));
    expect(olaylar[0].satirlar, ['Arşivlendi']);
    expect(olaylar[0].kim, isNull);
    expect(olaylar[1].satirlar, [
      'Renk adı: Koyu kırmızı (önceki: Kırmızı)',
      'Baz malzeme: TPU (önceki: TPR)',
      'Parti miktarı: 400,5 kg (önceki: 350 kg)',
      'Durum: Onaylı (önceki: Deneme)',
      'Müşteri: Örnek AŞ (önceki: boş)',
      'Tarih: 07.12.2026 (önceki: 01.12.2026)',
      'P1: 1,2 kg (önceki: 350 g)',
      'P2 çıkarıldı (önceki: 1,5 phr)',
    ]);
    expect(olaylar[2].satirlar, ['Reçete eklendi']);
  });

  test('gösterilecek değişikliği olmayan kaydetme atlanır', () {
    expect(
      gecmisOlaylari([
        _kayit(1, 1, 'recete', GecmisIslemi.degisiklik,
            eski: {'bilinmeyen': 1}, yeni: {'bilinmeyen': 2}),
      ]),
      isEmpty,
    );
  });

  // B-803: işlem numarası (txid) geri yüklenen yeni projede baştan
  // başlar; eski bir kayıtla aynı numara gelebilir.
  test('aynı işlem numaralı ama farklı zamanlı kaydetmeler ayrı olaydır', () {
    final olaylar = gecmisOlaylari([
      _kayit(9, 1, 'recete', GecmisIslemi.degisiklik,
          eski: {'arsivlendi': false}, yeni: {'arsivlendi': true}, kim: 'b', dakika: 9),
      _kayit(1, 1, 'recete', GecmisIslemi.ekleme, kim: 'a'),
    ]);
    expect([for (final o in olaylar) o.kim], ['b', 'a']);
  });

  Future<void> ac(WidgetTester tester, SahteGecmisDeposu gecmis,
      {bool izleyici = false}) async {
    final bazlar = BellekBazMalzemeDeposu();
    final pigmentler = BellekPigmentDeposu();
    final receteler =
        BellekReceteDeposu(pigmentler: pigmentler, bazlar: bazlar);
    final baz = await bazlar.ekle(BazMalzemeGirdisi(
      kod: 'TPR',
      ad: 'TPR',
      tip: BazMalzemeTipi.tpr,
    ));
    await receteler.ekle(ReceteGirdisi(
      kod: 'R1',
      renkAdi: 'Kırmızı',
      renkAilesi: RenkAilesi.kirmizi,
      bazMalzemeId: baz.id,
      kalemler: const [],
    ));
    await tester.pumpWidget(testUygulamasi(
      pigmentDeposu: pigmentler,
      bazMalzemeDeposu: bazlar,
      receteDeposu: receteler,
      gecmisDeposu: gecmis,
      oturumDeposu: izleyici ? SahteOturumDeposu(oturum: izleyiciOturumu) : null,
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kırmızı'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(Metinler.gecmis));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Metinler.gecmis));
    await tester.pumpAndSettle();
    expect(find.byType(GecmisEkrani), findsOneWidget);
  }

  testWidgets('reçete detayından açılır, kim ve ne görünür; izleyici de görür',
      (tester) async {
    await ac(tester, SahteGecmisDeposu(kayitlar: _kayitlar), izleyici: true);
    expect(find.text('P1: 1,2 kg (önceki: 350 g)'), findsOneWidget);
    expect(find.textContaining('yonetici@ornek.test'), findsNWidgets(2));
    expect(find.textContaining(Metinler.gecmisSistem), findsOneWidget);
    await tester.tap(find.byType(BackButton).hitTestable().evaluate().isEmpty
        ? find.byIcon(Icons.arrow_back)
        : find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(GecmisEkrani), findsNothing);
  });

  testWidgets('boş ve hata durumu', (tester) async {
    await ac(tester, const SahteGecmisDeposu());
    expect(find.text(Metinler.gecmisBosBaslik), findsOneWidget);
  });

  testWidgets('okunamazsa Tekrar dene', (tester) async {
    await ac(tester, SahteGecmisDeposu(hata: BaglantiYokHatasi()));
    expect(find.text(Metinler.tekrarDene), findsOneWidget);
  });
}
