import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/tek_gezinme.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/widgets/bos_durum.dart';
import 'package:renk_recetesi/core/widgets/icerik_alani.dart';

/// Reçeteler sekmesi (iskelet sürümü: yalnız boş durum). AppBar'ın sağında
/// Ayarlar'a giriş butonu vardır (docs/TASARIM.md 8.1).
class RecetelerEkrani extends StatelessWidget {
  const RecetelerEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    final ekranGenisligi = MediaQuery.sizeOf(context).width;
    return Scaffold(
      appBar: AppBar(
        title: const Text(Metinler.receteler),
        titleSpacing: IcerikAlani.baslikBoslugu(context),
        actionsPadding: EdgeInsets.only(
          right: IcerikAlani.kenarBoslugu(ekranGenisligi) + Bosluk.b2,
        ),
        actions: const [AyarlarButonu()],
      ),
      body: const IcerikAlani(
        child: BosDurum(
          ikon: Icons.receipt_long_outlined,
          baslik: Metinler.recetelerBosBaslik,
          aciklama: Metinler.recetelerBosAciklama,
        ),
      ),
    );
  }
}

/// Reçeteler AppBar'ındaki ikon + metinli "Ayarlar" butonu (TASARIM 8.1).
class AyarlarButonu extends StatelessWidget {
  const AyarlarButonu({super.key});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    return TextButton.icon(
      onPressed: () => TekGezinme.push<Object?>(context, Yollar.ayarlar),
      style: TextButton.styleFrom(
        foregroundColor: renkler.onSurface,
        iconColor: renkler.onSurfaceVariant,
        iconSize: 20,
        textStyle: tema.textTheme.labelLarge,
        minimumSize: const Size(
          Olculer.butonYuksekligi,
          Olculer.butonYuksekligi,
        ),
      ),
      icon: const Icon(Icons.settings_outlined),
      label: const Text(Metinler.ayarlar),
    );
  }
}
