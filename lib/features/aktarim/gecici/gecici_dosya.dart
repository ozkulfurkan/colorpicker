// Paylaşım için geçici dosya (G-605): iOS'ta kendi geçici dosyamızı yazıp
// paylaşım bitince sileriz. Web'de dosya sistemi yok.
export 'gecici_dosya_yok.dart' if (dart.library.io) 'gecici_dosya_io.dart';
