import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/widgets/hata_durumu.dart';
import 'package:renk_recetesi/core/widgets/yukleniyor.dart';
import 'package:renk_recetesi/features/oturum/oturum_saglayicilari.dart';

/// Oturum açıkken rol bilinene kadar uygulamayı bekletir (TASARIM 15.2):
/// rol okunurken `Yukleniyor`, okunamazsa `HataDurumu` + "Tekrar dene".
/// Profili olmayan hesapta oturum kapatılır; giriş ekranı nedenini yazar.
///
/// `MaterialApp.router`'ın `builder`'ında, yönlendiricinin üstündedir;
/// oturum yokken yönlendirici zaten giriş ekranını gösterir.
class OturumKapisi extends ConsumerWidget {
  const OturumKapisi({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final oturumVar = ref.watch(oturumProvider.select((d) => d.oturum != null));
    if (!oturumVar) return child;
    final rol = ref.watch(rolProvider);
    if (rol.value != null) return child;
    if (rol is AsyncData<Object?> && !rol.isLoading) {
      // Profil yok: oturum kapatılır (giriş ekranı nedenini yazar).
      // Çağrı tekrarlansa da zararsız (oturum yoksa bir şey yapmaz).
      final bildirici = ref.read(oturumProvider.notifier);
      WidgetsBinding.instance
          .addPostFrameCallback((_) => bildirici.hesapEtkinDegil());
    }
    if (rol.hasError && !rol.isLoading) {
      return Scaffold(
        body: HataDurumu(
          aciklama: Metinler.sunucuyaUlasilamadi,
          tekrarDene: () => ref.invalidate(rolProvider),
        ),
      );
    }
    return const Scaffold(body: Yukleniyor());
  }
}
