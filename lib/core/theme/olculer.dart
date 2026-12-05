/// Boşluk ölçeği (docs/TASARIM.md 3.1). Değerler mantıksal pikseldir.
abstract final class Bosluk {
  static const double b1 = 4;
  static const double b2 = 8;
  static const double b3 = 12;
  static const double b4 = 16;
  static const double b6 = 24;
  static const double b8 = 32;
  static const double b12 = 48;
}

/// Köşe yarıçapları (docs/TASARIM.md 3.2).
abstract final class Kose {
  static const double kXs = 4;
  static const double kSm = 8;
  static const double kMd = 12;
  static const double kLg = 16;
  static const double kTam = 999;
}

/// Diğer boyutlar (docs/TASARIM.md 3.1 ve 3.3).
abstract final class Olculer {
  /// Web'de içerik en çok bu genişlikte olur ve ortalanır.
  static const double icerikEnGenis = 640;

  /// Liste ve menü ikonları.
  static const double ikon = 24;

  /// Boş ve hata durumundaki büyük ikon.
  static const double buyukIkon = 48;

  /// Buton yüksekliği ve en küçük dokunma alanı.
  static const double butonYuksekligi = 48;
}
