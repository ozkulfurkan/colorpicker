import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/app.dart';
import 'package:renk_recetesi/core/veri/yeniden_deneme.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme_deposu.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme_deposu_provider.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment_deposu.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment_deposu_provider.dart';
import 'package:renk_recetesi/features/receteler/veri/recete_deposu.dart';
import 'package:renk_recetesi/features/receteler/veri/recete_deposu_provider.dart';

import 'bellek_baz_malzeme_deposu.dart';
import 'bellek_pigment_deposu.dart';
import 'bellek_recete_deposu.dart';

/// Testlerde uygulamanın kökü. Pigment, baz malzeme ve reçete depoları
/// bellekteki sahte depolarla değiştirilir; gerçek (dosyalı) veritabanı
/// açılmaz. Reçete deposu verilmezse verilen (ya da yeni) pigment ve baz
/// depolarını okuyan boş bir bellek deposu kullanılır.
Widget testUygulamasi({
  PigmentDeposu? pigmentDeposu,
  BazMalzemeDeposu? bazMalzemeDeposu,
  ReceteDeposu? receteDeposu,
}) {
  final pigmentler = pigmentDeposu ?? BellekPigmentDeposu();
  final bazlar = bazMalzemeDeposu ?? BellekBazMalzemeDeposu();
  return ProviderScope(
    retry: yenidenDenemeYok,
    overrides: [
      pigmentDeposuProvider.overrideWithValue(pigmentler),
      bazMalzemeDeposuProvider.overrideWithValue(bazlar),
      receteDeposuProvider.overrideWithValue(
        receteDeposu ??
            BellekReceteDeposu(pigmentler: pigmentler, bazlar: bazlar),
      ),
    ],
    child: const RenkRecetesiUygulamasi(),
  );
}
