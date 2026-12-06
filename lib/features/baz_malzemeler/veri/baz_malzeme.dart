import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';

/// Pigmentin katıldığı ana hammadde (TPR, PVC Mikrolayt, ...).
class BazMalzeme {
  BazMalzeme({
    required this.id,
    required this.kod,
    required this.ad,
    required this.tip,
    required this.notlar,
    required this.arsivlendi,
    required this.olusturmaZamani,
    required this.guncellemeZamani,
  });

  final String id;
  final String kod;
  final String ad;
  final BazMalzemeTipi tip;
  final String? notlar;
  final bool arsivlendi;

  /// UTC.
  final DateTime olusturmaZamani;

  /// UTC; her değişiklikte yenilenir.
  final DateTime guncellemeZamani;
}

/// Baz malzeme ekleme/düzenleme formundan gelen değerler.
class BazMalzemeGirdisi {
  BazMalzemeGirdisi({
    required this.kod,
    required this.ad,
    required this.tip,
    this.notlar,
  });

  final String kod;
  final String ad;
  final BazMalzemeTipi tip;
  final String? notlar;

  /// Doğrular ve normalleştirir: kod trim + büyük harf (B4).
  BazMalzemeGirdisi normallestir() {
    final yeniKod = kodNormallestir(kod);
    final yeniAd = ad.trim();
    if (yeniKod.isEmpty) throw GecersizVeriHatasi(Metinler.kodBos);
    if (yeniAd.isEmpty) throw GecersizVeriHatasi(Metinler.adBos);
    final yeniNot = notlar?.trim();
    return BazMalzemeGirdisi(
      kod: yeniKod,
      ad: yeniAd,
      tip: tip,
      notlar: (yeniNot == null || yeniNot.isEmpty) ? null : yeniNot,
    );
  }
}
