import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:renk_recetesi/core/router/cikis_korumasi.dart';
import 'package:renk_recetesi/core/router/erisim_korumasi.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/features/ana_sayfa/ana_kabuk.dart';
import 'package:renk_recetesi/features/aktarim/disa_aktar_ekrani.dart';
import 'package:renk_recetesi/features/tasima/buluta_tasi_ekrani.dart';
import 'package:renk_recetesi/features/aktarim/ice_aktar_ekrani.dart';
import 'package:renk_recetesi/features/ayarlar/ayarlar_ekrani.dart';
import 'package:renk_recetesi/features/baz_malzemeler/baz_arsiv_ekrani.dart';
import 'package:renk_recetesi/features/baz_malzemeler/baz_malzeme_formu_ekrani.dart';
import 'package:renk_recetesi/features/baz_malzemeler/baz_malzemeler_ekrani.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_detay_ekrani.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_ekle_ekrani.dart';
import 'package:renk_recetesi/features/fotograflar/toplu_fotograf_ekrani.dart';
import 'package:renk_recetesi/features/denemeler/duzeltme_ekrani.dart';
import 'package:renk_recetesi/features/formulasyon/formul_giris_ekrani.dart';
import 'package:renk_recetesi/features/formulasyon/formul_sonuc_ekrani.dart';
import 'package:renk_recetesi/features/formulasyon/formulasyon_saglayicilari.dart';
import 'package:renk_recetesi/features/formulasyon/model_durumu_ekrani.dart';
import 'package:renk_recetesi/features/gecmis/gecmis_ekrani.dart';
import 'package:renk_recetesi/features/olcumler/eksikler_ekrani.dart';
import 'package:renk_recetesi/features/olcumler/olcum_ekrani.dart';
import 'package:renk_recetesi/features/oneri/oneri_saglayicilari.dart';
import 'package:renk_recetesi/features/oturum/giris_ekrani.dart';
import 'package:renk_recetesi/features/oturum/oturum_saglayicilari.dart';
import 'package:renk_recetesi/features/oneri/recete_onerisi_ekrani.dart';
import 'package:renk_recetesi/features/pigmentler/arsiv_ekrani.dart';
import 'package:renk_recetesi/features/pigmentler/pigment_formu_ekrani.dart';
import 'package:renk_recetesi/features/pigmentler/pigmentler_ekrani.dart';
import 'package:renk_recetesi/features/receteler/recete_arsiv_ekrani.dart';
import 'package:renk_recetesi/features/receteler/recete_detay_ekrani.dart';
import 'package:renk_recetesi/features/receteler/recete_formu_ekrani.dart';
import 'package:renk_recetesi/features/receteler/receteler_ekrani.dart';
import 'package:renk_recetesi/features/renk_bul/lab_giris_ekrani.dart';
import 'package:renk_recetesi/features/renk_bul/renk_bul_ekrani.dart';
import 'package:renk_recetesi/features/renk_bul/renk_bul_fotograf_ekrani.dart';
import 'package:renk_recetesi/features/renk_bul/renk_bul_saglayicilari.dart';
import 'package:renk_recetesi/features/renk_bul/renk_bul_sonuc_ekrani.dart';

/// Uygulamanın yönlendiricisi. Her sekme kendi gezinme yığınını korur
/// (`StatefulShellRoute.indexedStack`). Açılış sekmesi: Reçeteler.
///
/// Pigment ve reçete formları ile bütün Ayarlar sayfaları kök gezgindedir:
/// alt menü görünmez (TASARIM 7, 8, 9). Form yollarında `onExit` kaydedilmemiş
/// değişikliği sorar (web'de tarayıcı geri tuşu dahil, UI-101).
///
/// K8: oturum yoksa her yol `/giris`'e; izleyici form ve yönetim yollarına
/// giremez (`erisimYonlendirmesi`, TASARIM 15.1–15.3). Oturum ya da rol
/// değişince yönlendirme yeniden değerlendirilir.
final yonlendiriciProvider = Provider<GoRouter>((ref) {
  final kokAnahtar = GlobalKey<NavigatorState>(debugLabel: 'kok');
  final yenile = ValueNotifier<int>(0);
  ref
    ..listen(oturumProvider, (_, __) => yenile.value++)
    ..listen(rolProvider, (_, __) => yenile.value++)
    ..onDispose(yenile.dispose);
  final yonlendirici = GoRouter(
    navigatorKey: kokAnahtar,
    initialLocation: Yollar.receteler,
    refreshListenable: yenile,
    redirect: (context, state) => erisimYonlendirmesi(
      konum: state.uri,
      oturumVar: ref.read(oturumProvider).oturum != null,
      rol: ref.read(rolProvider).value,
    ),
    // Bilinmeyen adresler (ör. web'de elle yazılan) Reçeteler'e döner.
    onException: (context, state, router) => router.go(Yollar.receteler),
    routes: [
      GoRoute(
        path: Yollar.giris,
        builder: (context, state) => const GirisEkrani(),
      ),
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
                routes: [
                  // Sabit yollar `:id`'den önce gelir (TASARIM 9.0).
                  GoRoute(
                    path: 'arsiv',
                    builder: (context, state) => const ReceteArsivEkrani(),
                  ),
                  GoRoute(
                    path: 'yeni',
                    parentNavigatorKey: kokAnahtar,
                    onExit: _formdanCikis,
                    builder: (context, state) => ReceteFormuEkrani(
                      ayniId: state.uri.queryParameters['ayni'],
                      kopyaId: state.uri.queryParameters['kopya'],
                    ),
                  ),
                  GoRoute(
                    path: 'yeni-deneme',
                    parentNavigatorKey: kokAnahtar,
                    onExit: _formdanCikis,
                    redirect: (context, state) =>
                        ref.read(denemeFormuProvider) == null
                            ? Yollar.receteler
                            : null,
                    builder: (context, state) => ReceteFormuEkrani(
                      deneme: ref.read(denemeFormuProvider),
                    ),
                  ),
                  GoRoute(
                    path: 'eksikler',
                    builder: (context, state) => const EksiklerEkrani(),
                  ),
                  _receteDetayYolu(ReceteKonumu.receteler, kokAnahtar),
                ],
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
                    onExit: _formdanCikis,
                    builder: (context, state) => const PigmentFormuEkrani(),
                  ),
                  GoRoute(
                    path: ':id',
                    parentNavigatorKey: kokAnahtar,
                    onExit: _formdanCikis,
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
                routes: [
                  GoRoute(
                    path: 'lab',
                    builder: (context, state) => const LabGirisEkrani(),
                  ),
                  GoRoute(
                    path: 'model-durumu',
                    builder: (context, state) => ModelDurumuEkrani(
                      bazId: state.uri.queryParameters['baz'],
                    ),
                  ),
                  // Girdi yalnız bellekte; yoksa giriş ekranına (TASARIM 18).
                  GoRoute(
                    path: 'formul',
                    onExit: _formdanCikis,
                    builder: (context, state) => const FormulGirisEkrani(),
                    routes: [
                      GoRoute(
                        path: 'sonuc',
                        redirect: (context, state) =>
                            ref.read(formulIstegiProvider) == null
                                ? Yollar.formul
                                : null,
                        builder: (context, state) => const FormulSonucEkrani(),
                        routes: [
                          GoRoute(
                            path: 'kaydet',
                            parentNavigatorKey: kokAnahtar,
                            onExit: _formdanCikis,
                            redirect: (context, state) =>
                                ref.read(denemeFormuProvider) == null
                                    ? Yollar.formulSonuc
                                    : null,
                            builder: (context, state) => ReceteFormuEkrani(
                              deneme: ref.read(denemeFormuProvider),
                            ),
                          ),
                          _receteDetayYolu(ReceteKonumu.formul, kokAnahtar),
                        ],
                      ),
                    ],
                  ),
                  // Fotoğraf yalnız bellekte gelir; yoksa başlangıca
                  // (TASARIM 11: web'de doğrudan adres / yenileme).
                  GoRoute(
                    path: 'fotograf',
                    parentNavigatorKey: kokAnahtar,
                    redirect: (context, state) =>
                        ref.read(renkBulFotografiProvider) == null
                            ? Yollar.renkBul
                            : null,
                    builder: (context, state) => const RenkBulFotografEkrani(),
                  ),
                  // Hedef (son arama) yalnız bellekte; yoksa başlangıca.
                  // Bu yönlendirme bütün alt yollarda da çalışır (öneri,
                  // önerili form, kaynak detayı; G-501). Reçete detayı ve
                  // öneri sonuçların altında: Renk bul sekmesi seçili
                  // kalır, geri sonuçlara döner (TASARIM 11, UI-2).
                  GoRoute(
                    path: 'sonuc',
                    redirect: (context, state) =>
                        ref.read(sonAramaProvider) == null
                            ? Yollar.renkBul
                            : null,
                    builder: (context, state) => const RenkBulSonucEkrani(),
                    routes: [
                      _receteDetayYolu(ReceteKonumu.renkBul, kokAnahtar),
                      // Reçete önerisi: hedef ve baz yalnız bellekte; yoksa
                      // başlangıca (TASARIM 12). Kaynak reçete detayı öneri
                      // altında (geri öneriye); önerili form kök gezginde.
                      GoRoute(
                        path: 'oneri',
                        redirect: (context, state) =>
                            ref.read(sonAramaProvider) == null ||
                                    ref.read(oneriSecimiProvider) == null
                                ? Yollar.renkBul
                                : null,
                        builder: (context, state) =>
                            const ReceteOnerisiEkrani(),
                        routes: [
                          GoRoute(
                            path: 'kaydet',
                            parentNavigatorKey: kokAnahtar,
                            onExit: _formdanCikis,
                            redirect: (context, state) =>
                                ref.read(oneriFormuProvider) == null
                                    ? Yollar.renkBulOneri
                                    : null,
                            builder: (context, state) => ReceteFormuEkrani(
                              oneri: ref.read(oneriFormuProvider),
                            ),
                          ),
                          _receteDetayYolu(ReceteKonumu.oneri, kokAnahtar),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      // Ayarlar bir sekme değildir; kabuğun dışında olduğu için bütün alt
      // sayfaları kök gezgindedir.
      GoRoute(
        path: Yollar.ayarlar,
        builder: (context, state) => const AyarlarEkrani(),
        routes: [
          GoRoute(
            path: 'ice-aktar',
            builder: (context, state) => const IceAktarEkrani(),
          ),
          GoRoute(
            path: 'disa-aktar',
            builder: (context, state) => const DisaAktarEkrani(),
          ),
          GoRoute(
            path: 'olcum-kosullari',
            onExit: _formdanCikis,
            builder: (context, state) => const OlcumKosullariEkrani(),
          ),
          GoRoute(
            path: 'toplu-fotograf',
            parentNavigatorKey: kokAnahtar,
            onExit: _formdanCikis,
            builder: (context, state) => const TopluFotografEkrani(),
          ),
          GoRoute(
            path: 'buluta-tasi',
            builder: (context, state) => const BulutaTasiEkrani(),
          ),
          GoRoute(
            path: 'baz-malzemeler',
            builder: (context, state) => const BazMalzemelerEkrani(),
            routes: [
              // Sabit yollar `:id`'den önce gelir.
              GoRoute(
                path: 'arsiv',
                builder: (context, state) => const BazArsivEkrani(),
              ),
              GoRoute(
                path: 'yeni',
                onExit: _formdanCikis,
                builder: (context, state) => const BazMalzemeFormuEkrani(),
              ),
              GoRoute(
                path: ':id',
                onExit: _formdanCikis,
                builder: (context, state) => BazMalzemeFormuEkrani(
                  id: state.pathParameters['id'],
                ),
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

/// Reçete detayı ve alt sayfaları; [konum]'un sekmesinde (Reçeteler ya da
/// Renk bul sonuçları). Düzenleme formu ve fotoğraf sihirbazı kök
/// gezgindedir (alt menü yok); fotoğraf detayı sekmenin dalındadır.
GoRoute _receteDetayYolu(
  ReceteKonumu konum,
  GlobalKey<NavigatorState> kokAnahtar,
) {
  final ad = konum == ReceteKonumu.receteler ? ':id' : 'recete/:id';
  return GoRoute(
    path: ad,
    builder: (context, state) => ReceteDetayEkrani(
      id: state.pathParameters['id']!,
      konum: konum,
    ),
    routes: [
      GoRoute(
        path: 'duzenle',
        parentNavigatorKey: kokAnahtar,
        onExit: _formdanCikis,
        builder: (context, state) => ReceteFormuEkrani(
          id: state.pathParameters['id'],
          konum: konum,
        ),
      ),
      // Fotoğraf sihirbazı: fotoğraf yalnız bellekte gelir; yoksa ekran
      // detaya döner (TASARIM 10).
      GoRoute(
        path: 'fotograf-ekle',
        parentNavigatorKey: kokAnahtar,
        onExit: _formdanCikis,
        builder: (context, state) => FotografEkleEkrani(
          receteId: state.pathParameters['id']!,
          konum: konum,
        ),
      ),
      GoRoute(
        path: 'olcum',
        parentNavigatorKey: kokAnahtar,
        onExit: _formdanCikis,
        builder: (context, state) => OlcumEkrani(
          receteId: state.pathParameters['id']!,
          konum: konum,
        ),
      ),
      GoRoute(
        path: 'olcum/:olcumId',
        parentNavigatorKey: kokAnahtar,
        onExit: _formdanCikis,
        builder: (context, state) => OlcumEkrani(
          receteId: state.pathParameters['id']!,
          olcumId: state.pathParameters['olcumId'],
          konum: konum,
        ),
      ),
      GoRoute(
        path: 'duzeltme',
        builder: (context, state) => DuzeltmeEkrani(
          receteId: state.pathParameters['id']!,
          konum: konum,
        ),
      ),
      GoRoute(
        path: 'gecmis',
        builder: (context, state) => GecmisEkrani(
          receteId: state.pathParameters['id']!,
          konum: konum,
        ),
      ),
      GoRoute(
        path: 'fotograflar/:fotoId',
        builder: (context, state) => FotografDetayEkrani(
          receteId: state.pathParameters['id']!,
          fotografId: state.pathParameters['fotoId']!,
          konum: konum,
        ),
      ),
    ],
  );
}

/// Form yollarının `onExit`'i: açık form kaydedilmemiş değişikliği sorar.
FutureOr<bool> _formdanCikis(BuildContext context, GoRouterState state) =>
    CikisKorumasi.cikilabilirMi();
