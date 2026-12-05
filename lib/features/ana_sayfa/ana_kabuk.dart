import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';

/// Alt menülü ana kabuk: Reçeteler · Pigmentler · Renk bul
/// (docs/TASARIM.md 5.1).
class AnaKabuk extends StatelessWidget {
  const AnaKabuk({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _sekmeSec(int sira) {
    navigationShell.goBranch(
      sira,
      // Seçili sekmeye yeniden dokununca o sekmenin başına dönülür.
      initialLocation: sira == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final renkler = Theme.of(context).colorScheme;
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: DecoratedBox(
        // Çizgi menünün önüne boyanır; yoksa opak zemin onu örter.
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: renkler.outlineVariant)),
        ),
        child: NavigationBar(
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: _sekmeSec,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long),
              label: Metinler.receteler,
            ),
            NavigationDestination(
              icon: Icon(Icons.palette_outlined),
              selectedIcon: Icon(Icons.palette),
              label: Metinler.pigmentler,
            ),
            NavigationDestination(
              icon: Icon(Icons.colorize_outlined),
              selectedIcon: Icon(Icons.colorize),
              label: Metinler.renkBul,
            ),
          ],
        ),
      ),
    );
  }
}
