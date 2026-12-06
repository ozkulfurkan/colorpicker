import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/theme/olculer.dart';

/// Liste sonundaki "Arşivlenen … (n)" satırı (docs/TASARIM.md 7.1, 8.4).
///
/// [metin] görünen başlık, [etiket] ekran okuyucu etiketidir.
class ArsivBaglantiSatiri extends StatelessWidget {
  const ArsivBaglantiSatiri({
    super.key,
    required this.metin,
    required this.etiket,
    required this.onTap,
  });

  final String metin;
  final String etiket;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    return Semantics(
      container: true,
      button: true,
      label: etiket,
      onTap: onTap,
      excludeSemantics: true,
      child: ListTile(
        minTileHeight: 56,
        contentPadding: const EdgeInsets.symmetric(horizontal: Bosluk.b4),
        leading: Icon(
          Icons.inventory_2_outlined,
          size: Olculer.ikon,
          color: renkler.onSurfaceVariant,
        ),
        title: Text(
          metin,
          style: tema.textTheme.bodyLarge?.copyWith(color: renkler.onSurface),
        ),
        trailing: Icon(
          Icons.chevron_right,
          size: Olculer.ikon,
          color: renkler.onSurfaceVariant,
        ),
        onTap: onTap,
      ),
    );
  }
}
