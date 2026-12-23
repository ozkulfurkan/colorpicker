import 'dart:typed_data';

/// Hedef numunesinin fotoğrafı (yalnız görsel kayıt). Hedefin kendisi ilk
/// denemesiyle birlikte `ReceteDeposu.ekle` ile yazılır.
abstract interface class HedefDeposu {
  /// Fotoğrafı yükler; yeniden denemede dosya varsa başarılı sayılır.
  Future<void> fotografYukle(String hedefId, Uint8List jpeg);

  Future<Uint8List> fotografGetir(String hedefId);
}
