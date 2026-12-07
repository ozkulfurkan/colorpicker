import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

/// AppBar geri oku (docs/TASARIM.md 8). Yığında önceki sayfa varsa
/// `maybePop` (PopScope'a uyar); yoksa (ör. web'de adres elle yazıldı)
/// [ustYol]'a `go` ile gider. [etkin] `false` ise ok pasiftir (ör. içe
/// aktarmada ekleme sürerken).
class UstSayfaGeriButonu extends StatelessWidget {
  const UstSayfaGeriButonu(
      {super.key, required this.ustYol, this.etkin = true});

  final String ustYol;
  final bool etkin;

  @override
  Widget build(BuildContext context) {
    if (!etkin) {
      // `BackButton(onPressed: null)` yine `maybePop` yapar; gerçekten
      // pasif ok için düz IconButton.
      return IconButton(
        onPressed: null,
        icon: const BackButtonIcon(),
        tooltip: MaterialLocalizations.of(context).backButtonTooltip,
      );
    }
    return BackButton(
      onPressed: () {
        final gezgin = Navigator.of(context);
        if (gezgin.canPop()) {
          gezgin.maybePop();
        } else {
          context.go(ustYol);
        }
      },
    );
  }
}
