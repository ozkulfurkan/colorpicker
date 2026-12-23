import 'dart:async';

import 'package:renk_recetesi/features/oturum/veri/oturum.dart';

/// Oturum ve rol kaynağı. Bugün Supabase Auth + `profil` tablosu;
/// testlerde bellekteki sahte depo.
abstract interface class OturumDeposu {
  /// Şu anki oturum (açılışta kayıtlı oturum geri yüklenmiş olur).
  Oturum? get mevcut;

  /// Oturum değişiklikleri: yeni oturum ya da `null` (çıkış, süresi dolmuş
  /// ya da iptal edilmiş oturum).
  Stream<Oturum?> get degisiklikler;

  /// E-posta + parola ile giriş; başarısızsa [GirisHatasi].
  Future<Oturum> girisYap({required String eposta, required String parola});

  /// Çıkış. Sunucuya ulaşılamasa da cihazdaki oturum silinir; hata atmaz.
  Future<void> cikisYap();

  /// [kullaniciId]'nin rolü; profil yoksa `null` (hesap etkin değil).
  /// Okunamazsa (bağlantı vb.) hata atar.
  FutureOr<Rol?> rolGetir(String kullaniciId);

  /// Açık oturumun iki adımlı doğrulama durumu. Yöneticide zorunludur;
  /// izleyicide yalnız kendisi kurduysa kod istenir.
  FutureOr<IkinciAdim> ikinciAdim(Rol rol);

  /// Yeni TOTP kurulumu başlatır (yarım kalan eskisi silinir); başarısızsa
  /// [IkinciAdimHatasi].
  Future<IkinciAdimKurulumu> ikinciAdimKur();

  /// 6 haneli kodu doğrular: başlatılmış kurulum varsa onu tamamlar, yoksa
  /// kurulu olanla girişi tamamlar. Başarısızsa [IkinciAdimHatasi].
  Future<void> ikinciAdimDogrula(String kod);
}
