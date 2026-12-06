import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/core/router/form_sonucu.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment_deposu_provider.dart';

/// Arşivliler dahil bütün pigmentler, koda göre (depo sırası).
///
/// Liste ekranı etkin pigmentleri ve arşivdeki sayıyı, arşiv ekranı
/// arşivdekileri bu tek akıştan süzer; iki görünüm hep tutarlı kalır.
final tumPigmentlerProvider = StreamProvider.autoDispose<List<Pigment>>(
  (ref) => ref.watch(pigmentDeposuProvider).izle(arsivlilerDahil: true),
);

/// Düzenleme formu için tek pigment; bulunamazsa `null`.
final pigmentProvider = FutureProvider.autoDispose.family<Pigment?, String>(
  (ref, id) => ref.watch(pigmentDeposuProvider).getir(id),
);

/// Pigment formunun önceki sayfaya bıraktığı sonuç.
typedef PigmentFormSonucu = FormSonucu;
