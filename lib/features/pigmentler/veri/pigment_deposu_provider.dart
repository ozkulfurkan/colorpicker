import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/core/bulut/supabase_istemcisi.dart';
import 'package:renk_recetesi/core/bulut/yenileme.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment_deposu.dart';
import 'package:renk_recetesi/features/pigmentler/veri/supabase_pigment_deposu.dart';

/// Ekranlar yalnız [PigmentDeposu] arayüzünü görür. Veri Supabase'de
/// (docs/BULUT.md 5); Drift deposu yalnız taşıma için kalır. Oturum
/// değişince (çıkış) depo yeniden kurulur. Testlerde bellek deposu verilir.
final pigmentDeposuProvider = Provider<PigmentDeposu>((ref) {
  ref.watch(oturumKullanicisiProvider);
  return SupabasePigmentDeposu(
    ref.watch(supabaseIstemcisiProvider),
    ref.watch(yenileyiciProvider),
  );
});
