/// Uygulamanın yolları (go_router).
abstract final class Yollar {
  static const String kok = '/';
  static const String receteler = '/receteler';
  static const String pigmentler = '/pigmentler';
  static const String renkBul = '/renk-bul';

  /// Arşivlenen reçeteler (Reçeteler sekmesinin dalında).
  static const String receteArsiv = '/receteler/arsiv';

  /// Yeni reçete formu (kök gezginde, alt menüsüz).
  static const String receteYeni = '/receteler/yeni';

  /// Reçete detayı (Reçeteler sekmesinin dalında).
  static String receteDetay(String id) =>
      '/receteler/${Uri.encodeComponent(id)}';

  /// Reçete düzenleme formu (kök gezginde, alt menüsüz).
  static String receteDuzenle(String id) =>
      '/receteler/${Uri.encodeComponent(id)}/duzenle';

  /// Fotoğraf ekle sihirbazı (kök gezginde, alt menüsüz; TASARIM 10.3).
  static String fotografEkle(String receteId) =>
      '/receteler/${Uri.encodeComponent(receteId)}/fotograf-ekle';

  /// Fotoğraf detayı (Reçeteler sekmesinin dalında; TASARIM 10.7).
  static String fotografDetay(String receteId, String fotografId) =>
      '/receteler/${Uri.encodeComponent(receteId)}'
      '/fotograflar/${Uri.encodeComponent(fotografId)}';

  /// Arşivlenen pigmentler (Pigmentler sekmesinin dalında).
  static const String pigmentArsiv = '/pigmentler/arsiv';

  /// Yeni pigment formu (kök gezginde, alt menüsüz).
  static const String pigmentYeni = '/pigmentler/yeni';

  /// Pigment düzenleme formu (kök gezginde, alt menüsüz).
  static String pigmentDuzenle(String id) =>
      '/pigmentler/${Uri.encodeComponent(id)}';

  /// Ayarlar (kök gezginde, alt menüsüz; TASARIM 8).
  static const String ayarlar = '/ayarlar';

  static const String bazMalzemeler = '/ayarlar/baz-malzemeler';
  static const String bazMalzemeArsiv = '/ayarlar/baz-malzemeler/arsiv';
  static const String bazMalzemeYeni = '/ayarlar/baz-malzemeler/yeni';

  static String bazMalzemeDuzenle(String id) =>
      '/ayarlar/baz-malzemeler/${Uri.encodeComponent(id)}';
}
