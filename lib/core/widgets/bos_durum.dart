import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/theme/olculer.dart';

/// Ekranda gösterilecek veri yokken çıkan ortak bileşen (docs/TASARIM.md 4.4).
class BosDurum extends StatelessWidget {
  const BosDurum({
    super.key,
    required this.ikon,
    required this.baslik,
    required this.aciklama,
    this.ikonRengi,
    this.buton,
  });

  final IconData ikon;
  final String baslik;
  final String aciklama;

  /// İkon rengi; verilmezse `onSurfaceVariant` (hata durumunda `error`).
  final Color? ikonRengi;

  /// İsteğe bağlı `OutlinedButton`; ekranda FAB varsa verilmez.
  final Widget? buton;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    final ekButon = buton;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: Bosluk.b8,
          vertical: Bosluk.b6,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              ikon,
              size: Olculer.buyukIkon,
              color: ikonRengi ?? renkler.onSurfaceVariant,
            ),
            const SizedBox(height: Bosluk.b4),
            // Ekran okuyucunun başlık gezintisinde bulunsun.
            Semantics(
              header: true,
              container: true,
              child: Text(
                baslik,
                textAlign: TextAlign.center,
                style: tema.textTheme.headlineSmall?.copyWith(
                  color: renkler.onSurface,
                ),
              ),
            ),
            const SizedBox(height: Bosluk.b2),
            Text(
              aciklama,
              // Kesilmez: büyük yazıda satır sayısı artar, alan kaydırılır.
              textAlign: TextAlign.center,
              style: tema.textTheme.bodyLarge?.copyWith(
                color: renkler.onSurfaceVariant,
              ),
            ),
            if (ekButon != null) ...[
              const SizedBox(height: Bosluk.b6),
              ekButon,
            ],
          ],
        ),
      ),
    );
  }
}
