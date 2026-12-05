import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/features/ana_sayfa/ana_kabuk.dart';
import 'package:renk_recetesi/features/pigmentler/pigmentler_ekrani.dart';
import 'package:renk_recetesi/features/receteler/receteler_ekrani.dart';
import 'package:renk_recetesi/features/renk_bul/renk_bul_ekrani.dart';

/// Uygulamanın yönlendiricisi. Her sekme kendi gezinme yığınını korur
/// (`StatefulShellRoute.indexedStack`). Açılış sekmesi: Reçeteler.
final yonlendiriciProvider = Provider<GoRouter>((ref) {
  final yonlendirici = GoRouter(
    initialLocation: Yollar.receteler,
    // Bilinmeyen adresler (ör. web'de elle yazılan) Reçeteler'e döner.
    onException: (context, state, router) => router.go(Yollar.receteler),
    routes: [
      GoRoute(
        path: Yollar.kok,
        redirect: (context, state) => Yollar.receteler,
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AnaKabuk(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Yollar.receteler,
                builder: (context, state) => const RecetelerEkrani(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Yollar.pigmentler,
                builder: (context, state) => const PigmentlerEkrani(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Yollar.renkBul,
                builder: (context, state) => const RenkBulEkrani(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(yonlendirici.dispose);
  return yonlendirici;
});
