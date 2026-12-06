import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/features/ana_sayfa/ana_kabuk.dart';
import 'package:renk_recetesi/features/pigmentler/arsiv_ekrani.dart';
import 'package:renk_recetesi/features/pigmentler/pigment_formu_ekrani.dart';
import 'package:renk_recetesi/features/pigmentler/pigmentler_ekrani.dart';
import 'package:renk_recetesi/features/receteler/receteler_ekrani.dart';
import 'package:renk_recetesi/features/renk_bul/renk_bul_ekrani.dart';

/// Uygulamanın yönlendiricisi. Her sekme kendi gezinme yığınını korur
/// (`StatefulShellRoute.indexedStack`). Açılış sekmesi: Reçeteler.
///
/// Pigment formu kök gezgindedir: formda alt menü görünmez (TASARIM 7).
final yonlendiriciProvider = Provider<GoRouter>((ref) {
  final kokAnahtar = GlobalKey<NavigatorState>(debugLabel: 'kok');
  final yonlendirici = GoRouter(
    navigatorKey: kokAnahtar,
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
                routes: [
                  // Sabit yollar `:id`'den önce gelir.
                  GoRoute(
                    path: 'arsiv',
                    builder: (context, state) => const ArsivEkrani(),
                  ),
                  GoRoute(
                    path: 'yeni',
                    parentNavigatorKey: kokAnahtar,
                    builder: (context, state) => const PigmentFormuEkrani(),
                  ),
                  GoRoute(
                    path: ':id',
                    parentNavigatorKey: kokAnahtar,
                    builder: (context, state) => PigmentFormuEkrani(
                      id: state.pathParameters['id'],
                    ),
                  ),
                ],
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
