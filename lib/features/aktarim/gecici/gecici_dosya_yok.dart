import 'dart:typed_data';

/// Web: dosya sistemi yok; paylaşım tarayıcı indirmesiyle yapılır.
Future<T> geciciDosyaIle<T>(
  String ad,
  Uint8List bayt,
  Future<T> Function(String yol) islem,
) =>
    throw UnsupportedError('Geçici dosya yalnız iOS içindir.');
