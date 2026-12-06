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
    this.genislik,
    this.renkYokYazisi,
  });

  final RenkAilesi aile;

  /// Yükseklik; [genislik] verilmezse genişlik de.
  final double boyut;

  /// Verilirse genişlik (ör. detayda `double.infinity`).
  final double? genislik;

  /// "Renk yok" biçiminde (`diger`) ikonun altındaki yazı; detayda
  /// "Renk bilgisi yok" (TASARIM 4.1).
  final String? renkYokYazisi;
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
        width: genislik ?? boyut,
        height: boyut,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: dolgu ?? renkler.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(kose),
          border: Border.all(color: renkler.outlineVariant),
        ),
        child: ikon == null ? null : _ikonVeYazi(context, ikon, renkler),
      ),
    );
  }

  Widget _ikonVeYazi(BuildContext context, IconData ikon, ColorScheme renkler) {
    final simge = Icon(ikon, size: ikonBoyutu, color: renkler.onSurfaceVariant);
    final yazi = renkYokYazisi;
    if (yazi == null || aile != RenkAilesi.diger) return simge;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        simge,
        const SizedBox(height: Bosluk.b1),
        Text(
          yazi,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: renkler.onSurfaceVariant,
              ),
        ),
      ],
    );
  }
}
