import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/app.dart';
import 'package:renk_recetesi/core/veri/yeniden_deneme.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme_deposu.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme_deposu_provider.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_saglayicilari.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_secici.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf_deposu.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf_deposu_provider.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment_deposu.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment_deposu_provider.dart';
import 'package:renk_recetesi/features/receteler/veri/recete_deposu.dart';
import 'package:renk_recetesi/features/receteler/veri/recete_deposu_provider.dart';

import 'bellek_baz_malzeme_deposu.dart';
import 'bellek_fotograf_deposu.dart';
import 'bellek_pigment_deposu.dart';
import 'bellek_recete_deposu.dart';
import 'sahte_fotograf_secici.dart';

/// Testlerde uygulamanın kökü. Pigment, baz malzeme, reçete ve fotoğraf
/// depoları bellekteki sahte depolarla değiştirilir; gerçek (dosyalı)
/// veritabanı açılmaz. Reçete deposu verilmezse verilen (ya da yeni) pigment
/// ve baz depolarını okuyan boş bir bellek deposu kullanılır.
///
/// Fotoğraf seçici platform kanalı kullanmayan sahte seçicidir; fotoğraf
/// hazırlama isolate yerine aynı iş parçacığında yapılır (FakeAsync).
Widget testUygulamasi({
  PigmentDeposu? pigmentDeposu,
  BazMalzemeDeposu? bazMalzemeDeposu,
  ReceteDeposu? receteDeposu,
  FotografDeposu? fotografDeposu,
  FotografSecici? fotografSecici,
}) {
  final pigmentler = pigmentDeposu ?? BellekPigmentDeposu();
  final bazlar = bazMalzemeDeposu ?? BellekBazMalzemeDeposu();
  final receteler = receteDeposu ??
      BellekReceteDeposu(pigmentler: pigmentler, bazlar: bazlar);
  return ProviderScope(
    retry: yenidenDenemeYok,
    overrides: [
      pigmentDeposuProvider.overrideWithValue(pigmentler),
      bazMalzemeDeposuProvider.overrideWithValue(bazlar),
      receteDeposuProvider.overrideWithValue(receteler),
      fotografDeposuProvider.overrideWithValue(
        fotografDeposu ?? BellekFotografDeposu(receteler: receteler),
      ),
      fotografSeciciProvider.overrideWithValue(
        fotografSecici ?? SahteFotografSecici(),
      ),
      fotografHazirlayiciProvider.overrideWithValue(senkronHazirlayici),
    ],
    child: const RenkRecetesiUygulamasi(),
  );
}
