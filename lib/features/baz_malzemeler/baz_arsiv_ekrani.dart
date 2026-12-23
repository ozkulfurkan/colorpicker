import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/tek_gezinme.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/widgets/bilgi_cubugu.dart';
import 'package:renk_recetesi/core/widgets/bos_durum.dart';
import 'package:renk_recetesi/core/widgets/ekran_basligi.dart';
import 'package:renk_recetesi/core/widgets/geri_butonu.dart';
import 'package:renk_recetesi/core/widgets/hata_durumu.dart';
import 'package:renk_recetesi/core/widgets/icerik_alani.dart';
import 'package:renk_recetesi/core/widgets/yukleniyor.dart';
import 'package:renk_recetesi/features/baz_malzemeler/baz_malzeme_liste_satiri.dart';
import 'package:renk_recetesi/features/baz_malzemeler/baz_malzeme_saglayicilari.dart';

/// Baz malzeme arşivi (docs/TASARIM.md 8.5). FAB ve ana buton yok;
/// satıra dokununca form (arşiv hâli) açılır.
class BazArsivEkrani extends ConsumerStatefulWidget {
  const BazArsivEkrani({super.key});

  @override
  ConsumerState<BazArsivEkrani> createState() => _BazArsivEkraniState();
}

class _BazArsivEkraniState extends ConsumerState<BazArsivEkrani> {
  final _mesajci = GlobalKey<ScaffoldMessengerState>();

  Future<void> _formuAc(String id) async {
    final sonuc = await TekGezinme.push<BazMalzemeFormSonucu>(
      context,
      Yollar.bazMalzemeDuzenle(id),
    );
    if (!mounted) return;
    if (sonuc == null) return;
    bilgiGoster(_mesajci.currentState, context, sonuc.mesaj);
  }

  @override
  Widget build(BuildContext context) {
    final durum = ref.watch(tumBazMalzemelerProvider);

    final Widget govde;
    if (durum.hasError) {
      govde = HataDurumu(
        hata: durum.error,
        yeniliyor: durum.isLoading,
        tekrarDene: () => ref.invalidate(tumBazMalzemelerProvider),
      );
    } else if (!durum.hasValue) {
      govde = const Yukleniyor();
    } else {
      final arsivdekiler = [
        for (final b in durum.requireValue)
          if (b.arsivlendi) b,
      ];
      govde = arsivdekiler.isEmpty
          ? const BosDurum(
              ikon: Icons.inventory_2_outlined,
              baslik: Metinler.arsivBosBaslik,
              aciklama: Metinler.bazArsivBosAciklama,
            )
          : ListView.separated(
              itemCount: arsivdekiler.length,
              separatorBuilder: (context, i) =>
                  const Divider(indent: Bosluk.b4),
              itemBuilder: (context, i) {
                final bazMalzeme = arsivdekiler[i];
                return BazMalzemeListeSatiri(
                  key: ValueKey(bazMalzeme.id),
                  bazMalzeme: bazMalzeme,
                  arsivde: true,
                  onTap: () => _formuAc(bazMalzeme.id),
                );
              },
            );
    }

    return ScaffoldMessenger(
      key: _mesajci,
      child: Scaffold(
        appBar: AppBar(
          leading: const UstSayfaGeriButonu(ustYol: Yollar.bazMalzemeler),
          title: const EkranBasligi(Metinler.bazMalzemeArsiviBaslik),
          titleSpacing: IcerikAlani.baslikBoslugu(context),
        ),
        body: IcerikAlani(child: govde),
      ),
    );
  }
}
