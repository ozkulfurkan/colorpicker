import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';

/// Formların sabit alt çubuğu: tam genişlik "Kaydet" (docs/TASARIM.md 7.4).
///
/// Kayıt sürerken buton pasiftir ve 20 px bekleme göstergesi taşır.
///
/// Fotoğraf sihirbazı (TASARIM 10.3) aynı çubuğu [metin] ("Devam") ve
/// soldaki tek [ikincil] düğmeyle ("Referans yok") kullanır; [onPressed]
/// `null` ise buton pasiftir.
class KaydetCubugu extends StatelessWidget {
  const KaydetCubugu({
    super.key,
    required this.kaydediliyor,
    required this.onPressed,
    this.metin = Metinler.kaydet,
    this.ikincil,
    this.beklemeEtiketi = Metinler.kaydediliyor,
    this.ikon,
  });

  final bool kaydediliyor;
  final VoidCallback? onPressed;

  /// Butonun yazısı.
  final String metin;

  /// Verilirse butonun solunda gösterilir (ör. `TextButton`).
  final Widget? ikincil;

  /// Bekleme göstergesinin ekran okuyucu etiketi (Renk bul: "Hesaplanıyor").
  final String beklemeEtiketi;

  /// Verilirse yazının solunda 18 px ikon (`FilledButton.icon` biçimi; K5
  /// "Dosya seç", "Dışa aktar").
  final IconData? ikon;

  @override
  Widget build(BuildContext context) {
    final renkler = Theme.of(context).colorScheme;
    return Padding(
      // Klavye açılınca çubuk klavyenin üstüne çıkar.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: renkler.outlineVariant)),
        ),
        child: ColoredBox(
          color: renkler.surface,
          child: SafeArea(
            top: false,
            child: Align(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: Olculer.icerikEnGenis,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(Bosluk.b4),
                  child: _satir(FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(
                        Olculer.butonYuksekligi,
                      ),
                    ),
                    onPressed: kaydediliyor ? null : onPressed,
                    child: kaydediliyor
                        ? Semantics(
                            label: beklemeEtiketi,
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: renkler.onPrimary,
                              ),
                            ),
                          )
                        : _yazi(),
                  )),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _yazi() {
    final simge = ikon;
    if (simge == null) return Text(metin);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(simge, size: 18),
        const SizedBox(width: Bosluk.b2),
        Flexible(child: Text(metin, textAlign: TextAlign.center)),
      ],
    );
  }

  /// İki buton yan yana; dar alanda ya da büyük yazıda (≥ 1,5×) alt alta,
  /// ana buton üstte (UI-404).
  Widget _satir(Widget buton) {
    final sol = ikincil;
    if (sol == null) return buton;
    return Builder(
      builder: (context) {
        final buyukYazi = MediaQuery.textScalerOf(context).scale(1) >= 1.5;
        return LayoutBuilder(
          builder: (context, sinir) {
            if (buyukYazi || sinir.maxWidth < _yanYanaEnAz) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  buton,
                  const SizedBox(height: Bosluk.b2),
                  sol,
                ],
              );
            }
            return Row(
              children: [
                sol,
                const SizedBox(width: Bosluk.b4),
                Expanded(child: buton),
              ],
            );
          },
        );
      },
    );
  }

  /// İki buton yan yana için en az genişlik (2 × 140 + aralık).
  static const double _yanYanaEnAz = 2 * 140 + Bosluk.b4;
}
