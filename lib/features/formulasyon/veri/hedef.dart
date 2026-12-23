import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/features/olcumler/veri/olcum.dart';

/// Cihazla ölçülen istenen renk (göç 0004 `hedef`).
final class FormulasyonHedefi {
  const FormulasyonHedefi({
    required this.lab,
    this.reflektans,
    this.kosullar = const OlcumKosullari(),
  });

  final Lab lab;
  final Reflektans? reflektans;
  final OlcumKosullari kosullar;

  /// Dalga boyu verisi varsa ışık çevrilir; SCI/SCE çevrilmez.
  Lab? kosulda(OlcumKosullari k) => kosullar.karsilastirilabilir(k)
      ? lab
      : kosullar.mod != k.mod
          ? null
          : reflektans?.lab(isik: k.isik, gozlemci: k.gozlemci);

  /// [olcum] ile aynı koşulda (hedef, sonuç) renkleri; karşılaştırılamıyorsa
  /// `null`.
  (Lab, Lab)? karsilastir(CihazOlcum olcum) {
    if (olcum.labKosulda(kosullar) case final sonuc?) return (lab, sonuc);
    final h = kosulda(olcum.kosullar);
    return h == null ? null : (h, olcum.lab);
  }
}

/// Reçetenin denemesi olduğu, kayıtlı hedef.
final class RenkHedefi {
  const RenkHedefi({
    required this.id,
    required this.renk,
    this.fotografVar = false,
  });

  final String id;
  final FormulasyonHedefi renk;

  /// Numunenin fotoğrafı var (yalnız görsel kayıt).
  final bool fotografVar;
}
