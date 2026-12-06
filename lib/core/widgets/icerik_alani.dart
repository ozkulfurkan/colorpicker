import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/theme/olculer.dart';

/// Sayfa içeriğini en çok 640 px genişlikte tutar ve ortalar
/// (docs/TASARIM.md 3.1). Dar ekranlarda tam genişliktir.
class IcerikAlani extends StatelessWidget {
  const IcerikAlani({super.key, required this.child});

  final Widget child;

  /// Verilen ekran genişliğinde 640 px içerik alanının sol kenar boşluğu.
  /// Dar ekranda 0'dır.
  static double kenarBoslugu(double ekranGenisligi) {
    final fazla = ekranGenisligi - Olculer.icerikEnGenis;
    return fazla > 0 ? fazla / 2 : 0;
  }

  /// AppBar başlığının içerik alanıyla hizalı başlaması için
  /// `AppBar.titleSpacing` değeri: içerik alanının sol kenarı + 16 px.
  static double baslikBoslugu(BuildContext context) =>
      kenarBoslugu(MediaQuery.sizeOf(context).width) + Bosluk.b4;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: Olculer.icerikEnGenis),
        child: child,
      ),
    );
  }
}
