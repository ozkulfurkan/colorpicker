import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/core/veri/veritabani_provider.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme_deposu.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/drift_baz_malzeme_deposu.dart';

/// Ekranlar yalnız [BazMalzemeDeposu] arayüzünü görür.
final bazMalzemeDeposuProvider = Provider<BazMalzemeDeposu>(
  (ref) => DriftBazMalzemeDeposu(ref.watch(veritabaniProvider)),
);
