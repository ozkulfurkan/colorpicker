import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/widgets/bos_durum.dart';
import 'package:renk_recetesi/core/widgets/icerik_alani.dart';

/// Derlemede sunucu adresi/anahtarı verilmediğinde (ya da geçersizse)
/// gösterilen tek ekran (docs/BULUT.md 5). Uygulama sessizce yerel moda
/// düşmez; düğme yoktur (kullanıcının yapabileceği bir şey yok).
class YapilandirmaEksikEkrani extends StatelessWidget {
  const YapilandirmaEksikEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    final renkler = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: IcerikAlani(
          child: BosDurum(
            ikon: Icons.cloud_off_outlined,
            ikonRengi: renkler.error,
            baslik: Metinler.yapilandirmaEksikBaslik,
            aciklama: Metinler.yapilandirmaEksikAciklama,
          ),
        ),
      ),
    );
  }
}
