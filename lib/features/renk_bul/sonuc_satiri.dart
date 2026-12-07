import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/widgets/renk_kutucugu.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_saglayicilari.dart';
import 'package:renk_recetesi/features/renk_bul/veri/renk_bul.dart';

const List<FontFeature> _tabular = [FontFeature.tabularFigures()];

/// ΔE'nin ekrandaki sayısı: 1 ondalık, virgül (yakınlık bandıyla aynı
/// yuvarlama; TASARIM 11.4).
String deltaESayisi(double deltaE) => labSayiYaz(deltaE);

/// Sonuç satırı (docs/TASARIM.md 11.4): ana fotoğrafın rengi, renk adı,
/// `kod · baz`, yapılabilirlik (ve gerekirse "Düzeltme farklı"), sağda
/// ΔE ve yakınlık sözcüğü. Dar ekranda (< 360 px) ya da büyük yazıda
/// (≥ 1,5×) ΔE başlığın altına tek satır iner. `chevron_right` yok.
class SonucSatiri extends StatelessWidget {
  const SonucSatiri({
    super.key,
    required this.sira,
    required this.sonuc,
    required this.onTap,
  });

  /// 1'den başlayan sıra (ekran okuyucu).
  final int sira;
  final RenkBulSonucu sonuc;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    final ikincil = tema.textTheme.bodySmall?.copyWith(
      color: renkler.onSurfaceVariant,
    );
    final d = deltaESayisi(sonuc.deltaE);
    final yakinlik = yakinlikSozcugu(yakinlikBandi(sonuc.deltaE));
    final durum = [
      sonuc.yapilabilirlikSozcugu,
      if (sonuc.duzeltmeUyumsuz) Metinler.duzeltmeFarkli,
    ].join(' · ');
    final darEkran = MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(1) >= 1.5;

    final baslik = Text(
      sonuc.renkAdi,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: tema.textTheme.titleMedium,
    );
    final deltaEMetni = Metinler.deltaE(d);

    return Semantics(
      container: true,
      button: true,
      label: Metinler.sonucSatiriEtiketi(
        sira: sira,
        renkAdi: sonuc.renkAdi,
        kod: sonuc.kod,
        baz: sonuc.bazAdi,
        deltaE: d,
        yakinlik: yakinlik,
        yapilabilirlik: sonuc.yapilabilirlikSozcugu,
        duzeltmeFarkli: sonuc.duzeltmeUyumsuz,
      ),
      onTapHint: Metinler.ac,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 88),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Bosluk.b4,
              vertical: Bosluk.b3,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RenkKutucugu.renk(labRengi(sonuc.fotoLab)),
                const SizedBox(width: Bosluk.b3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      baslik,
                      if (darEkran)
                        Text(
                          '$deltaEMetni · $yakinlik',
                          style: tema.textTheme.titleSmall?.copyWith(
                            fontFeatures: _tabular,
                          ),
                        ),
                      Text(
                        '${sonuc.kod} · ${sonuc.bazAdi}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ikincil,
                      ),
                      Text(durum, style: ikincil),
                    ],
                  ),
                ),
                if (!darEkran) ...[
                  const SizedBox(width: Bosluk.b3),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        deltaEMetni,
                        style: tema.textTheme.titleSmall?.copyWith(
                          fontFeatures: _tabular,
                        ),
                      ),
                      Text(yakinlik, style: ikincil),
                    ],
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
