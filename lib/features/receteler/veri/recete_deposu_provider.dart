import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/core/bulut/supabase_istemcisi.dart';
import 'package:renk_recetesi/core/bulut/yenileme.dart';
import 'package:renk_recetesi/features/receteler/veri/recete_deposu.dart';
import 'package:renk_recetesi/features/receteler/veri/supabase_recete_deposu.dart';

/// Ekranlar yalnız [ReceteDeposu] arayüzünü görür. Veri Supabase'de
/// (docs/BULUT.md 5); Drift deposu yalnız taşıma için kalır. Oturum
/// değişince (çıkış) depo yeniden kurulur. Testlerde bellek deposu verilir.
final receteDeposuProvider = Provider<ReceteDeposu>((ref) {
  ref.watch(oturumKullanicisiProvider);
  return SupabaseReceteDeposu(
    ref.watch(supabaseIstemcisiProvider),
    ref.watch(yenileyiciProvider),
  );
});
