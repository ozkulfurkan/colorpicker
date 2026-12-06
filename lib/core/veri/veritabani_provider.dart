import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/core/veri/veritabani.dart';

/// Uygulama boyunca tek veritabanı örneği. Testlerde
/// `veritabaniProvider.overrideWithValue(Veritabani(NativeDatabase.memory()))`
/// ile bellek içi veritabanı verilir.
final veritabaniProvider = Provider<Veritabani>((ref) {
  final veritabani = Veritabani();
  ref.onDispose(veritabani.close);
  return veritabani;
});
