import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/core/bulut/yenileme.dart';
import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/core/widgets/bilgi_cubugu.dart';

/// Listeyi aşağı çekince ekrandaki verileri sunucudan yeniden çeker
/// (docs/BULUT.md 5; Realtime yok). Başarısızsa liste olduğu gibi kalır ve
/// SnackBar "Bağlantı kesildi…" + "Tekrar dene" (TASARIM 15.4).
class AsagiCekYenile extends ConsumerWidget {
  const AsagiCekYenile({super.key, this.mesajci, required this.child});

  /// SnackBar'ın gösterileceği ekranın mesajcısı; yoksa en yakın mesajcı.
  final GlobalKey<ScaffoldMessengerState>? mesajci;

  /// Kaydırılabilir liste.
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Future<void> yenile() async {
      try {
        await ref.read(yenileyiciProvider).yenile();
      } on VeriHatasi {
        if (!context.mounted) return;
        bilgiGoster(
          mesajci?.currentState ?? ScaffoldMessenger.maybeOf(context),
          context,
          Metinler.baglantiKesildi,
          eylem: SnackBarAction(
            label: Metinler.tekrarDene,
            onPressed: () => yenile(),
          ),
        );
      }
    }

    return RefreshIndicator(
      onRefresh: yenile,
      // Liste kısa olsa da çekilebilsin.
      notificationPredicate: (bildirim) => bildirim.depth == 0,
      child: child,
    );
  }
}

/// Uygulama öne gelince (`AppLifecycleState.resumed`) açık listeleri
/// yeniden çeker (docs/BULUT.md 5). Hata sessizdir: ekranlar eski veriyi
/// gösterir, kullanıcı aşağı çekip yeniden dener.
class OneGelinceYenile extends ConsumerStatefulWidget {
  const OneGelinceYenile({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<OneGelinceYenile> createState() => _OneGelinceYenileState();
}

class _OneGelinceYenileState extends ConsumerState<OneGelinceYenile> {
  late final AppLifecycleListener _dinleyici;

  @override
  void initState() {
    super.initState();
    _dinleyici = AppLifecycleListener(
      onResume: () =>
          ref.read(yenileyiciProvider).yenile().catchError((Object _) {}),
    );
  }

  @override
  void dispose() {
    _dinleyici.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
