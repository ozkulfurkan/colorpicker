import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/widgets/bos_durum.dart';

/// Veri yüklenemediğinde gösterilen ortak bileşen (docs/TASARIM.md 4.5).
///
/// Yerleşim [BosDurum] ile aynıdır; ikon `error_outline` ve `error` rengidir.
///
/// "Tekrar dene"ye basılınca buton pasifleşir ve yazısının yerinde 20 px
/// bekleme göstergesi döner (TASARIM 4.6, buton içindeki bekleme; UI-105).
/// Gösterge en az [enAzBekleme] kadar görünür; ekran yeniden yükleme
/// sürdüğünü [yeniliyor] ile bildirirse o süre boyunca da görünür.
/// Yeniden deneme yine başarısızsa buton eski hâline döner.
class HataDurumu extends StatefulWidget {
  const HataDurumu({
    super.key,
    this.aciklama = Metinler.hataAciklama,
    this.tekrarDene,
    this.yeniliyor = false,
  });

  /// Kullanıcının anlayacağı tek cümle; teknik ayrıntı içermez.
  final String aciklama;

  /// Verilirse "Tekrar dene" butonu gösterilir.
  final VoidCallback? tekrarDene;

  /// Veri yeniden yükleniyor mu (ör. `AsyncValue.isLoading`).
  final bool yeniliyor;

  /// Yerel veri çoğunlukla hemen geldiği için göstergenin en kısa süresi;
  /// daha kısası göz kırpması gibi görünür, basışın işe yaradığı anlaşılmaz.
  static const Duration enAzBekleme = Duration(milliseconds: 600);

  @override
  State<HataDurumu> createState() => _HataDurumuState();
}

class _HataDurumuState extends State<HataDurumu> {
  Timer? _zamanlayici;

  bool get _bekliyor => _zamanlayici != null || widget.yeniliyor;

  void _dene() {
    final yeniden = widget.tekrarDene;
    if (yeniden == null || _bekliyor) return;
    setState(() {
      _zamanlayici = Timer(HataDurumu.enAzBekleme, () {
        if (mounted) setState(() => _zamanlayici = null);
      });
    });
    yeniden();
  }

  @override
  void dispose() {
    _zamanlayici?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final renkler = Theme.of(context).colorScheme;
    return BosDurum(
      ikon: Icons.error_outline,
      ikonRengi: renkler.error,
      baslik: Metinler.hataBaslik,
      aciklama: widget.aciklama,
      buton: widget.tekrarDene == null
          ? null
          : _bekliyor
              ? OutlinedButton(
                  onPressed: null,
                  child: Semantics(
                    label: Metinler.yukleniyor,
                    liveRegion: true,
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: renkler.primary,
                      ),
                    ),
                  ),
                )
              : OutlinedButton.icon(
                  onPressed: _dene,
                  icon: const Icon(Icons.refresh),
                  label: const Text(Metinler.tekrarDene),
                ),
    );
  }
}
