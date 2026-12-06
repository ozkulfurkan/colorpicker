// Fotoğraf hazırlama testleri (B13, KARARLAR K3, TASARIM 10.9). Test
// görüntüleri `package:image` ile üretilir.

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'package:renk_recetesi/core/foto/fotograf_hazirlama.dart';
import 'package:renk_recetesi/core/foto/renk_profili.dart';
import 'package:renk_recetesi/core/l10n/metinler.dart';

import '../../yardimcilar/icc_profili.dart';

final DateTime _simdi = DateTime.utc(2026, 12, 6, 9);

/// Sol yarısı kırmızı, sağ yarısı mavi görüntü.
img.Image _ikiRenk(int w, int h) {
  final g = img.Image(width: w, height: h);
  img.fillRect(g,
      x1: 0,
      y1: 0,
      x2: w ~/ 2 - 1,
      y2: h - 1,
      color: img.ColorRgb8(220, 20, 20));
  img.fillRect(g,
      x1: w ~/ 2,
      y1: 0,
      x2: w - 1,
      y2: h - 1,
      color: img.ColorRgb8(20, 20, 220));
  return g;
}

Uint8List _jpeg(img.Image g) => img.encodeJpg(g, quality: 90);

Matcher _hata(FotografHatasi tur) => throwsA(
      isA<FotografIslemeHatasi>().having((h) => h.tur, 'tur', tur),
    );

HazirFotograf _hazirla(Uint8List b) => fotografiHazirla(b, simdi: _simdi);

/// Baytlarda EXIF APP1 bölümü ("Exif\0\0") var mı?
bool _exifBolumuVar(Uint8List b) {
  const imza = [0x45, 0x78, 0x69, 0x66, 0x00, 0x00];
  for (var i = 0; i + imza.length <= b.length; i++) {
    var esit = true;
    for (var j = 0; j < imza.length; j++) {
      if (b[i + j] != imza[j]) {
        esit = false;
        break;
      }
    }
    if (esit) return true;
  }
  return false;
}

/// [imza] baytlarda geçiyor mu?
bool _baytlardaVar(Uint8List b, List<int> imza) {
  for (var i = 0; i + imza.length <= b.length; i++) {
    var esit = true;
    for (var j = 0; j < imza.length; j++) {
      if (b[i + j] != imza[j]) {
        esit = false;
        break;
      }
    }
    if (esit) return true;
  }
  return false;
}

img.Color _piksel(HazirFotograf h, double fx, double fy) {
  final g = img.decodeJpg(h.bayt)!;
  return g.getPixel((fx * g.width).floor(), (fy * g.height).floor());
}

void main() {
  test('küçük JPEG küçültülmez; çıktı JPEG, meta verisiz, kalite ~85', () {
    final h = _hazirla(_jpeg(_ikiRenk(800, 600)));
    expect(h.genislik, 800);
    expect(h.yukseklik, 600);
    expect(h.mime, 'image/jpeg');
    expect(h.bayt.sublist(0, 3), [0xFF, 0xD8, 0xFF]);
    final g = img.decodeJpg(h.bayt)!;
    expect(g.width, 800);
    expect(g.exif.isEmpty, isTrue);
    expect(_exifBolumuVar(h.bayt), isFalse);
    // Renkler korunur.
    expect(_piksel(h, 0.25, 0.5).r, greaterThan(180));
    expect(_piksel(h, 0.75, 0.5).b, greaterThan(180));
  });

  test('EXIF yönü (6: 90° saat yönü) uygulanır, sonra etiket silinir', () {
    final g = _ikiRenk(800, 500)..exif.imageIfd.orientation = 6;
    final girdi = _jpeg(g);
    expect(img.decodeJpg(girdi)!.width, 500,
        reason: 'çözücü yönü uygular (ön koşul)');
    final h = _hazirla(girdi);
    expect(h.genislik, 500);
    expect(h.yukseklik, 800);
    // Sol (kırmızı) yarı üste döner.
    final ust = _piksel(h, 0.5, 0.2);
    final alt = _piksel(h, 0.5, 0.8);
    expect(ust.r, greaterThan(180));
    expect(ust.b, lessThan(80));
    expect(alt.b, greaterThan(180));
    final cikti = img.decodeJpg(h.bayt)!;
    expect(cikti.exif.imageIfd.hasOrientation, isFalse);
  });

  test('EXIF (konum ve tarih dahil) çıktıda yok; çekim tarihi önce okunur', () {
    final g = _ikiRenk(800, 600);
    g.exif.exifIfd['DateTimeOriginal'] = '2025:05:17 14:23:05';
    g.exif.exifIfd[0x9011] = img.IfdValueAscii('+03:00');
    g.exif.gpsIfd['GPSLatitudeRef'] = 'N';
    g.exif.imageIfd['Make'] = 'Telefon';
    final girdi = _jpeg(g);
    expect(_exifBolumuVar(girdi), isTrue, reason: 'ön koşul');
    final h = _hazirla(girdi);
    expect(h.cekimTarihi, DateTime.utc(2025, 5, 17, 11, 23, 5));
    expect(h.cekimTarihi.isUtc, isTrue);
    expect(h.cekimTarihiExiften, isTrue);
    expect(_exifBolumuVar(h.bayt), isFalse);
    expect(img.decodeJpg(h.bayt)!.exif.isEmpty, isTrue);
  });

  test('saat farkı yoksa EXIF tarihi cihazın yerel saati sayılır', () {
    final g = _ikiRenk(800, 600);
    g.exif.exifIfd['DateTimeOriginal'] = '2025:05:17 14:23:05';
    final h = _hazirla(_jpeg(g));
    expect(h.cekimTarihi, DateTime(2025, 5, 17, 14, 23, 5).toUtc());
  });

  test('DateTimeOriginal yoksa IFD0 DateTime kullanılır', () {
    final g = _ikiRenk(800, 600);
    g.exif.imageIfd['DateTime'] = '2024:01:02 03:04:05';
    final h = _hazirla(_jpeg(g));
    expect(h.cekimTarihi, DateTime(2024, 1, 2, 3, 4, 5).toUtc());
  });

  group('EXIF tarihi yok ya da geçersizse hazırlama zamanı', () {
    for (final (neden, deger) in [
      ('yok', null),
      ('bozuk biçim', 'dün öğlen'),
      ('takvimde yok', '2025:02:31 10:00:00'),
      ('gelecekte', '2027:01:01 10:00:00'),
      ('1990 öncesi', '1985:01:01 10:00:00'),
      ('sıfırlar', '0000:00:00 00:00:00'),
    ]) {
      test(neden, () {
        final g = _ikiRenk(800, 600);
        if (deger != null) g.exif.exifIfd['DateTimeOriginal'] = deger;
        final h = _hazirla(_jpeg(g));
        expect(h.cekimTarihi, _simdi);
        expect(h.cekimTarihiExiften, isFalse);
      });
    }
  });

  test('uzun kenar 1600 px\'e küçültülür, oran korunur', () {
    final h = _hazirla(_jpeg(_ikiRenk(3200, 2400)));
    expect((h.genislik, h.yukseklik), (1600, 1200));
    final dikey = _hazirla(_jpeg(_ikiRenk(1200, 2000)));
    expect((dikey.genislik, dikey.yukseklik), (960, 1600));
  });

  test('büyük JPEG küçültülerek çözülür, sonuç yine 1600 px', () {
    final h = _hazirla(_jpeg(_ikiRenk(4000, 3000)));
    expect((h.genislik, h.yukseklik), (1600, 1200));
    expect(_piksel(h, 0.1, 0.5).r, greaterThan(180));
    expect(_piksel(h, 0.9, 0.5).b, greaterThan(180));
  });

  test('PNG (alfa ve metin bilgisiyle) JPEG\'e çevrilir', () {
    final g = img.Image(width: 600, height: 450, numChannels: 4);
    img.fill(g, color: img.ColorRgba8(30, 160, 40, 255));
    g.addTextData({'Comment': 'gizli'});
    final h = _hazirla(img.encodePng(g));
    expect((h.genislik, h.yukseklik), (600, 450));
    expect(h.bayt.sublist(0, 3), [0xFF, 0xD8, 0xFF]);
    final p = _piksel(h, 0.5, 0.5);
    expect(p.g, greaterThan(140));
    expect(p.r, lessThan(60));
    expect(h.cekimTarihi, _simdi);
  });

  test('kısa kenar 400 px\'ten küçükse "çok küçük"', () {
    expect(() => _hazirla(_jpeg(_ikiRenk(600, 399))),
        _hata(FotografHatasi.cokKucuk));
    expect(() => _hazirla(img.encodePng(img.Image(width: 399, height: 900))),
        _hata(FotografHatasi.cokKucuk));
    // Tam 400 kabul edilir.
    expect(_hazirla(_jpeg(_ikiRenk(600, 400))).yukseklik, 400);
  });

  test('küçültme sonrası kısa kenar 400\'ün altına düşerse "çok küçük"', () {
    expect(() => _hazirla(_jpeg(_ikiRenk(4000, 450))),
        _hata(FotografHatasi.cokKucuk));
  });

  test('30 MB\'tan büyük dosya işlenmeden reddedilir', () {
    final b = Uint8List(FotografSinirlari.girdiBaytEnCok + 1)
      ..setAll(0, [0xFF, 0xD8, 0xFF]);
    expect(() => _hazirla(b), _hata(FotografHatasi.cokBuyuk));
  });

  test('HEIC, GIF ve bilinmeyen tür desteklenmez', () {
    final heic = Uint8List.fromList(
        [0, 0, 0, 0x18, 0x66, 0x74, 0x79, 0x70, 0x68, 0x65, 0x69, 0x63]);
    expect(() => _hazirla(heic), _hata(FotografHatasi.desteklenmeyenTur));
    final gif = img.encodeGif(img.Image(width: 500, height: 500));
    expect(() => _hazirla(gif), _hata(FotografHatasi.desteklenmeyenTur));
    expect(() => _hazirla(Uint8List.fromList([1, 2, 3, 4])),
        _hata(FotografHatasi.desteklenmeyenTur));
  });

  test('bozuk ya da boş dosya "açılamadı"', () {
    expect(() => _hazirla(Uint8List(0)), _hata(FotografHatasi.acilamadi));
    final bozukJpeg =
        Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, ...List.filled(200, 7)]);
    expect(() => _hazirla(bozukJpeg), _hata(FotografHatasi.acilamadi));
    final tam = _jpeg(_ikiRenk(800, 600));
    final kesik = Uint8List.fromList(tam.sublist(0, 400));
    expect(() => _hazirla(kesik), _hata(FotografHatasi.acilamadi));
    final png = img.encodePng(img.Image(width: 500, height: 500));
    final bozukPng = Uint8List.fromList(png.sublist(0, 40));
    expect(() => _hazirla(bozukPng), _hata(FotografHatasi.acilamadi));
  });

  test('hata mesajları TASARIM 10.9 metinleri', () {
    expect(const FotografIslemeHatasi(FotografHatasi.cokBuyuk).mesaj,
        Metinler.dosyaCokBuyuk);
    expect(const FotografIslemeHatasi(FotografHatasi.desteklenmeyenTur).mesaj,
        'Bu dosya türü desteklenmiyor. JPEG ya da PNG seçin.');
    expect(const FotografIslemeHatasi(FotografHatasi.acilamadi).mesaj,
        Metinler.fotografAcilamadi);
    expect(const FotografIslemeHatasi(FotografHatasi.cokKucuk).mesaj,
        Metinler.fotografCokKucuk);
    expect(const FotografIslemeHatasi(FotografHatasi.hazirlanamadi).mesaj,
        Metinler.fotografHazirlanamadi);
  });

  test('arka planda hazırlama aynı sonucu verir, hatayı türüyle iletir',
      () async {
    final h = await fotografiHazirlaArkaPlanda(
      _jpeg(_ikiRenk(800, 600)),
      saat: () => _simdi,
    );
    expect((h.genislik, h.yukseklik), (800, 600));
    expect(h.cekimTarihi, _simdi);
    await expectLater(
      fotografiHazirlaArkaPlanda(Uint8List.fromList([1, 2, 3])),
      _hata(FotografHatasi.desteklenmeyenTur),
    );
  });

  test('1600 px fotoğrafın dosyası kayıt sınırının altında', () {
    // Gürültülü (sıkıştırması zor) görüntü bile 5 MB'ı aşmaz.
    final g = img.Image(width: 1600, height: 1200);
    var tohum = 1;
    for (final p in g) {
      tohum = (tohum * 1103515245 + 12345) & 0x7fffffff;
      p
        ..r = tohum & 0xff
        ..g = (tohum >> 8) & 0xff
        ..b = (tohum >> 16) & 0xff;
    }
    final h = _hazirla(_jpeg(g));
    expect(h.bayt.length, lessThan(FotografSinirlari.kayitBaytEnCok));
  });

  group('renk profili (Display P3 → sRGB)', () {
    /// Üç dikey şerit: saf kırmızı, (180,60,60), orta gri.
    img.Image seritler({Uint8List? icc}) {
      final g = img.Image(width: 900, height: 600);
      void doldur(int x1, int x2, int r, int gg, int b) => img.fillRect(g,
          x1: x1, y1: 0, x2: x2, y2: 599, color: img.ColorRgb8(r, gg, b));
      doldur(0, 299, 255, 0, 0);
      doldur(300, 599, 180, 60, 60);
      doldur(600, 899, 128, 128, 128);
      if (icc != null) {
        g.iccProfile =
            img.IccProfile('ICC_PROFILE', img.IccProfileCompression.none, icc);
      }
      return g;
    }

    final p3 =
        iccProfiliUret(birinciller: p3Birincilleri, aciklama: 'Display P3');

    void yakin(img.Color c, List<int> beklenen, {int tolerans = 3}) {
      expect((c.r - beklenen[0]).abs(), lessThanOrEqualTo(tolerans),
          reason: 'r ${c.r} ≠ ${beklenen[0]}');
      expect((c.g - beklenen[1]).abs(), lessThanOrEqualTo(tolerans),
          reason: 'g ${c.g} ≠ ${beklenen[1]}');
      expect((c.b - beklenen[2]).abs(), lessThanOrEqualTo(tolerans),
          reason: 'b ${c.b} ≠ ${beklenen[2]}');
    }

    test('girdi JPEG\'inde ICC profili gerçekten var (test ön koşulu)', () {
      final girdi = _jpeg(seritler(icc: p3));
      expect(img.decodeJpg(girdi)!.iccProfile, isNotNull);
    });

    test('Display P3 JPEG: pikseller sRGB\'ye çevrilir, profil silinir', () {
      final h = _hazirla(_jpeg(seritler(icc: p3)));
      expect(h.kaynakProfil,
          const RenkProfili(RenkProfiliTuru.displayP3, 'Display P3'));
      expect(h.profilDonusturulmedi, isFalse);
      // Saf P3 kırmızı sRGB kırmızıya kırpılır.
      yakin(_piksel(h, 1 / 6, 0.5), [255, 0, 0]);
      // Gamut içi renk bağımsız hesapla eşleşir (çevrilmeseydi 180,60,60).
      yakin(_piksel(h, 0.5, 0.5), [196, 47, 54]);
      // Gri nötr kalır.
      final gri = _piksel(h, 5 / 6, 0.5);
      yakin(gri, [128, 128, 128], tolerans: 2);
      expect(gri.r, gri.g);
      expect(gri.g, gri.b);
      // Çıktıda ICC yok.
      expect(img.decodeJpg(h.bayt)!.iccProfile, isNull);
      expect(_baytlardaVar(h.bayt, 'ICC_PROFILE'.codeUnits), isFalse);
    });

    test('Display P3 PNG (iCCP) de çevrilir', () {
      final h = _hazirla(img.encodePng(seritler(icc: p3)));
      expect(h.kaynakProfil.tur, RenkProfiliTuru.displayP3);
      yakin(_piksel(h, 0.5, 0.5), [196, 47, 54]);
      expect(img.decodeJpg(h.bayt)!.iccProfile, isNull);
    });

    test('büyük P3 fotoğraf küçültüldükten sonra çevrilir', () {
      final g = img.copyResize(seritler(icc: p3), width: 2400);
      final h = _hazirla(_jpeg(g));
      expect(h.genislik, 1600);
      yakin(_piksel(h, 0.5, 0.5), [196, 47, 54]);
    });

    test('sRGB profilli ve profilsiz fotoğraf değişmez', () {
      final srgb = iccProfiliUret(birinciller: srgbBirincilleri);
      for (final (icc, tur) in [
        (srgb, RenkProfiliTuru.srgb),
        (null, RenkProfiliTuru.yok),
      ]) {
        final h = _hazirla(_jpeg(seritler(icc: icc)));
        expect(h.kaynakProfil.tur, tur);
        expect(h.profilDonusturulmedi, isFalse);
        yakin(_piksel(h, 0.5, 0.5), [180, 60, 60]);
        yakin(_piksel(h, 5 / 6, 0.5), [128, 128, 128], tolerans: 2);
        expect(img.decodeJpg(h.bayt)!.iccProfile, isNull);
      }
    });

    test('Adobe RGB: pikseller değişmez, "dönüştürülmedi" bayrağı ve adı', () {
      final adobe = iccProfiliUret(
          birinciller: adobeRgbBirincilleri,
          aciklama: 'Adobe RGB (1998)',
          egri: TestEgrisi.gamma22);
      final h = _hazirla(_jpeg(seritler(icc: adobe)));
      expect(h.profilDonusturulmedi, isTrue);
      expect(h.kaynakProfil.ad, 'Adobe RGB (1998)');
      yakin(_piksel(h, 0.5, 0.5), [180, 60, 60]);
      expect(img.decodeJpg(h.bayt)!.iccProfile, isNull);
    });

    test('arka planda hazırlamada profil bilgisi taşınır', () async {
      final h = await fotografiHazirlaArkaPlanda(_jpeg(seritler(icc: p3)),
          saat: () => _simdi);
      expect(h.kaynakProfil.tur, RenkProfiliTuru.displayP3);
    });
  });
}
