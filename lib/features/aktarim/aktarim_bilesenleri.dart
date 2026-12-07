import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/theme/olculer.dart';

/// Sayılar için eş genişlikli rakamlar.
const List<FontFeature> tabularRakamlar = [FontFeature.tabularFigures()];

/// Bölüm başlığı (`titleMedium`); ekran okuyucuya başlık olarak bildirilir.
class BolumBasligi extends StatelessWidget {
  const BolumBasligi(this.metin, {super.key});

  final String metin;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Semantics(
      header: true,
      child: Text(
        metin,
        style: tema.textTheme.titleMedium?.copyWith(
          color: tema.colorScheme.onSurface,
        ),
      ),
    );
  }
}

/// Madde işaretli liste (TASARIM 13.2): `Row(• + Expanded(Text))`,
/// maddeler arası 4 px; ekran okuyucu her maddeyi ayrı okur.
class MaddeListesi extends StatelessWidget {
  const MaddeListesi(this.maddeler, {super.key, this.stil});

  final List<String> maddeler;
  final TextStyle? stil;

  @override
  Widget build(BuildContext context) {
    final yazi = stil ?? Theme.of(context).textTheme.bodyLarge;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (i, m) in maddeler.indexed) ...[
          if (i > 0) const SizedBox(height: Bosluk.b1),
          MergeSemantics(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(child: Text('•  ', style: yazi)),
                Expanded(child: Text(m, style: yazi)),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Uyarı kartı (TASARIM 11.4 biçimi): `surfaceContainerLow`, `info_outline`,
/// isteğe bağlı `titleSmall` başlık, `bodyLarge` gövde ya da [govdeWidget].
class UyariKarti extends StatelessWidget {
  const UyariKarti({super.key, this.baslik, this.govde, this.govdeWidget});

  final String? baslik;
  final String? govde;
  final Widget? govdeWidget;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    final ust = baslik;
    final metin = govde;
    final ek = govdeWidget;
    return Semantics(
      container: true,
      child: Card(
        color: renkler.surfaceContainerLow,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Kose.kMd),
        ),
        child: Padding(
          padding: const EdgeInsets.all(Bosluk.b4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.info_outline,
                size: Olculer.ikon,
                color: renkler.onSurfaceVariant,
              ),
              const SizedBox(width: Bosluk.b3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (ust != null)
                      Text(ust, style: tema.textTheme.titleSmall),
                    if (metin != null)
                      Text(metin, style: tema.textTheme.bodyLarge),
                    if (ek != null) ek,
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// [context]'teki widget'ın ekrandaki dikdörtgeni (iPad paylaşım balonu).
Rect? ekranKonumu(BuildContext context) {
  final kutu = context.findRenderObject();
  if (kutu is! RenderBox || !kutu.hasSize) return null;
  return kutu.localToGlobal(Offset.zero) & kutu.size;
}
