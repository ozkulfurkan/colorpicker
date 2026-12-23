import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/widgets/bilgi_cubugu.dart';
import 'package:renk_recetesi/core/widgets/ekran_basligi.dart';
import 'package:renk_recetesi/core/widgets/geri_butonu.dart';
import 'package:renk_recetesi/core/widgets/hata_durumu.dart';
import 'package:renk_recetesi/core/widgets/icerik_alani.dart';
import 'package:renk_recetesi/core/widgets/kaydet_cubugu.dart';
import 'package:renk_recetesi/core/widgets/yukleniyor.dart';
import 'package:renk_recetesi/features/aktarim/aktarim_bilesenleri.dart';
import 'package:renk_recetesi/features/aktarim/aktarim_saglayicilari.dart';
import 'package:renk_recetesi/features/aktarim/veri/aktarim_deposu_provider.dart';
import 'package:renk_recetesi/features/aktarim/veri/disa_aktarma.dart';

/// Dışa aktar (TASARIM 13.7): bütün kayıtlar tek ZIP'te (yedek).
class DisaAktarEkrani extends ConsumerStatefulWidget {
  const DisaAktarEkrani({super.key});

  @override
  ConsumerState<DisaAktarEkrani> createState() => _DisaAktarEkraniState();
}

class _DisaAktarEkraniState extends ConsumerState<DisaAktarEkrani> {
  bool _hazirlaniyor = false;
  final GlobalKey _butonAnahtari = GlobalKey();

  Future<void> _disaAktar() async {
    final mesajci = ScaffoldMessenger.maybeOf(context);
    final butonBaglami = _butonAnahtari.currentContext;
    final konum = butonBaglami == null ? null : ekranKonumu(butonBaglami);
    setState(() => _hazirlaniyor = true);
    try {
      final simdi = ref.read(aktarimSaatiProvider)();
      final veri = await ref.read(aktarimDeposuProvider).yedekVerisi();
      final bayt = await ref.read(yedekHazirlayiciProvider)(veri, simdi);
      final sonuc = await ref.read(dosyaPaylasiciProvider).paylas(
            yedekDosyaAdi(simdi),
            bayt,
            mime: zipMime,
            konum: konum,
          );
      if (!mounted) return;
      switch (sonuc) {
        case PaylasimSonucu.paylasildi:
          bilgiGoster(mesajci, context, Metinler.yedekHazirlandi);
        case PaylasimSonucu.indirildi:
          bilgiGoster(mesajci, context, Metinler.yedekIndirildi);
        case PaylasimSonucu.iptal:
          break;
      }
    } catch (_) {
      if (!mounted) return;
      bilgiGoster(mesajci, context, Metinler.yedekHazirlanamadi);
    } finally {
      if (mounted) setState(() => _hazirlaniyor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    final sayilar = ref.watch(yedekSayilariProvider);
    final ikincil = tema.textTheme.bodySmall?.copyWith(
      color: renkler.onSurfaceVariant,
    );
    return Scaffold(
      appBar: AppBar(
        leading: const UstSayfaGeriButonu(ustYol: Yollar.ayarlar),
        title: const EkranBasligi(Metinler.disaAktar),
        titleSpacing: IcerikAlani.baslikBoslugu(context),
      ),
      body: IcerikAlani(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: Bosluk.b4),
          children: [
            const SizedBox(height: Bosluk.b4),
            Text(Metinler.disaAktarGiris, style: tema.textTheme.bodyLarge),
            const SizedBox(height: Bosluk.b6),
            const BolumBasligi(Metinler.yedekteOlacaklar),
            const SizedBox(height: Bosluk.b2),
            switch (sayilar) {
              AsyncData(:final value) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _SayiSatiri(Metinler.turPigmentler, value.pigment),
                    _SayiSatiri(Metinler.turBazMalzemeler, value.baz),
                    _SayiSatiri(Metinler.turReceteler, value.recete),
                    _SayiSatiri(Metinler.turRecetePigmentleri, value.kalem),
                    _SayiSatiri(Metinler.turOlcumler, value.olcum),
                  ],
                ),
              AsyncError(:final error) => HataDurumu(
                hata: error,
                  tekrarDene: () => ref.invalidate(yedekSayilariProvider),
                ),
              _ => const SizedBox(height: 192, child: Yukleniyor()),
            },
            Text(Metinler.arsivdekilerDahil, style: ikincil),
            const SizedBox(height: Bosluk.b4),
            const UyariKarti(
              baslik: Metinler.fotograflarYedekteYokBaslik,
              govde: Metinler.fotograflarYedekteYokGovde,
            ),
            const SizedBox(height: Bosluk.b4),
            Text(Metinler.yedekMusteriUyari, style: ikincil),
            const SizedBox(height: Bosluk.b6),
          ],
        ),
      ),
      bottomNavigationBar: KaydetCubugu(
        key: _butonAnahtari,
        kaydediliyor: _hazirlaniyor,
        metin: Metinler.disaAktar,
        ikon: Icons.upload_outlined,
        beklemeEtiketi: Metinler.hazirlaniyor,
        onPressed: _disaAktar,
      ),
    );
  }
}

/// "Pigmentler … 42": ≥ 48 px, odak almaz. Yazı ≥ 1,5× ya da ekran
/// < 360 px ise sayı adın altına iner (11.4 / 12.6 kuralı).
class _SayiSatiri extends StatelessWidget {
  const _SayiSatiri(this.ad, this.sayi);

  final String ad;
  final int sayi;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final yazi = tema.textTheme.bodyLarge;
    final sayiYazisi = yazi?.copyWith(fontFeatures: tabularRakamlar);
    final altAlta = MediaQuery.textScalerOf(context).scale(1) >= 1.5 ||
        MediaQuery.sizeOf(context).width < 360;
    return Semantics(
      container: true,
      label: '$ad, $sayi',
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Bosluk.b2),
          child: altAlta
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(ad, style: yazi),
                    Text('$sayi', style: sayiYazisi),
                  ],
                )
              : Row(
                  children: [
                    Expanded(child: Text(ad, style: yazi)),
                    const SizedBox(width: Bosluk.b4),
                    Text('$sayi', style: sayiYazisi),
                  ],
                ),
        ),
      ),
    );
  }
}
