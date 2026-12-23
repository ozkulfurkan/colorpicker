import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';

/// Ortak onay diyaloğu (docs/TASARIM.md 7.4, 7.5): en çok 400 px, köşe 16,
/// "Vazgeç" varsayılan odak. `true` → onay, `false`/`null` → vazgeç.
class OnayDiyalogu extends StatelessWidget {
  const OnayDiyalogu({
    super.key,
    required this.baslik,
    required this.icerik,
    required this.onayMetni,
    this.vazgecMetni = Metinler.vazgec,
  });

  final String baslik;
  final List<String> icerik;
  final String onayMetni;

  /// Sol (varsayılan odaklı) düğme; ör. yüklemede "Devam et" (15.5).
  final String vazgecMetni;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Kose.kLg),
          ),
          title: Text(baslik),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < icerik.length; i++) ...[
                if (i > 0) const SizedBox(height: Bosluk.b2),
                Text(icerik[i]),
              ],
            ],
          ),
          actions: [
            TextButton(
              autofocus: true,
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(vazgecMetni),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(onayMetni),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Kaydetmeden çıkılsın mı?" sorusu (TASARIM 7.4). Çık → `true`.
Future<bool> cikisOnayiSor(BuildContext context) async {
  final cik = await showDialog<bool>(
    context: context,
    builder: (context) => const OnayDiyalogu(
      baslik: Metinler.kaydetmedenCikBaslik,
      icerik: [Metinler.kaydetmedenCikAciklama],
      onayMetni: Metinler.cik,
    ),
  );
  return cik ?? false;
}
