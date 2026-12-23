import 'dart:async';

import 'package:flutter_riverpod/misc.dart' show ProviderException;
import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/core/widgets/bos_durum.dart';

/// Veri yüklenemediğinde gösterilen ortak bileşen (docs/TASARIM.md 4.5).
///
/// Yerleşim [BosDurum] ile aynıdır; ikon `error_outline` ve `error` rengidir.
///
/// "Tekrar dene"ye basılınca buton pasifleşir ve yazısının yerinde 20 px
/// bekleme göstergesi döner (TASARIM 4.6, buton içindeki bekleme; UI-105).
/// Gösterge en az [enAzBekleme] kadar görünür; ekran yeniden yükleme
/// sürdüğünü [yeniliyor] ile bildirirse o süre boyunca da görünür.
/// Yeniden deneme yine başarısızsa buton eski hâline döner; buton türü
/// hiç değişmez, klavye odağı butona geri verilir (UI-K7-01).
class HataDurumu extends StatefulWidget {
  const HataDurumu({
    super.key,
    this.hata,
    this.aciklama = Metinler.hataAciklama,
    this.tekrarDene,
    this.yeniliyor = false,
  });

  /// Yakalanan hata; internet yoksa ikon ve metin buna göre değişir
  /// (TASARIM 15.4).
  final Object? hata;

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

  /// Buton türü ve odak düğümü bekleme boyunca aynı kalır (UI-K7-01);
  /// pasifken kaybolan klavye odağı bekleme bitince geri verilir.
  final FocusNode _odak = FocusNode(debugLabel: 'Tekrar dene');
  bool _odagiGeriVer = false;

  bool get _bekliyor => _zamanlayici != null || widget.yeniliyor;

  static bool _internetYok(Object? hata) => switch (hata) {
        BaglantiYokHatasi() => true,
        ProviderException(:final exception) => _internetYok(exception),
        _ => false,
      };

  void _dene() {
    final yeniden = widget.tekrarDene;
    if (yeniden == null || _bekliyor) return;
    setState(() {
      _odagiGeriVer = _odak.hasFocus;
      _zamanlayici = Timer(HataDurumu.enAzBekleme, () {
        if (mounted) setState(() => _zamanlayici = null);
      });
    });
    yeniden();
  }

  void _odagiDondur() {
    if (!_odagiGeriVer || _bekliyor) return;
    _odagiGeriVer = false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _odak.canRequestFocus) _odak.requestFocus();
    });
  }

  @override
  void dispose() {
    _zamanlayici?.cancel();
    _odak.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final renkler = Theme.of(context).colorScheme;
    final bekliyor = _bekliyor;
    _odagiDondur();
    final internetYok = _internetYok(widget.hata);
    return BosDurum(
      ikon: internetYok ? Icons.wifi_off : Icons.error_outline,
      ikonRengi: renkler.error,
      baslik: internetYok ? Metinler.internetYokBaslik : Metinler.hataBaslik,
      aciklama: internetYok ? Metinler.internetYokAciklama : widget.aciklama,
      buton: widget.tekrarDene == null
          ? null
          : OutlinedButton(
              focusNode: _odak,
              onPressed: bekliyor ? null : _dene,
              child: bekliyor
                  ? Semantics(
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
                    )
                  : const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.refresh, size: 18),
                        SizedBox(width: 8),
                        Text(Metinler.tekrarDene),
                      ],
                    ),
            ),
    );
  }
}
