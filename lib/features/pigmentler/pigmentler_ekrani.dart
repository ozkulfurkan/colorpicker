import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/widgets/bos_durum.dart';
import 'package:renk_recetesi/core/widgets/icerik_alani.dart';

/// Pigmentler sekmesi (iskelet sürümü: yalnız boş durum).
class PigmentlerEkrani extends StatelessWidget {
  const PigmentlerEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(Metinler.pigmentler),
        titleSpacing: IcerikAlani.baslikBoslugu(context),
      ),
      body: const IcerikAlani(
        child: BosDurum(
          ikon: Icons.palette_outlined,
          baslik: Metinler.pigmentlerBosBaslik,
          aciklama: Metinler.pigmentlerBosAciklama,
        ),
      ),
    );
  }
}
