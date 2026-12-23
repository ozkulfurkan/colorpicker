import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:renk_recetesi/core/bulut/bulut_ayarlari.dart';
import 'package:renk_recetesi/features/oturum/oturum_saglayicilari.dart';

/// Supabase istemcisi. `main`'de başlatılmış olmalı (ayar yoksa uygulama
/// bu sağlayıcıya hiç ulaşmaz: "Yapılandırma eksik"). Testlerde depolar
/// bellek depolarıyla değiştirildiği için bu sağlayıcı okunmaz.
final supabaseIstemcisiProvider = Provider<SupabaseClient>(
  (ref) => Supabase.instance.client,
);

/// Oturumdaki kullanıcının kimliği; depo sağlayıcıları ve kullanıcı
/// verisini bellekte tutan sağlayıcılar (son arama, öneri, bekleyen
/// fotoğraf, süzgeç) bunu izler. Çıkışta (ya da kullanıcı değişince) hepsi
/// yeniden kurulur: bellekteki veri ve fotoğraf önbelleği atılır
/// (docs/BULUT.md 2, 5). Bulut ayarı yoksa (testler, "Yapılandırma eksik")
/// oturum okunmaz, `null`.
final oturumKullanicisiProvider = Provider<String?>((ref) {
  if (!ref.watch(bulutAyarlariProvider).tamam) return null;
  return ref.watch(oturumProvider.select((d) => d.oturum?.kullaniciId));
});
