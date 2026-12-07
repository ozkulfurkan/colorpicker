import 'dart:convert';
import 'dart:typed_data';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/features/aktarim/veri/windows1254.dart';

/// İçe aktarma sınırları (TASARIM 13.4.1; KARARLAR K5 dışa aktarma).
abstract final class AktarimSinirlari {
  /// Tek CSV dosyası (ZIP içindeki de) en çok 5 MB.
  static const int csvBaytEnCok = 5 * 1024 * 1024;

  /// Başlık hariç, boş olmayan veri satırı.
  static const int satirEnCok = 20000;

  /// Seçilen ZIP dosyası en çok 20 MB.
  static const int zipBaytEnCok = 20 * 1024 * 1024;

  /// ZIP'teki okunan CSV'lerin açılmış toplamı en çok 50 MB.
  static const int zipAcilmisEnCok = 50 * 1024 * 1024;

  /// ZIP'te bakılan en çok girdi sayısı (dizin bombasına karşı).
  static const int zipGirdiEnCok = 1000;

  /// Ekranda gösterilen en çok hata (TASARIM 13.4).
  static const int ekrandaHataEnCok = 100;
}

/// Dosyanın tamamı okunamadı; [neden] ekranda gösterilir (13.4.1).
final class CsvOkumaHatasi implements Exception {
  const CsvOkumaHatasi(this.neden);

  final String neden;

  @override
  String toString() => neden;
}

/// Bir veri satırı. [satirNo] Excel'deki satır numarasıdır: başlık 1, ilk
/// veri satırı 2; çok satırlı hücre tek satır sayılır, boş satırlar
/// atlanır ama numarayı ilerletir.
final class CsvSatiri {
  const CsvSatiri(this.satirNo, this.hucreler);

  final int satirNo;
  final List<String> hucreler;
}

/// Okunmuş CSV: ayırıcı, ham başlık hücreleri ve boş olmayan veri satırları.
final class CsvTablo {
  const CsvTablo({
    required this.ayirici,
    required this.baslik,
    required this.satirlar,
  });

  /// `;`, `,` ya da sekme.
  final String ayirici;
  final List<String> baslik;
  final List<CsvSatiri> satirlar;

  /// Bu dosyada ondalık ayırıcı virgül mü (`;` ve sekme dosyaları)?
  bool get ondalikVirgul => ayirici != ',';
}

/// Baytları metne çevirir (13.5.1): UTF-8 BOM varsa atılır ve UTF-8
/// okunur; BOM yoksa UTF-8 denenir, geçersizse Windows-1254. UTF-16 ya da
/// NUL baytı olan (ikili) dosya [CsvOkumaHatasi].
String csvMetniCoz(Uint8List bayt) {
  if (bayt.length >= 2 &&
      ((bayt[0] == 0xFF && bayt[1] == 0xFE) ||
          (bayt[0] == 0xFE && bayt[1] == 0xFF))) {
    throw const CsvOkumaHatasi(Metinler.csvOkunamadi);
  }
  if (bayt.contains(0)) throw const CsvOkumaHatasi(Metinler.csvOkunamadi);
  final bom =
      bayt.length >= 3 && bayt[0] == 0xEF && bayt[1] == 0xBB && bayt[2] == 0xBF;
  if (bom) {
    try {
      return utf8.decode(Uint8List.sublistView(bayt, 3));
    } on FormatException {
      throw const CsvOkumaHatasi(Metinler.csvOkunamadi);
    }
  }
  try {
    return utf8.decode(bayt);
  } on FormatException {
    return windows1254Coz(bayt);
  }
}

/// CSV baytlarını okur (13.5.1): boyut sınırı, kodlama, başlıktan ayırıcı
/// tanıma, RFC 4180 tırnaklı ve çok satırlı alanlar, CRLF / LF / CR, boş
/// satır atlama, satır sınırı. Okunamazsa [CsvOkumaHatasi].
CsvTablo csvOku(Uint8List bayt) {
  if (bayt.length > AktarimSinirlari.csvBaytEnCok) {
    throw const CsvOkumaHatasi(Metinler.aktarimDosyaCokBuyuk);
  }
  final metin = csvMetniCoz(bayt);
  final ayirici = _ayiriciBul(metin);
  final kayitlar = _ayristir(metin, ayirici);
  if (kayitlar.isEmpty || _bosMu(kayitlar.first.hucreler)) {
    throw const CsvOkumaHatasi(Metinler.csvOkunamadi);
  }
  return CsvTablo(
    ayirici: ayirici,
    baslik: kayitlar.first.hucreler,
    satirlar: kayitlar.sublist(1),
  );
}

/// Ayırıcı başlık satırından (ilk fiziksel satır) tanınır: `;` varsa `;`,
/// yoksa `,`, yoksa sekme; hiçbiri yoksa (tek sütun) `;`.
String _ayiriciBul(String metin) {
  var son = metin.indexOf(RegExp('[\r\n]'));
  if (son < 0) son = metin.length;
  final ilk = metin.substring(0, son);
  if (ilk.contains(';')) return ';';
  if (ilk.contains(',')) return ',';
  if (ilk.contains('\t')) return '\t';
  return ';';
}

bool _bosMu(List<String> hucreler) => hucreler.every((h) => h.trim().isEmpty);

/// Kayıtları ayrıştırır. İlk kayıt (başlık) her zaman döner; sonrakilerden
/// tamamen boş olanlar atlanır. Kapanmamış tırnak ya da sınırı aşan satır
/// sayısı [CsvOkumaHatasi].
List<CsvSatiri> _ayristir(String metin, String ayirici) {
  final ayiriciKod = ayirici.codeUnitAt(0);
  const tirnak = 0x22, cr = 0x0D, lf = 0x0A;
  final kayitlar = <CsvSatiri>[];
  var hucreler = <String>[];
  final hucre = StringBuffer();
  var tirnakta = false;
  var satirNo = 1;
  var veriSatiri = 0;
  var kayitBasladi = false;

  void hucreBitir() {
    hucreler.add(hucre.toString());
    hucre.clear();
  }

  void kayitBitir() {
    hucreBitir();
    if (kayitlar.isEmpty || !_bosMu(hucreler)) {
      if (kayitlar.isNotEmpty) {
        veriSatiri++;
        if (veriSatiri > AktarimSinirlari.satirEnCok) {
          throw const CsvOkumaHatasi(Metinler.satirCokFazla);
        }
      }
      kayitlar.add(CsvSatiri(satirNo, hucreler));
    }
    hucreler = <String>[];
    satirNo++;
    kayitBasladi = false;
  }

  final n = metin.length;
  var i = 0;
  while (i < n) {
    final c = metin.codeUnitAt(i);
    if (tirnakta) {
      if (c == tirnak) {
        if (i + 1 < n && metin.codeUnitAt(i + 1) == tirnak) {
          hucre.writeCharCode(tirnak);
          i += 2;
          continue;
        }
        tirnakta = false;
        i++;
        continue;
      }
      if (c == cr) {
        // Hücre içindeki CRLF / CR → LF.
        hucre.writeCharCode(lf);
        i += (i + 1 < n && metin.codeUnitAt(i + 1) == lf) ? 2 : 1;
        continue;
      }
      hucre.writeCharCode(c);
      i++;
      continue;
    }
    if (c == tirnak && hucre.isEmpty) {
      tirnakta = true;
      kayitBasladi = true;
      i++;
      continue;
    }
    if (c == ayiriciKod) {
      hucreBitir();
      kayitBasladi = true;
      i++;
      continue;
    }
    if (c == cr || c == lf) {
      kayitBitir();
      i += (c == cr && i + 1 < n && metin.codeUnitAt(i + 1) == lf) ? 2 : 1;
      continue;
    }
    hucre.writeCharCode(c);
    kayitBasladi = true;
    i++;
  }
  if (tirnakta) throw const CsvOkumaHatasi(Metinler.csvOkunamadi);
  if (kayitBasladi || hucre.isNotEmpty) kayitBitir();
  return kayitlar;
}

/// Formül enjeksiyonu koruması (13.5.1): metin hücresi `=`, `+`, `-`, `@`,
/// sekme ya da CR ile başlıyorsa başına `'` eklenir. Bu karakterden önce
/// zaten `'`'ler varsa (`'=x`, `''-a`) da bir `'` daha eklenir; böylece
/// [formulKorumasiniKaldir] gidiş-dönüşte metni bozmaz (G-603).
String formulKoru(String metin) => _formulOnu(metin) >= 0 ? "'$metin" : metin;

/// [formulKoru]'nun tersi: metin bir ya da daha çok `'` ve ardından bu
/// karakterlerden biriyle başlıyorsa baştaki tek `'` atılır.
String formulKorumasiniKaldir(String metin) =>
    _formulOnu(metin) > 0 ? metin.substring(1) : metin;

/// Metin `'*` ve ardından formül karakteriyle başlıyorsa baştaki `'`
/// sayısı; değilse -1.
int _formulOnu(String metin) {
  var i = 0;
  while (i < metin.length && metin.codeUnitAt(i) == 0x27) {
    i++;
  }
  return i < metin.length && _formulBaslangici.contains(metin.codeUnitAt(i))
      ? i
      : -1;
}

/// `=`, `+`, `-`, `@`, sekme, CR.
const Set<int> _formulBaslangici = {0x3D, 0x2B, 0x2D, 0x40, 0x09, 0x0D};

/// CSV yazar (13.5.1): UTF-8 BOM, `;` ayırıcı, CRLF; ayırıcı, tırnak ya da
/// satır sonu içeren hücre `"…"` içinde, içteki `"` → `""`. Hücre içeriği
/// (formül koruması, sayı biçimi) çağıranın işidir.
Uint8List csvYaz(List<List<String>> satirlar) {
  final metin = StringBuffer();
  for (final _ in csvYazAdimlari(satirlar, metin)) {}
  return csvBaytlari(metin);
}

/// [csvYaz]'ın parça parça hâli (UI-7): satırları [metin]'e yazar, her
/// 1000 satırda bir ara verir. Sonra [csvBaytlari].
Iterable<void> csvYazAdimlari(
  Iterable<List<String>> satirlar,
  StringBuffer metin,
) sync* {
  var i = 0;
  for (final satir in satirlar) {
    metin.write(satir.map(_hucreYaz).join(';'));
    metin.write('\r\n');
    if (++i % 1000 == 0) yield null;
  }
}

/// UTF-8 BOM + [metin].
Uint8List csvBaytlari(StringBuffer metin) =>
    Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8.encode('$metin')]);

String _hucreYaz(String hucre) {
  if (hucre.contains(RegExp('[;"\r\n]'))) {
    return '"${hucre.replaceAll('"', '""')}"';
  }
  return hucre;
}
