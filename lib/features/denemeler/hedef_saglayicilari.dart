import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/core/bulut/supabase_istemcisi.dart';
import 'package:renk_recetesi/core/bulut/yenileme.dart';
import 'package:renk_recetesi/features/denemeler/veri/hedef_deposu.dart';
import 'package:renk_recetesi/features/denemeler/veri/supabase_hedef_deposu.dart';
import 'package:renk_recetesi/features/fotograflar/veri/supabase_fotograf_deposu.dart';

final hedefDeposuProvider = Provider<HedefDeposu>((ref) {
  ref.watch(oturumKullanicisiProvider); // çıkışta önbellek atılır
  final istemci = ref.watch(supabaseIstemcisiProvider);
  final yenileyici = ref.watch(yenileyiciProvider);
  return SupabaseHedefDeposu(
    istemci,
    yenileyici,
    SupabaseFotografDeposu(istemci, yenileyici),
  );
});

final hedefFotografiProvider =
    FutureProvider.autoDispose.family<Uint8List, String>(
  (ref, id) => ref.watch(hedefDeposuProvider).fotografGetir(id),
);
