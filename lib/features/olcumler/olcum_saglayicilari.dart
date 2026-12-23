import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/core/bulut/supabase_istemcisi.dart';
import 'package:renk_recetesi/core/bulut/yenileme.dart';
import 'package:renk_recetesi/features/olcumler/veri/olcum.dart';
import 'package:renk_recetesi/features/olcumler/veri/olcum_deposu.dart';
import 'package:renk_recetesi/features/olcumler/veri/supabase_olcum_deposu.dart';

final olcumDeposuProvider = Provider<OlcumDeposu>((ref) {
  ref.watch(oturumKullanicisiProvider);
  return SupabaseOlcumDeposu(
    ref.watch(supabaseIstemcisiProvider),
    ref.watch(yenileyiciProvider),
  );
});

/// Reçetenin ölçümleri (geçerli ilk).
final receteOlcumleriProvider =
    StreamProvider.autoDispose.family<List<CihazOlcum>, String>(
  (ref, receteId) => ref.watch(olcumDeposuProvider).izle(receteId),
);

/// Yeni ölçümlerin varsayılanları (Ayarlar'dan değişir).
final olcumVarsayilaniProvider = StreamProvider<OlcumVarsayilani>(
  (ref) => ref.watch(olcumDeposuProvider).varsayilaniIzle(),
);
