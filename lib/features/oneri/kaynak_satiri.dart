import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/widgets/renk_kutucugu.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_saglayicilari.dart';
import 'package:renk_recetesi/features/oneri/veri/recete_onerisi.dart';
import 'package:renk_recetesi/features/renk_bul/sonuc_satiri.dart';

const List<FontFeature> _tabular = [FontFeature.tabularFigures()];

/// Önerinin kaynak reçetesi (docs/TASARIM.md 12.3): ana fotoğrafın rengi,
/// renk adı, `kod · ΔE`, sağda ağırlık yüzdesi. Dar ekranda (< 360 px) ya
/// da büyük yazıda (≥ 1,5×) yüzde ikinci satıra iner
/// ("%45 · R014 · ΔE 2,3"). `chevron_right` yok (11.4 ile aynı).
class KaynakSatiri extends StatelessWidget {
  const KaynakSatiri({
    super.key,
    required this.kaynak,
    required this.yuzde,
    required this.onTap,
  });

  final OneriKaynagi kaynak;

  /// Tam sayı yüzde ([ReceteOnerisi.kaynakYuzdeleri]; toplam 100).
  final int yuzde;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    final recete = kaynak.detay.recete;
    final d = deltaESayisi(kaynak.deltaE);
    final yuzdeMetni = Metinler.yuzde(yuzde);
    final ikincil = tema.textTheme.bodySmall?.copyWith(
      color: renkler.onSurfaceVariant,
      fontFeatures: _tabular,
    );
    final darEkran = MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(1) >= 1.5;
    final ikinciSatir = [
      if (darEkran) yuzdeMetni,
      recete.kod,
      Metinler.deltaE(d),
    ].join(' · ');

    return Semantics(
      container: true,
      button: true,
      label: Metinler.kaynakSatiriEtiketi(recete.renkAdi, recete.kod, yuzde, d),
      onTapHint: Metinler.ac,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 72),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Bosluk.b4,
              vertical: Bosluk.b3,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RenkKutucugu.renk(labRengi(kaynak.fotoLab)),
                const SizedBox(width: Bosluk.b3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        recete.renkAdi,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: tema.textTheme.titleMedium,
                      ),
                      Text(ikinciSatir, style: ikincil),
                    ],
                  ),
                ),
                if (!darEkran) ...[
                  const SizedBox(width: Bosluk.b3),
                  Text(
                    yuzdeMetni,
                    style: tema.textTheme.titleSmall?.copyWith(
                      fontFeatures: _tabular,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
