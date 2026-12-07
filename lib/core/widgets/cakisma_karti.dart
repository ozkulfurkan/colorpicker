import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/widgets/onay_diyalogu.dart';

/// Çakışma kartı (TASARIM 15.4): kayıt düzenlenirken başkası değiştirdi.
/// Formun üstünde `errorContainer` kartı ve "Güncel hâlini yükle".
class CakismaKarti extends StatelessWidget {
  const CakismaKarti({super.key, required this.guncelHaliniYukle});

  final VoidCallback? guncelHaliniYukle;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    return Semantics(
      liveRegion: true,
      container: true,
      child: Card(
        margin: EdgeInsets.zero,
        color: renkler.errorContainer,
        child: Padding(
          padding: const EdgeInsets.all(Bosluk.b4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.error_outline,
                size: Olculer.ikon,
                color: renkler.onErrorContainer,
              ),
              const SizedBox(width: Bosluk.b3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      Metinler.cakisma,
                      style: tema.textTheme.bodyMedium?.copyWith(
                        color: renkler.onErrorContainer,
                      ),
                    ),
                    const SizedBox(height: Bosluk.b3),
                    OutlinedButton.icon(
                      onPressed: guncelHaliniYukle,
                      icon: const Icon(Icons.refresh),
                      label: const Text(Metinler.guncelHaliniYukle),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Değişiklikleriniz silinsin mi?" onayı (15.4).
Future<bool> guncelHaliniYukleOnayi(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => const OnayDiyalogu(
        baslik: Metinler.degisikliklerSilinsinMi,
        icerik: [Metinler.degisikliklerSilinirAciklama],
        onayMetni: Metinler.guncelHaliniYukle,
      ),
    ) ==
    true;

/// Düzenleme formunun kuşağı (kayıt kimliği → sayaç). "Güncel hâlini
/// yükle"de artırılır: form anahtarı değişir, form kaydın güncel hâliyle
/// yeniden kurulur (yazılanlar atılır). Arka plan yenilemesi formu
/// sıfırlamaz.
final formKusagiProvider =
    NotifierProvider.family<FormKusagi, int, String>(FormKusagi.new);

class FormKusagi extends Notifier<int> {
  FormKusagi(this.kimlik);

  final String kimlik;

  @override
  int build() => 0;

  void yenile() => state++;
}
