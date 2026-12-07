import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/core/bulut/supabase_istemcisi.dart';
import 'package:renk_recetesi/core/bulut/yenileme.dart';
import 'package:renk_recetesi/core/veri/veritabani_provider.dart';
import 'package:renk_recetesi/features/oturum/oturum_saglayicilari.dart';
import 'package:renk_recetesi/features/tasima/veri/drift_tasima_kaynagi.dart';
import 'package:renk_recetesi/features/tasima/veri/supabase_tasima_hedefi.dart';
import 'package:renk_recetesi/features/tasima/veri/tasima_deposu.dart';
import 'package:renk_recetesi/features/tasima/veri/tasiyici.dart';

/// Eski yerel veritabanı (Drift). Web'de aynı tarayıcı kaynağındaki
/// veritabanı açılır (docs/BULUT.md 7). Testlerde bellek içi Drift ya da
/// sahte kaynak verilir.
final tasimaKaynagiProvider = Provider<TasimaKaynagi>(
  (ref) => DriftTasimaKaynagi(ref.watch(veritabaniProvider)),
);

final tasimaHedefiProvider = Provider<TasimaHedefi>((ref) {
  ref.watch(oturumKullanicisiProvider);
  return SupabaseTasimaHedefi(
    ref.watch(supabaseIstemcisiProvider),
    ref.watch(yenileyiciProvider),
  );
});

final tasiyiciProvider = Provider<Tasiyici>(
  (ref) => Tasiyici(
    ref.watch(tasimaKaynagiProvider),
    ref.watch(tasimaHedefiProvider),
  ),
);

/// Reçeteler kartı için durum (TASARIM 15.6). Yalnız yönetici; izleyicide ve
/// okunamazsa `null` (kart çıkmaz; taşıma kartın asıl işi değildir, hata
/// listeyi bozmasın).
final tasimaDurumuProvider = FutureProvider<TasimaDurumu?>((ref) async {
  if (!ref.watch(yoneticiMiProvider)) return null;
  try {
    return await ref.watch(tasiyiciProvider).durum();
  } catch (_) {
    return null;
  }
});

/// "Kapat"a basıldı: kart bu oturumda gizlenir (sonraki açılışta yeniden
/// çıkar; taşınmamış veri kalmasın).
final tasimaKartiKapaliProvider =
    NotifierProvider<TasimaKartiKapali, bool>(TasimaKartiKapali.new);

class TasimaKartiKapali extends Notifier<bool> {
  @override
  bool build() => false;

  void kapat() => state = true;
}
