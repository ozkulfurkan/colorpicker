import 'dart:io';
import 'dart:typed_data';

/// [bayt]'ı yeni bir geçici klasörde [ad] adıyla yazar, [islem]'e dosya
/// yolunu verir ve iş bitince (hata olsa da) klasörü siler (G-605).
Future<T> geciciDosyaIle<T>(
  String ad,
  Uint8List bayt,
  Future<T> Function(String yol) islem,
) async {
  final klasor = await Directory.systemTemp.createTemp('paylasim');
  try {
    final yol = '${klasor.path}${Platform.pathSeparator}$ad';
    await File(yol).writeAsBytes(bayt, flush: true);
    return await islem(yol);
  } finally {
    try {
      await klasor.delete(recursive: true);
    } on FileSystemException {
      // Silinemezse sistem geçici klasörü zamanla temizler.
    }
  }
}
