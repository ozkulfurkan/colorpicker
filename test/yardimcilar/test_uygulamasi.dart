import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/app.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment_deposu.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment_deposu_provider.dart';

import 'bellek_pigment_deposu.dart';

/// Testlerde uygulamanın kökü. Pigment deposu bellekteki sahte depoyla
/// değiştirilir; gerçek (dosyalı) veritabanı açılmaz.
Widget testUygulamasi({PigmentDeposu? pigmentDeposu}) => ProviderScope(
      overrides: [
        pigmentDeposuProvider
            .overrideWithValue(pigmentDeposu ?? BellekPigmentDeposu()),
      ],
      child: const RenkRecetesiUygulamasi(),
    );
