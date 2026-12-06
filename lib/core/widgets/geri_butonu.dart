import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

/// AppBar geri oku (docs/TASARIM.md 8). Yığında önceki sayfa varsa
/// `maybePop` (PopScope'a uyar); yoksa (ör. web'de adres elle yazıldı)
/// [ustYol]'a `go` ile gider.
class UstSayfaGeriButonu extends StatelessWidget {
  const UstSayfaGeriButonu({super.key, required this.ustYol});

  final String ustYol;

  @override
  Widget build(BuildContext context) {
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
