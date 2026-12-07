import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/core/bulut/supabase_istemcisi.dart';
import 'package:renk_recetesi/core/bulut/yenileme.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf_deposu.dart';
import 'package:renk_recetesi/features/fotograflar/veri/supabase_fotograf_deposu.dart';

/// Ekranlar yalnız [FotografDeposu] arayüzünü görür. Veri Supabase'de
/// (docs/BULUT.md 5); Drift deposu yalnız taşıma için kalır. Oturum
/// değişince (çıkış) depo yeniden kurulur. Testlerde bellek deposu verilir.
final fotografDeposuProvider = Provider<FotografDeposu>((ref) {
  ref.watch(oturumKullanicisiProvider);
  return SupabaseFotografDeposu(
    ref.watch(supabaseIstemcisiProvider),
    ref.watch(yenileyiciProvider),
  );
});
