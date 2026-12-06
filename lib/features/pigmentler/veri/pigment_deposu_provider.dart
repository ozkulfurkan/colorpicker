import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/core/veri/veritabani_provider.dart';
import 'package:renk_recetesi/features/pigmentler/veri/drift_pigment_deposu.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment_deposu.dart';

/// Ekranlar yalnız [PigmentDeposu] arayüzünü görür.
final pigmentDeposuProvider = Provider<PigmentDeposu>(
  (ref) => DriftPigmentDeposu(ref.watch(veritabaniProvider)),
);
