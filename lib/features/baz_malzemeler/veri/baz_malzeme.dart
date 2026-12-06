import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/veri/girdi_sinirlari.dart';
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

  /// Doğrular ve normalleştirir: kod trim + Türkçe harfler ASCII + büyük harf
  /// (B4, B-201), metinler trim, boş not `null`. Sınırlar `GirdiSinirlari`'nda.
  /// Geçersizse [GecersizVeriHatasi].
  BazMalzemeGirdisi normallestir() {
    final yeniKod = kodNormallestir(kod);
    final yeniAd = ad.trim();
    final kirpilmisNot = notlar?.trim();
    final yeniNot =
        (kirpilmisNot == null || kirpilmisNot.isEmpty) ? null : kirpilmisNot;
    final hata = kodDenetle(yeniKod) ??
        adDenetle(yeniAd) ??
        uzunlukDenetle(yeniNot, Metinler.notlar, GirdiSinirlari.notlarEnCok);
    if (hata != null) throw GecersizVeriHatasi(hata);
    return BazMalzemeGirdisi(
      kod: yeniKod,
      ad: yeniAd,
      tip: tip,
      notlar: yeniNot,
    );
  }
}
