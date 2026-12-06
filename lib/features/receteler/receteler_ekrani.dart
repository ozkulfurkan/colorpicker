import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/widgets/bos_durum.dart';
import 'package:renk_recetesi/core/widgets/icerik_alani.dart';

/// Reçeteler sekmesi (iskelet sürümü: yalnız boş durum).
class RecetelerEkrani extends StatelessWidget {
  const RecetelerEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(Metinler.receteler),
        titleSpacing: IcerikAlani.baslikBoslugu(context),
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
