import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';

/// Seçenek kartı (docs/TASARIM.md 11.1): `surfaceContainerLow` kart içinde
/// ikon, başlık, en çok 3 satıra kadar kesilmeyen açıklama ve
/// `chevron_right`. Tüm kart dokunulabilir; en az 72 px.
///
/// [bekliyor] iken ok yerine 20 px bekleme göstergesi çıkar ve ekran
/// okuyucu [beklemeEtiketi]ni okur. [onTap] `null` ise kart pasiftir.
class SecenekKarti extends StatelessWidget {
  const SecenekKarti({
    super.key,
    required this.ikon,
    required this.baslik,
    required this.aciklama,
    required this.onTap,
    this.bekliyor = false,
    this.beklemeEtiketi = Metinler.fotografHazirlaniyor,
  });

  final IconData ikon;
  final String baslik;
  final String aciklama;
  final VoidCallback? onTap;
  final bool bekliyor;
  final String beklemeEtiketi;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    final dokun = onTap;
    return Semantics(
      container: true,
      button: true,
      enabled: dokun != null,
      label: bekliyor ? beklemeEtiketi : '$baslik. $aciklama',
      onTapHint: Metinler.ac,
      onTap: dokun,
      excludeSemantics: true,
      child: Card(
        color: renkler.surfaceContainerLow,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Kose.kMd),
        ),
        child: ListTile(
          minTileHeight: 72,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: Bosluk.b4,
            vertical: Bosluk.b2,
          ),
          enabled: dokun != null,
          onTap: dokun,
          leading:
              Icon(ikon, size: Olculer.ikon, color: renkler.onSurfaceVariant),
          title: Text(baslik, style: tema.textTheme.titleMedium),
          subtitle: Text(
            aciklama,
            style: tema.textTheme.bodySmall?.copyWith(
              color: renkler.onSurfaceVariant,
            ),
          ),
          trailing: bekliyor
              ? SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: renkler.onSurfaceVariant,
                  ),
                )
              : Icon(
                  Icons.chevron_right,
                  size: Olculer.ikon,
                  color: renkler.onSurfaceVariant,
                ),
        ),
      ),
    );
  }
}
