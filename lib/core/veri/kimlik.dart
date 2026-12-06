import 'dart:math';

final Random _rastgele = Random.secure();

/// Yeni bir UUID v4 üretir (ör. `3f2b8c1e-9a4d-4e2f-8b1a-0c5d7e9f1a2b`).
///
/// Ek paket kullanılmaz; rastgelelik `Random.secure()` ile sağlanır
/// (web'de tarayıcının `crypto.getRandomValues` kaynağı).
String yeniKimlik() {
  final baytlar = List<int>.generate(16, (_) => _rastgele.nextInt(256));
  // Sürüm 4 (rastgele) ve RFC 4122 varyant bitleri.
  baytlar[6] = (baytlar[6] & 0x0f) | 0x40;
  baytlar[8] = (baytlar[8] & 0x3f) | 0x80;
  final onaltilik =
      baytlar.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${onaltilik.substring(0, 8)}-'
      '${onaltilik.substring(8, 12)}-'
      '${onaltilik.substring(12, 16)}-'
      '${onaltilik.substring(16, 20)}-'
      '${onaltilik.substring(20)}';
}

/// UUID v4 biçimini doğrulayan düzenli ifade (küçük harf).
final RegExp uuidV4Deseni = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
);
