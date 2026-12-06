/// Uygulamanın yolları (go_router).
abstract final class Yollar {
  static const String kok = '/';
  static const String receteler = '/receteler';
  static const String pigmentler = '/pigmentler';
  static const String renkBul = '/renk-bul';

  /// Arşivlenen pigmentler (Pigmentler sekmesinin dalında).
  static const String pigmentArsiv = '/pigmentler/arsiv';

  /// Yeni pigment formu (kök gezginde, alt menüsüz).
  static const String pigmentYeni = '/pigmentler/yeni';

  /// Pigment düzenleme formu (kök gezginde, alt menüsüz).
  static String pigmentDuzenle(String id) =>
      '/pigmentler/${Uri.encodeComponent(id)}';
}
