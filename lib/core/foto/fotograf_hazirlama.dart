// Seçilen fotoğrafı kaydetmeye hazırlar (KARARLAR B13, K3; TASARIM 10.2,
// 10.9): tür ve boyut denetimi, çözme, EXIF yönü, çekim tarihi, küçültme ve
// meta verisiz JPEG.
//
// Saf Dart (`package:image`); iOS ve web'de aynı kod. Ağır iş
// [fotografiHazirlaArkaPlanda] ile ayrı isolate'te yapılır (web'de
// `compute` aynı iş parçacığında çalışır).

import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute;
import 'package:image/image.dart' as img;

import 'package:renk_recetesi/core/foto/jpeg_boyutu.dart';
import 'package:renk_recetesi/core/foto/renk_profili.dart';
import 'package:renk_recetesi/core/l10n/metinler.dart';

/// Fotoğraf sınırları (KARARLAR K3 başlangıç değerleri, B13).
abstract final class FotografSinirlari {
  /// Seçilen dosya en çok 30 MB (işlemeden önce denetlenir).
  static const int girdiBaytEnCok = 30 * 1024 * 1024;

  /// Hazır fotoğrafın kısa kenarı en az bu kadar piksel olmalı.
  static const int kisaKenarEnAz = 400;

  /// Hazır fotoğrafın uzun kenarı en çok bu kadar piksel.
  static const int uzunKenarEnCok = 1600;

  /// JPEG kalitesi (B13: ~85, ~300 KB).
  static const int jpegKalite = 85;

  /// Çözülecek JPEG en çok bu kadar piksel (sıkıştırma bombasına karşı;
  /// büyük JPEG küçültülerek çözülür).
  static const int jpegPikselEnCok = 120 * 1000 * 1000;

  /// İlerlemeli JPEG'de `image` paketi küçültmeli çözmede de bütün DCT
  /// katsayılarını tutar (piksel × bileşen × 2 bayt); bellek için daha
  /// düşük sınır (G-401). iPhone 48 MP fotoğrafları taban JPEG'dir.
  static const int ilerlemeliJpegPikselEnCok = 50 * 1000 * 1000;

  /// PNG küçültülerek çözülemez; bellek için daha düşük sınır.
  static const int pngPikselEnCok = 40 * 1000 * 1000;

  /// PNG'nin çözülmüş piksel belleği (genişlik × yükseklik × kanal ×
  /// bit/8) en çok bu kadar bayt (G-401; 16 bit RGBA'da ~20 MP, 8 bit
  /// RGB'de 40 MP sınırı aynen kalır).
  static const int pngBellekEnCok = 160 * 1000 * 1000;

  /// Depoya yazılacak hazır dosyanın üst sınırı (1600 px JPEG için bol).
  static const int kayitBaytEnCok = 5 * 1024 * 1024;

  /// Kaydedilen dosyanın türü.
  static const String mime = 'image/jpeg';

  /// EXIF çekim tarihi bu yıldan önceyse geçersiz sayılır.
  static const int cekimTarihiIlkYil = 1990;
}

/// Fotoğraf hazırlama hatası türleri (metinler TASARIM 10.9).
enum FotografHatasi {
  /// Dosya 30 MB'tan büyük (ya da çözülemeyecek kadar çok piksel).
  cokBuyuk,

  /// JPEG ya da PNG değil (HEIC, GIF, WebP…).
  desteklenmeyenTur,

  /// Bozuk ya da çözülemeyen dosya.
  acilamadi,

  /// Kısa kenar 400 px'ten küçük.
  cokKucuk,

  /// Beklenmeyen işleme hatası.
  hazirlanamadi,
}

/// Hazırlama başarısız oldu; [mesaj] doğrudan gösterilebilir (teknik
/// ayrıntı yok).
final class FotografIslemeHatasi implements Exception {
  const FotografIslemeHatasi(this.tur);

  final FotografHatasi tur;

  String get mesaj => switch (tur) {
        FotografHatasi.cokBuyuk => Metinler.dosyaCokBuyuk,
        FotografHatasi.desteklenmeyenTur => Metinler.dosyaTuruDesteklenmiyor,
        FotografHatasi.acilamadi => Metinler.fotografAcilamadi,
        FotografHatasi.cokKucuk => Metinler.fotografCokKucuk,
        FotografHatasi.hazirlanamadi => Metinler.fotografHazirlanamadi,
      };

  @override
  String toString() => 'FotografIslemeHatasi($tur)';
}

/// Kaydetmeye hazır fotoğraf: EXIF/konum/ICC/metin bilgisi olmayan JPEG.
final class HazirFotograf {
  const HazirFotograf({
    required this.bayt,
    required this.genislik,
    required this.yukseklik,
    required this.cekimTarihi,
    required this.cekimTarihiExiften,
    this.kaynakProfil = RenkProfili.yok,
  });

  final Uint8List bayt;
  final int genislik;
  final int yukseklik;

  /// EXIF çekim tarihi (UTC); yoksa ya da geçersizse hazırlama zamanı.
  final DateTime cekimTarihi;

  /// [cekimTarihi] EXIF'ten mi okundu?
  final bool cekimTarihiExiften;

  /// Girdinin renk profili. Display P3 ise pikseller sRGB'ye çevrildi;
  /// çıktı her zaman profilsiz sRGB'dir.
  final RenkProfili kaynakProfil;

  /// Tanınmayan profil (ör. Adobe RGB): pikseller çevrilmeden kaydedildi,
  /// renkler sapabilir (arayüz ileride uyarabilir; ad [kaynakProfil]'de).
  bool get profilDonusturulmedi => kaynakProfil.donusturulemedi;

  String get mime => FotografSinirlari.mime;
}

/// Girdinin türü (ilk baytlardan).
enum _Tur { jpeg, png }

_Tur? _turBul(Uint8List b) {
  if (b.length >= 3 && b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF) {
    return _Tur.jpeg;
  }
  const png = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
  if (b.length >= png.length) {
    var esit = true;
    for (var i = 0; i < png.length; i++) {
      if (b[i] != png[i]) {
        esit = false;
        break;
      }
    }
    if (esit) return _Tur.png;
  }
  return null;
}

/// [girdi]'yi hazırlar (senkron; UI iş parçacığını bloke eder, testler ve
/// isolate içi için). [simdi], EXIF tarihi yoksa kullanılır.
///
/// Sıra: boyut (> 30 MB → [FotografHatasi.cokBuyuk]) → tür (JPEG/PNG
/// değilse [FotografHatasi.desteklenmeyenTur]) → başlık (bozuksa
/// [FotografHatasi.acilamadi]; kısa kenar < 400 → [FotografHatasi.cokKucuk])
/// → çözme (JPEG'de yön çözülürken uygulanır; büyük JPEG 1/2, 1/4, 1/8
/// ölçekte çözülür) → çekim tarihi ve renk profili (meta veri silinmeden)
/// → 8 bit RGB (alfa atılır) → uzun kenar en çok 1600 px (alan ortalaması)
/// → kısa kenar yeniden denetlenir (çok uzun fotoğraf) → Display P3 ise
/// pikseller sRGB'ye çevrilir (küçültmeden sonra, hız için) → meta verisiz
/// JPEG, kalite 85.
HazirFotograf fotografiHazirla(Uint8List girdi, {required DateTime simdi}) {
  if (girdi.length > FotografSinirlari.girdiBaytEnCok) {
    throw const FotografIslemeHatasi(FotografHatasi.cokBuyuk);
  }
  if (girdi.isEmpty) {
    throw const FotografIslemeHatasi(FotografHatasi.acilamadi);
  }
  final tur = _turBul(girdi);
  if (tur == null) {
    throw const FotografIslemeHatasi(FotografHatasi.desteklenmeyenTur);
  }

  // Kendi başlık okuyucumuzla bellek bütçesi: `image` paketi bellek
  // ayırmadan önce (G-401, G-405).
  _bellekButcesiDenetle(girdi, tur);

  img.Image goruntu;
  try {
    goruntu = switch (tur) {
      _Tur.jpeg => _jpegCoz(girdi),
      _Tur.png => _pngCoz(girdi),
    };
  } on FotografIslemeHatasi {
    rethrow;
  } catch (_) {
    throw const FotografIslemeHatasi(FotografHatasi.acilamadi);
  }

  try {
    // Tarih, EXIF yeni görüntüye taşınmadan (silinmeden) önce okunur.
    final exifTarihi = _exifCekimTarihi(goruntu.exif, simdi);
    final profil = renkProfiliBul(goruntu);

    // JPEG çözücü yönü zaten uyguladı (etiket temizlenir); PNG vb. için.
    goruntu = img.bakeOrientation(goruntu);

    if (goruntu.format != img.Format.uint8 ||
        goruntu.numChannels != 3 ||
        goruntu.hasPalette) {
      goruntu = goruntu.convert(format: img.Format.uint8, numChannels: 3);
    }

    final uzun =
        goruntu.width >= goruntu.height ? goruntu.width : goruntu.height;
    if (uzun > FotografSinirlari.uzunKenarEnCok) {
      goruntu = goruntu.width >= goruntu.height
          ? img.copyResize(goruntu,
              width: FotografSinirlari.uzunKenarEnCok,
              interpolation: img.Interpolation.average)
          : img.copyResize(goruntu,
              height: FotografSinirlari.uzunKenarEnCok,
              interpolation: img.Interpolation.average);
    }
    final kisa =
        goruntu.width < goruntu.height ? goruntu.width : goruntu.height;
    if (kisa < FotografSinirlari.kisaKenarEnAz) {
      throw const FotografIslemeHatasi(FotografHatasi.cokKucuk);
    }

    // Yalnız pikseller yeni bir görüntüye kopyalanır: EXIF (konum dahil),
    // ICC profili ve PNG metinleri taşınmaz (B13).
    final pikseller = Uint8List.fromList(goruntu.toUint8List());
    if (profil.tur == RenkProfiliTuru.displayP3) {
      p3tenSrgbyeCevir(pikseller);
    }
    final temiz = img.Image.fromBytes(
      width: goruntu.width,
      height: goruntu.height,
      bytes: pikseller.buffer,
      numChannels: 3,
    );
    final jpeg = img.encodeJpg(temiz, quality: FotografSinirlari.jpegKalite);
    return HazirFotograf(
      bayt: jpeg,
      genislik: temiz.width,
      yukseklik: temiz.height,
      cekimTarihi: exifTarihi ?? _utcMs(simdi),
      cekimTarihiExiften: exifTarihi != null,
      kaynakProfil: profil,
    );
  } on FotografIslemeHatasi {
    rethrow;
  } catch (_) {
    throw const FotografIslemeHatasi(FotografHatasi.hazirlanamadi);
  }
}

img.Image _jpegCoz(Uint8List girdi) {
  final bilgi = img.JpegDecoder().startDecode(girdi);
  if (bilgi == null || bilgi.width <= 0 || bilgi.height <= 0) {
    throw const FotografIslemeHatasi(FotografHatasi.acilamadi);
  }
  _baslikDenetle(bilgi.width, bilgi.height, FotografSinirlari.jpegPikselEnCok);
  // Uzun kenarı 1600'ün altına düşürmeyen en büyük ölçek (1, 2, 4, 8).
  final uzun = bilgi.width > bilgi.height ? bilgi.width : bilgi.height;
  var olcek = 1;
  for (final s in const [8, 4, 2]) {
    if ((uzun + s - 1) ~/ s >= FotografSinirlari.uzunKenarEnCok) {
      olcek = s;
      break;
    }
  }
  final goruntu = img.JpegDecoder(
    maxPixels: FotografSinirlari.jpegPikselEnCok,
    scale: olcek,
  ).decode(girdi);
  if (goruntu == null) {
    throw const FotografIslemeHatasi(FotografHatasi.acilamadi);
  }
  return goruntu;
}

img.Image _pngCoz(Uint8List girdi) {
  final bilgi = img.PngDecoder().startDecode(girdi);
  if (bilgi == null || bilgi.width <= 0 || bilgi.height <= 0) {
    throw const FotografIslemeHatasi(FotografHatasi.acilamadi);
  }
  _baslikDenetle(bilgi.width, bilgi.height, FotografSinirlari.pngPikselEnCok);
  final goruntu =
      img.PngDecoder(maxPixels: FotografSinirlari.pngPikselEnCok).decode(girdi);
  if (goruntu == null) {
    throw const FotografIslemeHatasi(FotografHatasi.acilamadi);
  }
  return goruntu;
}

/// Başlık okunabiliyorsa: kısa kenar < 400 → [FotografHatasi.cokKucuk];
/// bellek bütçesi aşılırsa → [FotografHatasi.cokBuyuk]. Taban JPEG ≤ 120 MP,
/// ilerlemeli JPEG ≤ 50 MP, PNG çözülmüş bellek ≤ 160 MB ve ≤ 40 MP.
/// Başlık okunamazsa karar çözücüye kalır ("açılamadı").
void _bellekButcesiDenetle(Uint8List girdi, _Tur tur) {
  switch (tur) {
    case _Tur.jpeg:
      final b = jpegBasligiOku(girdi);
      if (b == null || b.genislik <= 0 || b.yukseklik <= 0) return;
      _baslikDenetle(
        b.genislik,
        b.yukseklik,
        jpegIlerlemeliMi(b.sof)
            ? FotografSinirlari.ilerlemeliJpegPikselEnCok
            : FotografSinirlari.jpegPikselEnCok,
      );
    case _Tur.png:
      final b = pngBasligiOku(girdi);
      if (b == null || b.genislik <= 0 || b.yukseklik <= 0) return;
      _baslikDenetle(b.genislik, b.yukseklik, FotografSinirlari.pngPikselEnCok);
      final bit = b.bit < 8 ? 8 : b.bit;
      final bellek =
          b.genislik * b.yukseklik * pngKanalSayisi(b.renkTuru) * bit / 8;
      if (bellek > FotografSinirlari.pngBellekEnCok) {
        throw const FotografIslemeHatasi(FotografHatasi.cokBuyuk);
      }
  }
}

void _baslikDenetle(int genislik, int yukseklik, int pikselEnCok) {
  final kisa = genislik < yukseklik ? genislik : yukseklik;
  if (kisa < FotografSinirlari.kisaKenarEnAz) {
    throw const FotografIslemeHatasi(FotografHatasi.cokKucuk);
  }
  // double: web'de (2⁵³ üstü) taşma olmasın.
  if (genislik.toDouble() * yukseklik > pikselEnCok) {
    throw const FotografIslemeHatasi(FotografHatasi.cokBuyuk);
  }
}

DateTime _utcMs(DateTime t) =>
    DateTime.fromMillisecondsSinceEpoch(t.millisecondsSinceEpoch, isUtc: true);

final RegExp _exifTarihDeseni =
    RegExp(r'^(\d{4}):(\d{2}):(\d{2})[ T](\d{2}):(\d{2}):(\d{2})');
final RegExp _exifSaatFarkiDeseni = RegExp(r'^([+-])(\d{2}):(\d{2})$');

/// EXIF çekim tarihi (DateTimeOriginal, yoksa DateTime), UTC. Saat farkı
/// (OffsetTimeOriginal) varsa kullanılır; yoksa cihazın yerel saati sayılır.
/// Biçim bozuksa, 1990'dan önceyse ya da [simdi]'den bir günden fazla
/// ileriyse `null`.
DateTime? _exifCekimTarihi(img.ExifData exif, DateTime simdi) {
  String? metin(img.IfdDirectory ifd, int etiket) {
    final deger = ifd[etiket];
    if (deger == null) return null;
    final s = deger.toString().replaceAll('\u0000', '').trim();
    return s.isEmpty ? null : s;
  }

  final ham = metin(exif.exifIfd, 0x9003) ?? metin(exif.imageIfd, 0x0132);
  if (ham == null) return null;
  final e = _exifTarihDeseni.firstMatch(ham);
  if (e == null) return null;
  final p = [for (var i = 1; i <= 6; i++) int.parse(e[i]!)];
  // Takvimde olmayan gün ya da saat (ör. 31 Şubat, 25:00) reddedilir.
  final takvim = DateTime.utc(p[0], p[1], p[2], p[3], p[4], p[5]);
  if (takvim.month != p[1] ||
      takvim.day != p[2] ||
      takvim.hour != p[3] ||
      takvim.minute != p[4] ||
      takvim.second != p[5]) {
    return null;
  }
  DateTime zaman;
  final fark = metin(exif.exifIfd, 0x9011);
  final f = fark == null ? null : _exifSaatFarkiDeseni.firstMatch(fark);
  if (f != null) {
    final dakika =
        (int.parse(f[2]!) * 60 + int.parse(f[3]!)) * (f[1] == '-' ? -1 : 1);
    zaman = takvim.subtract(Duration(minutes: dakika));
  } else {
    zaman = DateTime(p[0], p[1], p[2], p[3], p[4], p[5]).toUtc();
  }
  if (zaman.year < FotografSinirlari.cekimTarihiIlkYil ||
      zaman.isAfter(simdi.toUtc().add(const Duration(days: 1)))) {
    return null;
  }
  return _utcMs(zaman);
}

/// [fotografiHazirla]'yı ayrı isolate'te çalıştırır (web'de aynı iş
/// parçacığında). Hata [FotografIslemeHatasi] olarak döner.
Future<HazirFotograf> fotografiHazirlaArkaPlanda(
  Uint8List girdi, {
  DateTime Function()? saat,
}) async {
  // 30 MB'lık dosyayı isolate'e kopyalamadan önce reddet.
  if (girdi.length > FotografSinirlari.girdiBaytEnCok) {
    throw const FotografIslemeHatasi(FotografHatasi.cokBuyuk);
  }
  final simdi = (saat ?? DateTime.now)();
  final _HazirlamaSonucu sonuc;
  try {
    sonuc = await compute(_isolateHazirla, (girdi, simdi));
  } catch (_) {
    throw const FotografIslemeHatasi(FotografHatasi.hazirlanamadi);
  }
  final hata = sonuc.hata;
  if (hata != null) throw FotografIslemeHatasi(hata);
  return sonuc.fotograf!;
}

/// Isolate sınırından güvenle geçen sonuç (istisna yerine değer).
final class _HazirlamaSonucu {
  const _HazirlamaSonucu({this.fotograf, this.hata});

  final HazirFotograf? fotograf;
  final FotografHatasi? hata;
}

_HazirlamaSonucu _isolateHazirla((Uint8List, DateTime) is_) {
  try {
    return _HazirlamaSonucu(fotograf: fotografiHazirla(is_.$1, simdi: is_.$2));
  } on FotografIslemeHatasi catch (h) {
    return _HazirlamaSonucu(hata: h.tur);
  } catch (_) {
    return const _HazirlamaSonucu(hata: FotografHatasi.hazirlanamadi);
  }
}
