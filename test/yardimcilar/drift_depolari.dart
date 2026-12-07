import 'package:flutter_riverpod/misc.dart' show Override;

import 'package:renk_recetesi/core/veri/veritabani.dart';
import 'package:renk_recetesi/core/veri/veritabani_provider.dart';
import 'package:renk_recetesi/features/aktarim/veri/aktarim_deposu_provider.dart';
import 'package:renk_recetesi/features/aktarim/veri/drift_aktarim_deposu.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme_deposu_provider.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/drift_baz_malzeme_deposu.dart';
import 'package:renk_recetesi/features/fotograflar/veri/drift_fotograf_deposu.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf_deposu_provider.dart';
import 'package:renk_recetesi/features/pigmentler/veri/drift_pigment_deposu.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment_deposu_provider.dart';
import 'package:renk_recetesi/features/receteler/veri/drift_recete_deposu.dart';
import 'package:renk_recetesi/features/receteler/veri/recete_deposu_provider.dart';

/// Ekranları yerel Drift depolarıyla açmak için (bellek içi SQLite). Uygulama
/// artık Supabase depolarını kullanır (docs/BULUT.md 5); Drift depoları
/// yalnız taşıma için kalır ve bu testlerle sınanır.
List<Override> driftDepoOverrides(Veritabani db) => [
      veritabaniProvider.overrideWithValue(db),
      bazMalzemeDeposuProvider.overrideWithValue(DriftBazMalzemeDeposu(db)),
      pigmentDeposuProvider.overrideWithValue(DriftPigmentDeposu(db)),
      receteDeposuProvider.overrideWithValue(DriftReceteDeposu(db)),
      fotografDeposuProvider.overrideWithValue(DriftFotografDeposu(db)),
      aktarimDeposuProvider.overrideWithValue(DriftAktarimDeposu(db)),
    ];
