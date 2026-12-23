import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/core/bulut/bulut_ayarlari.dart';
import 'package:renk_recetesi/core/bulut/supabase_istemcisi.dart';
import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/yonlendirici.dart';
import 'package:renk_recetesi/core/theme/uygulama_temasi.dart';
import 'package:renk_recetesi/core/widgets/asagi_cek_yenile.dart';
import 'package:renk_recetesi/features/formulasyon/formulasyon_saglayicilari.dart';
import 'package:renk_recetesi/features/oturum/oturum_kapisi.dart';
import 'package:renk_recetesi/features/oturum/yapilandirma_eksik_ekrani.dart';

/// Uygulamanın kökü: tema, Türkçe yerelleştirme ve yönlendirici.
///
/// Bulut ayarları eksikse yönlendirici hiç kurulmaz; yalnız
/// "Yapılandırma eksik" ekranı gösterilir (docs/BULUT.md 5).
class RenkRecetesiUygulamasi extends ConsumerWidget {
  const RenkRecetesiUygulamasi({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(bulutAyarlariProvider).tamam) {
      return MaterialApp(
        title: Metinler.uygulamaAdi,
        debugShowCheckedModeBanner: false,
        theme: UygulamaTemasi.acik,
        locale: const Locale('tr'),
        supportedLocales: const [Locale('tr')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const YapilandirmaEksikEkrani(),
      );
    }
    // Çıkışta bellekteki hedef ve deneme taslağı hemen silinir.
    ref.listen(oturumKullanicisiProvider, (_, __) => ref
      ..invalidate(formulIstegiProvider)
      ..invalidate(denemeFormuProvider));
    final yonlendirici = ref.watch(yonlendiriciProvider);
    return MaterialApp.router(
      title: Metinler.uygulamaAdi,
      debugShowCheckedModeBanner: false,
      theme: UygulamaTemasi.acik,
      locale: const Locale('tr'),
      supportedLocales: const [Locale('tr')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: yonlendirici,
      builder: (context, child) =>
          OneGelinceYenile(child: OturumKapisi(child: child!)),
    );
  }
}
