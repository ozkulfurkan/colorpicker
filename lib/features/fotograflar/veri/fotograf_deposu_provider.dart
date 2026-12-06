import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/core/veri/veritabani_provider.dart';
import 'package:renk_recetesi/features/fotograflar/veri/drift_fotograf_deposu.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf_deposu.dart';

/// Ekranlar yalnız [FotografDeposu] arayüzünü görür.
final fotografDeposuProvider = Provider<FotografDeposu>(
  (ref) => DriftFotografDeposu(ref.watch(veritabaniProvider)),
);
