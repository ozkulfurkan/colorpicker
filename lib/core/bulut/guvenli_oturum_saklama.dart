import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Oturum bilgisini mobilde güvenli depoda tutar (iOS Keychain, Android
/// Keystore ile şifreli; docs/BULUT.md 5). Web'de kullanılmaz: tarayıcıda
/// güvenli depo yoktur, orada Supabase'in varsayılanı (localStorage) ve katı
/// CSP geçerlidir.
///
/// Kayıt yalnız bu cihazda kalır: iCloud Keychain'e eşitlenmez, yedekle başka
/// cihaza taşınmaz. Depo okunamazsa (ör. anahtar geçersiz) oturum yok
/// sayılır; kullanıcı yeniden giriş yapar.
final class GuvenliOturumSaklama extends LocalStorage {
  const GuvenliOturumSaklama({FlutterSecureStorage? depo})
      : _depo = depo ??
            const FlutterSecureStorage(
              iOptions: IOSOptions(
                accessibility: KeychainAccessibility.first_unlock_this_device,
              ),
            );

  static const String anahtar = 'bulut_oturumu';

  final FlutterSecureStorage _depo;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> hasAccessToken() async => await accessToken() != null;

  @override
  Future<String?> accessToken() async {
    try {
      return await _depo.read(key: anahtar);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> persistSession(String persistSessionString) =>
      _depo.write(key: anahtar, value: persistSessionString);

  @override
  Future<void> removePersistedSession() => _depo.delete(key: anahtar);
}
