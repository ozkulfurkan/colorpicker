// Hazır (kaydedilmiş) fotoğrafın pikselleri ve bölge/referans örneklemesi
// (TASARIM 10.4, 10.5). Ortalama ve uyarılar renk modülündedir
// (`bolgeyiAnalizEt`).
//
// Ölçüm, kaydedilen JPEG'in çözülmüş piksellerinden yapılır: fotoğraf
// detayında görünen ve ileride yeniden ölçülecek görüntüyle aynı.

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute;
import 'package:image/image.dart' as img;

import 'package:renk_recetesi/core/foto/fotograf_hazirlama.dart';
import 'package:renk_recetesi/core/foto/numune_bolgesi.dart';
import 'package:renk_recetesi/core/renk/renk.dart';

/// 8 bit RGB pikseller (satır satır, piksel başına 3 bayt).
final class FotografPikselleri {
  FotografPikselleri({
    required this.genislik,
    required this.yukseklik,
    required this.rgb,
  }) {
    if (genislik <= 0 || yukseklik <= 0) {
      throw ArgumentError('Boyut sıfırdan büyük olmalı');
    }
    if (rgb.length != genislik * yukseklik * 3) {
      throw ArgumentError.value(rgb.length, 'rgb', 'genislik × yukseklik × 3');
    }
  }

  /// Hazır (kaydedilmiş) fotoğrafın JPEG baytlarını çözer. Yalnız JPEG
  /// kabul edilir ve en çok 1600 × 1600 piksel (G-403: biçim tahmini yok,
  /// geniş çözücü yüzeyi ve büyük bellek yok). Çözülemezse
  /// [FotografIslemeHatasi] ([FotografHatasi.acilamadi]).
  factory FotografPikselleri.coz(Uint8List bayt) {
    img.Image? goruntu;
    try {
      goruntu = img.JpegDecoder(
        maxPixels:
            FotografSinirlari.uzunKenarEnCok * FotografSinirlari.uzunKenarEnCok,
      ).decode(bayt);
    } catch (_) {
      goruntu = null;
    }
    if (goruntu == null) {
      throw const FotografIslemeHatasi(FotografHatasi.acilamadi);
    }
    if (goruntu.format != img.Format.uint8 ||
        goruntu.numChannels != 3 ||
        goruntu.hasPalette) {
      goruntu = goruntu.convert(format: img.Format.uint8, numChannels: 3);
    }
    return FotografPikselleri(
      genislik: goruntu.width,
      yukseklik: goruntu.height,
      rgb: Uint8List.fromList(goruntu.toUint8List()),
    );
  }

  final int genislik;
  final int yukseklik;
  final Uint8List rgb;

  int get kisaKenar => math.min(genislik, yukseklik);

  /// Numune bölgesindeki piksellerin analizi (ortalama, doygunluk,
  /// karışıklık). Kutu piksel sınırlarına genişletilir (en az 1 piksel).
  BolgeSonucu bolgeyiOrnekle(NumuneBolgesi bolge) {
    if (!bolge.gecerliMi) {
      throw ArgumentError.value(bolge, 'bolge', 'geçersiz bölge');
    }
    // Kayan nokta hatası (ör. 0,6 × 100 = 60,000…01) bir piksel eklemesin.
    const e = 1e-9;
    final x0 = (bolge.x * genislik + e).floor().clamp(0, genislik - 1);
    final y0 = (bolge.y * yukseklik + e).floor().clamp(0, yukseklik - 1);
    final x1 = math.max(x0 + 1,
        ((bolge.x + bolge.gen) * genislik - e).ceil().clamp(0, genislik));
    final y1 = math.max(y0 + 1,
        ((bolge.y + bolge.yuk) * yukseklik - e).ceil().clamp(0, yukseklik));
    final w = x1 - x0;
    final bayt = Uint8List(w * (y1 - y0) * 3);
    var j = 0;
    for (var y = y0; y < y1; y++) {
      final bas = (y * genislik + x0) * 3;
      bayt.setRange(j, j + w * 3, rgb, bas);
      j += w * 3;
    }
    return bolgeyiAnalizEt(bayt, kanalSayisi: 3);
  }

  /// İki kareli referans kartı noktası örneği: merkezi ([x], [y]) (0–1)
  /// olan, çapı kısa kenarın %3'ü olan dairedeki pikseller.
  BolgeSonucu referansOrnegi({required double x, required double y}) =>
      daireOrnegi(x: x, y: y, capOrani: referansDaireCapOrani);

  /// Zemin (tek referans) örneği: merkezi ([x], [y]) olan, çapı kısa
  /// kenarın %6'sı olan dairedeki pikseller (TASARIM 10.5).
  BolgeSonucu zeminOrnegi({required double x, required double y}) =>
      daireOrnegi(x: x, y: y, capOrani: zeminDaireCapOrani);

  /// Merkezi ([x], [y]) (0–1) olan, çapı kısa kenarın [capOrani] kadarı
  /// olan dairedeki pikseller. Merkez pikseli her zaman dahildir; fotoğraf
  /// dışına taşan kısım atılır.
  BolgeSonucu daireOrnegi({
    required double x,
    required double y,
    required double capOrani,
  }) {
    if (!oranMi(x) || !oranMi(y)) {
      throw ArgumentError('Nokta 0–1 arasında olmalı');
    }
    final r = kisaKenar * capOrani / 2;
    final mx = x * genislik;
    final my = y * yukseklik;
    final x0 = math.max(0, (mx - r).floor());
    final x1 = math.min(genislik - 1, (mx + r).ceil());
    final y0 = math.max(0, (my - r).floor());
    final y1 = math.min(yukseklik - 1, (my + r).ceil());
    final secilen = BytesBuilder(copy: false);
    final r2 = r * r;
    for (var py = y0; py <= y1; py++) {
      final dy = py + 0.5 - my;
      for (var px = x0; px <= x1; px++) {
        final dx = px + 0.5 - mx;
        if (dx * dx + dy * dy <= r2) {
          final i = (py * genislik + px) * 3;
          secilen.add(rgb.sublist(i, i + 3));
        }
      }
    }
    if (secilen.isEmpty) {
      final px = mx.floor().clamp(0, genislik - 1);
      final py = my.floor().clamp(0, yukseklik - 1);
      final i = (py * genislik + px) * 3;
      secilen.add(rgb.sublist(i, i + 3));
    }
    return bolgeyiAnalizEt(secilen.takeBytes(), kanalSayisi: 3);
  }
}

/// [FotografPikselleri.coz]'u ayrı isolate'te çalıştırır (web'de aynı iş
/// parçacığında).
Future<FotografPikselleri> fotografPikselleriniCoz(Uint8List bayt) async {
  final sonuc = await compute(_isolateCoz, bayt);
  if (sonuc == null) {
    throw const FotografIslemeHatasi(FotografHatasi.acilamadi);
  }
  return sonuc;
}

FotografPikselleri? _isolateCoz(Uint8List bayt) {
  try {
    return FotografPikselleri.coz(bayt);
  } catch (_) {
    return null;
  }
}
