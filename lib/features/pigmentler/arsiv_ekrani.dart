import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/tek_gezinme.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/widgets/bilgi_cubugu.dart';
import 'package:renk_recetesi/core/widgets/bos_durum.dart';
import 'package:renk_recetesi/core/widgets/ekran_basligi.dart';
import 'package:renk_recetesi/core/widgets/hata_durumu.dart';
import 'package:renk_recetesi/core/widgets/icerik_alani.dart';
import 'package:renk_recetesi/core/widgets/yukleniyor.dart';
import 'package:renk_recetesi/features/pigmentler/pigment_liste_satiri.dart';
import 'package:renk_recetesi/features/pigmentler/pigment_saglayicilari.dart';

/// Arşivlenen pigmentler (docs/TASARIM.md 7.3). FAB ve ana buton yok;
/// satıra dokununca form (arşiv hâli) açılır.
class ArsivEkrani extends ConsumerStatefulWidget {
  const ArsivEkrani({super.key});

  @override
  ConsumerState<ArsivEkrani> createState() => _ArsivEkraniState();
}

class _ArsivEkraniState extends ConsumerState<ArsivEkrani> {
  final _mesajci = GlobalKey<ScaffoldMessengerState>();

  Future<void> _formuAc(String id) async {
    final sonuc = await TekGezinme.push<PigmentFormSonucu>(
      context,
      Yollar.pigmentDuzenle(id),
    );
    if (!mounted) return;
    if (sonuc == null) return;
    bilgiGoster(_mesajci.currentState, context, sonuc.mesaj);
  }

  @override
  Widget build(BuildContext context) {
    final durum = ref.watch(tumPigmentlerProvider);

    final Widget govde;
    if (durum.hasError) {
      govde = HataDurumu(
        hata: durum.error,
        yeniliyor: durum.isLoading,
        tekrarDene: () => ref.invalidate(tumPigmentlerProvider),
      );
    } else if (!durum.hasValue) {
      govde = const Yukleniyor();
    } else {
      final arsivdekiler = [
        for (final p in durum.requireValue)
          if (p.arsivlendi) p,
      ];
      govde = arsivdekiler.isEmpty
          ? const BosDurum(
              ikon: Icons.inventory_2_outlined,
              baslik: Metinler.arsivBosBaslik,
              aciklama: Metinler.arsivBosAciklama,
            )
          : ListView.separated(
              itemCount: arsivdekiler.length,
              separatorBuilder: (context, i) =>
                  const Divider(indent: Bosluk.b4),
              itemBuilder: (context, i) {
                final pigment = arsivdekiler[i];
                return PigmentListeSatiri(
                  key: ValueKey(pigment.id),
                  pigment: pigment,
                  onTap: () => _formuAc(pigment.id),
                );
              },
            );
    }

    return ScaffoldMessenger(
      key: _mesajci,
      child: Scaffold(
        appBar: AppBar(
          title: const EkranBasligi(Metinler.pigmentArsiviBaslik),
          titleSpacing: IcerikAlani.baslikBoslugu(context),
        ),
        body: IcerikAlani(child: govde),
      ),
    );
  }
}
