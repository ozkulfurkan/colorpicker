// Renk profili tanıma ve Display P3 → sRGB dönüşümü birim testleri
// (YOL_HARITASI K3). ICC profilleri test kodunda üretilir.

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'package:renk_recetesi/core/foto/renk_profili.dart';

import '../../yardimcilar/icc_profili.dart';

void main() {
  group('ICC tanıma', () {
    test('Display P3 (v2 desc, para eğrisi) tanınır, adı okunur', () {
      final p = iccProfiliTani(
          iccProfiliUret(birinciller: p3Birincilleri, aciklama: 'Display P3'));
      expect(p, const RenkProfili(RenkProfiliTuru.displayP3, 'Display P3'));
      expect(p.donusturulemedi, isFalse);
    });

    test(
        'Display P3 açıklamadan bağımsız, birincillerden tanınır (v4 mluc, '
        'tablo eğrisi)', () {
      final p = iccProfiliTani(iccProfiliUret(
          birinciller: p3Birincilleri,
          aciklama: 'Kamera profili',
          mluc: true,
          egri: TestEgrisi.srgbTablo));
      expect(p.tur, RenkProfiliTuru.displayP3);
      expect(p.ad, 'Kamera profili');
    });

    test('sRGB tanınır', () {
      final p = iccProfiliTani(iccProfiliUret(
          birinciller: srgbBirincilleri, aciklama: 'sRGB IEC61966-2.1'));
      expect(p.tur, RenkProfiliTuru.srgb);
    });

    test('Adobe RGB bilinmeyen, adı korunur', () {
      final p = iccProfiliTani(iccProfiliUret(
          birinciller: adobeRgbBirincilleri,
          aciklama: 'Adobe RGB (1998)',
          egri: TestEgrisi.gamma22));
      expect(
          p, const RenkProfili(RenkProfiliTuru.bilinmeyen, 'Adobe RGB (1998)'));
      expect(p.donusturulemedi, isTrue);
    });

    test('P3 birincilleri ama gamma 2,2 eğrisi bilinmeyen', () {
      final p = iccProfiliTani(iccProfiliUret(
          birinciller: p3Birincilleri, egri: TestEgrisi.gamma22));
      expect(p.tur, RenkProfiliTuru.bilinmeyen);
    });

    test('bozuk, kesik ya da boş profil istisna atmaz, bilinmeyen döner', () {
      final tam = iccProfiliUret(birinciller: p3Birincilleri);
      for (final b in [
        Uint8List(0),
        Uint8List(200),
        tam.sublist(0, 140),
        tam.sublist(0, tam.length - 20),
        Uint8List.fromList(List.filled(600, 0xFF)),
      ]) {
        expect(iccProfiliTani(b).tur, RenkProfiliTuru.bilinmeyen);
      }
    });

    test('açıklamadaki denetim karakterleri temizlenir, 64 karaktere kısalır',
        () {
      final p = iccProfiliTani(iccProfiliUret(
          birinciller: srgbBirincilleri, aciklama: 'a\u0007b${'x' * 100}'));
      expect(p.ad, 'ab${'x' * 62}');
    });
  });

  group('görüntüden profil', () {
    img.Image goruntu() => img.Image(width: 4, height: 4);

    test('ICC yok, EXIF yok: profil yok', () {
      expect(renkProfiliBul(goruntu()), RenkProfili.yok);
    });

    test('EXIF ColorSpace 1 sRGB, 0xFFFF bilinmeyen', () {
      final s = goruntu()..exif.exifIfd[0xA001] = img.IfdValueShort(1);
      expect(renkProfiliBul(s).tur, RenkProfiliTuru.srgb);
      final u = goruntu()..exif.exifIfd[0xA001] = img.IfdValueShort(0xFFFF);
      expect(renkProfiliBul(u).tur, RenkProfiliTuru.bilinmeyen);
    });

    test('ICC, EXIF ColorSpace\'ten önce gelir', () {
      final g = goruntu()
        ..exif.exifIfd[0xA001] = img.IfdValueShort(0xFFFF)
        ..iccProfile = img.IccProfile(
            'ICC_PROFILE',
            img.IccProfileCompression.none,
            iccProfiliUret(birinciller: p3Birincilleri));
      expect(renkProfiliBul(g).tur, RenkProfiliTuru.displayP3);
    });
  });

  group('P3 → sRGB pikseller', () {
    List<int> cevir(List<int> rgb) {
      final b = Uint8List.fromList(rgb);
      p3tenSrgbyeCevir(b);
      return b;
    }

    test('saf P3 kırmızı, yeşil, mavi sRGB sınırına kırpılır', () {
      expect(cevir([255, 0, 0, 0, 255, 0, 0, 0, 255]),
          [255, 0, 0, 0, 255, 0, 0, 0, 255]);
    });

    test('griler (siyah ve beyaz dahil) değişmez', () {
      for (var v = 0; v < 256; v++) {
        expect(cevir([v, v, v]), [v, v, v], reason: 'gri $v');
      }
    });

    test('gamut içi renkler bağımsız hesapla eşleşir', () {
      // Python ile ayrı hesap (IEC 61966-2-1 eğrisi, aynı matris).
      expect(cevir([180, 60, 60]), [196, 47, 54]);
      expect(cevir([60, 160, 90]), [0, 163, 82]);
    });
  });
}
