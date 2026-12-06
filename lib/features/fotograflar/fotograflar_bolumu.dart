import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/core/foto/fotograf_hazirlama.dart';
import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/tek_gezinme.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/widgets/bilgi_cubugu.dart';
import 'package:renk_recetesi/core/widgets/onay_diyalogu.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_alani.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_saglayicilari.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_secici.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf.dart';

/// Şerit öğesi boyutu (TASARIM 10.1).
const double _ogeBoyutu = 96;

/// Reçete detayındaki "Fotoğraflar (n)" bölümü (TASARIM 10.1): yatay şerit
/// (ana ilk, "Ana" rozeti), "Fotoğraf ekle" ve çekim ipucu.
class FotograflarBolumu extends ConsumerWidget {
  const FotograflarBolumu({
    super.key,
    required this.receteId,
    required this.fotograflar,
    this.yuklenemedi = false,
  });

  final String receteId;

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
                foto: liste[i],
                sira: i + 1,
              ),
            ),
          ),
        const SizedBox(height: Bosluk.b3),
        FotografEkleButonu(receteId: receteId),
        const SizedBox(height: Bosluk.b2),
        Text(
          Metinler.fotografIpucu,
          style: tema.textTheme.bodySmall?.copyWith(
            color: renkler.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _SeritOgesi extends ConsumerWidget {
  const _SeritOgesi({
    required this.receteId,
    required this.foto,
    required this.sira,
  });

  final String receteId;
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
          Yollar.fotografDetay(receteId, foto.id),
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
      gorsel = ColoredBox(color: renkler.surfaceContainerHighest);
    } else {
      gorsel = const FotografOkunamadi(ikonBoyutu: Olculer.ikon);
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
  const FotografEkleButonu({super.key, required this.receteId});

  final String receteId;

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

  Future<FotografKaynagi?> _kaynakSor(FotografSecici secici) {
    final kameraVar = secici.kameraVar;
    return showModalBottomSheet<FotografKaynagi>(
      context: context,
      showDragHandle: true,
      useRootNavigator: true,
      // UI-403: küçük ekran + büyük yazıda yükseklik 9/16 sınırına takılmasın;
      // içerik sığmazsa kaydırılır.
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Kose.kLg)),
      ),
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Bosluk.b4,
                  0,
                  Bosluk.b4,
                  Bosluk.b2,
                ),
                child: Semantics(
                  header: true,
                  child: Text(
                    Metinler.fotografEkle,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ),
              if (kameraVar)
                ListTile(
                  minTileHeight: 56,
                  leading: const Icon(Icons.photo_camera_outlined),
                  title: const Text(Metinler.kameraIleCek),
                  onTap: () =>
                      Navigator.of(context).pop(FotografKaynagi.kamera),
                ),
              ListTile(
                minTileHeight: 56,
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text(Metinler.galeridenSec),
                onTap: () => Navigator.of(context).pop(FotografKaynagi.galeri),
              ),
              const SizedBox(height: Bosluk.b2),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _bas() async {
    if (_hazirlaniyor) return;
    final secici = ref.read(fotografSeciciProvider);
    final hazirlayici = ref.read(fotografHazirlayiciProvider);
    final bekleyen = ref.read(bekleyenFotografProvider.notifier);
    final mesajci = ScaffoldMessenger.maybeOf(context);

    var kaynak = FotografKaynagi.galeri;
    if (secici.kaynakSecimiVar) {
      final secilen = await _kaynakSor(secici);
      if (secilen == null || !mounted) return;
      kaynak = secilen;
    }

    final XFile? dosya;
    try {
      dosya = await secici.sec(kaynak);
    } on KameraIzniHatasi {
      if (mounted) {
        await _izinSor(
            secici, Metinler.kameraIzniBaslik, Metinler.kameraIzniAciklama);
      }
      return;
    } on GaleriIzniHatasi {
      if (mounted) {
        await _izinSor(
            secici, Metinler.galeriIzniBaslik, Metinler.galeriIzniAciklama);
      }
      return;
    } catch (_) {
      if (mounted) bilgiGoster(mesajci, context, Metinler.fotografAcilamadi);
      return;
    }
    // İptal hata değildir: mesaj yok.
    if (dosya == null || !mounted) return;

    setState(() => _hazirlaniyor = true);
    String? hata;
    BekleyenFotograf? hazir;
    try {
      // 30 MB'tan büyük dosya belleğe okunmadan reddedilir.
      if (await dosya.length() > FotografSinirlari.girdiBaytEnCok) {
        throw const FotografIslemeHatasi(FotografHatasi.cokBuyuk);
      }
      final (h, p) = await hazirlayici(await dosya.readAsBytes());
      hazir = BekleyenFotograf(
        receteId: widget.receteId,
        hazir: h,
        pikseller: p,
      );
    } on FotografIslemeHatasi catch (h) {
      hata = h.mesaj;
    } catch (_) {
      hata = Metinler.fotografHazirlanamadi;
    }
    if (!mounted) return;
    setState(() => _hazirlaniyor = false);
    if (hata != null || hazir == null) {
      bilgiGoster(mesajci, context, hata ?? Metinler.fotografHazirlanamadi);
      return;
    }

    bekleyen.koy(hazir);
    bool? eklendi;
    try {
      eklendi = await TekGezinme.push<bool>(
        context,
        Yollar.fotografEkle(widget.receteId),
      );
    } finally {
      bekleyen.temizle();
    }
    if (eklendi == true && mesajci != null && mesajci.mounted) {
      bilgiGoster(mesajci, mesajci.context, Metinler.fotografEklendi);
    }
  }

  Future<void> _izinSor(
      FotografSecici secici, String baslik, String aciklama) async {
    final ayarlar = await showDialog<bool>(
      context: context,
      builder: (context) => OnayDiyalogu(
        baslik: baslik,
        icerik: [aciklama],
        onayMetni: Metinler.ayarlariAc,
      ),
    );
    if (ayarlar == true) {
      try {
        await secici.ayarlariAc();
      } catch (_) {
        // Ayarlar açılamazsa yapılacak bir şey yok.
      }
    }
  }
}
