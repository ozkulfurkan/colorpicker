import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/yonlendirici.dart';
import 'package:renk_recetesi/core/theme/uygulama_temasi.dart';

/// Uygulamanın kökü: tema, Türkçe yerelleştirme ve yönlendirici.
class RenkRecetesiUygulamasi extends ConsumerWidget {
  const RenkRecetesiUygulamasi({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final yonlendirici = ref.watch(yonlendiriciProvider);
    return MaterialApp.router(
      title: Metinler.uygulamaAdi,
      debugShowCheckedModeBanner: false,
      theme: UygulamaTemasi.acik,
      locale: const Locale('tr'),
      supportedLocales: const [Locale('tr')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: yonlendirici,
    );
  }
}
