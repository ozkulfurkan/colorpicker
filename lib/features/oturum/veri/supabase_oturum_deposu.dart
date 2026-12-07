import 'dart:async';

import 'package:http/http.dart' show ClientException;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:renk_recetesi/core/bulut/bulut_hatasi.dart';
import 'package:renk_recetesi/features/oturum/veri/oturum.dart';
import 'package:renk_recetesi/features/oturum/veri/oturum_deposu.dart';

/// Supabase Auth (e-posta + parola) ve `profil` tablosu (docs/BULUT.md 2, 5).
///
/// Oturum `supabase_flutter`'ın varsayılan depolamasında kalıcıdır ve
/// erişim anahtarı kendiliğinden yenilenir. Kayıt ve parola sıfırlama
/// uygulamada yoktur.
final class SupabaseOturumDeposu implements OturumDeposu {
  SupabaseOturumDeposu(this._istemci);

  final SupabaseClient _istemci;

  GoTrueClient get _auth => _istemci.auth;

  static Oturum? _oturum(Session? s) {
    final kullanici = s?.user;
    if (kullanici == null) return null;
    return Oturum(kullaniciId: kullanici.id, eposta: kullanici.email ?? '');
  }

  @override
  Oturum? get mevcut => _oturum(_auth.currentSession);

  @override
  Stream<Oturum?> get degisiklikler => _auth.onAuthStateChange
      .map((durum) => _oturum(durum.session))
      // Yenileme hataları akışa hata olarak da düşer; oturum kapanırsa
      // ayrıca `signedOut` gelir, bu yüzden hatalar yutulur.
      .handleError((Object _) {});

  @override
  Future<Oturum> girisYap({
    required String eposta,
    required String parola,
  }) async {
    final AuthResponse yanit;
    try {
      yanit = await _auth.signInWithPassword(email: eposta, password: parola);
    } catch (hata) {
      throw GirisHatasi(girisHatasiTuru(hata));
    }
    final oturum = _oturum(yanit.session);
    if (oturum == null) throw const GirisHatasi(GirisHatasiTuru.diger);
    return oturum;
  }

  @override
  Future<void> cikisYap() async {
    try {
      // Yerel oturum sunucu yanıtından önce silinir (gotrue).
      await _auth.signOut();
    } catch (_) {
      // Sunucuya ulaşılamadı; cihazdaki oturum zaten silindi.
    }
  }

  @override
  Future<Rol?> rolGetir(String kullaniciId) async {
    try {
      final satir = await _istemci
          .from('profil')
          .select('rol')
          .eq('kullanici_id', kullaniciId)
          .maybeSingle();
      return satir == null ? null : Rol.metindenOku(satir['rol']);
    } catch (hata) {
      throw bulutHatasi(hata);
    }
  }
}

/// Supabase Auth hatasını giriş ekranının hata türüne çevirir
/// (TASARIM 15.1). Ayrıntı (sunucu mesajı) gösterilmez.
GirisHatasiTuru girisHatasiTuru(Object hata) {
  if (hata is AuthRetryableFetchException) return GirisHatasiTuru.baglantiYok;
  if (hata is AuthException) {
    final kod = hata.code;
    if (kod == 'invalid_credentials') {
      return GirisHatasiTuru.yanlisBilgi;
    }
    if (kod == ErrorCode.userBanned.code ||
        kod == ErrorCode.userNotFound.code ||
        kod == ErrorCode.emailNotConfirmed.code) {
      return GirisHatasiTuru.hesapEtkinDegil;
    }
    if (kod == ErrorCode.overRequestRateLimit.code ||
        hata.statusCode == '429') {
      return GirisHatasiTuru.cokFazlaDeneme;
    }
    // Eski sunucular kod göndermeyebilir: 400 + "Invalid login credentials".
    if (hata.statusCode == '400' &&
        hata.message.toLowerCase().contains('invalid login credentials')) {
      return GirisHatasiTuru.yanlisBilgi;
    }
    if (kod == null && hata.statusCode == null) {
      // İstek hiç yapılamadı (ağ).
      return GirisHatasiTuru.baglantiYok;
    }
    return GirisHatasiTuru.diger;
  }
  if (hata is TimeoutException || hata is ClientException) {
    return GirisHatasiTuru.baglantiYok;
  }
  return GirisHatasiTuru.diger;
}
