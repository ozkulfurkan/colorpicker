import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/widgets/bos_durum.dart';

/// Veri yüklenemediğinde gösterilen ortak bileşen (docs/TASARIM.md 4.5).
///
/// Yerleşim [BosDurum] ile aynıdır; ikon `error_outline` ve `error` rengidir.
class HataDurumu extends StatelessWidget {
  const HataDurumu({
    super.key,
    this.aciklama = Metinler.hataAciklama,
    this.tekrarDene,
  });

  /// Kullanıcının anlayacağı tek cümle; teknik ayrıntı içermez.
  final String aciklama;

  /// Verilirse "Tekrar dene" butonu gösterilir.
  final VoidCallback? tekrarDene;

  @override
  Widget build(BuildContext context) {
    final yeniden = tekrarDene;
    return BosDurum(
      ikon: Icons.error_outline,
      ikonRengi: Theme.of(context).colorScheme.error,
      baslik: Metinler.hataBaslik,
      aciklama: aciklama,
      buton: yeniden == null
          ? null
          : OutlinedButton.icon(
              onPressed: yeniden,
              icon: const Icon(Icons.refresh),
              label: const Text(Metinler.tekrarDene),
            ),
    );
  }
}
