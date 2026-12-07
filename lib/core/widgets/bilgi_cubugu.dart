import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/theme/olculer.dart';

/// Geçici bilgi/hata için ortak `SnackBar` (docs/TASARIM.md 4.5 ve 7.7):
/// yüzen, 4 sn, en çok bir eylem. Geniş ekranda en çok 608 px ve ortalı,
/// dar ekranda kenarlardan 16 px.
SnackBar bilgiCubugu(
  BuildContext context,
  String mesaj, {
  SnackBarAction? eylem,
}) {
  const enGenis = Olculer.icerikEnGenis - 2 * Bosluk.b4;
  final ekranGenisligi = MediaQuery.sizeOf(context).width;
  final genis = ekranGenisligi - 2 * Bosluk.b4 > enGenis;
  return SnackBar(
    content: Text(mesaj),
    behavior: SnackBarBehavior.floating,
    duration: const Duration(seconds: 4),
    width: genis ? enGenis : null,
    margin: genis
        ? null
        : const EdgeInsets.fromLTRB(Bosluk.b4, 0, Bosluk.b4, Bosluk.b4),
    action: eylem,
  );
}

/// [mesajci] üzerinde öncekini kapatıp yeni bilgi çubuğunu gösterir.
ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? bilgiGoster(
  ScaffoldMessengerState? mesajci,
  BuildContext context,
  String mesaj, {
  SnackBarAction? eylem,
}) {
  if (mesajci == null) return null;
  mesajci.hideCurrentSnackBar();
  return mesajci.showSnackBar(bilgiCubugu(context, mesaj, eylem: eylem));
}
