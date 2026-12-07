import 'dart:typed_data';

import 'package:archive/archive.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/features/aktarim/veri/csv.dart';

/// ZIP'ten çıkan bir CSV: kökteki adı ve baytları; ya da okunamadıysa
/// [hata] (ör. 5 MB'tan büyük).
final class ZipCsv {
  const ZipCsv(this.ad, {this.bayt, this.hata});

  final String ad;
  final Uint8List? bayt;
  final String? hata;
}

/// Baytlar ZIP dosyası mı (yerel dosya başlığı ya da boş arşiv imzası)?
bool zipMi(Uint8List bayt) =>
    bayt.length >= 4 &&
    bayt[0] == 0x50 &&
    bayt[1] == 0x4B &&
    ((bayt[2] == 0x03 && bayt[3] == 0x04) ||
        (bayt[2] == 0x05 && bayt[3] == 0x06));

/// ZIP'teki **kökteki** `.csv` dosyalarını açar (TASARIM 13.4.1, siber
/// sınırlar): ZIP ≤ 20 MB. Önce merkezi dizin, hiçbir girdi açılmadan
/// taranır ([_onTara], G-601): 1000'den çok girdi, Unix sembolik bağı ya
/// da bildirilen açılmış toplamı 50 MB'ı aşan arşiv bütünüyle reddedilir.
/// Sonra klasördeki, `..` içeren, gizli (`.` ile başlayan), şifreli
/// (G-602) ve CSV olmayan girdiler yok sayılır; tek CSV ≤ 5 MB (aşan girdi
/// [ZipCsv.hata] ile döner). Açma, arşivin bildirdiği boyutla sınırlıdır ve
/// CRC denetlenir (`verify`); tutmayan girdi [ZipCsv.hata] olur. Hiç CSV
/// yoksa ya da arşiv bozuksa [CsvOkumaHatasi].
List<ZipCsv> zipAc(Uint8List bayt) {
  if (bayt.length > AktarimSinirlari.zipBaytEnCok) {
    throw const CsvOkumaHatasi(Metinler.zipCokBuyuk);
  }
  final sifreli = _onTara(bayt);
  final Archive arsiv;
  try {
    arsiv = ZipDecoder().decodeBytes(bayt, verify: true);
  } catch (_) {
    throw const CsvOkumaHatasi(Metinler.zipOkunamadi);
  }
  final sonuc = <ZipCsv>[];
  var toplam = 0;
  for (final girdi in arsiv) {
    final ad = girdi.name;
    if (!girdi.isFile || !_koktekiCsvMi(ad) || sifreli.contains(ad)) continue;
    if (girdi.size < 0 || girdi.size > AktarimSinirlari.csvBaytEnCok) {
      sonuc.add(ZipCsv(ad, hata: Metinler.aktarimDosyaCokBuyuk));
      continue;
    }
    toplam += girdi.size;
    if (toplam > AktarimSinirlari.zipAcilmisEnCok) {
      throw const CsvOkumaHatasi(Metinler.zipIcerikCokBuyuk);
    }
    final Uint8List icerik;
    try {
      // `archive` açmayı bildirilen boyutla sınırlar ve (verify) CRC'yi
      // denetler; aşan ya da tutmayan veri hata atar.
      final cikti = OutputMemoryStream();
      girdi.decompress(cikti);
      icerik = cikti.getBytes();
    } catch (_) {
      sonuc.add(ZipCsv(ad, hata: Metinler.csvOkunamadi));
      continue;
    }
    if (icerik.length > girdi.size ||
        icerik.length > AktarimSinirlari.csvBaytEnCok) {
      sonuc.add(ZipCsv(ad, hata: Metinler.aktarimDosyaCokBuyuk));
      continue;
    }
    sonuc.add(ZipCsv(ad, bayt: icerik));
  }
  if (sonuc.isEmpty) throw const CsvOkumaHatasi(Metinler.zipOkunamadi);
  return sonuc;
}

/// Merkezi dizini girdileri açmadan tarar (G-601): `archive`'ın
/// `decodeBytes`'ı Unix sembolik bağlarını bildirilen boyutla (≤ 4 GB)
/// hemen açtığı için sınırlar açmadan önce denetlenir. Şifreli girdilerin
/// (genel amaç bayrağı bit 0) adlarını döner; bunlar açılmaz (G-602).
Set<String> _onTara(Uint8List bayt) {
  final sifreli = <String>{};
  var sayi = 0;
  var toplam = 0;
  try {
    for (final b in ZipDirectory()
        .headers(InputMemoryStream(bayt), verify: true, files: false)) {
      if (++sayi > AktarimSinirlari.zipGirdiEnCok) {
        throw const CsvOkumaHatasi(Metinler.zipOkunamadi);
      }
      final unix = b.versionMadeBy >> 8 == 3;
      if (unix && (b.externalFileAttributes >> 16) & 0xF000 == 0xA000) {
        throw const CsvOkumaHatasi(Metinler.zipOkunamadi);
      }
      if (b.generalPurposeBitFlag & 0x1 != 0) sifreli.add(b.filename);
      final boyut = b.uncompressedSize;
      toplam += boyut;
      if (boyut < 0 || toplam > AktarimSinirlari.zipAcilmisEnCok) {
        throw const CsvOkumaHatasi(Metinler.zipIcerikCokBuyuk);
      }
    }
  } on CsvOkumaHatasi {
    rethrow;
  } catch (_) {
    throw const CsvOkumaHatasi(Metinler.zipOkunamadi);
  }
  return sifreli;
}

/// Kökteki, gizli olmayan `.csv` (büyük/küçük harf duyarsız) mı?
bool _koktekiCsvMi(String ad) {
  if (ad.isEmpty || ad.contains('/') || ad.contains('\\')) return false;
  if (ad.contains('..') || ad.startsWith('.')) return false;
  return ad.toLowerCase().endsWith('.csv');
}

/// Dosyaları (ad → bayt, sırayla) tek ZIP'e yazar (deflate).
Uint8List zipYaz(List<(String, Uint8List)> dosyalar, {DateTime? zaman}) {
  final arsiv = Archive();
  for (final (ad, bayt) in dosyalar) {
    final dosya = ArchiveFile.bytes(ad, bayt);
    if (zaman != null) {
      dosya.lastModTime = zaman.millisecondsSinceEpoch ~/ 1000;
    }
    arsiv.add(dosya);
  }
  return ZipEncoder().encodeBytes(arsiv);
}
