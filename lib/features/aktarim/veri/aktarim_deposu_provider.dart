import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/core/veri/veritabani_provider.dart';
import 'package:renk_recetesi/features/aktarim/veri/aktarim_deposu.dart';
import 'package:renk_recetesi/features/aktarim/veri/drift_aktarim_deposu.dart';

/// Ekranlar yalnız [AktarimDeposu] arayüzünü görür.
final aktarimDeposuProvider = Provider<AktarimDeposu>(
  (ref) => DriftAktarimDeposu(ref.watch(veritabaniProvider)),
);
