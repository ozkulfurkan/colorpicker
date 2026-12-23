import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/tek_gezinme.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/widgets/ekran_basligi.dart';
import 'package:renk_recetesi/core/widgets/geri_butonu.dart';
import 'package:renk_recetesi/core/widgets/icerik_alani.dart';
import 'package:renk_recetesi/features/oturum/hesap_bolumu.dart';
import 'package:renk_recetesi/features/oturum/oturum_saglayicilari.dart';

/// Ayarlar (docs/TASARIM.md 8.2, 13.1): "Baz malzemeler", "Ölçüm
/// koşulları", "İçe aktar",
/// "Dışa aktar" (yalnız yönetici) ve en altta Hesap bölümü (15.2).
/// İzleyicide yalnız Hesap bölümü vardır (15.3). Kök gezgindedir; alt menü
/// görünmez.
class AyarlarEkrani extends ConsumerWidget {
  const AyarlarEkrani({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final yonetici = ref.watch(yoneticiMiProvider);
    return Scaffold(
      appBar: AppBar(
        leading: const UstSayfaGeriButonu(ustYol: Yollar.receteler),
        title: const EkranBasligi(Metinler.ayarlar),
        titleSpacing: IcerikAlani.baslikBoslugu(context),
      ),
      body: IcerikAlani(
        child: ListView(
          padding: const EdgeInsets.only(top: Bosluk.b2),
          children: [
            if (yonetici) ...const [
              _AyarSatiri(
                ikon: Icons.layers_outlined,
                baslik: Metinler.bazMalzemeler,
                aciklama: Metinler.bazMalzemelerAciklama,
                yol: Yollar.bazMalzemeler,
              ),
              Divider(indent: Bosluk.b4),
              _AyarSatiri(
                ikon: Icons.straighten,
                baslik: Metinler.olcumKosullari,
                aciklama: Metinler.olcumKosullariAciklama,
                yol: Yollar.olcumKosullari,
              ),
              Divider(indent: Bosluk.b4),
              _AyarSatiri(
                ikon: Icons.photo_library_outlined,
                baslik: Metinler.topluFotograf,
                aciklama: Metinler.topluFotografAciklama,
                yol: Yollar.topluFotograf,
              ),
              Divider(indent: Bosluk.b4),
              _AyarSatiri(
                ikon: Icons.download_outlined,
                baslik: Metinler.iceAktar,
                aciklama: Metinler.iceAktarAciklama,
                yol: Yollar.iceAktar,
              ),
              Divider(indent: Bosluk.b4),
              _AyarSatiri(
                ikon: Icons.upload_outlined,
                baslik: Metinler.disaAktar,
                aciklama: Metinler.disaAktarAciklama,
                yol: Yollar.disaAktar,
              ),
              Divider(indent: Bosluk.b4),
              SizedBox(height: Bosluk.b6),
            ],
            const HesapBolumu(),
          ],
        ),
      ),
    );
  }
}

/// Ayarlar satırı (8.2 biçimi): ikon, başlık, alt yazı, `chevron_right`.
class _AyarSatiri extends StatelessWidget {
  const _AyarSatiri({
    required this.ikon,
    required this.baslik,
    required this.aciklama,
    required this.yol,
  });

  final IconData ikon;
  final String baslik;
  final String aciklama;
  final String yol;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    return ListTile(
      minTileHeight: 72,
      contentPadding: const EdgeInsets.symmetric(horizontal: Bosluk.b4),
      leading: Icon(ikon, size: Olculer.ikon, color: renkler.onSurfaceVariant),
      title: Text(
        baslik,
        style: tema.textTheme.titleMedium?.copyWith(color: renkler.onSurface),
      ),
      subtitle: Text(
        aciklama,
        style: tema.textTheme.bodySmall?.copyWith(
          color: renkler.onSurfaceVariant,
        ),
      ),
      trailing: Icon(
        Icons.chevron_right,
        size: Olculer.ikon,
        color: renkler.onSurfaceVariant,
      ),
      onTap: () => TekGezinme.push<Object?>(context, yol),
    );
  }
}
