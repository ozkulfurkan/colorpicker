import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/widgets/ekran_basligi.dart';
import 'package:renk_recetesi/core/widgets/geri_butonu.dart';
import 'package:renk_recetesi/core/widgets/icerik_alani.dart';

/// Reçete ekleme/düzenleme formu (docs/TASARIM.md 9.5). Geçici iskelet:
/// gezinme için yol hazır; alanlar K2'nin reçete formu görevinde yazılır.
class ReceteFormuEkrani extends StatelessWidget {
  const ReceteFormuEkrani({super.key, this.id});

  /// Düzenlenecek reçete; `null` ise yeni reçete.
  final String? id;

  @override
  Widget build(BuildContext context) {
    final duzenlenen = id;
    return Scaffold(
      appBar: AppBar(
        leading: UstSayfaGeriButonu(
          ustYol: duzenlenen == null
              ? Yollar.receteler
              : Yollar.receteDetay(duzenlenen),
        ),
        title: EkranBasligi(
          duzenlenen == null ? Metinler.yeniRecete : Metinler.receteyiDuzenle,
        ),
        titleSpacing: IcerikAlani.baslikBoslugu(context),
      ),
      body: const SizedBox.shrink(),
    );
  }
}
