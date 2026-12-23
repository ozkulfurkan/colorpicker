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

/// Oturumun iki adımlı doğrulama durumu (docs/BULUT.md 2). Yazma yetkisi
/// veritabanında da ikinci adıma bağlıdır; ekran yalnız yol gösterir.
enum IkinciAdim {
  /// Kod girilmiş ya da bu hesapta gerekmiyor (izleyici).
  tamam,

  /// Kurulu; bu oturumda kod henüz girilmedi.
  kodGerekli,

  /// Yönetici hesabında henüz kurulmamış.
  kurulumGerekli,
}

/// Yeni başlatılan TOTP kurulumu. Anahtar gizlidir: yalnız ekranda
/// gösterilir, saklanmaz, günlüğe yazılmaz.
final class IkinciAdimKurulumu {
  const IkinciAdimKurulumu({
    required this.anahtar,
    required this.adres,
    this.yenilendi = false,
  });

  /// Doğrulama uygulamasına elle yazılabilen anahtar.
  final String anahtar;

  /// Karekodun içeriği (`otpauth://…`).
  final String adres;

  /// Yarım kalmış bir kurulumun yerine geçti (ör. sayfa yenilendi): eski
  /// anahtarla uygulamaya eklenen kayıt artık çalışmaz.
  final bool yenilendi;

  @override
  String toString() => 'IkinciAdimKurulumu(gizli)';
}

enum IkinciAdimHatasiTuru { yanlisKod, baglantiYok, cokFazlaDeneme, diger }

/// Kod doğrulanamadı ya da kurulum başlatılamadı.
final class IkinciAdimHatasi implements Exception {
  const IkinciAdimHatasi(this.tur);

  final IkinciAdimHatasiTuru tur;

  @override
  String toString() => 'IkinciAdimHatasi($tur)';
}
