import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme.dart';

/// Baz malzeme satırı (docs/TASARIM.md 8.3): başlık `<kod> · <ad>`, alt yazı
/// tip adı, sağda `chevron_right`. Stok anahtarı yoktur.
///
/// [arsivde] ekran okuyucu etiketinin sonuna ", arşivde" ekler.
class BazMalzemeListeSatiri extends StatelessWidget {
  const BazMalzemeListeSatiri({
    super.key,
    required this.bazMalzeme,
    required this.onTap,
    this.arsivde = false,
  });

  final BazMalzeme bazMalzeme;
  final VoidCallback onTap;
  final bool arsivde;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    final tipAdi = Metinler.bazMalzemeTipiAdi(bazMalzeme.tip);
    return Semantics(
      container: true,
      button: true,
      label: Metinler.satirEtiketi(
        bazMalzeme.kod,
        bazMalzeme.ad,
        tipAdi,
        arsivde: arsivde,
      ),
      onTapHint: Metinler.duzenle,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 72),
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(
            horizontal: Bosluk.b4,
            vertical: Bosluk.b3,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${bazMalzeme.kod} · ${bazMalzeme.ad}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tema.textTheme.titleMedium?.copyWith(
                        color: renkler.onSurface,
                      ),
                    ),
                    Text(
                      tipAdi,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tema.textTheme.bodySmall?.copyWith(
                        color: renkler.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Bosluk.b2),
              Icon(
                Icons.chevron_right,
                size: Olculer.ikon,
                color: renkler.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
