import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/core/veri/veritabani_provider.dart';
import 'package:renk_recetesi/features/receteler/veri/drift_recete_deposu.dart';
import 'package:renk_recetesi/features/receteler/veri/recete_deposu.dart';

/// Ekranlar yalnız [ReceteDeposu] arayüzünü görür.
final receteDeposuProvider = Provider<ReceteDeposu>(
  (ref) => DriftReceteDeposu(ref.watch(veritabaniProvider)),
);
