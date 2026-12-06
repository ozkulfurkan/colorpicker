import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';

/// Veri yüklenirken gösterilen ortak bileşen (docs/TASARIM.md 4.6).
///
/// Ortada dönen gösterge ve altında "Yükleniyor…"; iskelet animasyonu yok.
class Yukleniyor extends StatelessWidget {
  const Yukleniyor({super.key});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: Bosluk.b8,
          vertical: Bosluk.b6,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Metin zaten okunduğu için gösterge ekran okuyucuya ayrıca
            // bildirilmez.
            const ExcludeSemantics(child: CircularProgressIndicator()),
            const SizedBox(height: Bosluk.b4),
            Text(
              Metinler.yukleniyor,
              textAlign: TextAlign.center,
              style: tema.textTheme.bodyLarge?.copyWith(
                color: tema.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
