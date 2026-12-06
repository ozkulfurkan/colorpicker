// JPEG/PNG başlığını pikselleri çözmeden okur.
//
// - [jpegBoyutu]: fotoğraf detayında işaretleri (bölge, zemin noktası) doğru
//   yere çizmek için.
// - [jpegBasligiOku], [pngBasligiOku]: hazırlamada `image` paketine vermeden
//   önce bellek bütçesi denetimi (G-401).
// - [jpegTemizMi]: depoya yazılacak baytın meta verisiz, tek kareli JPEG
//   olduğunun hafif denetimi (G-402).
//
// Saf Dart, senkron. Her adımda en az bir bayt ilerler, dizin sınırları
// denetlidir.

import 'dart:typed_data';

/// JPEG SOF başlığı: boyut ve SOF işareti (0xC0 taban, 0xC2 ilerlemeli…).
typedef JpegBasligi = ({int genislik, int yukseklik, int sof});

/// SOF işareti ilerlemeli (SOF2, SOF6, SOF10, SOF14) mi?
bool jpegIlerlemeliMi(int sof) =>
    sof == 0xC2 || sof == 0xC6 || sof == 0xCA || sof == 0xCE;

bool _sofMu(int isaret) =>
    isaret >= 0xC0 &&
    isaret <= 0xCF &&
    isaret != 0xC4 &&
    isaret != 0xC8 &&
    isaret != 0xCC;

/// İlk SOF segmentini okur; bulunamaz ya da başlık bozuksa `null`. Boyut 0
/// olabilir (çağıran denetler).
JpegBasligi? jpegBasligiOku(Uint8List b) {
  if (b.length < 4 || b[0] != 0xFF || b[1] != 0xD8) return null;
  var i = 2;
  while (i + 3 < b.length) {
    if (b[i] != 0xFF) return null;
    final isaret = b[i + 1];
    // Dolgu baytları.
    if (isaret == 0xFF) {
      i++;
      continue;
    }
    // Uzunluğu olmayan işaretler.
    if (isaret == 0xD8 ||
        (isaret >= 0xD0 && isaret <= 0xD7) ||
        isaret == 0x01) {
      i += 2;
      continue;
    }
    if (isaret == 0xD9 || isaret == 0xDA) return null;
    final uzunluk = (b[i + 2] << 8) | b[i + 3];
    if (uzunluk < 2) return null;
    if (_sofMu(isaret)) {
      if (i + 8 >= b.length) return null;
      return (
        yukseklik: (b[i + 5] << 8) | b[i + 6],
        genislik: (b[i + 7] << 8) | b[i + 8],
        sof: isaret,
      );
    }
    i += 2 + uzunluk;
  }
  return null;
}

/// JPEG başlığındaki (SOF) genişlik ve yükseklik; okunamazsa `null`.
(int genislik, int yukseklik)? jpegBoyutu(Uint8List b) {
  final s = jpegBasligiOku(b);
  if (s == null || s.genislik <= 0 || s.yukseklik <= 0) return null;
  return (s.genislik, s.yukseklik);
}

/// PNG IHDR: boyut, bit derinliği ve renk türü.
typedef PngBasligi = ({int genislik, int yukseklik, int bit, int renkTuru});

/// PNG imzasından sonraki ilk parça IHDR ise okur; değilse `null`.
PngBasligi? pngBasligiOku(Uint8List b) {
  // 8 imza + 4 uzunluk + 4 "IHDR" + 13 veri.
  if (b.length < 8 + 8 + 13) return null;
  if (b[12] != 0x49 || b[13] != 0x48 || b[14] != 0x44 || b[15] != 0x52) {
    return null;
  }
  int u32(int i) =>
      (b[i] << 24 | b[i + 1] << 16 | b[i + 2] << 8 | b[i + 3]) & 0xFFFFFFFF;
  return (
    genislik: u32(16),
    yukseklik: u32(20),
    bit: b[24],
    renkTuru: b[25],
  );
}

/// PNG renk türünün çözülmüş kanal sayısı (palet 3 sayılır: RGB'ye açılır).
/// Bilinmeyen tür için 4 (en kötü durum).
int pngKanalSayisi(int renkTuru) => switch (renkTuru) {
      0 => 1,
      2 => 3,
      3 => 3,
      4 => 2,
      6 => 4,
      _ => 4,
    };

/// Depoya yazılacak JPEG temiz mi (G-402)? SOI'den SOS'a kadar yalnız APP0
/// (JFIF), DQT, SOFn, DHT ve DRI izinli; APP1–APP15 (EXIF/XMP/ICC…), COM
/// ve diğerleri ret. Tek SOF olmalı, boyutu [genislik] × [yukseklik] ile
/// eşleşmeli; dosya EOI ile bitmeli. Pikseller çözülmez.
bool jpegTemizMi(Uint8List b, {required int genislik, required int yukseklik}) {
  if (b.length < 6 || b[0] != 0xFF || b[1] != 0xD8) return false;
  if (b[b.length - 2] != 0xFF || b[b.length - 1] != 0xD9) return false;
  var i = 2;
  var sofSayisi = 0;
  while (i + 3 < b.length) {
    if (b[i] != 0xFF) return false;
    final isaret = b[i + 1];
    final uzunluk = (b[i + 2] << 8) | b[i + 3];
    if (uzunluk < 2 || i + 2 + uzunluk > b.length) return false;
    if (isaret == 0xDA) {
      return sofSayisi == 1;
    }
    if (_sofMu(isaret)) {
      if (uzunluk < 8) return false;
      sofSayisi++;
      final y = (b[i + 5] << 8) | b[i + 6];
      final x = (b[i + 7] << 8) | b[i + 8];
      if (x != genislik || y != yukseklik) return false;
    } else if (isaret == 0xE0) {
      // Yalnız JFIF ("JFIF\0"); JFXX küçük resmi vb. ret.
      if (uzunluk < 7 ||
          b[i + 4] != 0x4A ||
          b[i + 5] != 0x46 ||
          b[i + 6] != 0x49 ||
          b[i + 7] != 0x46 ||
          b[i + 8] != 0) {
        return false;
      }
    } else if (!(isaret == 0xDB || isaret == 0xC4 || isaret == 0xDD)) {
      return false;
    }
    i += 2 + uzunluk;
  }
  return false;
}
