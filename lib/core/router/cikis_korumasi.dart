import 'dart:async';

/// Formdan çıkmadan önce sorulacak soru: `true` → çıkılabilir.
typedef CikisSorusu = Future<bool> Function();

/// Kaydedilmemiş değişiklik koruması (UI-101).
///
/// Form ekranı açıkken sorusunu buraya kaydeder; form yollarının
/// `GoRoute.onExit` geri çağrısı [cikilabilirMi] ile bu soruyu sorar.
/// Böylece web'de tarayıcının geri tuşu ve adres değişikliği de
/// "Kaydetmeden çıkılsın mı?" diyaloğundan geçer. Uygulama içi geri
/// (`PopScope`) ile aynı soru kullanıldığı için diyalog iki kez çıkmaz.
///
/// Kök gezginde aynı anda tek form açık olduğundan tek yuva yeterlidir.
abstract final class CikisKorumasi {
  static CikisSorusu? _soru;

  /// Formun sorusunu kaydeder (önceki varsa yerini alır).
  static void kaydet(CikisSorusu soru) => _soru = soru;

  /// Kayıtlı soru [soru] ise kaldırır.
  static void kaldir(CikisSorusu soru) {
    if (_soru == soru) _soru = null;
  }

  /// `GoRoute.onExit` için: kayıtlı soru yoksa hemen `true`.
  static FutureOr<bool> cikilabilirMi() {
    final soru = _soru;
    if (soru == null) return true;
    return soru();
  }
}
