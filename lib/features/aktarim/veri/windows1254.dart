/// Windows-1254 (Türkçe) kod sayfasını çözer (TASARIM 13.5.1).
///
/// Eski Türkçe Excel'in "CSV (virgülle ayrılmış)" seçeneği bu kodlamayla
/// yazar. 0x00–0x7F ASCII'dir; 0xA0–0xFF Latin-1'dir, yalnız altı Türkçe
/// harf farklıdır; 0x80–0x9F tablodadır. Tanımsız baytlar U+FFFD olur.
String windows1254Coz(List<int> baytlar) {
  final kodlar = List<int>.filled(baytlar.length, 0);
  for (var i = 0; i < baytlar.length; i++) {
    final b = baytlar[i];
    if (b < 0x80) {
      kodlar[i] = b;
    } else if (b < 0xA0) {
      kodlar[i] = _ust80[b - 0x80];
    } else {
      kodlar[i] = switch (b) {
        0xD0 => 0x011E, // Ğ
        0xDD => 0x0130, // İ
        0xDE => 0x015E, // Ş
        0xF0 => 0x011F, // ğ
        0xFD => 0x0131, // ı
        0xFE => 0x015F, // ş
        _ => b,
      };
    }
  }
  return String.fromCharCodes(kodlar);
}

const int _yok = 0xFFFD;

/// 0x80–0x9F.
const List<int> _ust80 = [
  0x20AC, _yok, 0x201A, 0x0192, 0x201E, 0x2026, 0x2020, 0x2021, //
  0x02C6, 0x2030, 0x0160, 0x2039, 0x0152, _yok, _yok, _yok, //
  _yok, 0x2018, 0x2019, 0x201C, 0x201D, 0x2022, 0x2013, 0x2014, //
  0x02DC, 0x2122, 0x0161, 0x203A, 0x0153, _yok, _yok, 0x0178, //
];
