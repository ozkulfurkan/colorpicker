import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/core/bulut/supabase_istemcisi.dart';
import 'package:renk_recetesi/core/bulut/yenileme.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme_deposu.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/supabase_baz_malzeme_deposu.dart';

/// Ekranlar yalnız [BazMalzemeDeposu] arayüzünü görür. Veri Supabase'de
/// (docs/BULUT.md 5); Drift deposu yalnız taşıma için kalır. Oturum
/// değişince (çıkış) depo yeniden kurulur. Testlerde bellek deposu verilir.
final bazMalzemeDeposuProvider = Provider<BazMalzemeDeposu>((ref) {
  ref.watch(oturumKullanicisiProvider);
  return SupabaseBazMalzemeDeposu(
    ref.watch(supabaseIstemcisiProvider),
    ref.watch(yenileyiciProvider),
  );
});
