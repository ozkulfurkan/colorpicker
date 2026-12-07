import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:renk_recetesi/features/oturum/oturum_saglayicilari.dart';

/// Supabase istemcisi. `main`'de başlatılmış olmalı (ayar yoksa uygulama
/// bu sağlayıcıya hiç ulaşmaz: "Yapılandırma eksik"). Testlerde depolar
/// bellek depolarıyla değiştirildiği için bu sağlayıcı okunmaz.
final supabaseIstemcisiProvider = Provider<SupabaseClient>(
  (ref) => Supabase.instance.client,
);

/// Oturumdaki kullanıcının kimliği; depo sağlayıcıları bunu izler. Çıkışta
/// (ya da kullanıcı değişince) depolar yeniden kurulur: bellekteki veri ve
/// fotoğraf önbelleği atılır (docs/BULUT.md 2, 5).
final oturumKullanicisiProvider = Provider<String?>(
  (ref) => ref.watch(oturumProvider.select((d) => d.oturum?.kullaniciId)),
);
