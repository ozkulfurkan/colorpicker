import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/widgets/renk_kutucugu.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_saglayicilari.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';
import 'package:renk_recetesi/features/renk_bul/sonuc_satiri.dart';

/// Cihazla ölçülmüş reçete ve istenen renge farkı (TASARIM 18.2).
class OlculenReceteSatiri extends StatelessWidget {
  const OlculenReceteSatiri({
    super.key,
    required this.detay,
    required this.deltaE,
    required this.onTap,
  });

  final ReceteDetayi detay;
  final double deltaE;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return ListTile(
      minTileHeight: 64,
      leading: RenkKutucugu.renk(labRengi(detay.gecerliOlcum!.lab)),
      title: Text(
        detay.recete.renkAdi,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        '${detay.recete.kod} · ${Metinler.deltaE(deltaESayisi(deltaE))}',
        style: tema.textTheme.bodySmall?.copyWith(
          color: tema.colorScheme.onSurfaceVariant,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}
