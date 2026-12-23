import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/core/router/tek_gezinme.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/widgets/bos_durum.dart';
import 'package:renk_recetesi/core/widgets/ekran_basligi.dart';
import 'package:renk_recetesi/core/widgets/geri_butonu.dart';
import 'package:renk_recetesi/core/widgets/hata_durumu.dart';
import 'package:renk_recetesi/core/widgets/icerik_alani.dart';
import 'package:renk_recetesi/core/widgets/renk_kutucugu.dart';
import 'package:renk_recetesi/core/widgets/yukleniyor.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_saglayicilari.dart';
import 'package:renk_recetesi/features/oneri/baz_secimi.dart';
import 'package:renk_recetesi/features/oneri/oneri_saglayicilari.dart';
import 'package:renk_recetesi/features/receteler/recete_saglayicilari.dart';
import 'package:renk_recetesi/features/renk_bul/renk_bul_saglayicilari.dart';
import 'package:renk_recetesi/features/renk_bul/sonuc_satiri.dart';
import 'package:renk_recetesi/features/renk_bul/veri/renk_bul.dart';

/// Renk bul sonuçları (docs/TASARIM.md 11.4): hedef renk, kapatılamaz
/// "yaklaşık" uyarısı ve en yakın en çok 10 reçete. Hedef bellekteki son
/// aramadır (11.5); liste depo değiştikçe yeniden sıralanır (animasyonsuz,
/// duyurusuz). Hedef yoksa (adres doğrudan açıldı) yönlendirici başlangıca
/// döndürür.
class RenkBulSonucEkrani extends ConsumerWidget {
  const RenkBulSonucEkrani({super.key});

  void _yeniArama(BuildContext context, WidgetRef ref) {
    ref.read(sonAramaProvider.notifier).temizle();
    context.go(Yollar.renkBul);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final arama = ref.watch(sonAramaProvider);
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    final ekranGenisligi = MediaQuery.sizeOf(context).width;

    return Scaffold(
      appBar: AppBar(
        leading: const UstSayfaGeriButonu(ustYol: Yollar.renkBul),
        title: const EkranBasligi(Metinler.sonuclar),
        titleSpacing: IcerikAlani.baslikBoslugu(context),
        actionsPadding: EdgeInsets.only(
          right: IcerikAlani.kenarBoslugu(ekranGenisligi) + Bosluk.b2,
        ),
        actions: [
          TextButton.icon(
            onPressed: () => _yeniArama(context, ref),
            style: TextButton.styleFrom(
              foregroundColor: renkler.onSurface,
              iconColor: renkler.onSurfaceVariant,
              iconSize: 20,
              textStyle: tema.textTheme.labelLarge,
              minimumSize: const Size(
                Olculer.butonYuksekligi,
                Olculer.butonYuksekligi,
              ),
            ),
            icon: const Icon(Icons.restart_alt),
            label: const Text(Metinler.yeniArama),
          ),
        ],
      ),
      body: arama == null
          ? const SizedBox.shrink()
          : IcerikAlani(child: _Govde(arama: arama, yeniArama: _yeniArama)),
    );
  }
}

class _Govde extends ConsumerWidget {
  const _Govde({required this.arama, required this.yeniArama});

  final RenkBulAramasi arama;
  final void Function(BuildContext, WidgetRef) yeniArama;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    final ikincil = tema.textTheme.bodySmall?.copyWith(
      color: renkler.onSurfaceVariant,
    );
    final durum = ref.watch(renkBulProvider(arama.hedef));
    // Önce eldeki veri: akış sonradan hata verse de liste kaybolmasın.
    final ozet = durum.value;

    Widget kenarli(Widget w) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: Bosluk.b4),
          child: w,
        );

    final List<Widget> liste;
    if (ozet != null) {
      liste = _sonuclar(context, ref, ozet, kenarli, ikincil);
    } else if (durum.hasError) {
      liste = [
        HataDurumu(
          hata: durum.error,
          tekrarDene: () {
            ref.invalidate(etkinRecetelerProvider);
            ref.invalidate(anaFotolarProvider);
          },
        ),
      ];
    } else {
      liste = const [Yukleniyor()];
    }

    return ListView(
      padding: const EdgeInsets.only(top: Bosluk.b4, bottom: Bosluk.b6),
      children: [
        kenarli(_HedefBolumu(arama: arama)),
        // Öneri girişi hedefe aittir; sonuç yokken gizli (TASARIM 12.1).
        if (ozet == null || ozet.sonuclar.isNotEmpty) ...[
          const SizedBox(height: Bosluk.b3),
          kenarli(_OneriGirisi(arama: arama)),
        ],
        const SizedBox(height: Bosluk.b4),
        kenarli(const _YaklasikKarti()),
        const SizedBox(height: Bosluk.b6),
        ...liste,
      ],
    );
  }

  List<Widget> _sonuclar(
    BuildContext context,
    WidgetRef ref,
    RenkBulOzeti ozet,
    Widget Function(Widget) kenarli,
    TextStyle? ikincil,
  ) {
    final tema = Theme.of(context);
    final sonuclar = ozet.sonuclar;
    final altBilgi = [
      if (ozet.fotografsiz > 0)
        Metinler.fotografsizKarsilastirilmadi(ozet.fotografsiz),
      if (ozet.okunamayan > 0)
        Metinler.duzeltmeOkunamadiKarsilastirilmadi(ozet.okunamayan),
    ];
    final altBilgiSatirlari = [
      for (final m in altBilgi)
        kenarli(Padding(
          padding: const EdgeInsets.only(top: Bosluk.b1),
          child: Text(m, style: ikincil),
        )),
    ];

    if (sonuclar.isEmpty) {
      return [
        const SizedBox(height: Bosluk.b2),
        BosDurum(
          ikon: Icons.search_off,
          baslik: Metinler.sonucYok,
          aciklama: Metinler.sonucKalmadi,
          buton: OutlinedButton(
            onPressed: () => yeniArama(context, ref),
            child: const Text(Metinler.yeniArama),
          ),
        ),
        ...altBilgiSatirlari,
      ];
    }

    final enYakinUzak =
        yakinlikBandi(sonuclar.first.deltaE) == YakinlikBandi.uzak;
    return [
      kenarli(Semantics(
        header: true,
        child: Text(
          Metinler.enYakinReceteler(sonuclar.length),
          style: tema.textTheme.titleMedium,
        ),
      )),
      if (enYakinUzak)
        kenarli(Text(
          Metinler.yakinReceteYok,
          style: tema.textTheme.bodyLarge?.copyWith(
            color: tema.colorScheme.onSurfaceVariant,
          ),
        )),
      const SizedBox(height: Bosluk.b2),
      for (var i = 0; i < sonuclar.length; i++) ...[
        if (i > 0) const Divider(height: 1, indent: 76),
        SonucSatiri(
          key: ValueKey(sonuclar[i].receteId),
          sira: i + 1,
          sonuc: sonuclar[i],
          onTap: () => TekGezinme.push<Object?>(
            context,
            Yollar.renkBulReceteDetay(sonuclar[i].receteId),
          ),
        ),
      ],
      if (altBilgiSatirlari.isNotEmpty) const SizedBox(height: Bosluk.b4),
      ...altBilgiSatirlari,
    ];
  }
}

/// "Aradığınız renk": 96 px kutu, kaynak, değer ve (fotoğraftansa)
/// düzeltme satırı.
class _HedefBolumu extends StatelessWidget {
  const _HedefBolumu({required this.arama});

  final RenkBulAramasi arama;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    final ikincil = tema.textTheme.bodySmall?.copyWith(
      color: renkler.onSurfaceVariant,
    );
    final lab = arama.lab;
    final fotograftan = arama.kaynak == HedefKaynagi.fotograf;
    final disinda = !fotograftan && ekranDisinda(lab);
    final kaynak = fotograftan ? Metinler.kaynakFotograf : Metinler.kaynakElle;
    final String? duzeltme = !fotograftan
        ? null
        : switch (arama.zemin) {
            ZeminTuru.beyaz => Metinler.beyazZemineGoreDuzeltildi,
            ZeminTuru.gri => Metinler.griZemineGoreDuzeltildi,
            null => Metinler.duzeltmesiz,
          };
    final duzeltmesizUyari = fotograftan && arama.zemin == null;

    final etiket = [
      kaynak,
      Metinler.labEtiketi(
        labSayiYaz(lab.l),
        labSayiYaz(lab.a),
        labSayiYaz(lab.b),
      ),
      if (disinda) Metinler.labEkrandaGosterilemez,
      if (duzeltme != null) duzeltme,
      if (duzeltmesizUyari) Metinler.hedefDuzeltmesizUyari,
    ].join('. ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child:
              Text(Metinler.aradiginizRenk, style: tema.textTheme.titleMedium),
        ),
        const SizedBox(height: Bosluk.b2),
        Semantics(
          container: true,
          label: etiket,
          excludeSemantics: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              RenkKutucugu.renk(
                labRengi(lab),
                boyut: 96,
                genislik: double.infinity,
                kose: Kose.kMd,
              ),
              if (disinda)
                Padding(
                  padding: const EdgeInsets.only(top: Bosluk.b1),
                  child: Text(Metinler.labEkrandaGosterilemez, style: ikincil),
                ),
              const SizedBox(height: Bosluk.b2),
              Text(kaynak, style: ikincil),
              Text(
                fotoLabYaz(lab),
                style: tema.textTheme.bodyLarge?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              if (duzeltme != null) Text(duzeltme, style: ikincil),
              if (duzeltmesizUyari)
                Text(Metinler.hedefDuzeltmesizUyari, style: ikincil),
            ],
          ),
        ),
      ],
    );
  }
}

/// "Bu renge reçete öner" (ikincil eylem) ve açıklaması. Dokununca baz
/// seçimi alt sayfası açılır; seçilen baz hedefle birlikte belleğe yazılır
/// ve öneri ekranı açılır (TASARIM 12.1, 12.2).
class _OneriGirisi extends ConsumerWidget {
  const _OneriGirisi({required this.arama});

  final RenkBulAramasi arama;

  Future<void> _oneriIste(BuildContext context, WidgetRef ref) async {
    final baz = await oneriBaziSec(context);
    if (baz == null || !context.mounted) return;
    ref
        .read(oneriSecimiProvider.notifier)
        .koy(OneriSecimi(arama: arama, baz: baz));
    await TekGezinme.push<Object?>(context, Yollar.renkBulOneri);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tema = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Görünen metin + ipucu tek düğüm (TASARIM 12.6).
        MergeSemantics(
          child: Semantics(
            onTapHint: Metinler.oneriGirisIpucu,
            // `OutlinedButton.icon` gibi; metin büyük yazıda satır kırar
            // (12.6: kesilmez, buton yükselir).
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(Olculer.butonYuksekligi),
                padding: const EdgeInsets.symmetric(
                  horizontal: Bosluk.b4,
                  vertical: Bosluk.b2,
                ),
              ),
              onPressed: () => _oneriIste(context, ref),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.science_outlined, size: 18),
                  SizedBox(width: Bosluk.b2),
                  Flexible(
                    child: Text(
                      Metinler.buRengeReceteOner,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: Bosluk.b1),
        Text(
          Metinler.oneriGirisAciklama,
          style: tema.textTheme.bodySmall?.copyWith(
            color: tema.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// Kapatılamaz "Sonuçlar yaklaşıktır." kartı.
class _YaklasikKarti extends StatelessWidget {
  const _YaklasikKarti();

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    return Semantics(
      container: true,
      child: Card(
        color: renkler.surfaceContainerLow,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Kose.kMd),
        ),
        child: Padding(
          padding: const EdgeInsets.all(Bosluk.b4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.info_outline,
                size: Olculer.ikon,
                color: renkler.onSurfaceVariant,
              ),
              const SizedBox(width: Bosluk.b3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(Metinler.yaklasikBaslik,
                        style: tema.textTheme.titleSmall),
                    Text(Metinler.yaklasikGovde,
                        style: tema.textTheme.bodyLarge),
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
