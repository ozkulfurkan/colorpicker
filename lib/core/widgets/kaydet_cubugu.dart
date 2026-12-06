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
  });

  final bool kaydediliyor;
  final VoidCallback? onPressed;

  /// Butonun yazısı.
  final String metin;

  /// Verilirse butonun solunda gösterilir (ör. `TextButton`).
  final Widget? ikincil;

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
                            label: Metinler.kaydediliyor,
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: renkler.onPrimary,
                              ),
                            ),
                          )
                        : Text(metin),
                  )),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _satir(Widget buton) {
    final sol = ikincil;
    if (sol == null) return buton;
    return Row(
      children: [
        sol,
        const SizedBox(width: Bosluk.b4),
        Expanded(child: buton),
      ],
    );
  }
}
