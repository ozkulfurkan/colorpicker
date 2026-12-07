/// Kullanıcının rolü (`profil.rol`, docs/BULUT.md 2).
enum Rol {
  /// Ekler, düzenler, arşivler, içe/dışa aktarır (Furkan).
  yonetici,

  /// Yalnız görür (çalışanlar).
  izleyici;

  /// Veritabanındaki metinden; tanınmayan değer `null` (yetkisiz sayılır).
  static Rol? metindenOku(Object? deger) => switch (deger) {
        'yonetici' => Rol.yonetici,
        'izleyici' => Rol.izleyici,
        _ => null,
      };
}

/// Açık oturumun kullanıcısı.
final class Oturum {
  const Oturum({required this.kullaniciId, required this.eposta});

  final String kullaniciId;
  final String eposta;

  @override
  bool operator ==(Object other) =>
      other is Oturum &&
      other.kullaniciId == kullaniciId &&
      other.eposta == eposta;

  @override
  int get hashCode => Object.hash(kullaniciId, eposta);
}

/// Girişin neden yapılamadığı (TASARIM 15.1 hata kartı).
enum GirisHatasiTuru {
  /// E-posta ya da parola yanlış.
  yanlisBilgi,

  /// İnternet yok / sunucuya ulaşılamıyor.
  baglantiYok,

  /// Hesap kapatılmış ya da rolü (profili) yok.
  hesapEtkinDegil,

  /// Çok fazla deneme.
  cokFazlaDeneme,

  /// Diğer sunucu hataları.
  diger,
}

/// Giriş başarısız; [tur] ekranda Türkçe metne çevrilir.
final class GirisHatasi implements Exception {
  const GirisHatasi(this.tur);

  final GirisHatasiTuru tur;

  @override
  String toString() => 'GirisHatasi($tur)';
}
