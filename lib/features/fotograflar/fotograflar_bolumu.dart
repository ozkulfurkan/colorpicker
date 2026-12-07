import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/tek_gezinme.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/widgets/bilgi_cubugu.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_alani.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_saglayicilari.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_secme.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf.dart';
import 'package:renk_recetesi/features/oturum/oturum_saglayicilari.dart';

/// Şerit öğesi boyutu (TASARIM 10.1).
const double _ogeBoyutu = 96;

/// Reçete detayındaki "Fotoğraflar (n)" bölümü (TASARIM 10.1): yatay şerit
/// (ana ilk, "Ana" rozeti), "Fotoğraf ekle" ve çekim ipucu. İzleyicide
/// "Fotoğraf ekle" ve ipucu yok (15.3).
class FotograflarBolumu extends ConsumerWidget {
  const FotograflarBolumu({
    super.key,
    required this.receteId,
    required this.fotograflar,
    this.yuklenemedi = false,
    this.konum = ReceteKonumu.receteler,
  });

  final String receteId;

  /// Detayın açıldığı sekme (fotoğraf yolları bu sekmede kalır).
  final ReceteKonumu konum;

  /// Arşivlenmemiş fotoğraflar (ana ilk); yükleniyorsa ya da
  /// yüklenemediyse `null`.
  final List<Fotograf>? fotograflar;

  /// Fotoğraf akışı hata verdi (UI-401): hata satırı ve "Tekrar dene".
  final bool yuklenemedi;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    final liste = fotograflar;
    final yonetici = ref.watch(yoneticiMiProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            // Sayı yalnız liste gelince (UI-405: yüklenirken "(0)" yok).
            liste == null
                ? Metinler.fotograflarBaslik
                : Metinler.fotograflar(liste.length),
            style: tema.textTheme.titleMedium,
          ),
        ),
        const SizedBox(height: Bosluk.b2),
        if (yuklenemedi)
          Semantics(
            liveRegion: true,
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: Bosluk.b2,
              children: [
                Text(
                  Metinler.fotograflarYuklenemedi,
                  style: tema.textTheme.bodyLarge?.copyWith(
                    color: renkler.error,
                  ),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(
                      Olculer.butonYuksekligi,
                      Olculer.butonYuksekligi,
                    ),
                  ),
                  onPressed: () =>
                      ref.invalidate(receteFotograflariProvider(receteId)),
                  child: const Text(Metinler.tekrarDene),
                ),
              ],
            ),
          )
        else if (liste == null)
          const SizedBox(height: _ogeBoyutu)
        else if (liste.isEmpty)
          Text(
            Metinler.fotografYok,
            style: tema.textTheme.bodyLarge?.copyWith(
              color: renkler.onSurfaceVariant,
            ),
          )
        else
          SizedBox(
            height: _ogeBoyutu,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: liste.length,
              separatorBuilder: (context, i) =>
                  const SizedBox(width: Bosluk.b2),
              itemBuilder: (context, i) => _SeritOgesi(
                receteId: receteId,
                konum: konum,
                foto: liste[i],
                sira: i + 1,
              ),
            ),
          ),
        if (yonetici) ...[
          const SizedBox(height: Bosluk.b3),
          FotografEkleButonu(receteId: receteId, konum: konum),
          const SizedBox(height: Bosluk.b2),
          Text(
            Metinler.fotografIpucu,
            style: tema.textTheme.bodySmall?.copyWith(
              color: renkler.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

class _SeritOgesi extends ConsumerWidget {
  const _SeritOgesi({
    required this.receteId,
    required this.konum,
    required this.foto,
    required this.sira,
  });

  final String receteId;
  final ReceteKonumu konum;
  final Fotograf foto;
  final int sira;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    final bayt = ref.watch(fotografBaytProvider(foto.id));
    final veri = bayt.value;
    void ac() => TekGezinme.push<Object?>(
          context,
          konum.fotografDetay(receteId, foto.id),
        );

    final Widget gorsel;
    if (veri != null) {
      gorsel = Image.memory(
        veri,
        fit: BoxFit.cover,
        cacheWidth: 192,
        gaplessPlayback: true,
        excludeFromSemantics: true,
        errorBuilder: (context, hata, iz) =>
            const FotografOkunamadi(ikonBoyutu: Olculer.ikon),
      );
    } else if (bayt.isLoading) {
      gorsel = const FotografYukleniyor();
    } else {
      gorsel = const FotografOkunamadi(
        ikonBoyutu: Olculer.ikon,
        metin: Metinler.fotografGosterilemedi,
      );
    }

    return Semantics(
      container: true,
      button: true,
      label: Metinler.fotografOgeEtiketi(
        sira,
        gunYaz(foto.cekimTarihi),
        ana: foto.ana,
      ),
      onTapHint: Metinler.ac,
      onTap: ac,
      excludeSemantics: true,
      child: SizedBox(
        width: _ogeBoyutu,
        height: _ogeBoyutu,
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Kose.kSm),
            border: Border.all(color: renkler.outlineVariant),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(Kose.kSm),
            child: Stack(
              fit: StackFit.expand,
              children: [
                gorsel,
                if (foto.ana)
                  Positioned(
                    left: Bosluk.b1,
                    bottom: Bosluk.b1,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Bosluk.b1,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: renkler.surface.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(Kose.kXs),
                      ),
                      child: Text(
                        Metinler.anaRozet,
                        style: tema.textTheme.labelSmall?.copyWith(
                          color: renkler.onSurface,
                        ),
                      ),
                    ),
                  ),
                Material(
                  type: MaterialType.transparency,
                  child: InkWell(onTap: ac),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Fotoğraf ekle" (TASARIM 10.2): iOS'ta kaynak alt sayfası, web'de
/// doğrudan dosya seçici. Seçilen dosya hazırlanırken buton içi bekleme;
/// hazır olunca sihirbaz açılır. Hatalar SnackBar (10.9); iptal sessiz.
class FotografEkleButonu extends ConsumerStatefulWidget {
  const FotografEkleButonu({
    super.key,
    required this.receteId,
    this.konum = ReceteKonumu.receteler,
  });

  final String receteId;
  final ReceteKonumu konum;

  @override
  ConsumerState<FotografEkleButonu> createState() => _FotografEkleButonuState();
}

class _FotografEkleButonuState extends ConsumerState<FotografEkleButonu> {
  bool _hazirlaniyor = false;

  @override
  Widget build(BuildContext context) {
    final renkler = Theme.of(context).colorScheme;
    return Align(
      alignment: Alignment.centerLeft,
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, Olculer.butonYuksekligi),
        ),
        onPressed: _hazirlaniyor ? null : _bas,
        icon: _hazirlaniyor
            ? Semantics(
                label: Metinler.fotografHazirlaniyor,
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: renkler.onSurfaceVariant,
                  ),
                ),
              )
            : const Icon(Icons.add_a_photo_outlined),
        label: const Text(Metinler.fotografEkle),
      ),
    );
  }

  Future<void> _bas() async {
    if (_hazirlaniyor) return;
    final bekleyen = ref.read(bekleyenFotografProvider.notifier);
    final mesajci = ScaffoldMessenger.maybeOf(context);
    final secilen = await fotografSecVeHazirla(
      this,
      baslik: Metinler.fotografEkle,
      hazirlaniyor: (h) => setState(() => _hazirlaniyor = h),
    );
    if (secilen == null || !mounted) return;
    final (h, p) = secilen;
    final hazir = BekleyenFotograf(
      receteId: widget.receteId,
      hazir: h,
      pikseller: p,
    );

    bekleyen.koy(hazir);
    bool? eklendi;
    try {
      eklendi = await TekGezinme.push<bool>(
        context,
        widget.konum.fotografEkle(widget.receteId),
      );
    } finally {
      bekleyen.temizle();
    }
    if (eklendi == true && mesajci != null && mesajci.mounted) {
      bilgiGoster(mesajci, mesajci.context, Metinler.fotografEklendi);
    }
  }
}
