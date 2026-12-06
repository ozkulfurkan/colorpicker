import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/core/router/form_sonucu.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme_deposu_provider.dart';

/// Arşivliler dahil bütün baz malzemeler, koda göre (depo sırası).
///
/// Liste ekranı etkinleri ve arşivdeki sayıyı, arşiv ekranı arşivdekileri
/// bu tek akıştan süzer.
final tumBazMalzemelerProvider = StreamProvider.autoDispose<List<BazMalzeme>>(
  (ref) => ref.watch(bazMalzemeDeposuProvider).izle(arsivlilerDahil: true),
);

/// Düzenleme formu için tek baz malzeme; bulunamazsa `null`.
final bazMalzemeProvider =
    FutureProvider.autoDispose.family<BazMalzeme?, String>(
  (ref, id) => ref.watch(bazMalzemeDeposuProvider).getir(id),
);

/// Baz malzeme formunun önceki sayfaya bıraktığı sonuç.
typedef BazMalzemeFormSonucu = FormSonucu;
