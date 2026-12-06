// Bölge ve referans örneklemesi (TASARIM 10.4, 10.5) ve kutu geometrisi.

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'package:renk_recetesi/core/foto/fotograf_hazirlama.dart';
import 'package:renk_recetesi/core/foto/fotograf_pikselleri.dart';
import 'package:renk_recetesi/core/foto/numune_bolgesi.dart';
import 'package:renk_recetesi/core/renk/renk.dart';

/// [w]×[h] düz renkli pikseller; [boya] ile tek tek değiştirilebilir.
FotografPikselleri _pikseller(
  int w,
  int h, {
  List<int> zemin = const [128, 128, 128],
  List<int>? Function(int x, int y)? boya,
}) {
  final rgb = Uint8List(w * h * 3);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final renk = boya?.call(x, y) ?? zemin;
      rgb.setAll((y * w + x) * 3, renk);
    }
  }
  return FotografPikselleri(genislik: w, yukseklik: h, rgb: rgb);
}

void main() {
  group('NumuneBolgesi', () {
    test('kare kutu: kenar kısa kenarın %8 / %15 / %25\'i, piksel karesi', () {
      for (final (boyut, oran) in [
        (KutuBoyutu.kucuk, 0.08),
        (KutuBoyutu.orta, 0.15),
        (KutuBoyutu.buyuk, 0.25),
      ]) {
        final b = NumuneBolgesi.kare(
          merkezX: 0.5,
          merkezY: 0.5,
          boyut: boyut,
          genislik: 1600,
          yukseklik: 1200,
        );
        expect(b.gen * 1600, closeTo(1200 * oran, 1e-9));
        expect(b.yuk * 1200, closeTo(1200 * oran, 1e-9));
        expect(b.merkezX, closeTo(0.5, 1e-12));
        expect(b.merkezY, closeTo(0.5, 1e-12));
        expect(b.gecerliMi, isTrue);
      }
    });

    test('kutu fotoğraf dışına taşmaz (kenara yapışır)', () {
      final b = NumuneBolgesi.kare(
        merkezX: 0.99,
        merkezY: 0,
        boyut: KutuBoyutu.buyuk,
        genislik: 1000,
        yukseklik: 800,
      );
      expect(b.x + b.gen, closeTo(1, 1e-12));
      expect(b.y, 0);
      expect(b.gecerliMi, isTrue);
    });

    test('geçerlilik: taşma, sıfır boyut, NaN reddedilir', () {
      expect(const NumuneBolgesi(x: 0.9, y: 0, gen: 0.2, yuk: 0.1).gecerliMi,
          isFalse);
      expect(
          const NumuneBolgesi(x: 0, y: 0, gen: 0, yuk: 0.1).gecerliMi, isFalse);
      expect(
          const NumuneBolgesi(x: double.nan, y: 0, gen: 0.1, yuk: 0.1)
              .gecerliMi,
          isFalse);
      expect(const NumuneBolgesi(x: 0, y: 0, gen: 1, yuk: 1).gecerliMi, isTrue);
    });
  });

  group('bölge örneklemesi', () {
    test('kutunun içindeki pikseller ortalanır, dışarıdakiler katılmaz', () {
      // 100×100; (20..39, 40..59) kırmızı, gerisi mavi.
      final p = _pikseller(100, 100,
          zemin: const [0, 0, 255],
          boya: (x, y) => x >= 20 && x < 40 && y >= 40 && y < 60
              ? const [255, 0, 0]
              : null);
      final s = p.bolgeyiOrnekle(
          const NumuneBolgesi(x: 0.2, y: 0.4, gen: 0.2, yuk: 0.2));
      expect(s.pikselSayisi, 400);
      expect(s.ortalama.sekizBit, (255, 0, 0));
      expect(s.uyari, BolgeUyarisi.cokParlak);
    });

    test('düz gri bölge uyarısız; ortalama renk modülüyle aynı', () {
      final p = _pikseller(50, 40, zemin: const [120, 130, 140]);
      final s =
          p.bolgeyiOrnekle(const NumuneBolgesi(x: 0, y: 0, gen: 1, yuk: 1));
      expect(s.pikselSayisi, 2000);
      expect(s.ortalama.sekizBit, (120, 130, 140));
      expect(s.uyari, isNull);
    });

    test('iki renkli bölge "karışık" uyarısı verir', () {
      final p = _pikseller(40, 40,
          boya: (x, y) => x < 20 ? const [200, 40, 40] : const [40, 40, 200]);
      final s =
          p.bolgeyiOrnekle(const NumuneBolgesi(x: 0, y: 0, gen: 1, yuk: 1));
      expect(s.uyari, BolgeUyarisi.karisik);
    });

    test('çok küçük kutu en az 1 piksel örnekler', () {
      final p = _pikseller(10, 10,
          boya: (x, y) => x == 3 && y == 7 ? const [10, 20, 30] : null);
      final s = p.bolgeyiOrnekle(
          const NumuneBolgesi(x: 0.31, y: 0.71, gen: 1e-6, yuk: 1e-6));
      expect(s.pikselSayisi, 1);
      expect(s.ortalama.sekizBit, (10, 20, 30));
    });

    test('geçersiz bölge ArgumentError', () {
      final p = _pikseller(10, 10);
      expect(
        () => p.bolgeyiOrnekle(
            const NumuneBolgesi(x: 0.95, y: 0, gen: 0.2, yuk: 0.2)),
        throwsArgumentError,
      );
    });
  });

  group('referans örneği (daire, çap kısa kenarın %3\'ü)', () {
    test('daire içindeki pikseller alınır, yakın komşu renk karışmaz', () {
      // 1000×800: kısa kenar 800 → çap 24 px, yarıçap 12. Merkez (500, 400).
      // 13 px uzaktaki halka siyah; dairede yalnız beyaz kalmalı.
      final p = _pikseller(1000, 800, zemin: const [0, 0, 0], boya: (x, y) {
        final dx = x + 0.5 - 500, dy = y + 0.5 - 400;
        return dx * dx + dy * dy <= 12.0 * 12.0 ? const [240, 240, 240] : null;
      });
      final s = p.referansOrnegi(x: 0.5, y: 0.5);
      expect(s.ortalama.sekizBit, (240, 240, 240));
      // π·12² ≈ 452 piksel.
      expect(s.pikselSayisi, inInclusiveRange(430, 470));
    });

    test('kenardaki nokta: fotoğraf dışı atılır', () {
      final p = _pikseller(1000, 800, zemin: const [90, 100, 110]);
      final s = p.referansOrnegi(x: 0, y: 0);
      expect(s.pikselSayisi, inInclusiveRange(100, 130));
      expect(s.ortalama.sekizBit, (90, 100, 110));
      final kose = p.referansOrnegi(x: 1, y: 1);
      expect(kose.pikselSayisi, greaterThan(0));
    });

    test('küçük fotoğrafta da en az 1 piksel', () {
      final p = _pikseller(20, 20,
          boya: (x, y) => x == 10 && y == 10 ? const [1, 2, 3] : null);
      final s = p.referansOrnegi(x: 0.52, y: 0.52);
      expect(s.pikselSayisi, 1);
      expect(s.ortalama.sekizBit, (1, 2, 3));
    });

    test('nokta 0–1 dışındaysa ArgumentError', () {
      final p = _pikseller(20, 20);
      expect(() => p.referansOrnegi(x: 1.1, y: 0.5), throwsArgumentError);
    });

    test('beyaz/gri örneklerinden düzeltme kurulur (renk modülüyle uçtan uca)',
        () {
      // Sol üstte beyazımsı, sağ üstte gri kare; ortada numune.
      final p = _pikseller(1000, 800, zemin: const [60, 90, 150], boya: (x, y) {
        if (y < 200 && x < 200) return const [230, 228, 220];
        if (y < 200 && x > 800) return const [120, 118, 112];
        return null;
      });
      final beyaz = p.referansOrnegi(x: 0.1, y: 0.125);
      final gri = p.referansOrnegi(x: 0.9, y: 0.125);
      final sonuc = ReferansDuzeltmesi.kur(
        beyaz: beyaz.ortalama,
        gri: gri.ortalama,
        beyazDoymusOran: beyaz.doymusOran,
      );
      expect(sonuc, isA<ReferansGecerli>());
      final duzeltme = (sonuc as ReferansGecerli).duzeltme;
      // Düzeltilmiş beyaz hedef beyaza (L* 95, nötr) gider.
      final b = fotoLab(beyaz.ortalama, duzeltme: duzeltme);
      expect(b.l, closeTo(95, 0.5));
      expect(b.a.abs(), lessThan(0.5));
      expect(b.b.abs(), lessThan(0.5));
    });
  });

  group('JPEG\'den piksel çözme', () {
    test('hazır fotoğrafın pikselleri çözülür ve bölge ölçülür', () async {
      final g = img.Image(width: 800, height: 600);
      img.fill(g, color: img.ColorRgb8(70, 120, 200));
      final hazir =
          fotografiHazirla(img.encodeJpg(g), simdi: DateTime.utc(2026, 12, 6));
      final p = await fotografPikselleriniCoz(hazir.bayt);
      expect((p.genislik, p.yukseklik), (800, 600));
      final s = p.bolgeyiOrnekle(NumuneBolgesi.kare(
        merkezX: 0.5,
        merkezY: 0.5,
        boyut: KutuBoyutu.orta,
        genislik: p.genislik,
        yukseklik: p.yukseklik,
      ));
      final (r, gg, b) = s.ortalama.sekizBit;
      expect((r - 70).abs(), lessThanOrEqualTo(3));
      expect((gg - 120).abs(), lessThanOrEqualTo(3));
      expect((b - 200).abs(), lessThanOrEqualTo(3));
    });

    test('bozuk bayt "açılamadı"', () async {
      await expectLater(
        fotografPikselleriniCoz(Uint8List.fromList([1, 2, 3])),
        throwsA(isA<FotografIslemeHatasi>()
            .having((h) => h.tur, 'tur', FotografHatasi.acilamadi)),
      );
      expect(() => FotografPikselleri.coz(Uint8List(0)),
          throwsA(isA<FotografIslemeHatasi>()));
    });

    test('boyut ve bayt uzunluğu uyuşmazsa ArgumentError', () {
      expect(
        () => FotografPikselleri(genislik: 2, yukseklik: 2, rgb: Uint8List(5)),
        throwsArgumentError,
      );
    });
  });
}
