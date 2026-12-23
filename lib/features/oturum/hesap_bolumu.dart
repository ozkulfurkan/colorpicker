import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/features/oturum/oturum_saglayicilari.dart';
import 'package:renk_recetesi/features/oturum/veri/oturum.dart';

/// Ayarlar'ın en altındaki Hesap bölümü (TASARIM 15.2): e-posta, rol ve
/// onaylı "Çıkış yap". İzleyicide Ayarlar'da yalnız bu bölüm vardır.
class HesapBolumu extends ConsumerWidget {
  const HesapBolumu({super.key});

  Future<void> _cikis(BuildContext context, WidgetRef ref) async {
    final onay = await showDialog<bool>(
      context: context,
      builder: (context) => const _CikisOnayi(),
    );
    if (onay != true) return;
    // Oturum kapanınca yönlendirici giriş ekranına götürür.
    await ref.read(oturumProvider.notifier).cikisYap();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    final eposta = ref.watch(oturumProvider).oturum?.eposta ?? '';
    final rol = ref.watch(rolProvider).value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Bosluk.b4),
          child: Semantics(
            header: true,
            child: Text(
              Metinler.hesap,
              style: tema.textTheme.titleSmall?.copyWith(
                color: renkler.onSurfaceVariant,
              ),
            ),
          ),
        ),
        ListTile(
          minTileHeight: 72,
          contentPadding: const EdgeInsets.symmetric(horizontal: Bosluk.b4),
          leading: Icon(
            Icons.account_circle_outlined,
            size: Olculer.ikon,
            color: renkler.onSurfaceVariant,
          ),
          title: Semantics(
            label: eposta,
            excludeSemantics: true,
            child: Text(
              eposta,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: tema.textTheme.titleMedium,
            ),
          ),
          subtitle: rol == null
              ? null
              : Text(
                  rol == Rol.yonetici ? Metinler.yonetici : Metinler.izleyici,
                  style: tema.textTheme.bodySmall?.copyWith(
                    color: renkler.onSurfaceVariant,
                  ),
                ),
        ),
        const SizedBox(height: Bosluk.b4),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Bosluk.b4),
          child: Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: () => _cikis(context, ref),
              icon: const Icon(Icons.logout),
              label: const Text(Metinler.cikisYap),
            ),
          ),
        ),
        const SizedBox(height: Bosluk.b6),
      ],
    );
  }
}

class _CikisOnayi extends StatelessWidget {
  const _CikisOnayi();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Kose.kLg),
          ),
          title: const Text(Metinler.cikisYapilsinMi),
          content: const Text(Metinler.cikisAciklama),
          actions: [
            TextButton(
              autofocus: true,
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text(Metinler.vazgec),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text(Metinler.cikisYap),
            ),
          ],
        ),
      ),
    );
  }
}
