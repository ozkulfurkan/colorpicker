import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/widgets/renk_kutucugu.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_saglayicilari.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';

/// Satırın sağındaki durum metni: onaylıda boş (TASARIM 9.2).
String receteDurumMetni(ReceteDurumu durum) =>
    durum == ReceteDurumu.onayli ? '' : Metinler.receteDurumuAdi(durum);

/// Kalemi olup yapılamayan reçete "Pigment eksik"tir (stokta olmayan veya
/// arşivli pigment, B5). Boş reçetede "eksik" denmez.
bool pigmentEksikMi(ReceteDetayi detay) =>
    detay.kalemler.isNotEmpty && !detay.yapilabilir;

/// Satırın alt yazısı: `<kod> · <baz adı> · <n> pigment[ · Pigment eksik]`.
String receteAltYazisi(ReceteDetayi detay) => [
      detay.recete.kod,
      detay.bazMalzeme.ad,
      Metinler.pigmentSayisi(detay.pigmentSayisi),
      if (pigmentEksikMi(detay)) Metinler.pigmentEksik,
    ].join(' · ');

/// Reçete listesi satırı (docs/TASARIM.md 4.2, 9.2). [arsivde] ise ekran
/// okuyucu etiketinin sonuna ", arşivde" eklenir.
///
/// Renk kutusu: reçetenin ana fotoğrafı varsa onun Foto L\*a\*b\* rengi,
/// yoksa renk ailesi rengi (TASARIM 10.1).
class ReceteSatiri extends ConsumerWidget {
  const ReceteSatiri({
    super.key,
    required this.detay,
    required this.onTap,
    this.arsivde = false,
  });

  final ReceteDetayi detay;
  final VoidCallback onTap;
  final bool arsivde;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    final recete = detay.recete;
    final anaLab = ref.watch(anaFotoLablariProvider).value?[recete.id];
    final durum = receteDurumMetni(recete.durum);

    return Semantics(
      container: true,
      button: true,
      label: Metinler.receteSatiriEtiketi(
        renkAdi: recete.renkAdi,
        kod: recete.kod,
        baz: detay.bazMalzeme.ad,
        pigmentSayisi: detay.pigmentSayisi,
        durum: durum,
        pigmentEksik: pigmentEksikMi(detay),
        arsivde: arsivde,
      ),
      onTapHint: Metinler.ac,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 72),
          padding: const EdgeInsets.symmetric(
            horizontal: Bosluk.b4,
            vertical: Bosluk.b3,
          ),
          child: Row(
            children: [
              if (anaLab != null)
                RenkKutucugu.renk(labRengi(anaLab))
              else
                RenkKutucugu.aile(recete.renkAilesi),
              const SizedBox(width: Bosluk.b3),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      recete.renkAdi,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tema.textTheme.titleMedium?.copyWith(
                        color: renkler.onSurface,
                      ),
                    ),
                    Text(
                      receteAltYazisi(detay),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: tema.textTheme.bodySmall?.copyWith(
                        color: renkler.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (durum.isNotEmpty) ...[
                const SizedBox(width: Bosluk.b2),
                Text(
                  durum,
                  style: tema.textTheme.labelMedium?.copyWith(
                    color: renkler.onSurfaceVariant,
                  ),
                ),
              ],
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
