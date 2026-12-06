import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/theme/olculer.dart';

/// Formun en üstündeki arşiv bilgi kutusu (docs/TASARIM.md 7.6, 8.7).
class ArsivBilgiKutusu extends StatelessWidget {
  const ArsivBilgiKutusu(this.metin, {super.key});

  final String metin;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    return Semantics(
      container: true,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(Bosluk.b4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.inventory_2_outlined,
                size: Olculer.ikon,
                color: renkler.onSurfaceVariant,
              ),
              const SizedBox(width: Bosluk.b3),
              Expanded(
                child: Text(
                  metin,
                  style: tema.textTheme.bodyLarge?.copyWith(
                    color: renkler.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
