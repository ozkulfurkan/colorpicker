import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/tek_gezinme.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/widgets/ekran_basligi.dart';
import 'package:renk_recetesi/core/widgets/geri_butonu.dart';
import 'package:renk_recetesi/core/widgets/icerik_alani.dart';

/// Ayarlar (docs/TASARIM.md 8.2): bu sürümde tek satır, "Baz malzemeler".
/// Kök gezgindedir; alt menü görünmez.
class AyarlarEkrani extends StatelessWidget {
  const AyarlarEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    return Scaffold(
      appBar: AppBar(
        leading: const UstSayfaGeriButonu(ustYol: Yollar.receteler),
        title: const EkranBasligi(Metinler.ayarlar),
        titleSpacing: IcerikAlani.baslikBoslugu(context),
      ),
      body: IcerikAlani(
        child: ListView(
          padding: const EdgeInsets.only(top: Bosluk.b2),
          children: [
            ListTile(
              minTileHeight: 72,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: Bosluk.b4,
              ),
              leading: Icon(
                Icons.layers_outlined,
                size: Olculer.ikon,
                color: renkler.onSurfaceVariant,
              ),
              title: Text(
                Metinler.bazMalzemeler,
                style: tema.textTheme.titleMedium?.copyWith(
                  color: renkler.onSurface,
                ),
              ),
              subtitle: Text(
                Metinler.bazMalzemelerAciklama,
                style: tema.textTheme.bodySmall?.copyWith(
                  color: renkler.onSurfaceVariant,
                ),
              ),
              trailing: Icon(
                Icons.chevron_right,
                size: Olculer.ikon,
                color: renkler.onSurfaceVariant,
              ),
              onTap: () =>
                  TekGezinme.push<Object?>(context, Yollar.bazMalzemeler),
            ),
            const Divider(indent: Bosluk.b4),
          ],
        ),
      ),
    );
  }
}
