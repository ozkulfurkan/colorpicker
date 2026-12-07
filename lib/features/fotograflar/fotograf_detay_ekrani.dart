import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:renk_recetesi/core/foto/jpeg_boyutu.dart';
import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/widgets/arsiv_bilgi_kutusu.dart';
import 'package:renk_recetesi/core/widgets/bilgi_cubugu.dart';
import 'package:renk_recetesi/core/widgets/bos_durum.dart';
import 'package:renk_recetesi/core/widgets/ekran_basligi.dart';
import 'package:renk_recetesi/core/widgets/geri_butonu.dart';
import 'package:renk_recetesi/core/widgets/hata_durumu.dart';
import 'package:renk_recetesi/core/widgets/icerik_alani.dart';
import 'package:renk_recetesi/core/widgets/renk_kutucugu.dart';
import 'package:renk_recetesi/core/widgets/yukleniyor.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_alani.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_saglayicilari.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf_deposu.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf_deposu_provider.dart';
import 'package:renk_recetesi/features/oturum/oturum_saglayicilari.dart';

/// Fotoğraf detayı (docs/TASARIM.md 10.7): fotoğrafı ve ölçülen bölgeyi
/// görmek (salt okunur). "Ana fotoğraf yap" onaysız; ana olmayan fotoğraf
/// onaysız arşivlenir ("Geri al" ile, 10.8). Cihaz L\*a\*b\* gösterilmez.
class FotografDetayEkrani extends ConsumerStatefulWidget {
  const FotografDetayEkrani({
    super.key,
    required this.receteId,
    required this.fotografId,
    this.konum = ReceteKonumu.receteler,
  });

  final String receteId;
  final String fotografId;

  /// Reçete detayının açıldığı sekme.
  final ReceteKonumu konum;

  @override
  ConsumerState<FotografDetayEkrani> createState() =>
      _FotografDetayEkraniState();
}

class _FotografDetayEkraniState extends ConsumerState<FotografDetayEkrani> {
  bool _isleniyor = false;

  @override
  Widget build(BuildContext context) {
    final durum = ref.watch(fotografIzleProvider(widget.fotografId));
    final eldeki = durum.value;
    // Başka reçetenin fotoğrafı bu adreste "bulunamadı" sayılır.
    final foto =
        eldeki != null && eldeki.receteId == widget.receteId ? eldeki : null;

    final Widget govde;
    if (foto != null) {
      govde = SingleChildScrollView(child: IcerikAlani(child: _icerik(foto)));
    } else if (durum.hasValue) {
      govde = IcerikAlani(
        child: BosDurum(
          ikon: Icons.search_off,
          baslik: Metinler.fotografBulunamadiBaslik,
          aciklama: Metinler.fotografBulunamadiAciklama,
          buton: OutlinedButton(
            onPressed: () => context.go(widget.konum.detay(widget.receteId)),
            child: const Text(Metinler.receteyeDon),
          ),
        ),
      );
    } else if (durum.hasError) {
      govde = IcerikAlani(
        child: HataDurumu(
          yeniliyor: durum.isLoading,
          tekrarDene: () =>
              ref.invalidate(fotografIzleProvider(widget.fotografId)),
        ),
      );
    } else {
      govde = const IcerikAlani(child: Yukleniyor());
    }

    return Scaffold(
      appBar: AppBar(
        leading: UstSayfaGeriButonu(
          ustYol: widget.konum.detay(widget.receteId),
        ),
        title: const EkranBasligi(Metinler.fotografBaslik),
        titleSpacing: IcerikAlani.baslikBoslugu(context),
      ),
      body: govde,
    );
  }

  Widget _icerik(Fotograf foto) {
    final yonetici = ref.watch(yoneticiMiProvider);
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    final ikincil = tema.textTheme.bodySmall?.copyWith(
      color: renkler.onSurfaceVariant,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Bosluk.b4,
        Bosluk.b4,
        Bosluk.b4,
        Bosluk.b6,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // UI-402: arşivli fotoğraf adresi salt okunur; nedeni yazılır.
          if (foto.arsivlendi) ...[
            const ArsivBilgiKutusu(Metinler.fotografArsivdeBilgi),
            const SizedBox(height: Bosluk.b4),
          ],
          _gorsel(foto),
          const SizedBox(height: Bosluk.b4),
          Semantics(
            container: true,
            label: fotoLabEtiketiYaz(foto.fotoLab),
            excludeSemantics: true,
            child: Row(
              children: [
                RenkKutucugu.renk(labRengi(foto.fotoLab)),
                const SizedBox(width: Bosluk.b3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(Metinler.fotoLabBaslik, style: ikincil),
                      Text(
                        fotoLabYaz(foto.fotoLab),
                        style: tema.textTheme.bodyLarge?.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: Bosluk.b2),
          Text(duzeltmeEtiketi(foto.duzeltme), style: ikincil),
          const SizedBox(height: Bosluk.b2),
          MergeSemantics(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 136,
                  child: Text(Metinler.cekimTarihi, style: ikincil),
                ),
                Expanded(
                  child: Text(
                    gunYaz(foto.cekimTarihi),
                    style: tema.textTheme.bodyLarge,
                  ),
                ),
              ],
            ),
          ),
          if (!foto.arsivlendi) const SizedBox(height: Bosluk.b6),
          if (foto.arsivlendi)
            const SizedBox.shrink()
          else if (foto.ana)
            MergeSemantics(
              child: Row(
                children: [
                  Icon(
                    Icons.check_circle_outline,
                    size: Olculer.ikon,
                    color: renkler.onSurfaceVariant,
                  ),
                  const SizedBox(width: Bosluk.b2),
                  Text(Metinler.anaFotograf, style: tema.textTheme.bodyLarge),
                ],
              ),
            )
          else if (yonetici)
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: _isleniyor ? null : () => _anaYap(foto),
                icon: const Icon(Icons.star_outline),
                label: const Text(Metinler.anaFotografYap),
              ),
            ),
          // İzleyicide "Ana fotoğraf yap" ve arşivleme yok (15.3).
          if (yonetici && !foto.arsivlendi) ...[
            const SizedBox(height: Bosluk.b6),
            const Divider(),
            const SizedBox(height: Bosluk.b6),
          ],
          if (!yonetici)
            const SizedBox.shrink()
          else if (foto.ana)
            Text(Metinler.anaArsivlenemez, style: ikincil)
          else if (!foto.arsivlendi) ...[
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: _isleniyor ? null : () => _arsivle(foto),
                icon: const Icon(Icons.archive_outlined),
                label: const Text(Metinler.fotografArsivle),
              ),
            ),
            const SizedBox(height: Bosluk.b2),
            Text(Metinler.fotografArsivleAciklama, style: ikincil),
          ],
        ],
      ),
    );
  }

  /// Fotoğraf ve işaretler; en çok 640 × 480 (TASARIM 10.7).
  Widget _gorsel(Fotograf foto) {
    final tema = Theme.of(context);
    final bayt = ref.watch(fotografBaytProvider(foto.id));
    final veri = bayt.value;
    final boyut = veri == null ? null : jpegBoyutu(veri);
    final duzeltme = foto.duzeltme;
    final zemin = duzeltme is ZeminDuzeltmesi
        ? (duzeltme.zemin.x, duzeltme.zemin.y)
        : null;

    if (veri != null && boyut != null) {
      final (gen, yuk) = boyut;
      return LayoutBuilder(
        builder: (context, sinir) {
          final w = math.min(sinir.maxWidth, Olculer.icerikEnGenis);
          final h = math.min(480.0, w * yuk / gen);
          return Semantics(
            image: true,
            label: Metinler.numuneFotografiEtiketi,
            child: SizedBox(
              height: math.max(h, 120),
              child: ExcludeSemantics(
                child: FotografGorunumu(
                  bayt: veri,
                  genislik: gen,
                  yukseklik: yuk,
                  bolge: foto.bolge,
                  zemin: zemin,
                ),
              ),
            ),
          );
        },
      );
    }
    if (bayt.isLoading) {
      return SizedBox(
        height: 240,
        child: ColoredBox(color: tema.colorScheme.surfaceContainerHighest),
      );
    }
    // Dosya okunamadı ya da yok: değerler yine gösterilir (10.9).
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(
          height: 240,
          child: ClipRRect(
            borderRadius: BorderRadius.all(Radius.circular(Kose.kMd)),
            child: FotografOkunamadi(),
          ),
        ),
        const SizedBox(height: Bosluk.b2),
        Text(
          Metinler.fotografGosterilemiyor,
          style: tema.textTheme.bodySmall?.copyWith(
            color: tema.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Future<void> _anaYap(Fotograf foto) async {
    final mesajci = ScaffoldMessenger.maybeOf(context);
    setState(() => _isleniyor = true);
    String mesaj;
    try {
      await ref.read(fotografDeposuProvider).anaYap(foto.id);
      mesaj = Metinler.anaFotografDegisti;
    } catch (_) {
      mesaj = Metinler.anaFotografDegistirilemedi;
    }
    if (!mounted) return;
    setState(() => _isleniyor = false);
    bilgiGoster(mesajci, context, mesaj);
  }

  Future<void> _arsivle(Fotograf foto) async {
    final depo = ref.read(fotografDeposuProvider);
    final mesajci = ScaffoldMessenger.maybeOf(context);
    setState(() => _isleniyor = true);
    try {
      await depo.arsivle(foto.id);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isleniyor = false);
      bilgiGoster(mesajci, context, Metinler.fotografArsivlenemedi);
      return;
    }
    if (!mounted) return;
    bilgiGoster(
      mesajci,
      context,
      Metinler.fotografArsivlendi,
      eylem: SnackBarAction(
        label: Metinler.geriAl,
        onPressed: () => _geriAl(depo, mesajci, foto.id),
      ),
    );
    final gezgin = Navigator.of(context);
    if (gezgin.canPop()) {
      gezgin.pop();
    } else {
      context.go(widget.konum.detay(widget.receteId));
    }
  }

  /// "Geri al": sayfa kapanmış olabilir; depo ve mesajcı önceden alınır.
  static Future<void> _geriAl(
    FotografDeposu depo,
    ScaffoldMessengerState? mesajci,
    String id,
  ) async {
    try {
      await depo.arsivdenCikar(id);
    } catch (_) {
      if (mesajci == null || !mesajci.mounted) return;
      bilgiGoster(
        mesajci,
        mesajci.context,
        Metinler.fotografArsivdenCikarilamadi,
      );
    }
  }
}
