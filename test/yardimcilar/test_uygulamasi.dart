import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/app.dart';
import 'package:renk_recetesi/core/veri/yeniden_deneme.dart';
import 'package:renk_recetesi/features/aktarim/aktarim_saglayicilari.dart';
import 'package:renk_recetesi/features/aktarim/veri/aktarim_deposu.dart';
import 'package:renk_recetesi/features/aktarim/veri/aktarim_deposu_provider.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme_deposu.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme_deposu_provider.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_saglayicilari.dart';
import 'package:renk_recetesi/features/denemeler/hedef_saglayicilari.dart';
import 'package:renk_recetesi/features/denemeler/veri/hedef_deposu.dart';
import 'package:renk_recetesi/features/formulasyon/formulasyon_saglayicilari.dart';
import 'package:renk_recetesi/features/formulasyon/veri/model_kaydi.dart';
import 'package:renk_recetesi/features/gecmis/veri/gecmis_deposu.dart';
import 'package:renk_recetesi/features/oturum/veri/oturum_deposu.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_secici.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf_deposu.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf_deposu_provider.dart';
import 'package:renk_recetesi/features/olcumler/olcum_saglayicilari.dart';
import 'package:renk_recetesi/features/olcumler/veri/olcum_deposu.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment_deposu.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment_deposu_provider.dart';
import 'package:renk_recetesi/features/receteler/veri/recete_deposu.dart';
import 'package:renk_recetesi/features/receteler/veri/recete_deposu_provider.dart';
import 'package:renk_recetesi/features/tasima/tasima_saglayicilari.dart';
import 'package:renk_recetesi/features/tasima/veri/tasima_deposu.dart';

import 'bellek_aktarim_deposu.dart';
import 'bellek_baz_malzeme_deposu.dart';
import 'bellek_fotograf_deposu.dart';
import 'bellek_hedef_deposu.dart';
import 'bellek_model_kaydi_deposu.dart';
import 'bellek_olcum_deposu.dart';
import 'bellek_pigment_deposu.dart';
import 'bellek_recete_deposu.dart';
import 'sahte_bulut.dart';
import 'sahte_fotograf_secici.dart';
import 'sahte_gecmis_deposu.dart';

/// Testlerde uygulamanın kökü. Varsayılan: yönetici oturumu açık
/// ([oturumDeposu] ile değiştirilir). Pigment, baz malzeme, reçete ve fotoğraf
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
  AktarimDeposu? aktarimDeposu,
  DosyaSecici? dosyaSecici,
  DosyaPaylasici? dosyaPaylasici,
  DateTime Function()? saat,
  OturumDeposu? oturumDeposu,
  TasimaKaynagi? tasimaKaynagi,
  TasimaHedefi? tasimaHedefi,
  GecmisDeposu? gecmisDeposu,
  OlcumDeposu? olcumDeposu,
  HedefDeposu? hedefDeposu,
  ModelKaydiDeposu? modelKaydiDeposu,
}) {
  final pigmentler = pigmentDeposu ?? BellekPigmentDeposu();
  final bazlar = bazMalzemeDeposu ?? BellekBazMalzemeDeposu();
  final receteler = receteDeposu ??
      BellekReceteDeposu(pigmentler: pigmentler, bazlar: bazlar);
  final fotograflar =
      fotografDeposu ?? BellekFotografDeposu(receteler: receteler);
  final bellek = receteler is BellekReceteDeposu
      ? receteler
      : BellekReceteDeposu(pigmentler: pigmentler, bazlar: bazlar);
  final olcumler = olcumDeposu ?? BellekOlcumDeposu(bellek);
  return ProviderScope(
    retry: yenidenDenemeYok,
    overrides: [
      ...bulutTestOverrides(
        oturumDeposu: oturumDeposu,
        tasimaVerisiYok: tasimaKaynagi == null,
      ),
      if (tasimaKaynagi != null)
        tasimaKaynagiProvider.overrideWithValue(tasimaKaynagi),
      if (tasimaHedefi != null)
        tasimaHedefiProvider.overrideWithValue(tasimaHedefi),
      gecmisDeposuProvider.overrideWithValue(
        gecmisDeposu ?? const SahteGecmisDeposu(),
      ),
      pigmentDeposuProvider.overrideWithValue(pigmentler),
      bazMalzemeDeposuProvider.overrideWithValue(bazlar),
      receteDeposuProvider.overrideWithValue(receteler),
      fotografDeposuProvider.overrideWithValue(fotograflar),
      olcumDeposuProvider.overrideWithValue(olcumler),
      modelKaydiDeposuProvider.overrideWithValue(
        modelKaydiDeposu ?? BellekModelKaydiDeposu(),
      ),
      hedefDeposuProvider.overrideWithValue(
        hedefDeposu ?? BellekHedefDeposu(bellek),
      ),
      fotografSeciciProvider.overrideWithValue(
        fotografSecici ?? SahteFotografSecici(),
      ),
      fotografHazirlayiciProvider.overrideWithValue(senkronHazirlayici),
      aktarimDeposuProvider.overrideWithValue(
        aktarimDeposu ??
            BellekAktarimDeposu(
              pigmentler: pigmentler,
              bazlar: bazlar,
              receteler: receteler,
              fotograflar: fotograflar,
            ),
      ),
      dosyaSeciciProvider.overrideWithValue(
        dosyaSecici ?? SahteDosyaSecici(),
      ),
      dosyaPaylasiciProvider.overrideWithValue(
        dosyaPaylasici ?? SahteDosyaPaylasici(),
      ),
      onIzlemeHazirlayiciProvider.overrideWithValue(onIzlemeHazirla),
      yedekHazirlayiciProvider.overrideWithValue(senkronYedek),
      aktarimSaatiProvider.overrideWithValue(
        saat ?? () => DateTime(2026, 12, 7, 10),
      ),
    ],
    child: const RenkRecetesiUygulamasi(),
  );
}
