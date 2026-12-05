import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/theme/metin_temasi.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/theme/renk_semasi.dart';

/// Uygulamanın teması (yalnızca açık tema), docs/TASARIM.md 4.7 ve 5.1.
///
/// Material 3 Flutter'da varsayılandır; `useMaterial3` ayrıca verilmez.
abstract final class UygulamaTemasi {
  static final ThemeData acik = ThemeData(
    brightness: Brightness.light,
    colorScheme: renkSemasi,
    textTheme: metinTemasi,
    scaffoldBackgroundColor: renkSemasi.surface,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    visualDensity: VisualDensity.standard,
    appBarTheme: AppBarThemeData(
      backgroundColor: renkSemasi.surface,
      foregroundColor: renkSemasi.onSurface,
      surfaceTintColor: renkSemasi.surfaceTint,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: metinTemasi.titleLarge?.copyWith(
        color: renkSemasi.onSurface,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 80,
      elevation: 0,
      backgroundColor: renkSemasi.surfaceContainer,
      surfaceTintColor: renkSemasi.surfaceTint,
      indicatorColor: renkSemasi.secondaryContainer,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      iconTheme: WidgetStateProperty.resolveWith((durumlar) {
        final secili = durumlar.contains(WidgetState.selected);
        return IconThemeData(
          size: Olculer.ikon,
          color: secili
              ? renkSemasi.onSecondaryContainer
              : renkSemasi.onSurfaceVariant,
        );
      }),
      labelTextStyle: WidgetStateProperty.resolveWith((durumlar) {
        final secili = durumlar.contains(WidgetState.selected);
        return metinTemasi.labelMedium?.copyWith(
          color: secili ? renkSemasi.onSurface : renkSemasi.onSurfaceVariant,
        );
      }),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, Olculer.butonYuksekligi),
        padding: const EdgeInsets.symmetric(horizontal: Bosluk.b6),
        textStyle: metinTemasi.labelLarge,
        iconSize: 20,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, Olculer.butonYuksekligi),
        padding: const EdgeInsets.symmetric(horizontal: Bosluk.b6),
        textStyle: metinTemasi.labelLarge,
        iconSize: 20,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(64, Olculer.butonYuksekligi),
        padding: const EdgeInsets.symmetric(horizontal: Bosluk.b6),
        textStyle: metinTemasi.labelLarge,
        iconSize: 20,
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: renkSemasi.primary,
      foregroundColor: renkSemasi.onPrimary,
      extendedTextStyle: metinTemasi.labelLarge,
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: renkSemasi.surfaceContainerHighest,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: Bosluk.b4,
        vertical: 14,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Kose.kMd),
        borderSide: BorderSide(color: renkSemasi.outline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Kose.kMd),
        borderSide: BorderSide(color: renkSemasi.outline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Kose.kMd),
        borderSide: BorderSide(color: renkSemasi.primary, width: 2),
      ),
    ),
    searchBarTheme: SearchBarThemeData(
      backgroundColor: WidgetStatePropertyAll(renkSemasi.surfaceContainerHigh),
      surfaceTintColor: WidgetStatePropertyAll(renkSemasi.surfaceTint),
      elevation: const WidgetStatePropertyAll<double>(0),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(Kose.kMd)),
      ),
      constraints: const BoxConstraints(minHeight: 56),
    ),
    cardTheme: CardThemeData(
      color: renkSemasi.surfaceContainerLow,
      surfaceTintColor: renkSemasi.surfaceTint,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Kose.kMd),
      ),
    ),
    dividerTheme: DividerThemeData(
      color: renkSemasi.outlineVariant,
      thickness: 1,
      space: 1,
    ),
  );
}
