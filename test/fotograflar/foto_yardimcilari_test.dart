// Fotoğraf ekranlarının saf yardımcıları (TASARIM 10.6, 10.10, 10.11):
// Foto L*a*b* biçimi, ekran okuyucu metni, düzeltme etiketi, JPEG boyutu,
// zemin örneği (%6 daire) ve fotoğraf dikdörtgeni.

import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'package:renk_recetesi/core/foto/fotograf_pikselleri.dart';
import 'package:renk_recetesi/core/foto/jpeg_boyutu.dart';
import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_alani.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_saglayicilari.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf.dart';

void main() {
  test('labSayiYaz: 1 ondalık, virgül, eksi U+2212; −0,0 yazılmaz', () {
    expect(labSayiYaz(42.06), '42,1');
    expect(labSayiYaz(3.2), '3,2');
    expect(labSayiYaz(-28), '−28,0');
    expect(labSayiYaz(-0.04), '0,0');
    expect(labSayiYaz(0), '0,0');
  });

  test('fotoLabYaz ve ekran okuyucu etiketi ("eksi")', () {
    const lab = Lab(42.1, 3.2, -28);
    expect(fotoLabYaz(lab), 'L* 42,1 · a* 3,2 · b* −28,0');
    expect(
      fotoLabEtiketiYaz(lab),
      'Foto L*a*b* yaklaşık: L yıldız 42,1; a yıldız 3,2; '
      'b yıldız eksi 28,0',
    );
  });

  test('labRengi: L*a*b* → sRGB, gamut dışı kırpılır', () {
    expect(labRengi(const Lab(100, 0, 0)), const Color(0xFFFFFFFF));
    expect(labRengi(const Lab(0, 0, 0)), const Color(0xFF000000));
    // Çok doygun değer: kanallar 0–255 içinde kalır, hata yok.
    final c = labRengi(const Lab(50, 127, -128));
    expect(c.a, 1.0);
  });

  test('düzeltme etiketleri (TASARIM 10.6)', () {
    const nokta = ReferansNoktasi(x: 0.1, y: 0.1, rgb: Srgb(0.9, 0.9, 0.9));
    expect(duzeltmeEtiketi(const Duzeltmesiz()), Metinler.duzeltmesiz);
    expect(
      duzeltmeEtiketi(
          const ZeminDuzeltmesi(tur: ZeminTuru.beyaz, zemin: nokta)),
      Metinler.beyazZemineGoreDuzeltildi,
    );
    expect(
      duzeltmeEtiketi(const ZeminDuzeltmesi(tur: ZeminTuru.gri, zemin: nokta)),
      Metinler.griZemineGoreDuzeltildi,
    );
    expect(
      duzeltmeEtiketi(const ReferansliDuzeltme(beyaz: nokta, gri: nokta)),
      Metinler.referansKartiylaDuzeltildi,
    );
  });

  test('jpegBoyutu: başlıktan genişlik/yükseklik; JPEG değilse null', () {
    final jpeg = Uint8List.fromList(
      img.encodeJpg(img.Image(width: 321, height: 123)),
    );
    expect(jpegBoyutu(jpeg), (321, 123));
    final png = Uint8List.fromList(
      img.encodePng(img.Image(width: 10, height: 10)),
    );
    expect(jpegBoyutu(png), isNull);
    expect(jpegBoyutu(Uint8List.fromList([0xFF, 0xD8, 0xFF])), isNull);
    expect(jpegBoyutu(Uint8List(0)), isNull);
  });

  test('zeminOrnegi: çapı kısa kenarın %6sı olan daire', () {
    // 100 × 100: çap 6 px; merkezdeki 6 px'lik kare kırmızı, çevresi mavi.
    final g = img.Image(width: 100, height: 100);
    img.fill(g, color: img.ColorRgb8(0, 0, 255));
    img.fillRect(g,
        x1: 47, y1: 47, x2: 52, y2: 52, color: img.ColorRgb8(255, 0, 0));
    final p = FotografPikselleri(
      genislik: 100,
      yukseklik: 100,
      rgb: Uint8List.fromList(g.toUint8List()),
    );
    final zemin = p.zeminOrnegi(x: 0.5, y: 0.5);
    expect(zemin.ortalama.r, closeTo(1, 1e-9));
    expect(zemin.ortalama.b, closeTo(0, 1e-9));
    // %3'lük referans dairesi daha az piksel alır.
    expect(p.referansOrnegi(x: 0.5, y: 0.5).pikselSayisi,
        lessThan(zemin.pikselSayisi));
  });

  test('fotografDikdortgeni: contain, ortalı', () {
    expect(
      fotografDikdortgeni(const Size(400, 400), 800, 400),
      const Rect.fromLTWH(0, 100, 400, 200),
    );
    expect(
      fotografDikdortgeni(const Size(400, 200), 100, 100),
      const Rect.fromLTWH(100, 0, 200, 200),
    );
    expect(fotografDikdortgeni(Size.zero, 1, 1), Rect.zero);
  });

  group('JPEG/PNG başlık denetimleri (G-401, G-402)', () {
    final temiz = img.encodeJpg(img.Image(width: 20, height: 10));
    Uint8List ekle(List<int> segment) => Uint8List.fromList(
        [...temiz.sublist(0, 2), ...segment, ...temiz.sublist(2)]);

    test('jpegTemizMi: üretilen JPEG temiz, boyut eşleşmeli', () {
      expect(jpegTemizMi(temiz, genislik: 20, yukseklik: 10), isTrue);
      expect(jpegTemizMi(temiz, genislik: 10, yukseklik: 20), isFalse);
    });

    test('jpegTemizMi: APP1, COM, kesik dosya ve sondaki ek veri reddedilir',
        () {
      expect(
          jpegTemizMi(ekle([0xFF, 0xE1, 0, 6, 0x45, 0x78, 0x69, 0x66]),
              genislik: 20, yukseklik: 10),
          isFalse);
      expect(
          jpegTemizMi(ekle([0xFF, 0xFE, 0, 4, 0x61, 0x62]),
              genislik: 20, yukseklik: 10),
          isFalse);
      expect(
          jpegTemizMi(Uint8List.fromList(temiz.sublist(0, temiz.length - 10)),
              genislik: 20, yukseklik: 10),
          isFalse);
      expect(
          jpegTemizMi(Uint8List.fromList([...temiz, 1, 2, 3]),
              genislik: 20, yukseklik: 10),
          isFalse);
      expect(
          jpegTemizMi(Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3]),
              genislik: 20, yukseklik: 10),
          isFalse);
    });

    test('jpegBasligiOku: taban ve ilerlemeli SOF ayırt edilir', () {
      final b = jpegBasligiOku(temiz)!;
      expect((b.genislik, b.yukseklik), (20, 10));
      expect(jpegIlerlemeliMi(b.sof), isFalse);
      expect(jpegIlerlemeliMi(0xC2), isTrue);
    });

    test('pngBasligiOku: IHDR boyut, bit ve renk türü', () {
      final png =
          img.encodePng(img.Image(width: 30, height: 7, numChannels: 4));
      final b = pngBasligiOku(png)!;
      expect((b.genislik, b.yukseklik, b.bit, b.renkTuru), (30, 7, 8, 6));
      expect(pngKanalSayisi(b.renkTuru), 4);
      expect(pngBasligiOku(Uint8List(10)), isNull);
    });
  });
}
