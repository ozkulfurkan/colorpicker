// Testler için küçük ICC profili üretici (ikili dosya yerine kodla; birkaç
// yüz bayt). Yalnız tanımada okunan alanlar doldurulur.

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

/// Display P3 birincilleri (D50'ye uyarlanmış; Apple profiliyle aynı,
/// 4 basamağa yuvarlanmış: üretici farkını taklit eder).
const List<List<double>> p3Birincilleri = [
  [0.5151, 0.2412, -0.0011],
  [0.2920, 0.6922, 0.0419],
  [0.1571, 0.0666, 0.7841],
];

/// sRGB birincilleri (D50).
const List<List<double>> srgbBirincilleri = [
  [0.4361, 0.2225, 0.0139],
  [0.3851, 0.7169, 0.0971],
  [0.1431, 0.0606, 0.7141],
];

/// Adobe RGB (1998) birincilleri (D50).
const List<List<double>> adobeRgbBirincilleri = [
  [0.6097, 0.3111, 0.0195],
  [0.2053, 0.6257, 0.0609],
  [0.1492, 0.0632, 0.7446],
];

/// Ton eğrisi biçimi.
enum TestEgrisi {
  /// `para` tip 3, sRGB parametreleri (Apple Display P3 böyle).
  srgbPara,

  /// `curv`, 1024 girişlik sRGB tablosu.
  srgbTablo,

  /// `curv`, tek gamma 2,2 (Adobe RGB benzeri).
  gamma22,
}

/// En küçük RGB/XYZ ICC profili: desc (v2 `desc` ya da v4 `mluc`),
/// rXYZ/gXYZ/bXYZ, rTRC/gTRC/bTRC (aynı veriyi paylaşır).
Uint8List iccProfiliUret({
  required List<List<double>> birinciller,
  String aciklama = 'Test',
  bool mluc = false,
  TestEgrisi egri = TestEgrisi.srgbPara,
}) {
  final veri = <(String, List<String>, Uint8List)>[];

  Uint8List desc() {
    final b = BytesBuilder();
    if (mluc) {
      final metin = <int>[];
      for (final c in aciklama.codeUnits) {
        metin
          ..add(c >> 8)
          ..add(c & 0xFF);
      }
      b
        ..add(ascii.encode('mluc'))
        ..add(_u32(0))
        ..add(_u32(1))
        ..add(_u32(12))
        ..add(ascii.encode('enUS'))
        ..add(_u32(metin.length))
        ..add(_u32(28))
        ..add(metin);
    } else {
      final a = ascii.encode(aciklama);
      b
        ..add(ascii.encode('desc'))
        ..add(_u32(0))
        ..add(_u32(a.length + 1))
        ..add(a)
        ..addByte(0)
        ..add(Uint8List(79)); // Unicode/ScriptCode alanları (boş).
    }
    return b.toBytes();
  }

  Uint8List xyz(List<double> v) => (BytesBuilder()
        ..add(ascii.encode('XYZ '))
        ..add(_u32(0))
        ..add(_s15(v[0]))
        ..add(_s15(v[1]))
        ..add(_s15(v[2])))
      .toBytes();

  Uint8List trc() {
    final b = BytesBuilder();
    switch (egri) {
      case TestEgrisi.srgbPara:
        b
          ..add(ascii.encode('para'))
          ..add(_u32(0))
          ..add([0, 3, 0, 0]);
        for (final p in const [
          2.4,
          1 / 1.055,
          0.055 / 1.055,
          1 / 12.92,
          0.04045
        ]) {
          b.add(_s15(p));
        }
      case TestEgrisi.srgbTablo:
        b
          ..add(ascii.encode('curv'))
          ..add(_u32(0))
          ..add(_u32(1024));
        for (var i = 0; i < 1024; i++) {
          final c = i / 1023;
          final d = c <= 0.04045 ? c / 12.92 : _us((c + 0.055) / 1.055, 2.4);
          final v = (d * 65535).round();
          b
            ..addByte(v >> 8)
            ..addByte(v & 0xFF);
        }
      case TestEgrisi.gamma22:
        b
          ..add(ascii.encode('curv'))
          ..add(_u32(0))
          ..add(_u32(1))
          ..add([2, 0x33, 0, 0]); // 2,2 (u8Fixed8 0x0233) + dolgu
    }
    return b.toBytes();
  }

  veri
    ..add(('desc', const ['desc'], desc()))
    ..add(('rXYZ', const ['rXYZ'], xyz(birinciller[0])))
    ..add(('gXYZ', const ['gXYZ'], xyz(birinciller[1])))
    ..add(('bXYZ', const ['bXYZ'], xyz(birinciller[2])))
    ..add(('TRC', const ['rTRC', 'gTRC', 'bTRC'], trc()));

  final etiketSayisi = veri.fold<int>(0, (t, v) => t + v.$2.length);
  var konum = 128 + 4 + etiketSayisi * 12;
  final tablo = BytesBuilder()..add(_u32(etiketSayisi));
  final govde = BytesBuilder();
  for (final (_, imzalar, bayt) in veri) {
    for (final imza in imzalar) {
      tablo
        ..add(ascii.encode(imza))
        ..add(_u32(konum))
        ..add(_u32(bayt.length));
    }
    final dolgu = (4 - bayt.length % 4) % 4;
    govde
      ..add(bayt)
      ..add(Uint8List(dolgu));
    konum += bayt.length + dolgu;
  }
  final baslik = Uint8List(128);
  final v = ByteData.sublistView(baslik)
    ..setUint32(0, konum)
    ..setUint32(8, 0x02100000);
  void yaz(int o, String s) => baslik.setAll(o, ascii.encode(s));
  yaz(12, 'mntr');
  yaz(16, 'RGB ');
  yaz(20, 'XYZ ');
  yaz(36, 'acsp');
  v
    ..setInt32(68, (0.9642 * 65536).round())
    ..setInt32(72, 65536)
    ..setInt32(76, (0.8249 * 65536).round());
  return (BytesBuilder()
        ..add(baslik)
        ..add(tablo.toBytes())
        ..add(govde.toBytes()))
      .toBytes();
}

double _us(double t, double g) => math.pow(t, g).toDouble();

Uint8List _u32(int v) => (ByteData(4)..setUint32(0, v)).buffer.asUint8List();

Uint8List _s15(double v) =>
    (ByteData(4)..setInt32(0, (v * 65536).round())).buffer.asUint8List();
