import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';

/// Veri yüklenirken gösterilen ortak bileşen (docs/TASARIM.md 4.6).
///
/// Ortada dönen gösterge ve altında "Yükleniyor…"; iskelet animasyonu yok.
/// Yerel veri çoğunlukla hemen geldiği için gösterge ancak [gecikme]
/// sonra görünür; öncesinde alan boştur (bir kare yanıp sönmez, UI-104).
class Yukleniyor extends StatefulWidget {
  const Yukleniyor({super.key, this.metin = Metinler.yukleniyor});

  /// Göstergenin altındaki yazı (Reçete önerisi: "Hesaplanıyor…").
  final String metin;

  /// Göstergenin görünmeden önce beklediği süre.
  static const Duration gecikme = Duration(milliseconds: 300);

  @override
  State<Yukleniyor> createState() => _YukleniyorState();
}

class _YukleniyorState extends State<Yukleniyor> {
  Timer? _zamanlayici;
  bool _gorunur = false;

  @override
  void initState() {
    super.initState();
    _zamanlayici = Timer(Yukleniyor.gecikme, () {
      if (mounted) setState(() => _gorunur = true);
    });
  }

  @override
  void dispose() {
    _zamanlayici?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_gorunur) return const SizedBox.shrink();
    final tema = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: Bosluk.b8,
          vertical: Bosluk.b6,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Metin zaten okunduğu için gösterge ekran okuyucuya ayrıca
            // bildirilmez.
            const ExcludeSemantics(child: CircularProgressIndicator()),
            const SizedBox(height: Bosluk.b4),
            Text(
              widget.metin,
              textAlign: TextAlign.center,
              style: tema.textTheme.bodyLarge?.copyWith(
                color: tema.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
