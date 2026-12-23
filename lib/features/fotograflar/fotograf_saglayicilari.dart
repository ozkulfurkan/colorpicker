import 'dart:typed_data';
import 'dart:ui' show Color;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/core/bulut/supabase_istemcisi.dart';
import 'package:renk_recetesi/core/foto/fotograf_hazirlama.dart';
import 'package:renk_recetesi/core/foto/fotograf_pikselleri.dart';
import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf_deposu_provider.dart';

/// Reçetenin arşivlenmemiş fotoğrafları (ana ilk).
final receteFotograflariProvider =
    StreamProvider.autoDispose.family<List<Fotograf>, String>(
  (ref, receteId) =>
      ref.watch(fotografDeposuProvider).receteFotograflariniIzle(receteId),
);

/// Tek fotoğraf (arşivli de olabilir); yoksa `null`.
final fotografIzleProvider =
    StreamProvider.autoDispose.family<Fotograf?, String>(
  (ref, id) => ref.watch(fotografDeposuProvider).tekIzle(id),
);

/// Fotoğrafın JPEG baytları; yoksa `null`.
final fotografBaytProvider =
    FutureProvider.autoDispose.family<Uint8List?, String>(
  (ref, id) => ref.watch(fotografDeposuProvider).baytGetir(id),
);

/// Reçete kimliği → ana fotoğrafın Foto L\*a\*b\* değeri (liste renkleri).
final anaFotoLablariProvider = StreamProvider.autoDispose<Map<String, Lab>>(
  (ref) => ref.watch(fotografDeposuProvider).anaFotoLablariniIzle(),
);

/// Seçilmiş ve hazırlanmış, henüz kaydedilmemiş fotoğraf. Yalnız bellekte
/// taşınır (TASARIM 10: sihirbaz adresi doğrudan açılırsa fotoğraf yoktur).
final class BekleyenFotograf {
  const BekleyenFotograf({
    required this.receteId,
    required this.hazir,
    required this.pikseller,
  });

  final String receteId;

  /// Kaydedilecek EXIF'siz JPEG.
  final HazirFotograf hazir;

  /// [hazir]'ın çözülmüş pikselleri (ölçüm bunlardan yapılır).
  final FotografPikselleri pikseller;
}

final bekleyenFotografProvider =
    NotifierProvider<BekleyenFotografDenetcisi, BekleyenFotograf?>(
  BekleyenFotografDenetcisi.new,
);

class BekleyenFotografDenetcisi extends Notifier<BekleyenFotograf?> {
  @override
  BekleyenFotograf? build() {
    ref.watch(oturumKullanicisiProvider); // çıkışta sıfırlanır
    return null;
  }

  void koy(BekleyenFotograf fotograf) => state = fotograf;

  void temizle() => state = null;
}

/// Foto L\*a\*b\* sayısı: 1 ondalık, virgül, eksi için "−" (U+2212).
String labSayiYaz(double v) {
  final yuvarlak = (v * 10).round() / 10;
  final metin = yuvarlak.abs().toStringAsFixed(1).replaceAll('.', ',');
  return yuvarlak < 0 ? '−$metin' : metin;
}

/// "L* 42,1 · a* 3,2 · b* −28,0".
String fotoLabYaz(Lab lab) => Metinler.fotoLabDeger(
      labSayiYaz(lab.l),
      labSayiYaz(lab.a),
      labSayiYaz(lab.b),
    );

/// Ekran okuyucu etiketi ("eksi" okunur).
String fotoLabEtiketiYaz(Lab lab) => Metinler.fotoLabEtiketi(
      labSayiYaz(lab.l),
      labSayiYaz(lab.a),
      labSayiYaz(lab.b),
    );

/// Foto L\*a\*b\* → ekranda gösterilecek renk (D65 sRGB; gamut dışı 0–255'e
/// kırpılır).
Color labRengi(Lab lab) => srgbRengi(lab.srgb);

/// sRGB (0–1) → ekran rengi (0–255'e kırpılır).
Color srgbRengi(Srgb renk) {
  final (r, g, b) = renk.sekizBit;
  return Color.fromARGB(255, r, g, b);
}

/// Düzeltme etiketi (TASARIM 10.6).
String duzeltmeEtiketi(DuzeltmeBilgisi d) => switch (d) {
      Duzeltmesiz() => Metinler.duzeltmesiz,
      ZeminDuzeltmesi(tur: ZeminTuru.beyaz) =>
        Metinler.beyazZemineGoreDuzeltildi,
      ZeminDuzeltmesi(tur: ZeminTuru.gri) => Metinler.griZemineGoreDuzeltildi,
      ReferansliDuzeltme() => Metinler.referansKartiylaDuzeltildi,
      DuzeltmeOkunamadi() => Metinler.duzeltmeOkunamadi,
    };

/// GG.AA.YYYY (yerel saat).
String gunYaz(DateTime t) {
  final y = t.toLocal();
  String iki(int s) => s.toString().padLeft(2, '0');
  return '${iki(y.day)}.${iki(y.month)}.${y.year}';
}

/// Seçilen dosyayı kaydetmeye hazırlar ve ölçüm için çözer. Ağır iş UI iş
/// parçacığı dışında yapılır (`compute`; web'de aynı iş parçacığında).
/// Hata [FotografIslemeHatasi]. Testlerde senkron sürümle değiştirilir.
typedef FotografHazirlayici = Future<(HazirFotograf, FotografPikselleri)>
    Function(Uint8List girdi);

final fotografHazirlayiciProvider = Provider<FotografHazirlayici>(
  (ref) => (girdi) async {
    final hazir = await fotografiHazirlaArkaPlanda(girdi);
    final pikseller = await fotografPikselleriniCoz(hazir.bayt);
    return (hazir, pikseller);
  },
);
