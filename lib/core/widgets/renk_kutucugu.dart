import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/theme/renk_ailesi_renkleri.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';

/// Renk kutucuğu (docs/TASARIM.md 4.1). K3'e kadar renk ailesinin temsilî
/// rengini gösterir (9.1): `seffaf` beyaz zemin + damla ikonu, `diger`
/// "renk yok" biçimi.
///
/// Ekran okuyucu etiketi `Renk ailesi: <ad>`; satır içinde satırın kendi
/// etiketi kullanılır (üst bileşen `excludeSemantics` verir).
class RenkKutucugu extends StatelessWidget {
  const RenkKutucugu.aile(
    this.aile, {
    super.key,
    this.boyut = 48,
    this.kose = Kose.kSm,
    this.ikonBoyutu = Olculer.ikon,
  });

  final RenkAilesi aile;
  final double boyut;
  final double kose;
  final double ikonBoyutu;

  @override
  Widget build(BuildContext context) {
    final renkler = Theme.of(context).colorScheme;
    final dolgu = renkAilesiTemsiliRenk(aile);
    final IconData? ikon = switch (aile) {
      RenkAilesi.seffaf => Icons.water_drop_outlined,
      RenkAilesi.diger => Icons.format_color_reset,
      _ => null,
    };
    return Semantics(
      label: Metinler.renkAilesiEtiketi(Metinler.renkAilesiAdi(aile)),
      child: Container(
        width: boyut,
        height: boyut,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: dolgu ?? renkler.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(kose),
          border: Border.all(color: renkler.outlineVariant),
        ),
        child: ikon == null
            ? null
            : Icon(ikon, size: ikonBoyutu, color: renkler.onSurfaceVariant),
      ),
    );
  }
}
