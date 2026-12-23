// K3 güvenlik turu: fotoğraf yükleme (docs/test-raporlari/
// guvenlik-k3-2026-12-06.md).
//
// Geçen testler bugünkü güvenli davranışı korur: meta veri (EXIF/GPS, XMP,
// IPTC, yorum, ICC, PNG metinleri, dosya sonuna eklenmiş veri) çıktıda yok;
// başlıkta dev boyut çözülmeden reddedilir; iCCP sıkıştırma bombası ve
// döngülü EXIF takılmaz; bozuk/kesik dosya yalnız [FotografIslemeHatasi]
// verir; ICC okuyucu taşan konum/uzunlukta istisna atmaz; uygulama yalnız
// `app-settings:` adresini açar.
//
// G-401..G-403 testleri düzeltmelerle birlikte açıldı. Bütün örnek dosyalar
// testin içinde üretilir (depoda ikili dosya yok).
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'package:renk_recetesi/core/foto/fotograf_hazirlama.dart';
import 'package:renk_recetesi/core/foto/fotograf_pikselleri.dart';
import 'package:renk_recetesi/core/foto/renk_profili.dart';
import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf.dart';

final DateTime _simdi = DateTime.utc(2026, 12, 6, 9);

// --- Yardımcılar -----------------------------------------------------------

Uint8List _b(List<int> l) => Uint8List.fromList(l);

List<int> _u16(int v) => [(v >> 8) & 0xFF, v & 0xFF];
List<int> _u32(int v) =>
    [(v >> 24) & 0xFF, (v >> 16) & 0xFF, (v >> 8) & 0xFF, v & 0xFF];

/// Desenli 600×500 görüntü (ölçek/kırpma hatası görünür olsun).
img.Image _goruntu() {
  final g = img.Image(width: 600, height: 500);
  for (final p in g) {
    p
      ..r = p.x % 256
      ..g = p.y % 256
      ..b = 77;
  }
  return g;
}

/// JPEG segmenti: FF [isaret] uzunluk veri.
List<int> _segment(int isaret, List<int> veri) =>
    [0xFF, isaret, ..._u16(veri.length + 2), ...veri];

/// [jpeg]'in SOI'sinden hemen sonra [segmentler]'i ekler.
Uint8List _jpegeEkle(Uint8List jpeg, List<List<int>> segmentler) => _b([
      ...jpeg.sublist(0, 2),
      for (final s in segmentler) ...s,
      ...jpeg.sublist(2),
    ]);

/// JPEG'in işaretleri (SOS'a kadar) ve EOI'den sonra kalan bayt sayısı.
(List<int> isaretler, int eoiSonrasi) _jpegIsaretleri(Uint8List b) {
  final isaretler = <int>[];
  var i = 2;
  while (i + 3 < b.length) {
    expect(b[i], 0xFF, reason: 'segment başı bekleniyor ($i)');
    final m = b[i + 1];
    isaretler.add(m);
    final uzunluk = (b[i + 2] << 8) | b[i + 3];
    if (m == 0xDA) break;
    i += 2 + uzunluk;
  }
  // Sondaki EOI.
  var son = b.length;
  while (son >= 2 && !(b[son - 2] == 0xFF && b[son - 1] == 0xD9)) {
    son--;
  }
  return (isaretler, b.length - son);
}

bool _icinde(Uint8List b, String metin) {
  final aranan = metin.codeUnits;
  outer:
  for (var i = 0; i + aranan.length <= b.length; i++) {
    for (var j = 0; j < aranan.length; j++) {
      if (b[i + j] != aranan[j]) continue outer;
    }
    return true;
  }
  return false;
}

final List<int> _crcTablo = List<int>.generate(256, (n) {
  var c = n;
  for (var k = 0; k < 8; k++) {
    c = (c & 1) != 0 ? 0xEDB88320 ^ (c >> 1) : c >> 1;
  }
  return c;
});

int _crc32(List<int> veri) {
  var c = 0xFFFFFFFF;
  for (final x in veri) {
    c = _crcTablo[(c ^ x) & 0xFF] ^ (c >> 8);
  }
  return c ^ 0xFFFFFFFF;
}

List<int> _pngParca(String tur, List<int> veri) {
  final t = [...tur.codeUnits, ...veri];
  return [..._u32(veri.length), ...t, ..._u32(_crc32(t))];
}

/// [png]'nin IEND'inden önce [parcalar]'ı ekler.
Uint8List _pngyeEkle(Uint8List png, List<List<int>> parcalar) {
  final iend = png.length - 12;
  return _b([
    ...png.sublist(0, iend),
    for (final p in parcalar) ...p,
    ...png.sublist(iend),
  ]);
}

/// Yalnız başlıktan oluşan JPEG (SOF + EOI). [ilerlemeli]: SOF2.
Uint8List _jpegBasligi(int w, int h, {bool ilerlemeli = false}) => _b([
      0xFF, 0xD8, //
      ..._segment(ilerlemeli ? 0xC2 : 0xC0, [
        8, ..._u16(h), ..._u16(w), 3, //
        1, 0x11, 0, 2, 0x11, 0, 3, 0x11, 0,
      ]),
      0xFF, 0xD9,
    ]);

/// 16×16 ilerlemeli (SOF2) 4:4:4 JPEG (Pillow ile üretildi, 524 bayt).
/// [_sofBoyutu] ile başlığındaki boyut değiştirilir: tarama verisi küçük
/// kalır ama çözücü bildirilen boyuta göre bellek ayırır.
const String _ilerlemeliJpegHex =
    'ffd8ffe000104a46494600010100000100010000ffdb004300100b0c0e0c0a10'
    '0e0d0e1211101318281a181616183123251d283a333d3c3933383740485c4e40'
    '4457453738506d51575f626768673e4d71797064785c656763ffdb0043011112'
    '121815182f1a1a2f634238426363636363636363636363636363636363636363'
    '636363636363636363636363636363636363636363636363636363636363ffc2'
    '0011080010001003011100021101031101ffc400150001010000000000000000'
    '0000000000000003ffc4001501010100000000000000000000000000000002ff'
    'da000c030100021003100000018c5803ffc40014100100000000000000000000'
    '000000000020ffda00080101000105021fffc400141101000000000000000000'
    '00000000000020ffda0008010301013f011fffc4001411010000000000000000'
    '0000000000000020ffda0008010201013f011fffc40014100100000000000000'
    '000000000000000020ffda0008010100063f021fffc400141001000000000000'
    '00000000000000000020ffda0008010100013f211fffda000c03010002000300'
    '000010ff00ff00ffc40014110100000000000000000000000000000020ffda00'
    '08010301013f101fffc40014110100000000000000000000000000000020ffda'
    '0008010201013f101fffc40014100100000000000000000000000000000020ff'
    'da0008010100013f101fffd9';

Uint8List _ilerlemeliJpeg(int w, int h) {
  final b = Uint8List(_ilerlemeliJpegHex.length ~/ 2);
  for (var i = 0; i < b.length; i++) {
    b[i] = int.parse(_ilerlemeliJpegHex.substring(i * 2, i * 2 + 2), radix: 16);
  }
  return _sofBoyutu(b, w, h);
}

/// İlk SOF segmentindeki yükseklik ve genişliği değiştirir.
Uint8List _sofBoyutu(Uint8List b, int w, int h) {
  var i = 2;
  while (i + 8 < b.length) {
    final m = b[i + 1];
    if (m >= 0xC0 && m <= 0xC2) {
      b.setAll(i + 5, [..._u16(h), ..._u16(w)]);
      return b;
    }
    i += 2 + ((b[i + 2] << 8) | b[i + 3]);
  }
  throw StateError('SOF yok');
}

/// Yalnız başlıktan oluşan PNG (IHDR + boş IDAT + IEND).
Uint8List _pngBasligi(int w, int h, {int bit = 8, int renkTuru = 2}) => _b([
      0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, //
      ..._pngParca('IHDR', [..._u32(w), ..._u32(h), bit, renkTuru, 0, 0, 0]),
      ..._pngParca('IDAT', ZLibCodec().encode(const [])),
      ..._pngParca('IEND', const []),
    ]);

FotografHatasi? _hata(Uint8List girdi) {
  try {
    fotografiHazirla(girdi, simdi: _simdi);
    return null;
  } on FotografIslemeHatasi catch (h) {
    return h.tur;
  }
}

/// Küçük, TIFF biçiminde EXIF (APP1) gövdesi: IFD0'da [girdiler], sonraki
/// IFD konumu [sonraki].
List<int> _exifApp1(List<List<int>> girdiler, {int sonraki = 0}) => [
      ...'Exif'.codeUnits, 0, 0, //
      ...'MM'.codeUnits, 0, 42, ..._u32(8),
      ..._u16(girdiler.length),
      for (final g in girdiler) ...g,
      ..._u32(sonraki),
    ];

List<int> _ifdGirdisi(int etiket, int tur, int sayi, int deger) =>
    [..._u16(etiket), ..._u16(tur), ..._u32(sayi), ..._u32(deger)];

void main() {
  group('meta veri gerçekten siliniyor', () {
    test(
        'JPEG: EXIF/GPS, XMP, IPTC (APP13), ICC (APP2), yorum ve EOI '
        'sonrası ek veri çıktıda yok', () {
      final kaynak = _goruntu();
      kaynak.exif.imageIfd['Make'] = 'GIZLI_MARKA';
      kaynak.exif.gpsIfd['GPSLatitudeRef'] = 'N';
      kaynak.exif.gpsIfd['GPSLatitude'] = img.IfdValueRational(41, 1);
      final temel = img.encodeJpg(kaynak);
      expect(_icinde(temel, 'GIZLI_MARKA'), isTrue, reason: 'ön koşul');

      final girdi = _b([
        ..._jpegeEkle(temel, [
          _segment(0xE1, [
            ...'http://ns.adobe.com/xap/1.0/'.codeUnits,
            0,
            ...'<x:xmpmeta>GIZLI_XMP</x:xmpmeta>'.codeUnits,
          ]),
          _segment(0xED,
              [...'Photoshop 3.0'.codeUnits, 0, ...'GIZLI_IPTC'.codeUnits]),
          _segment(0xE2,
              [...'ICC_PROFILE'.codeUnits, 0, 1, 1, ...'GIZLI_ICC'.codeUnits]),
          _segment(0xFE, 'GIZLI_YORUM'.codeUnits),
          _segment(0xEB, 'GIZLI_JUMBF_C2PA'.codeUnits),
        ]),
        // Dosya sonuna eklenmiş veri (ör. ZIP "polyglot").
        ...'PK\u0003\u0004GIZLI_EK'.codeUnits,
      ]);

      final h = fotografiHazirla(girdi, simdi: _simdi);
      for (final s in [
        'GIZLI',
        'Exif',
        'http://ns.adobe.com',
        'Photoshop',
        'ICC_PROFILE',
        'PK\u0003\u0004',
      ]) {
        expect(_icinde(h.bayt, s), isFalse, reason: '"$s" çıktıda kaldı');
      }
      final (isaretler, eoiSonrasi) = _jpegIsaretleri(h.bayt);
      // Yalnız JFIF APP0 ve çözme için gerekenler (DQT, SOF0, DHT, DRI, SOS).
      expect(isaretler.toSet().difference({0xE0, 0xDB, 0xC0, 0xC4, 0xDD, 0xDA}),
          isEmpty,
          reason:
              'beklenmeyen işaret: ${isaretler.map((m) => m.toRadixString(16))}');
      expect(eoiSonrasi, 0);
    });

    test('PNG: tEXt, zTXt, iTXt, eXIf ve iCCP çıktıda yok', () {
      final temel = img.encodePng(_goruntu());
      final exifGovde = _exifApp1([
        _ifdGirdisi(0x010F, 2, 4, 0x47495A00), // "GIZ\0" (Make)
      ]).sublist(6);
      final girdi = _pngyeEkle(temel, [
        _pngParca(
            'tEXt', [...'Author'.codeUnits, 0, ...'GIZLI_TEXT'.codeUnits]),
        _pngParca('zTXt', [
          ...'Comment'.codeUnits,
          0,
          0,
          ...ZLibCodec().encode('GIZLI_ZTXT'.codeUnits),
        ]),
        _pngParca('iTXt', [
          ...'XML:com.adobe.xmp'.codeUnits,
          0,
          0,
          0,
          0,
          0,
          ...'<x:xmpmeta>GIZLI_ITXT</x:xmpmeta>'.codeUnits,
        ]),
        _pngParca('eXIf', exifGovde),
      ]);
      final h = fotografiHazirla(girdi, simdi: _simdi);
      for (final s in ['GIZ', 'Exif', 'xmpmeta', 'Author', 'Comment']) {
        expect(_icinde(h.bayt, s), isFalse, reason: '"$s" çıktıda kaldı');
      }
      expect(_jpegIsaretleri(h.bayt).$2, 0);
    });
  });

  group('boyut ve sıkıştırma bombaları', () {
    // G-405: uygulamanın kendi başlık okuyucusu image paketinden önce
    // çalışır; dev başlıkta mesaj "çok büyük".
    test('JPEG başlığında 65535×65535: çözülmeden reddedilir', () {
      final sw = Stopwatch()..start();
      const buyuk = FotografHatasi.cokBuyuk;
      expect(_hata(_jpegBasligi(65535, 65535)), buyuk);
      expect(_hata(_sofBoyutu(img.encodeJpg(_goruntu()), 65535, 65535)), buyuk);
      expect(_hata(_ilerlemeliJpeg(65535, 65535)), buyuk);
      expect(sw.elapsed, lessThan(const Duration(seconds: 2)));
    });

    test('PNG başlığında 100000×100000 ve 2³¹ genişlik: çözülmeden reddedilir',
        () {
      const buyuk = FotografHatasi.cokBuyuk;
      expect(_hata(_pngBasligi(100000, 100000)), buyuk);
      expect(_hata(_pngBasligi(0x7FFFFFFF, 400)), buyuk);
    });

    test('sıfır boyutlu başlık "açılamadı" ya da "çok küçük", istisna yok', () {
      expect(_hata(_jpegBasligi(0, 0)),
          anyOf(FotografHatasi.acilamadi, FotografHatasi.cokKucuk));
      expect(_hata(_pngBasligi(0, 500)),
          anyOf(FotografHatasi.acilamadi, FotografHatasi.cokKucuk));
    });

    test('iCCP sıkıştırma bombası (50 MB sıfır) takılmaz, profil bilinmeyen',
        () {
      final bomba = ZLibCodec(level: 9).encode(Uint8List(50 * 1024 * 1024));
      expect(bomba.length, lessThan(200 * 1024), reason: 'ön koşul');
      final temel = img.encodePng(_goruntu());
      // iCCP IHDR'den hemen sonra gelmeli.
      final girdi = _b([
        ...temel.sublist(0, 33),
        ..._pngParca('iCCP', [...'x'.codeUnits, 0, 0, ...bomba]),
        ...temel.sublist(33),
      ]);
      final sw = Stopwatch()..start();
      final h = fotografiHazirla(girdi, simdi: _simdi);
      expect(sw.elapsed, lessThan(const Duration(seconds: 10)));
      expect(h.kaynakProfil.tur, RenkProfiliTuru.bilinmeyen);
    });

    test('döngülü EXIF IFD ve dev sayaçlı etiket takılmaz', () {
      final exif = _exifApp1([
        _ifdGirdisi(0x0112, 3, 1, 6 << 16), // Orientation 6
        _ifdGirdisi(0x010F, 2, 0x7FFFFFFF, 0x7FFFFFF0), // dev ASCII
        _ifdGirdisi(0x8769, 4, 1, 8), // ExifIFD → IFD0 (döngü)
        _ifdGirdisi(0x8825, 4, 1, 8), // GPS IFD → IFD0 (döngü)
      ], sonraki: 8); // sonraki IFD → kendisi
      final girdi =
          _jpegeEkle(img.encodeJpg(_goruntu()), [_segment(0xE1, exif)]);
      final sw = Stopwatch()..start();
      final sonuc = _hata(girdi);
      expect(sw.elapsed, lessThan(const Duration(seconds: 5)));
      expect(sonuc, anyOf(isNull, isA<FotografHatasi>()));
    });
  });

  test('bozuk/kesik JPEG ve PNG yalnız FotografIslemeHatasi verir', () {
    final g = _goruntu();
    g.exif.imageIfd['Orientation'] = 6;
    g.exif.gpsIfd['GPSLatitude'] = img.IfdValueRational(41, 1);
    final kaynaklar = [img.encodeJpg(g), img.encodePng(g)];
    final r = Random(4242);
    for (final k in kaynaklar) {
      for (var n = 0; n < 150; n++) {
        final b = Uint8List.fromList(k);
        final Uint8List girdi;
        if (n % 3 == 0) {
          girdi = Uint8List.sublistView(b, 0, 8 + r.nextInt(b.length - 8));
        } else {
          final ust = n % 3 == 1 ? min(b.length, 400) : b.length;
          for (var i = 0; i < 1 + r.nextInt(20); i++) {
            b[r.nextInt(ust)] = r.nextInt(256);
          }
          girdi = b;
        }
        try {
          final h = fotografiHazirla(girdi, simdi: _simdi);
          expect(h.bayt.length,
              lessThanOrEqualTo(FotografSinirlari.kayitBaytEnCok));
        } on FotografIslemeHatasi {
          // Beklenen.
        }
      }
    }
  });

  group('ICC okuyucu sınırları', () {
    Uint8List profil(List<List<int>> etiketler, List<int> veri) {
      final b = Uint8List(132 + etiketler.length * 12 + veri.length);
      b.setAll(16, 'RGB '.codeUnits);
      b.setAll(36, 'acsp'.codeUnits);
      b.setAll(128, _u32(etiketler.length));
      for (var i = 0; i < etiketler.length; i++) {
        b.setAll(132 + i * 12, etiketler[i]);
      }
      b.setAll(132 + etiketler.length * 12, veri);
      return b;
    }

    test('taşan konum/boyut, dev sayaç ve curv n=2³²−1 istisna atmaz', () {
      final kotuler = [
        profil([
          [...'desc'.codeUnits, ..._u32(0xFFFFFFF0), ..._u32(0x20)],
        ], const []),
        profil([
          [...'rXYZ'.codeUnits, ..._u32(144), ..._u32(0xFFFFFFFF)],
        ], List.filled(32, 0)),
        profil([
          [...'desc'.codeUnits, ..._u32(144), ..._u32(28)],
        ], [
          ...'mluc'.codeUnits,
          0,
          0,
          0,
          0,
          ..._u32(1),
          ..._u32(12),
          0,
          0,
          0,
          0,
          ..._u32(0xFFFFFFF0),
          ..._u32(0xFFFFFFF0),
        ]),
        // Birinciller sRGB, ama rTRC curv n=2³²−1.
        profil([
          for (final e in ['rXYZ', 'gXYZ', 'bXYZ'])
            [...e.codeUnits, ..._u32(132 + 4 * 12), ..._u32(20)],
          [...'rTRC'.codeUnits, ..._u32(132 + 4 * 12 + 20), ..._u32(12)],
        ], [
          ...'XYZ '.codeUnits,
          0,
          0,
          0,
          0,
          ...List.filled(12, 0),
          ...'curv'.codeUnits,
          0,
          0,
          0,
          0,
          ..._u32(0xFFFFFFFF),
        ]),
      ];
      // Etiket sayısı 2³²−1.
      final dev = profil(const [], const []);
      dev.setAll(128, _u32(0xFFFFFFFF));
      kotuler.add(dev);

      for (final p in kotuler) {
        final sonuc = iccProfiliTani(p);
        expect(sonuc.tur, RenkProfiliTuru.bilinmeyen);
        expect(sonuc.ad?.length ?? 0, lessThanOrEqualTo(64));
      }
    });
  });

  test('uygulama yalnız app-settings: ve otpauth: adreslerini açar', () {
    final cagrilar = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final metin = f.readAsStringSync();
      for (final m
          in RegExp(r'launchUrl(?:String)?\(([^;]*)\)').allMatches(metin)) {
        cagrilar.add(m[1]!);
      }
      expect(metin.contains('canLaunch'), isFalse, reason: f.path);
    }
    // `uri`: iki adımlı doğrulama kurulumu; şema denetimiyle birlikte.
    expect(cagrilar, unorderedEquals(['uri', "Uri.parse('app-settings:')"]));
    expect(
      File('lib/features/oturum/ikinci_adim_ekranlari.dart')
          .readAsStringSync(),
      contains("uri.isScheme('otpauth') && await launchUrl(uri)"),
    );
  });

  group('K3 kapanışında düzeltilenler (G-401..G-403)', () {
    test(
        'G-401: 50 MP üstü ilerlemeli JPEG ve 16 bit/alfalı büyük PNG bellek '
        'bütçesini aşar, çözülmeden reddedilir', () {
      // Bugün 120 MP ilerlemeli 4:4:4 JPEG (~2 MB) ~800 MB, 40 MP 16 bit
      // RGBA PNG (~300 KB) ~660 MB ek bellek kullanıyor.
      expect(_hata(_ilerlemeliJpeg(10950, 10950)), FotografHatasi.cokBuyuk);
      expect(_hata(_pngBasligi(6324, 6324, bit: 16, renkTuru: 6)),
          FotografHatasi.cokBuyuk);
      // iPhone 48 MP (8064×6048) taban JPEG kabul edilmeye devam etmeli:
      // bu sınır yalnız ilerlemeli JPEG ve piksel başına çok baytlı PNG için.
      // (Yalnız başlık: bütçeden geçer, veri olmadığı için "açılamadı".)
      expect(_hata(_jpegBasligi(8064, 6048)), FotografHatasi.acilamadi);
      // 8 bit RGB PNG 36 MP (108 MB) bütçede.
      expect(_hata(_pngBasligi(6000, 6000)), FotografHatasi.acilamadi);
      // 16 bit RGB 20 MP = 120 MB bütçede; 16 bit RGBA 21 MP = 168 MB değil.
      expect(_hata(_pngBasligi(5000, 4000, bit: 16)), FotografHatasi.acilamadi);
      expect(_hata(_pngBasligi(5000, 4200, bit: 16, renkTuru: 6)),
          FotografHatasi.cokBuyuk);
      // 524 baytlık yamalı ilerlemeli JPEG, 50 MP'nin hemen üstü.
      expect(_hata(_ilerlemeliJpeg(7072, 7072)), FotografHatasi.cokBuyuk);
    });

    test(
        'G-402: depo, meta veri içeren ya da çözülemeyen JPEG baytlarını '
        'reddeder (HazirFotograf doğrudan kurulduğunda)', () {
      final kaynak = _goruntu();
      kaynak.exif.gpsIfd['GPSLatitude'] = img.IfdValueRational(41, 1);
      final exifli = img.encodeJpg(kaynak);
      expect(_icinde(exifli, 'Exif'), isTrue, reason: 'ön koşul');
      FotografGirdisi girdi(Uint8List bayt) => FotografGirdisi(
            receteId: 'r',
            dosya: HazirFotograf(
              bayt: bayt,
              genislik: 600,
              yukseklik: 500,
              cekimTarihi: _simdi,
              cekimTarihiExiften: false,
            ),
            bolge: const NumuneBolgesi(x: 0.4, y: 0.4, gen: 0.2, yuk: 0.25),
            duzeltme: const Duzeltmesiz(),
            hamOrtalama: const Srgb(0.2, 0.3, 0.6),
            fotoLab: const Lab(42.1, 3.2, -28),
          );
      expect(() => fotografGirdisiniDenetle(girdi(exifli), simdi: _simdi),
          throwsA(isA<GecersizVeriHatasi>()));
      // Temiz JPEG kabul edilmeye devam eder.
      final temiz = fotografiHazirla(img.encodeJpg(_goruntu()), simdi: _simdi);
      expect(() => fotografGirdisiniDenetle(girdi(temiz.bayt), simdi: _simdi),
          returnsNormally);
      // Yalnız JPEG imzası olan çözülemez bayt.
      expect(
          () => fotografGirdisiniDenetle(
              girdi(_b([0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3])),
              simdi: _simdi),
          throwsA(isA<GecersizVeriHatasi>()));
    });

    test(
        'G-403: kayıtlı fotoğraf çözülürken yalnız JPEG kabul edilir '
        '(decodeImage her biçimi deniyor)', () {
      final bmp = img.encodeBmp(_goruntu());
      expect(() => FotografPikselleri.coz(bmp),
          throwsA(isA<FotografIslemeHatasi>()));
    });
  });
}
