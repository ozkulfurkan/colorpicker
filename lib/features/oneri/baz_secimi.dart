import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/widgets/bos_durum.dart';
import 'package:renk_recetesi/core/widgets/hata_durumu.dart';
import 'package:renk_recetesi/core/widgets/yukleniyor.dart';
import 'package:renk_recetesi/features/baz_malzemeler/baz_malzeme_saglayicilari.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme.dart';
import 'package:renk_recetesi/features/oneri/oneri_saglayicilari.dart';
import 'package:renk_recetesi/features/oneri/veri/recete_onerisi.dart';
import 'package:renk_recetesi/features/receteler/recete_saglayicilari.dart';
import 'package:renk_recetesi/features/renk_bul/renk_bul_saglayicilari.dart';

/// Baz seçimi alt sayfası (docs/TASARIM.md 12.2): etkin baz malzemeler,
/// her birinde uygun (fotoğraflı, düzeltilmiş) reçete sayısı. En az 2
/// uygun reçetesi olan baz seçilebilir; onay butonu yok, dokununca kapanır
/// ve seçilen baz döner. Kapatılırsa `null`.
Future<BazMalzeme?> oneriBaziSec(BuildContext context) {
  final renkler = Theme.of(context).colorScheme;
  return showModalBottomSheet<BazMalzeme>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useRootNavigator: true,
    backgroundColor: renkler.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(Kose.kLg)),
    ),
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 0.85,
    ),
    builder: (context) => const BazSecimiSayfasi(),
  );
}

/// Alt sayfanın gövdesi.
class BazSecimiSayfasi extends ConsumerWidget {
  const BazSecimiSayfasi({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    final bazlar = ref.watch(tumBazMalzemelerProvider);
    final sayilar = ref.watch(oneriAdaySayilariProvider);

    final Widget govde;
    final bazListesi = bazlar.value;
    final sayiHaritasi = sayilar.value;
    if (bazListesi != null && sayiHaritasi != null) {
      govde = _liste(context, bazListesi, sayiHaritasi);
    } else if (bazlar.hasError || sayilar.hasError) {
      govde = HataDurumu(
        hata: bazlar.error ?? sayilar.error,
        tekrarDene: () => ref
          ..invalidate(tumBazMalzemelerProvider)
          ..invalidate(etkinRecetelerProvider)
          ..invalidate(anaFotolarProvider),
      );
    } else {
      govde = const Yukleniyor();
    }

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: Bosluk.b4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Bosluk.b4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      Metinler.oneriBazSoru,
                      style: tema.textTheme.titleMedium,
                    ),
                  ),
                  Text(
                    Metinler.oneriBazAciklama,
                    style: tema.textTheme.bodySmall?.copyWith(
                      color: renkler.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: Bosluk.b2),
            govde,
          ],
        ),
      ),
    );
  }

  Widget _liste(
    BuildContext context,
    List<BazMalzeme> tumu,
    Map<String, int> sayilar,
  ) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    // Depo koda göre verir (formdaki sıra, 9.5.1); arşivli baz listelenmez.
    final bazlar = [
      for (final b in tumu)
        if (!b.arsivlendi) b,
    ];
    if (bazlar.isEmpty) {
      return const BosDurum(
        ikon: Icons.palette_outlined,
        baslik: Metinler.bazMalzemeYokBaslik,
        aciklama: Metinler.bazMalzemeYokAciklama,
      );
    }
    final hicUygunYok =
        bazlar.every((b) => (sayilar[b.id] ?? 0) < OneriAyarlari.adayEnAz);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hicUygunYok)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Bosluk.b4,
              0,
              Bosluk.b4,
              Bosluk.b2,
            ),
            child: Text(
              Metinler.oneriHicBazUygunDegil,
              style: tema.textTheme.bodyLarge?.copyWith(
                color: renkler.onSurfaceVariant,
              ),
            ),
          ),
        for (final baz in bazlar)
          _BazOgesi(baz: baz, sayi: sayilar[baz.id] ?? 0),
      ],
    );
  }
}

class _BazOgesi extends StatelessWidget {
  const _BazOgesi({required this.baz, required this.sayi});

  final BazMalzeme baz;
  final int sayi;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final etkin = sayi >= OneriAyarlari.adayEnAz;
    void sec() => Navigator.of(context).pop(baz);
    return Semantics(
      container: true,
      button: true,
      enabled: etkin,
      label: Metinler.oneriBazEtiketi(baz.ad, sayi, etkin: etkin),
      onTapHint: etkin ? Metinler.oneriHesapla : null,
      onTap: etkin ? sec : null,
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: ListTile(
          enabled: etkin,
          minTileHeight: 64,
          contentPadding: const EdgeInsets.symmetric(horizontal: Bosluk.b4),
          titleTextStyle: tema.textTheme.bodyLarge,
          subtitleTextStyle: tema.textTheme.bodySmall?.copyWith(
            color: tema.colorScheme.onSurfaceVariant,
          ),
          title: Text(baz.ad),
          // Pasif öğede ListTile alt yazıyı da soldurur (2,68:1, UI-1);
          // gerekçe okunmalı: renk açıkça verilir (tam opak, ≥ 4,5:1).
          // Başlık soluk kalır, dokunma pasiftir.
          subtitle: Text(
            Metinler.oneriBazAltYazi(sayi, etkin: etkin),
            style: TextStyle(color: tema.colorScheme.onSurfaceVariant),
          ),
          trailing: etkin ? const Icon(Icons.chevron_right) : null,
          onTap: etkin ? sec : null,
        ),
      ),
    );
  }
}
