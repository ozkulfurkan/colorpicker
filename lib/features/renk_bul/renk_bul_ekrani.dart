import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/widgets/bos_durum.dart';
import 'package:renk_recetesi/core/widgets/icerik_alani.dart';

/// Renk bul sekmesi (iskelet sürümü: yalnız boş durum).
class RenkBulEkrani extends StatelessWidget {
  const RenkBulEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(Metinler.renkBul),
        titleSpacing: IcerikAlani.baslikBoslugu(context),
      ),
      body: const IcerikAlani(
        child: BosDurum(
          ikon: Icons.colorize_outlined,
          baslik: Metinler.renkBulBosBaslik,
          aciklama: Metinler.renkBulBosAciklama,
        ),
      ),
    );
  }
}
