import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';

/// Kütüphanedeki bir pigment (depo katmanının modeli; Drift satırı değil).
class Pigment {
  Pigment({
    required this.id,
    required this.kod,
    required this.ad,
    required this.renkAilesi,
    required this.tip,
    required this.tedarikci,
    required this.kgFiyati,
    required this.stokta,
    required this.isiDayanimiC,
    required this.notlar,
    required this.arsivlendi,
    required this.olusturmaZamani,
    required this.guncellemeZamani,
  });

  final String id;
  final String kod;
  final String ad;
  final RenkAilesi renkAilesi;
  final PigmentTipi tip;
  final String? tedarikci;

  /// TL/kg.
  final double? kgFiyati;
  final bool stokta;
  final int? isiDayanimiC;
  final String? notlar;
  final bool arsivlendi;

  /// UTC.
  final DateTime olusturmaZamani;

  /// UTC; her değişiklikte yenilenir.
  final DateTime guncellemeZamani;
}

/// Pigment ekleme/düzenleme formundan gelen değerler.
class PigmentGirdisi {
  PigmentGirdisi({
    required this.kod,
    required this.ad,
    required this.renkAilesi,
    required this.tip,
    this.tedarikci,
    this.kgFiyati,
    this.stokta = true,
    this.isiDayanimiC,
    this.notlar,
  });

  final String kod;
  final String ad;
  final RenkAilesi renkAilesi;
  final PigmentTipi tip;
  final String? tedarikci;
  final double? kgFiyati;
  final bool stokta;
  final int? isiDayanimiC;
  final String? notlar;

  /// Doğrular ve normalleştirir: kod trim + büyük harf (B4), metinler trim,
  /// boş isteğe bağlı metinler `null`. Geçersizse [GecersizVeriHatasi].
  PigmentGirdisi normallestir() {
    final yeniKod = kodNormallestir(kod);
    final yeniAd = ad.trim();
    if (yeniKod.isEmpty) throw GecersizVeriHatasi(Metinler.kodBos);
    if (yeniAd.isEmpty) throw GecersizVeriHatasi(Metinler.adBos);
    final fiyat = kgFiyati;
    if (fiyat != null && (fiyat.isNaN || fiyat < 0)) {
      throw GecersizVeriHatasi(Metinler.kgFiyatiGecersiz);
    }
    return PigmentGirdisi(
      kod: yeniKod,
      ad: yeniAd,
      renkAilesi: renkAilesi,
      tip: tip,
      tedarikci: _bosIseNull(tedarikci),
      kgFiyati: fiyat,
      stokta: stokta,
      isiDayanimiC: isiDayanimiC,
      notlar: _bosIseNull(notlar),
    );
  }
}

String? _bosIseNull(String? metin) {
  final kirpilmis = metin?.trim();
  return (kirpilmis == null || kirpilmis.isEmpty) ? null : kirpilmis;
}
