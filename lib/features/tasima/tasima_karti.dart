import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/tek_gezinme.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/features/aktarim/aktarim_bilesenleri.dart';
import 'package:renk_recetesi/features/tasima/tasima_saglayicilari.dart';

/// Reçeteler listesinin üstünde, yalnız yöneticiye ve cihazda buluta
/// taşınmamış eski kayıt varsa (TASARIM 15.6). "Kapat" bu oturumda gizler.
class TasimaKarti extends ConsumerWidget {
  const TasimaKarti({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final durum = ref.watch(tasimaDurumuProvider).value;
    final kapali = ref.watch(tasimaKartiKapaliProvider);
    if (kapali || durum == null || !durum.tasinacakVar) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Bosluk.b4,
        Bosluk.b2,
        Bosluk.b4,
        0,
      ),
      child: UyariKarti(
        baslik: Metinler.tasimaKartBaslik,
        govde: Metinler.tasimaKartGovde,
        govdeWidget: Padding(
          padding: const EdgeInsets.only(top: Bosluk.b3),
          child: Wrap(
            spacing: Bosluk.b2,
            runSpacing: Bosluk.b2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: () =>
                    TekGezinme.push<Object?>(context, Yollar.bulutaTasi),
                icon: const Icon(Icons.cloud_upload_outlined),
                label: const Text(Metinler.bulutaTasi),
              ),
              TextButton(
                onPressed: () =>
                    ref.read(tasimaKartiKapaliProvider.notifier).kapat(),
                child: const Text(Metinler.kapat),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
