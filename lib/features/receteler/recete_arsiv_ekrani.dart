import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/tek_gezinme.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/widgets/bos_durum.dart';
import 'package:renk_recetesi/core/widgets/ekran_basligi.dart';
import 'package:renk_recetesi/core/widgets/geri_butonu.dart';
import 'package:renk_recetesi/core/widgets/hata_durumu.dart';
import 'package:renk_recetesi/core/widgets/icerik_alani.dart';
import 'package:renk_recetesi/core/widgets/yukleniyor.dart';
import 'package:renk_recetesi/features/receteler/recete_saglayicilari.dart';
import 'package:renk_recetesi/features/receteler/recete_satiri.dart';

/// Arşivlenen reçeteler (docs/TASARIM.md 9.4). Arama, çip ve FAB yok;
/// satıra dokununca detay (arşiv hâli) açılır.
class ReceteArsivEkrani extends ConsumerWidget {
  const ReceteArsivEkrani({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final durum = ref.watch(arsivRecetelerProvider);

    final Widget govde;
    if (durum.hasError) {
      govde = HataDurumu(
        hata: durum.error,
        yeniliyor: durum.isLoading,
        tekrarDene: () => ref.invalidate(arsivRecetelerProvider),
      );
    } else if (!durum.hasValue) {
      govde = const Yukleniyor();
    } else {
      final arsivdekiler = durum.requireValue;
      govde = arsivdekiler.isEmpty
          ? const BosDurum(
              ikon: Icons.inventory_2_outlined,
              baslik: Metinler.arsivBosBaslik,
              aciklama: Metinler.receteArsivBosAciklama,
            )
          : ListView.separated(
              itemCount: arsivdekiler.length,
              separatorBuilder: (context, i) => const Divider(indent: 76),
              itemBuilder: (context, i) {
                final detay = arsivdekiler[i];
                return ReceteSatiri(
                  key: ValueKey(detay.recete.id),
                  detay: detay,
                  arsivde: true,
                  onTap: () => TekGezinme.push<Object?>(
                    context,
                    Yollar.receteDetay(detay.recete.id),
                  ),
                );
              },
            );
    }

    return Scaffold(
      appBar: AppBar(
        leading: const UstSayfaGeriButonu(ustYol: Yollar.receteler),
        title: const EkranBasligi(Metinler.receteArsiviBaslik),
        titleSpacing: IcerikAlani.baslikBoslugu(context),
      ),
      body: IcerikAlani(child: govde),
    );
  }
}
