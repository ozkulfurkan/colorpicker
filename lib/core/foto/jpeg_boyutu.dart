// Kayıtlı JPEG'in boyutunu yalnız başlıktan okur (pikselleri çözmeden).
//
// Fotoğraf detayında işaretleri (bölge, zemin noktası) doğru yere çizmek
// için gerekir; saf Dart, senkron.

import 'dart:typed_data';

/// JPEG başlığındaki (SOF) genişlik ve yükseklik; okunamazsa `null`.
(int genislik, int yukseklik)? jpegBoyutu(Uint8List b) {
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
    final sof = isaret >= 0xC0 &&
        isaret <= 0xCF &&
        isaret != 0xC4 &&
        isaret != 0xC8 &&
        isaret != 0xCC;
    if (sof) {
      if (i + 8 >= b.length) return null;
      final yukseklik = (b[i + 5] << 8) | b[i + 6];
      final genislik = (b[i + 7] << 8) | b[i + 8];
      if (genislik <= 0 || yukseklik <= 0) return null;
      return (genislik, yukseklik);
    }
    i += 2 + uzunluk;
  }
  return null;
}
