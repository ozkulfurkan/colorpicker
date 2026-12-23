import 'package:file_selector/file_selector.dart'
    show XTypeGroup, openFiles;
import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

export 'package:image_picker/image_picker.dart' show XFile;

/// Fotoğrafın kaynağı (TASARIM 10.2).
enum FotografKaynagi { kamera, galeri }

/// Kamera izni reddedildi (iOS). Arayüz "Kamera izni gerekli" diyaloğunu
/// gösterir (TASARIM 10.9).
final class KameraIzniHatasi implements Exception {
  const KameraIzniHatasi();
}

/// Fotoğraflar arşivi izni reddedildi (iOS, `photo_access_denied`). Galeri
/// izinsiz PHPicker ile açıldığı için olağan durumda oluşmaz; oluşursa
/// arayüz "Fotoğraf izni gerekli" diyaloğunu gösterir (TASARIM 10.9, G-404).
final class GaleriIzniHatasi implements Exception {
  const GaleriIzniHatasi();
}

/// Fotoğraf seçici arayüzü: ekranlar `image_picker`'ı doğrudan görmez;
/// testler platform kanalı olmadan sahte seçici verir.
abstract interface class FotografSecici {
  /// "Kamera mı galeri mi" alt sayfası gösterilsin mi? iOS'ta evet; web'de
  /// hayır (dosya seçici doğrudan açılır, TASARIM 10.2).
  bool get kaynakSecimiVar;

  /// Cihazda kamera var mı (simülatörde yok)?
  bool get kameraVar;

  /// Fotoğrafı seçer; iptal edilirse `null`. Kamera izni yoksa
  /// [KameraIzniHatasi], fotoğraflar izni yoksa [GaleriIzniHatasi].
  Future<XFile?> sec(FotografKaynagi kaynak);

  /// Birden çok fotoğraf (toplu yükleme); iptalde boş liste. iOS galerisi
  /// dosya adını vermez; [dosyalardan] seçilince ad korunur.
  Future<List<XFile>> cokluSec({required bool dosyalardan});

  /// Uygulamanın sistem ayarlarını açar (iOS kamera izni için).
  Future<void> ayarlariAc();
}

/// `image_picker` ile gerçek seçici. Fotoğraf küçültülmeden ve yeniden
/// sıkıştırılmadan istenir; hazırlama (EXIF yönü, 1600 px, EXIF silme)
/// `fotografiHazirlaArkaPlanda` ile yapılır (B13).
class ImagePickerFotografSecici implements FotografSecici {
  ImagePickerFotografSecici([ImagePicker? secici])
      : _secici = secici ?? ImagePicker();

  final ImagePicker _secici;

  @override
  bool get kaynakSecimiVar => !kIsWeb;

  @override
  bool get kameraVar {
    if (kIsWeb) return false;
    try {
      return _secici.supportsImageSource(ImageSource.camera);
    } catch (_) {
      return false;
    }
  }

  @override
  Future<XFile?> sec(FotografKaynagi kaynak) async {
    try {
      return await _secici.pickImage(
        source: switch (kaynak) {
          FotografKaynagi.kamera => ImageSource.camera,
          FotografKaynagi.galeri => ImageSource.gallery,
        },
        // G-404: `true` iOS'ta galeri için bütün Fotoğraflar arşivine izin
        // ister. `false` ile izinsiz PHPicker kullanılır; çekim tarihi
        // dosyanın EXIF'inde çoğunlukla yine vardır, yoksa hazırlama zamanı
        // kullanılır (`cekimTarihiExiften` false; TASARIM 10.6).
        requestFullMetadata: false,
      );
    } on PlatformException catch (h) {
      if (h.code == 'camera_access_denied') throw const KameraIzniHatasi();
      if (h.code == 'photo_access_denied') throw const GaleriIzniHatasi();
      rethrow;
    }
  }

  static const XTypeGroup _resimler = XTypeGroup(
    label: 'JPEG / PNG',
    extensions: ['jpg', 'jpeg', 'png'],
    mimeTypes: ['image/jpeg', 'image/png'],
    uniformTypeIdentifiers: ['public.jpeg', 'public.png'],
  );

  @override
  Future<List<XFile>> cokluSec({required bool dosyalardan}) async {
    // Android'de `file_selector` bütün seçimi belleğe alır (100 fotoğrafta
    // çöker). `image_picker` orada sistemin dosya seçicisini açar, dosyaları
    // akışla kopyalar ve adlarını korur; iki seçenek de onu kullanır.
    if (dosyalardan && defaultTargetPlatform != TargetPlatform.android ||
        kIsWeb) {
      return openFiles(acceptedTypeGroups: const [_resimler]);
    }
    try {
      return await _secici.pickMultiImage(
        requestFullMetadata: false,
        limit: 100,
      );
    } on PlatformException catch (h) {
      if (h.code == 'photo_access_denied') throw const GaleriIzniHatasi();
      rethrow;
    }
  }

  @override
  Future<void> ayarlariAc() async {
    if (kIsWeb) return;
    await launchUrl(Uri.parse('app-settings:'));
  }
}

/// Ekranların kullandığı seçici; testlerde sahte seçiciyle değiştirilir.
final fotografSeciciProvider = Provider<FotografSecici>(
  (ref) => ImagePickerFotografSecici(),
);
