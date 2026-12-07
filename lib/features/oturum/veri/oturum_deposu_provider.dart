import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:renk_recetesi/features/oturum/veri/oturum_deposu.dart';
import 'package:renk_recetesi/features/oturum/veri/supabase_oturum_deposu.dart';

/// Oturum deposu. Supabase `main`'de başlatılmış olmalı (ayar yoksa
/// uygulama bu sağlayıcıya hiç ulaşmaz: "Yapılandırma eksik"). Testlerde
/// sahte depo ile değiştirilir.
final oturumDeposuProvider = Provider<OturumDeposu>(
  (ref) => SupabaseOturumDeposu(Supabase.instance.client),
);
