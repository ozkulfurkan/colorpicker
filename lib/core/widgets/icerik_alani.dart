import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/theme/olculer.dart';

/// Sayfa içeriğini en çok 640 px genişlikte tutar ve ortalar
/// (docs/TASARIM.md 3.1). Dar ekranlarda tam genişliktir.
class IcerikAlani extends StatelessWidget {
  const IcerikAlani({super.key, required this.child});

  final Widget child;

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
