// Supabase depolarının entegrasyon testleri için ortak kurulum
// (docs/BULUT.md 6, CI `veritabani-test`).
//
// Testler yalnız yerel Supabase'e (supabase start) karşı çalışır; ortam
// değişkenleri yoksa atlanır (`flutter test` yerelde ve CI'ın ana işinde
// bunları atlar). Anahtarlar yerel CLI'nin herkesçe bilinen geliştirme
// anahtarlarıdır, gizli değildir; depoya yazılmaz, `supabase status -o env`
// ile okunur:
//
//   eval "$(supabase status -o env | sed 's/^/export SUPABASE_TEST_/')"
//   flutter test test/bulut_entegrasyon
//
// Her test çalışması kendi rastgele yönetici ve izleyici kullanıcısını auth
// admin API ile açar ve kayıt kodlarına rastgele bir ek koyar: veritabanı
// paylaşılır, testler birbirinin kaydına dokunmaz.

import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:renk_recetesi/core/bulut/yenileme.dart';

final Map<String, String> _ortam = Platform.environment;

String? get _adres => _ortam['SUPABASE_TEST_API_URL'];
String? get _anonAnahtar => _ortam['SUPABASE_TEST_ANON_KEY'];
String? get _servisAnahtari => _ortam['SUPABASE_TEST_SERVICE_ROLE_KEY'];

/// Yerel Supabase yoksa atlama nedeni; varsa `false`.
Object get supabaseYoksaAtla {
  final hazir = (_adres ?? '').isNotEmpty &&
      (_anonAnahtar ?? '').isNotEmpty &&
      (_servisAnahtari ?? '').isNotEmpty;
  if (!hazir) {
    // CI'da (veritabani-test) atlanmak yerine kırmızı olsun.
    if (_ortam['SUPABASE_TEST_ZORUNLU'] == '1') {
      throw StateError('SUPABASE_TEST_* tanımlı değil');
    }
    return 'Yerel Supabase yok (SUPABASE_TEST_* tanımlı değil)';
  }
  final host = Uri.parse(_adres!).host;
  // Güvenlik: yalnız yerel yığın; gerçek projeye karşı asla çalışmaz.
  if (host != '127.0.0.1' && host != 'localhost') {
    return 'SUPABASE_TEST_API_URL yerel değil; testler atlandı';
  }
  return false;
}

final Random _rastgele = Random();

/// Bu çalışmaya özgü kısa ek (kodlar en çok 20 karakter, [A-Z0-9._-]).
final String calismaEki =
    _rastgele.nextInt(0x7fffffff).toRadixString(36).toUpperCase();

int _sayac = 0;

/// Benzersiz kod: `<onek>-<ek><sayaç>` (≤ 20 karakter).
String benzersizKod(String onek) {
  _sayac++;
  final kod = '$onek-$calismaEki$_sayac';
  return kod.length <= 20 ? kod : kod.substring(kod.length - 20);
}

SupabaseClient _istemci(String anahtar) => SupabaseClient(
      _adres!,
      anahtar,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );

SupabaseClient? _yonetim;
SupabaseClient get _yonetimIstemcisi =>
    _yonetim ??= _istemci(_servisAnahtari!);

/// Yeni kullanıcı açar, rolünü verir (`null`: profili silinir) ve oturum
/// açmış istemciyi döndürür.
///
/// Yönetici, yazabilmek için iki adımlı doğrulamayı da geçer ([ikinciAdim]
/// `false` ise yalnız parolayla girmiş kalır).
Future<SupabaseClient> kullaniciIstemcisi(
  String? rol, {
  bool ikinciAdim = true,
}) async {
  final eposta =
      'test-${rol ?? 'profilsiz'}-$calismaEki-${_sayac++}@ornek.test';
  const parola = 'yerel-test-parolasi-1';
  final yanit = await _yonetimIstemcisi.auth.admin.createUser(
    AdminUserAttributes(email: eposta, password: parola, emailConfirm: true),
  );
  final id = yanit.user!.id;
  if (rol == null) {
    await _yonetimIstemcisi.from('profil').delete().eq('kullanici_id', id);
  } else {
    await _yonetimIstemcisi
        .from('profil')
        .update({'rol': rol}).eq('kullanici_id', id);
  }
  final istemci = _istemci(_anonAnahtar!);
  await istemci.auth.signInWithPassword(email: eposta, password: parola);
  if (rol == 'yonetici' && ikinciAdim) {
    final kurulum = await istemci.auth.mfa.enroll();
    await istemci.auth.mfa.challengeAndVerify(
      factorId: kurulum.id,
      code: totpKodu(kurulum.totp!.secret),
    );
  }
  return istemci;
}

/// Oturumsuz istemci (yalnız herkese açık anahtar).
SupabaseClient anonIstemci() => _istemci(_anonAnahtar!);

/// RFC 6238 TOTP kodu (SHA-1, 30 sn, 6 hane): doğrulama uygulamasının işi.
String totpKodu(String anahtar, {DateTime? zaman}) {
  const alfabe = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';
  final baytlar = <int>[];
  var tampon = 0;
  var bit = 0;
  for (final h in anahtar.replaceAll('=', '').split('')) {
    tampon = (tampon << 5) | alfabe.indexOf(h);
    bit += 5;
    if (bit >= 8) {
      bit -= 8;
      baytlar.add((tampon >> bit) & 0xff);
      tampon &= (1 << bit) - 1;
    }
  }
  final adim =
      (zaman ?? DateTime.now()).millisecondsSinceEpoch ~/ 1000 ~/ 30;
  final sayac = ByteData(8)..setUint64(0, adim);
  final ozet =
      Hmac(sha1, baytlar).convert(sayac.buffer.asUint8List()).bytes;
  final k = ozet.last & 0xf;
  final sayi = ByteData.sublistView(Uint8List.fromList(ozet)).getUint32(k) &
      0x7fffffff;
  return (sayi % 1000000).toString().padLeft(6, '0');
}

/// Servis rolüyle (RLS'siz) doğrudan okuma: depodan bağımsız doğrulama.
SupabaseClient get yonetimIstemcisi => _yonetimIstemcisi;

/// Testlerde kullanılan yenileyici.
Yenileyici yeniYenileyici() => Yenileyici();
