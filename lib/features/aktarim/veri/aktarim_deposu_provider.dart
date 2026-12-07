import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/core/bulut/supabase_istemcisi.dart';
import 'package:renk_recetesi/core/bulut/yenileme.dart';
import 'package:renk_recetesi/features/aktarim/veri/aktarim_deposu.dart';
import 'package:renk_recetesi/features/aktarim/veri/supabase_aktarim_deposu.dart';

/// Ekranlar yalnız [AktarimDeposu] arayüzünü görür. Veri Supabase'de
/// (docs/BULUT.md 5); Drift deposu yalnız taşıma için kalır. Oturum
/// değişince (çıkış) depo yeniden kurulur. Testlerde bellek deposu verilir.
final aktarimDeposuProvider = Provider<AktarimDeposu>((ref) {
  ref.watch(oturumKullanicisiProvider);
  return SupabaseAktarimDeposu(
    ref.watch(supabaseIstemcisiProvider),
    ref.watch(yenileyiciProvider),
  );
});
