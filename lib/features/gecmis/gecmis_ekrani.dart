import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/widgets/bos_durum.dart';
import 'package:renk_recetesi/core/widgets/ekran_basligi.dart';
import 'package:renk_recetesi/core/widgets/geri_butonu.dart';
import 'package:renk_recetesi/core/widgets/hata_durumu.dart';
import 'package:renk_recetesi/core/widgets/icerik_alani.dart';
import 'package:renk_recetesi/core/widgets/yukleniyor.dart';
import 'package:renk_recetesi/features/gecmis/veri/gecmis.dart';
import 'package:renk_recetesi/features/gecmis/veri/gecmis_deposu.dart';

/// Reçetenin değişiklik geçmişi (TASARIM 16.3): yalnız okunur, yeni → eski.
class GecmisEkrani extends ConsumerWidget {
  const GecmisEkrani({
    super.key,
    required this.receteId,
    this.konum = ReceteKonumu.receteler,
  });

  final String receteId;
  final ReceteKonumu konum;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final durum = ref.watch(receteGecmisiProvider(receteId));
    final olaylar = durum.value;
    final Widget govde;
    if (olaylar != null) {
      govde = olaylar.isEmpty
          ? const BosDurum(
              ikon: Icons.history,
              baslik: Metinler.gecmisBosBaslik,
              aciklama: Metinler.gecmisBosAciklama,
            )
          : ListView.separated(
              itemCount: olaylar.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, i) => _OlaySatiri(olaylar[i]),
            );
    } else if (durum.hasError) {
      govde = HataDurumu(
        hata: durum.error,
        yeniliyor: durum.isLoading,
        tekrarDene: () => ref.invalidate(receteGecmisiProvider(receteId)),
      );
    } else {
      govde = const Yukleniyor();
    }
    return Scaffold(
      appBar: AppBar(
        leading: UstSayfaGeriButonu(ustYol: konum.detay(receteId)),
        title: const EkranBasligi(Metinler.gecmis),
        titleSpacing: IcerikAlani.baslikBoslugu(context),
      ),
      body: IcerikAlani(child: govde),
    );
  }
}

class _OlaySatiri extends StatelessWidget {
  const _OlaySatiri(this.olay);

  final GecmisOlayi olay;

  static String _zaman(DateTime utc) {
    final z = utc.toLocal();
    String iki(int n) => n.toString().padLeft(2, '0');
    return '${iki(z.day)}.${iki(z.month)}.${z.year} '
        '${iki(z.hour)}:${iki(z.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Bosluk.b4,
          vertical: Bosluk.b3,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${_zaman(olay.zaman)} · ${olay.kim ?? Metinler.gecmisSistem}',
              style: tema.textTheme.bodySmall?.copyWith(
                color: tema.colorScheme.onSurfaceVariant,
              ),
            ),
            for (final satir in olay.satirlar)
              Padding(
                padding: const EdgeInsets.only(top: Bosluk.b1),
                child: Text(satir, style: tema.textTheme.bodyLarge),
              ),
          ],
        ),
      ),
    );
  }
}
