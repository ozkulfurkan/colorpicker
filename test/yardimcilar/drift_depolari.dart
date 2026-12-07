import 'package:flutter_riverpod/misc.dart' show Override;

import 'package:renk_recetesi/core/veri/veritabani.dart';
import 'package:renk_recetesi/core/veri/veritabani_provider.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme_deposu_provider.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/drift_baz_malzeme_deposu.dart';

/// Ekranları yerel Drift depolarıyla açmak için (bellek içi SQLite). Uygulama
/// artık Supabase depolarını kullanır (docs/BULUT.md 5); Drift depoları
/// yalnız taşıma için kalır ve bu testlerle sınanır.
List<Override> driftDepoOverrides(Veritabani db) => [
      veritabaniProvider.overrideWithValue(db),
      bazMalzemeDeposuProvider.overrideWithValue(DriftBazMalzemeDeposu(db)),
    ];
