// Fotoğraf ekran testlerinin ortak kurulumu.

import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/foto/fotograf_hazirlama.dart';
import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/router/yonlendirici.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_alani.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';

import '../yardimcilar/bellek_baz_malzeme_deposu.dart';
import '../yardimcilar/bellek_fotograf_deposu.dart';
import '../yardimcilar/bellek_pigment_deposu.dart';
import '../yardimcilar/bellek_recete_deposu.dart';
import '../yardimcilar/sahte_fotograf_secici.dart';
import '../yardimcilar/test_uygulamasi.dart';

final tpr = ornekBazMalzeme(kod: 'TPR', ad: 'TPR');

class Depolar {
  Depolar({
    List<Pigment> pigmentListesi = const [],
    List<BazMalzeme> ekBazlar = const [],
  })  : pigmentler = BellekPigmentDeposu(pigmentListesi),
        bazlar = BellekBazMalzemeDeposu([tpr, ...ekBazlar]) {
    receteler = BellekReceteDeposu(pigmentler: pigmentler, bazlar: bazlar);
    fotograflar = BellekFotografDeposu(receteler: receteler);
  }

  final BellekPigmentDeposu pigmentler;
  final BellekBazMalzemeDeposu bazlar;
  late final BellekReceteDeposu receteler;
  late final BellekFotografDeposu fotograflar;
  final SahteFotografSecici secici = SahteFotografSecici(dosya: ornekDosya());

  Future<String> recete({
    String kod = 'R001',
    String renkAdi = 'Lacivert Mat',
    RenkAilesi renkAilesi = RenkAilesi.mavi,
    List<String> pigmentIdleri = const [],
    String? bazMalzemeId,

    /// Verilirse [pigmentIdleri] yerine: pigment kimliği → phr.
    Map<String, double>? kalemler,
  }) async {
    final d = await receteler.ekle(
      ReceteGirdisi(
        kod: kod,
        renkAdi: renkAdi,
        renkAilesi: renkAilesi,
        bazMalzemeId: bazMalzemeId ?? tpr.id,
        durum: ReceteDurumu.deneme,
        kalemler: kalemler != null
            ? [
                for (final MapEntry(key: p, value: phr) in kalemler.entries)
                  ReceteKalemGirdisi(pigmentId: p, oranPhr: phr),
              ]
            : [
                for (final p in pigmentIdleri)
                  ReceteKalemGirdisi(pigmentId: p, oranPhr: 1),
              ],
      ),
    );
    return d.recete.id;
  }

  /// Depoya doğrudan (sihirbazsız) fotoğraf ekler; dosya gerçek JPEG.
  Future<Fotograf> fotograf(
    String receteId, {
    Lab lab = const Lab(42.1, 3.2, -28),
    DuzeltmeBilgisi duzeltme = const Duzeltmesiz(),
    DateTime? cekim,
    bool anaYap = false,
  }) async {
    final (hazir, _) = await senkronHazirlayici(ornekFotograf());
    return fotograflar.ekle(
      FotografGirdisi(
        receteId: receteId,
        dosya: HazirFotograf(
          bayt: hazir.bayt,
          genislik: hazir.genislik,
          yukseklik: hazir.yukseklik,
          cekimTarihi: cekim ?? DateTime.utc(2026, 12, 1, 10),
          cekimTarihiExiften: true,
        ),
        bolge: const NumuneBolgesi(x: 0.4, y: 0.4, gen: 0.2, yuk: 0.25),
        duzeltme: duzeltme,
        hamOrtalama: const Srgb(0.2, 0.3, 0.6),
        fotoLab: lab,
        anaYap: anaYap,
      ),
    );
  }
}

Future<void> uygulamayiAc(WidgetTester tester, Depolar d) async {
  tester.view.physicalSize = const Size(400, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    testUygulamasi(
      pigmentDeposu: d.pigmentler,
      bazMalzemeDeposu: d.bazlar,
      receteDeposu: d.receteler,
      fotografDeposu: d.fotograflar,
      fotografSecici: d.secici,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> git(WidgetTester tester, String yol) async {
  final kap = ProviderScope.containerOf(
    tester.element(find.byType(MaterialApp)),
  );
  kap.read(yonlendiriciProvider).go(yol);
  await tester.pumpAndSettle();
}

Future<void> detayiAc(WidgetTester tester, Depolar d, String id) async {
  await uygulamayiAc(tester, d);
  await git(tester, Yollar.receteDetay(id));
}

Future<void> dokun(WidgetTester tester, Finder bulucu) async {
  await tester.ensureVisible(bulucu);
  await tester.pumpAndSettle();
  await tester.tap(bulucu);
  await tester.pumpAndSettle();
}

Future<void> metneDokun(WidgetTester tester, String metin) =>
    dokun(tester, find.text(metin));

/// Detaydaki "Fotoğraf ekle" → (alt sayfa varsa) "Galeriden seç".
Future<void> fotografSec(WidgetTester tester, Depolar d) async {
  await metneDokun(tester, Metinler.fotografEkle);
  if (d.secici.kaynakSecimiVar) {
    await tester.tap(find.text(Metinler.galeridenSec));
    await tester.pumpAndSettle();
  }
}

/// Sihirbazdaki fotoğrafın ekrandaki konumu: fotoğraf oranı (0–1) → nokta.
Offset fotoNoktasi(
  WidgetTester tester,
  double x,
  double y, {
  int genislik = 480,
  int yukseklik = 400,
}) {
  final alan = tester.getRect(find.byType(FotografGorunumu));
  final d = fotografDikdortgeni(alan.size, genislik, yukseklik);
  return alan.topLeft + Offset(d.left + x * d.width, d.top + y * d.height);
}

/// Fotoğraf alanının ekran okuyucu etiketi.
String alanEtiketi(WidgetTester tester) {
  final bulucu = find.bySemanticsLabel(
    RegExp(r'^(Numune bölgesi|Zemin noktası)'),
  );
  return tester.getSemantics(bulucu).label;
}

/// "Devam" / "Kaydet" butonu etkin mi?
bool butonEtkin(WidgetTester tester, String metin) => tester
    .widget<FilledButton>(find.widgetWithText(FilledButton, metin))
    .enabled;

Uint8List gecersizBayt() => Uint8List.fromList([0xFF, 0xD8, 0xFF, 1, 2, 3]);

/// Depodaki fotoğraflar (akışsız okuma).
Future<List<Fotograf>> fotograflariOku(
  WidgetTester tester,
  Depolar d,
  String receteId,
) async =>
    d.fotograflar.receteFotograflari(receteId);
