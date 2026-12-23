import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/widgets/bilgi_cubugu.dart';
import 'package:renk_recetesi/core/widgets/ekran_basligi.dart';
import 'package:renk_recetesi/core/widgets/geri_butonu.dart';
import 'package:renk_recetesi/core/widgets/icerik_alani.dart';
import 'package:renk_recetesi/core/widgets/kaydet_cubugu.dart';
import 'package:renk_recetesi/features/aktarim/aktarim_bilesenleri.dart';
import 'package:renk_recetesi/features/aktarim/aktarim_saglayicilari.dart';
import 'package:renk_recetesi/features/aktarim/veri/disa_aktarma.dart';
import 'package:renk_recetesi/features/tasima/tasima_saglayicilari.dart';
import 'package:renk_recetesi/features/tasima/veri/tasiyici.dart';

/// Yerelden buluta tek seferlik taşıma (TASARIM 15.6, docs/BULUT.md 7):
/// 1. yedek ZIP'i (zorunlu), 2. "Buluta taşı" (ilerleme), sonuç özeti.
/// Yalnız yönetici (yönlendirici `/ayarlar/…` yollarını izleyiciye kapatır).
class BulutaTasiEkrani extends ConsumerStatefulWidget {
  const BulutaTasiEkrani({super.key});

  @override
  ConsumerState<BulutaTasiEkrani> createState() => _BulutaTasiEkraniState();
}

class _BulutaTasiEkraniState extends ConsumerState<BulutaTasiEkrani> {
  final GlobalKey _yedekButonu = GlobalKey();
  bool _yedekHazirlaniyor = false;
  bool _yedekAlindi = false;
  bool _tasiniyor = false;
  double _oran = 0;
  TasimaDurumu? _sonuc;

  Future<void> _yedekAl() async {
    final mesajci = ScaffoldMessenger.maybeOf(context);
    final baglam = _yedekButonu.currentContext;
    final konum = baglam == null ? null : ekranKonumu(baglam);
    setState(() => _yedekHazirlaniyor = true);
    try {
      final simdi = ref.read(aktarimSaatiProvider)();
      final veri = await ref.read(tasimaKaynagiProvider).yedekVerisi();
      final bayt = await ref.read(yedekHazirlayiciProvider)(veri, simdi);
      final sonuc = await ref.read(dosyaPaylasiciProvider).paylas(
            yedekDosyaAdi(simdi),
            bayt,
            mime: zipMime,
            konum: konum,
          );
      if (!mounted) return;
      if (sonuc != PaylasimSonucu.iptal) {
        setState(() => _yedekAlindi = true);
        bilgiGoster(mesajci, context, Metinler.yedekAlindi);
      }
    } catch (_) {
      if (!mounted) return;
      bilgiGoster(mesajci, context, Metinler.yedekHazirlanamadi);
    } finally {
      if (mounted) setState(() => _yedekHazirlaniyor = false);
    }
  }

  Future<void> _tasi() async {
    final mesajci = ScaffoldMessenger.maybeOf(context);
    setState(() {
      _tasiniyor = true;
      _oran = 0;
    });
    try {
      final sonuc = await ref.read(tasiyiciProvider).tasi(
        ilerleme: (i) {
          if (mounted) setState(() => _oran = i.oran);
        },
      );
      if (!mounted) return;
      setState(() => _sonuc = sonuc);
      ref.invalidate(tasimaDurumuProvider);
    } catch (_) {
      if (!mounted) return;
      bilgiGoster(mesajci, context, Metinler.tasimaYaridaKaldi);
    } finally {
      if (mounted) setState(() => _tasiniyor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final sonuc = _sonuc;
    return PopScope<Object?>(
      canPop: !_tasiniyor,
      child: Scaffold(
        appBar: AppBar(
          leading: _tasiniyor
              ? null
              : const UstSayfaGeriButonu(ustYol: Yollar.receteler),
          automaticallyImplyLeading: false,
          title: const EkranBasligi(Metinler.bulutaTasi),
          titleSpacing: IcerikAlani.baslikBoslugu(context),
        ),
        body: IcerikAlani(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: Bosluk.b4),
            children: [
              const SizedBox(height: Bosluk.b4),
              if (sonuc != null)
                _Sonuc(sonuc)
              else ...[
                Text(Metinler.bulutaTasiGiris, style: tema.textTheme.bodyLarge),
                const SizedBox(height: Bosluk.b6),
                const BolumBasligi(Metinler.tasimaAdim1Baslik),
                const SizedBox(height: Bosluk.b2),
                Text(
                  Metinler.tasimaAdim1Aciklama,
                  style: tema.textTheme.bodyLarge,
                ),
                const SizedBox(height: Bosluk.b3),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: _yedekAlindi
                      ? Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.check_circle_outline,
                              size: Olculer.ikon,
                              color: tema.colorScheme.primary,
                            ),
                            const SizedBox(width: Bosluk.b2),
                            Text(
                              Metinler.yedekAlindi,
                              style: tema.textTheme.bodyLarge,
                            ),
                          ],
                        )
                      : OutlinedButton.icon(
                          key: _yedekButonu,
                          onPressed: _yedekHazirlaniyor ? null : _yedekAl,
                          icon: _yedekHazirlaniyor
                              ? const SizedBox.square(
                                  dimension: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.download_outlined),
                          label: const Text(Metinler.yedegiIndir),
                        ),
                ),
                const SizedBox(height: Bosluk.b6),
                const BolumBasligi(Metinler.tasimaAdim2Baslik),
                const SizedBox(height: Bosluk.b2),
                Text(
                  Metinler.tasimaAdim2Aciklama,
                  style: tema.textTheme.bodyLarge,
                ),
                if (!_yedekAlindi) ...[
                  const SizedBox(height: Bosluk.b2),
                  Text(
                    Metinler.tasimaOnceYedek,
                    style: tema.textTheme.bodySmall?.copyWith(
                      color: tema.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
              const SizedBox(height: Bosluk.b6),
            ],
          ),
        ),
        bottomNavigationBar: sonuc != null
            ? KaydetCubugu(
                kaydediliyor: false,
                metin: Metinler.recetelereDon,
                onPressed: () => context.go(Yollar.receteler),
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_tasiniyor) _Ilerleme(_oran),
                  KaydetCubugu(
                    kaydediliyor: _tasiniyor,
                    metin: Metinler.bulutaTasi,
                    ikon: Icons.cloud_upload_outlined,
                    beklemeEtiketi: Metinler.tasiniyor((_oran * 100).round()),
                    onPressed: _yedekAlindi ? _tasi : null,
                  ),
                ],
              ),
      ),
    );
  }
}

/// Alt çubuğun üstünde ilerleme (TASARIM 15.5 biçimi): %10'luk adımlar.
class _Ilerleme extends StatelessWidget {
  const _Ilerleme(this.oran);

  final double oran;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final yuzde = (oran * 10).floor() * 10;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Bosluk.b4,
        Bosluk.b2,
        Bosluk.b4,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExcludeSemantics(
            child: LinearProgressIndicator(value: yuzde / 100, minHeight: 4),
          ),
          const SizedBox(height: Bosluk.b1),
          Text(Metinler.tasiniyor(yuzde), style: tema.textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _Sonuc extends StatelessWidget {
  const _Sonuc(this.durum);

  final TasimaDurumu durum;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final tamam = !durum.tasinacakVar && durum.atlanan.toplam == 0;
    final bulut = durum.bulutta;
    final yerel = durum.yerel;
    return Semantics(
      liveRegion: true,
      container: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            tamam ? Metinler.tasimaTamamlandi : Metinler.tasimaEksikKaldi,
            style: tema.textTheme.titleLarge,
          ),
          const SizedBox(height: Bosluk.b4),
          Text(
            Metinler.sunucudaBuCihazda,
            style: tema.textTheme.bodySmall?.copyWith(
              color: tema.colorScheme.onSurfaceVariant,
            ),
          ),
          for (final (ad, b, y) in [
            (Metinler.turReceteler, bulut.recete, yerel.recete),
            (Metinler.turPigmentler, bulut.pigment, yerel.pigment),
            (Metinler.turBazMalzemeler, bulut.baz, yerel.baz),
            (Metinler.turFotograflar, bulut.fotograf, yerel.fotograf),
          ])
            Semantics(
              container: true,
              label: '$ad, ${Metinler.tasimaSayisi(b, y)}',
              excludeSemantics: true,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Row(
                  children: [
                    Expanded(child: Text(ad, style: tema.textTheme.bodyLarge)),
                    Text(
                      Metinler.tasimaSayisi(b, y),
                      style: tema.textTheme.bodyLarge
                          ?.copyWith(fontFeatures: tabularRakamlar),
                    ),
                  ],
                ),
              ),
            ),
          if (durum.kodCakisanReceteler.isNotEmpty) ...[
            const SizedBox(height: Bosluk.b4),
            UyariKarti(
              govde: Metinler.kodCakisanReceteler(durum.kodCakisanReceteler),
            ),
          ],
          if (durum.atlanan.fotograf > 0) ...[
            const SizedBox(height: Bosluk.b4),
            UyariKarti(
              govde: Metinler.atlananFotograflar(durum.atlanan.fotograf),
            ),
          ],
          const SizedBox(height: Bosluk.b4),
          Text(Metinler.yerelSilinmedi, style: tema.textTheme.bodyLarge),
        ],
      ),
    );
  }
}
