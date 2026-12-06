import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/widgets/ekran_basligi.dart';
import 'package:renk_recetesi/core/widgets/geri_butonu.dart';
import 'package:renk_recetesi/core/widgets/icerik_alani.dart';

/// Reçete detayı (docs/TASARIM.md 9.6). Geçici iskelet: gezinme için yol
/// hazır; içerik K2'nin reçete detay görevinde yazılır.
class ReceteDetayEkrani extends StatelessWidget {
  const ReceteDetayEkrani({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const UstSayfaGeriButonu(ustYol: Yollar.receteler),
        title: const EkranBasligi(Metinler.recete),
        titleSpacing: IcerikAlani.baslikBoslugu(context),
      ),
      body: const SizedBox.shrink(),
    );
  }
}
