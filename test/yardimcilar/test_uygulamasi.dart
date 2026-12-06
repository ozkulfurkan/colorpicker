import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/app.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme_deposu.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme_deposu_provider.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment_deposu.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment_deposu_provider.dart';

import 'bellek_baz_malzeme_deposu.dart';
import 'bellek_pigment_deposu.dart';

/// Testlerde uygulamanın kökü. Pigment ve baz malzeme depoları bellekteki
/// sahte depolarla değiştirilir; gerçek (dosyalı) veritabanı açılmaz.
Widget testUygulamasi({
  PigmentDeposu? pigmentDeposu,
  BazMalzemeDeposu? bazMalzemeDeposu,
}) =>
    ProviderScope(
      overrides: [
        pigmentDeposuProvider
            .overrideWithValue(pigmentDeposu ?? BellekPigmentDeposu()),
        bazMalzemeDeposuProvider
            .overrideWithValue(bazMalzemeDeposu ?? BellekBazMalzemeDeposu()),
      ],
      child: const RenkRecetesiUygulamasi(),
    );
