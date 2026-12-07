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
/// sınırlar): ZIP ≤ 20 MB; klasördeki, `..` içeren, gizli (`.` ile
/// başlayan), şifreli ve CSV olmayan girdiler yok sayılır; tek CSV ≤ 5 MB
/// (aşan girdi [ZipCsv.hata] ile döner); açılmış toplam ≤ 50 MB. Açma,
/// arşivin bildirdiği boyutla sınırlıdır (yalan söyleyen başlık açılırken
/// yakalanır). Hiç CSV yoksa ya da arşiv bozuksa [CsvOkumaHatasi].
List<ZipCsv> zipAc(Uint8List bayt) {
  if (bayt.length > AktarimSinirlari.zipBaytEnCok) {
    throw const CsvOkumaHatasi(Metinler.zipCokBuyuk);
  }
  final Archive arsiv;
  try {
    arsiv = ZipDecoder().decodeBytes(bayt);
  } catch (_) {
    throw const CsvOkumaHatasi(Metinler.zipOkunamadi);
  }
  if (arsiv.length > AktarimSinirlari.zipGirdiEnCok) {
    throw const CsvOkumaHatasi(Metinler.zipOkunamadi);
  }
  final sonuc = <ZipCsv>[];
  var toplam = 0;
  for (final girdi in arsiv) {
    final ad = girdi.name;
    if (!girdi.isFile || !_koktekiCsvMi(ad)) continue;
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
      // `archive` açmayı bildirilen boyutla sınırlar; aşan veri hata atar.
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
