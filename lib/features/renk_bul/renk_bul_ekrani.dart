import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/tek_gezinme.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/widgets/bos_durum.dart';
import 'package:renk_recetesi/core/widgets/ekran_basligi.dart';
import 'package:renk_recetesi/core/widgets/hata_durumu.dart';
import 'package:renk_recetesi/core/widgets/icerik_alani.dart';
import 'package:renk_recetesi/core/widgets/renk_kutucugu.dart';
import 'package:renk_recetesi/core/widgets/secenek_karti.dart';
import 'package:renk_recetesi/core/widgets/yukleniyor.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_saglayicilari.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_secme.dart';
import 'package:renk_recetesi/features/receteler/recete_saglayicilari.dart';
import 'package:renk_recetesi/features/renk_bul/renk_bul_saglayicilari.dart';
import 'package:renk_recetesi/features/renk_bul/veri/renk_bul.dart';

/// Renk bul başlangıcı (docs/TASARIM.md 11.1): hedef rengin nasıl
/// verileceğini seçmek. İki eşit seçenek kartı (Fotoğraftan, L\*a\*b\* gir),
/// bellekte son arama varsa en üstte "Son arama" satırı, altta
/// karşılaştırılacak reçete sayısı. Karşılaştırılabilir reçete yoksa boş
/// durum ("Fotoğraflı reçete yok").
class RenkBulEkrani extends ConsumerStatefulWidget {
  const RenkBulEkrani({super.key});

  @override
  ConsumerState<RenkBulEkrani> createState() => _RenkBulEkraniState();
}

class _RenkBulEkraniState extends ConsumerState<RenkBulEkrani> {
  bool _hazirlaniyor = false;

  Future<void> _fotograftan() async {
    if (_hazirlaniyor) return;
    final fotograf = ref.read(renkBulFotografiProvider.notifier);
    final secilen = await fotografSecVeHazirla(
      this,
      baslik: Metinler.fotograftan,
      hazirlaniyor: (h) => setState(() => _hazirlaniyor = h),
    );
    if (secilen == null || !mounted) return;
    final (hazir, pikseller) = secilen;
    fotograf.koy(RenkBulFotografi(bayt: hazir.bayt, pikseller: pikseller));
    try {
      await TekGezinme.push<Object?>(context, Yollar.renkBulFotograf);
    } finally {
      // Sihirbazdan geri çıkıldı: fotoğraf bellekten silinir. (Arama
      // biterse sihirbaz kendisi siler.)
      fotograf.temizle();
    }
  }

  void _yenidenYukle() {
    ref.invalidate(etkinRecetelerProvider);
    ref.invalidate(anaFotolarProvider);
  }

  @override
  Widget build(BuildContext context) {
    final sayilar = ref.watch(renkBulSayilariProvider);
    final sonArama = ref.watch(sonAramaProvider);

    final Widget govde;
    switch (sayilar) {
      case AsyncData(:final value) when value.karsilastirilabilir == 0:
        govde = ListView(
          padding: const EdgeInsets.symmetric(vertical: Bosluk.b4),
          children: [
            const _FormulKartlari(),
            BosDurum(
              ikon: Icons.colorize_outlined,
              baslik: Metinler.fotografliReceteYokBaslik,
              aciklama: Metinler.fotografliReceteYokAciklama,
              buton: OutlinedButton(
                onPressed: () => context.go(Yollar.receteler),
                child: const Text(Metinler.recetelereGit),
              ),
            ),
          ],
        );
      case AsyncData(:final value):
        govde = _secenekler(value.karsilastirilabilir, sonArama);
      case AsyncError(:final error):
        govde = ListView(
          padding: const EdgeInsets.symmetric(vertical: Bosluk.b4),
          children: [
            const _FormulKartlari(),
            HataDurumu(
              hata: error,
              tekrarDene: _yenidenYukle,
              yeniliyor: sayilar.isLoading,
            ),
          ],
        );
      default:
        govde = const Yukleniyor();
    }

    return Scaffold(
      appBar: AppBar(
        title: const EkranBasligi(Metinler.renkBul),
        titleSpacing: IcerikAlani.baslikBoslugu(context),
      ),
      body: IcerikAlani(child: govde),
    );
  }

  Widget _secenekler(int karsilastirilabilir, RenkBulAramasi? sonArama) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    final pasif = _hazirlaniyor;
    return ListView(
      // Son arama değişince en üstten başlar: yeni "Son arama" satırı
      // görünür (eski kaydırma konumu onu gizlemesin).
      key: ValueKey(sonArama),
      padding: const EdgeInsets.symmetric(vertical: Bosluk.b4),
      children: [
        if (sonArama != null) ...[
          SonAramaSatiri(arama: sonArama),
          const Divider(height: 1),
          const SizedBox(height: Bosluk.b4),
        ],
        const _FormulKartlari(),
        const SizedBox(height: Bosluk.b4),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Bosluk.b4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  Metinler.renkBulSoru,
                  style: tema.textTheme.titleMedium,
                ),
              ),
              const SizedBox(height: Bosluk.b3),
              SecenekKarti(
                ikon: Icons.photo_camera_outlined,
                baslik: Metinler.fotograftan,
                aciklama: Metinler.fotograftanAciklama,
                bekliyor: _hazirlaniyor,
                onTap: pasif ? null : _fotograftan,
              ),
              const SizedBox(height: Bosluk.b3),
              SecenekKarti(
                ikon: Icons.pin_outlined,
                baslik: Metinler.labGir,
                aciklama: Metinler.labGirAciklama,
                onTap: pasif
                    ? null
                    : () => TekGezinme.push<Object?>(
                          context,
                          Yollar.renkBulLab,
                        ),
              ),
              const SizedBox(height: Bosluk.b4),
              Text(
                Metinler.renkBulKarsilastirmaSayisi(karsilastirilabilir),
                style: tema.textTheme.bodySmall?.copyWith(
                  color: renkler.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Cihaz ölçümünden formülasyon ve modelin durumu (TASARIM 18).
class _FormulKartlari extends StatelessWidget {
  const _FormulKartlari();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: Bosluk.b4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SecenekKarti(
              ikon: Icons.science_outlined,
              baslik: Metinler.renkFormuleEt,
              aciklama: Metinler.renkFormuleEtAciklama,
              onTap: () => TekGezinme.push<Object?>(context, Yollar.formul),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () =>
                    TekGezinme.push<Object?>(context, Yollar.modelDurumu),
                child: const Text(Metinler.modelDurumu),
              ),
            ),
          ],
        ),
      );
}

/// "Son arama" satırı (TASARIM 11.5): hedef kutucuğu, değer satırı;
/// dokununca sonuçlar (güncel arşive göre) açılır.
class SonAramaSatiri extends StatelessWidget {
  const SonAramaSatiri({super.key, required this.arama});

  final RenkBulAramasi arama;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    void ac() => context.go(Yollar.renkBulSonuc);
    return Semantics(
      container: true,
      button: true,
      label: Metinler.sonAramaEtiketi(hedefDegerEtiketi(arama)),
      onTapHint: Metinler.ac,
      onTap: ac,
      excludeSemantics: true,
      child: ListTile(
        minTileHeight: 72,
        contentPadding: const EdgeInsets.symmetric(horizontal: Bosluk.b4),
        onTap: ac,
        leading: RenkKutucugu.renk(labRengi(arama.lab)),
        title: Text(Metinler.sonArama, style: tema.textTheme.titleMedium),
        subtitle: Text(
          fotoLabYaz(arama.lab),
          style: tema.textTheme.bodySmall?.copyWith(
            color: renkler.onSurfaceVariant,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        trailing: Icon(
          Icons.chevron_right,
          size: Olculer.ikon,
          color: renkler.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// Hedef değerin ekran okuyucu etiketi: fotoğraftansa "Foto L\*a\*b\*
/// yaklaşık: …", elle girildiyse "L yıldız …" ("eksi" okunur).
String hedefDegerEtiketi(RenkBulAramasi arama) {
  final lab = arama.lab;
  return switch (arama.kaynak) {
    HedefKaynagi.fotograf => fotoLabEtiketiYaz(lab),
    HedefKaynagi.elle => Metinler.labEtiketi(
        labSayiYaz(lab.l),
        labSayiYaz(lab.a),
        labSayiYaz(lab.b),
      ),
  };
}
