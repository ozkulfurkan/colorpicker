import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:renk_recetesi/core/bulut/bulut_ayarlari.dart';
import 'package:renk_recetesi/core/bulut/guvenli_oturum_saklama.dart';

/// Supabase istemcisini başlatır (bir kez, `runApp`'ten önce). Kayıtlı
/// oturum (web: localStorage, mobil: Keychain / Keystore) burada geri yüklenir.
///
/// - Adresteki oturum bilgisi okunmaz (`detectSessionInUri: false`): giriş
///   yalnız e-posta + parola ile; bağlantıyla oturum açılmaz.
/// - Günlük kapalı (`debug: false`): istek ayrıntıları konsola yazılmaz.
/// - Realtime kullanılmaz (docs/BULUT.md 5); bağlantı yalnız istekle açılır.
Future<void> bulutuBaslat(BulutAyarlari ayarlar) async {
  await Supabase.initialize(
    url: ayarlar.gecerliAdres!.origin,
    publishableKey: ayarlar.anahtar.trim(),
    debug: false,
    authOptions: const FlutterAuthClientOptions(
      detectSessionInUri: false,
      localStorage: kIsWeb ? null : GuvenliOturumSaklama(),
    ),
  );
}
