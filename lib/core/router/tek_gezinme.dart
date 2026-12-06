import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

/// Aynı sayfadan üst üste gezinmeyi önler (UI-201).
///
/// Web'de çift tıklama ya da iOS'ta hızlı çift dokunuş aynı formu (ya da
/// sayfayı) iki kez açmasın diye, bir sayfadan başlatılan `push` sürerken
/// aynı sayfadan gelen yeni istekler yok sayılır ve `null` döner.
///
/// Açılan sayfa kapanınca (push'un geleceği tamamlanınca) kilit kalkar.
/// Açılan sayfa sonuç bildirmeden kaldırılırsa (ör. web'de tarayıcının geri
/// tuşu ya da `context.go`; go_router bu durumda geleceği tamamlamaz) kilit,
/// sayfa yeniden en üstte göründükten sonraki ilk dokunuşta kalkar.
abstract final class TekGezinme {
  /// Sayfa (rota) → süren gezinme. Rota nesnelerini tutmasın diye `Expando`.
  static final Expando<_Kilit> _kilitler = Expando<_Kilit>('TekGezinme');

  /// [yol]'a `context.push` yapar; aynı sayfadan başka bir push sürüyorsa
  /// hiçbir şey yapmaz ve `null` döner.
  static Future<T?> push<T extends Object?>(
    BuildContext context,
    String yol,
  ) async {
    final rota = ModalRoute.of(context);
    if (rota == null) return context.push<T>(yol);

    final suren = _kilitler[rota];
    if (suren != null && !(suren.kareGecti && _enUstteMi(context))) {
      return null;
    }

    final kilit = _Kilit();
    _kilitler[rota] = kilit;
    // Push bir sonraki karede uygulanır; o kareye kadar sayfa hâlâ en üstte
    // görünür. Kare geçmeden gelen dokunuş her durumda yok sayılır.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      kilit.kareGecti = true;
    });
    try {
      return await context.push<T>(yol);
    } finally {
      if (identical(_kilitler[rota], kilit)) _kilitler[rota] = null;
    }
  }

  /// [context]'in sayfası ve onu taşıyan bütün üst sayfalar (iç içe
  /// gezginler) en üstte mi?
  static bool _enUstteMi(BuildContext context) {
    BuildContext? baglam = context;
    while (baglam != null && baglam.mounted) {
      final rota = ModalRoute.of(baglam);
      if (rota == null) return true;
      if (!rota.isCurrent) return false;
      baglam = rota.navigator?.context;
    }
    return true;
  }
}

class _Kilit {
  bool kareGecti = false;
}
