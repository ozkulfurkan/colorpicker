import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/core/bulut/supabase_istemcisi.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/features/receteler/recete_suzgeci.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';
import 'package:renk_recetesi/features/receteler/veri/recete_deposu_provider.dart';

/// Arşivlenmemiş reçeteler, koda göre (depo sırası).
final etkinRecetelerProvider = StreamProvider.autoDispose<List<ReceteDetayi>>(
  (ref) => ref.watch(receteDeposuProvider).izle(),
);

/// Arşivlenmiş reçeteler, koda göre.
final arsivRecetelerProvider = StreamProvider.autoDispose<List<ReceteDetayi>>(
  (ref) => ref.watch(receteDeposuProvider).arsivIzle(),
);

/// Düzenleme formu için tek reçete ve kalemleri; bulunamazsa `null`.
final receteProvider = FutureProvider.autoDispose.family<ReceteDetayi?, String>(
  (ref, id) => ref.watch(receteDeposuProvider).getir(id),
);

/// Detay ekranı için tek reçete (arşivli de olabilir); stok, arşiv ya da
/// düzenleme değiştikçe yeniden yayar. Bulunamazsa `null`.
final receteIzleProvider =
    StreamProvider.autoDispose.family<ReceteDetayi?, String>(
  (ref, id) => ref.watch(receteDeposuProvider).tekIzle(id),
);

/// Reçete listesinin arama ve süzgeç durumu. Sekme içinde korunur
/// (`autoDispose` değil), uygulama kapanınca sıfırlanır (TASARIM 9.3).
final receteSuzgeciProvider =
    NotifierProvider<ReceteSuzgeciDenetcisi, ReceteSuzgeci>(
  ReceteSuzgeciDenetcisi.new,
);

class ReceteSuzgeciDenetcisi extends Notifier<ReceteSuzgeci> {
  @override
  ReceteSuzgeci build() {
    ref.watch(oturumKullanicisiProvider); // çıkışta sıfırlanır
    return const ReceteSuzgeci();
  }

  void aramaYaz(String metin) => state = state.copyWith(arama: metin);

  void bazSec(String? id) => state = state.copyWith(bazMalzemeId: () => id);

  void renkSec(RenkAilesi? aile) =>
      state = state.copyWith(renkAilesi: () => aile);

  void yapilabilirDegistir() =>
      state = state.copyWith(yapilabilir: !state.yapilabilir);

  /// Arama ve üç çipi sıfırlar.
  void temizle() => state = const ReceteSuzgeci();
}
