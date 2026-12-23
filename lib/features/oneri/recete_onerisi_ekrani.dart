import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/tek_gezinme.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/widgets/ekran_basligi.dart';
import 'package:renk_recetesi/core/widgets/geri_butonu.dart';
import 'package:renk_recetesi/core/widgets/hata_durumu.dart';
import 'package:renk_recetesi/core/widgets/icerik_alani.dart';
import 'package:renk_recetesi/core/widgets/kaydet_cubugu.dart';
import 'package:renk_recetesi/core/widgets/renk_kutucugu.dart';
import 'package:renk_recetesi/core/widgets/yukleniyor.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_saglayicilari.dart';
import 'package:renk_recetesi/features/oneri/kaynak_satiri.dart';
import 'package:renk_recetesi/features/oneri/oneri_saglayicilari.dart';
import 'package:renk_recetesi/features/oneri/veri/recete_onerisi.dart';
import 'package:renk_recetesi/features/oturum/oturum_saglayicilari.dart';
import 'package:renk_recetesi/features/receteler/recete_saglayicilari.dart';
import 'package:renk_recetesi/features/receteler/veri/recete_hesaplari.dart';
import 'package:renk_recetesi/features/renk_bul/renk_bul_saglayicilari.dart';
import 'package:renk_recetesi/features/renk_bul/sonuc_satiri.dart';
import 'package:renk_recetesi/features/renk_bul/veri/renk_bul.dart';

const List<FontFeature> _tabular = [FontFeature.tabularFigures()];

/// Reçete önerisi (docs/TASARIM.md 12.3): deneysel uyarı, hedef ve tahmini
/// renk, güven, önerilen pigmentler ve kaynak reçeteler; tek ana eylem
/// "Reçete olarak kaydet".
///
/// Öneri canlı değildir: veriler ilk kez geldiğinde **bir kez** hesaplanır,
/// ekran açık kaldıkça sayılar değişmez (12, karar 6). Hedef ve baz
/// bellekteki [oneriSecimiProvider]'dan gelir; yoksa yönlendirici Renk
/// bul başlangıcına döndürür.
class ReceteOnerisiEkrani extends ConsumerStatefulWidget {
  const ReceteOnerisiEkrani({super.key});

  @override
  ConsumerState<ReceteOnerisiEkrani> createState() =>
      _ReceteOnerisiEkraniState();
}

class _ReceteOnerisiEkraniState extends ConsumerState<ReceteOnerisiEkrani> {
  /// Ekranın girdisi; açılışta bir kez okunur.
  OneriSecimi? _secim;

  /// Hesaplanan öneri (bir kez).
  OneriSonucu? _sonuc;

  /// Hesap sırasında oluşan hata.
  bool _hesapHatasi = false;

  @override
  void initState() {
    super.initState();
    _secim = ref.read(oneriSecimiProvider);
  }

  void _tekrarDene() {
    setState(() => _hesapHatasi = false);
    ref
      ..invalidate(etkinRecetelerProvider)
      ..invalidate(anaFotolarProvider);
  }

  void _kaydet(ReceteOnerisi oneri, OneriSecimi secim) {
    ref.read(oneriFormuProvider.notifier).koy(
          OneriFormu(
            degerler: oneriFormDegerleri(oneri),
            notlar: oneriNotuOlustur(oneri, secim.arama, DateTime.now()),
          ),
        );
    TekGezinme.push<Object?>(context, Yollar.renkBulOneriKaydet);
  }

  @override
  Widget build(BuildContext context) {
    final secim = _secim;
    Widget govde;
    ReceteOnerisi? oneri;
    if (secim == null) {
      govde = const SizedBox.shrink();
    } else if (_sonuc case final sonuc?) {
      govde = _sonucGovdesi(secim, sonuc);
      if (sonuc is ReceteOnerisi) oneri = sonuc;
    } else if (_hesapHatasi) {
      govde = HataDurumu(
        aciklama: Metinler.oneriHesaplanamadi,
        tekrarDene: _tekrarDene,
      );
    } else {
      // Yalnız ilk hesaplamaya kadar izlenir; sonra öneri sabit kalır.
      final veri = ref.watch(oneriVerisiProvider);
      if (veri case AsyncData(:final value)) {
        try {
          final sonuc = receteOner(
            hedef: secim.arama.hedef,
            bazMalzemeId: secim.baz.id,
            receteler: value.receteler,
            anaFotolar: value.anaFotolar,
          );
          _sonuc = sonuc;
          govde = _sonucGovdesi(secim, sonuc);
          if (sonuc is ReceteOnerisi) oneri = sonuc;
        } catch (_) {
          _hesapHatasi = true;
          govde = HataDurumu(
            aciklama: Metinler.oneriHesaplanamadi,
            tekrarDene: _tekrarDene,
          );
        }
      } else if (veri.hasError) {
        govde = HataDurumu(
          hata: veri.error,
          aciklama: Metinler.oneriHesaplanamadi,
          tekrarDene: _tekrarDene,
        );
      } else {
        govde = const Yukleniyor(metin: Metinler.hesaplaniyorUc);
      }
    }

    // İzleyici öneriyi görür ama kaydedemez (TASARIM 15.3).
    final kaydedilecek = ref.watch(yoneticiMiProvider) ? oneri : null;
    return Scaffold(
      appBar: AppBar(
        leading: const UstSayfaGeriButonu(ustYol: Yollar.renkBulSonuc),
        title: const EkranBasligi(Metinler.receteOnerisi),
        titleSpacing: IcerikAlani.baslikBoslugu(context),
      ),
      body: IcerikAlani(child: govde),
      bottomNavigationBar: kaydedilecek == null || secim == null
          ? null
          : KaydetCubugu(
              kaydediliyor: false,
              metin: Metinler.receteOlarakKaydet,
              onPressed: () => _kaydet(kaydedilecek, secim),
            ),
    );
  }

  Widget _sonucGovdesi(OneriSecimi secim, OneriSonucu sonuc) => switch (sonuc) {
        ReceteOnerisi() => _OneriGovdesi(secim: secim, oneri: sonuc),
        OneriYetersizVeri() => _YetersizVeri(baz: secim.baz.ad),
      };
}

/// 12.5: seçilen bazda öneri yapılamıyor. `BosDurum` biçimi, ama ortada
/// değil üstten 32 px (öneri ekranının gövdesi uzun bir liste değildir).
class _YetersizVeri extends StatelessWidget {
  const _YetersizVeri({required this.baz});

  final String baz;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        Bosluk.b8,
        Bosluk.b8,
        Bosluk.b8,
        Bosluk.b6,
      ),
      child: Column(
        children: [
          Icon(
            Icons.science_outlined,
            size: Olculer.buyukIkon,
            color: renkler.onSurfaceVariant,
          ),
          const SizedBox(height: Bosluk.b4),
          Semantics(
            header: true,
            container: true,
            child: Text(
              Metinler.oneriYetersizBaslik,
              textAlign: TextAlign.center,
              style: tema.textTheme.headlineSmall?.copyWith(
                color: renkler.onSurface,
              ),
            ),
          ),
          const SizedBox(height: Bosluk.b2),
          Text(
            Metinler.oneriYetersizAciklama(baz),
            textAlign: TextAlign.center,
            style: tema.textTheme.bodyLarge?.copyWith(
              color: renkler.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: Bosluk.b6),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, Olculer.butonYuksekligi),
            ),
            onPressed: () {
              final gezgin = Navigator.of(context);
              if (gezgin.canPop()) {
                gezgin.pop();
              } else {
                context.go(Yollar.renkBulSonuc);
              }
            },
            child: const Text(Metinler.sonuclaraDon),
          ),
        ],
      ),
    );
  }
}

class _OneriGovdesi extends StatelessWidget {
  const _OneriGovdesi({required this.secim, required this.oneri});

  final OneriSecimi secim;
  final ReceteOnerisi oneri;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    final ikincil = tema.textTheme.bodySmall?.copyWith(
      color: renkler.onSurfaceVariant,
    );
    final govdeIkincil = tema.textTheme.bodyLarge?.copyWith(
      color: renkler.onSurfaceVariant,
    );
    final d = deltaESayisi(oneri.tahminiDeltaE);
    final yakinlik = yakinlikSozcugu(yakinlikBandi(oneri.tahminiDeltaE));
    final guven = guvenSozcugu(oneri.guven);
    final guvenAciklama = guvenAciklamasi(oneri.guven);
    final kalemler = oneri.kalemler;
    final arsivliVar = kalemler.any((k) => k.pigment.arsivlendi);
    final kaynaklar = oneri.agirlikliKaynaklar;
    final yuzdeler = oneri.kaynakYuzdeleri;

    Widget kenarli(Widget w) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: Bosluk.b4),
          child: w,
        );

    Widget baslik(String metin) => kenarli(Semantics(
          header: true,
          child: Text(metin, style: tema.textTheme.titleMedium),
        ));

    return ListView(
      padding: const EdgeInsets.only(top: Bosluk.b4, bottom: Bosluk.b6),
      children: [
        kenarli(const UyariKarti(
          ikon: Icons.science_outlined,
          baslik: Metinler.oneriDeneyselBaslik,
          govde: Metinler.oneriDeneyselGovde,
        )),
        const SizedBox(height: Bosluk.b4),
        kenarli(Text(Metinler.oneriBazIcin(secim.baz.ad), style: govdeIkincil)),
        const SizedBox(height: Bosluk.b4),
        // Renk karşılaştırması ve tahmini fark tek etiketle okunur.
        kenarli(Semantics(
          container: true,
          label: Metinler.renkKarsilastirmaEtiketi(d, yakinlik),
          excludeSemantics: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _RenkSutunu(
                      renk: labRengi(secim.arama.lab),
                      etiket: Metinler.aradiginiz,
                    ),
                  ),
                  const SizedBox(width: Bosluk.b3),
                  Expanded(
                    child: _RenkSutunu(
                      renk: labRengi(oneri.tahminiLab),
                      etiket: Metinler.tahmini,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Bosluk.b4),
              Text(
                Metinler.tahminiFark(d, yakinlik),
                style: tema.textTheme.titleMedium?.copyWith(
                  fontFeatures: _tabular,
                ),
              ),
            ],
          ),
        )),
        const SizedBox(height: Bosluk.b2),
        kenarli(MergeSemantics(
          child: Semantics(
            label: Metinler.guvenEtiketi(guven, guvenAciklama),
            excludeSemantics: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(Metinler.guven(guven), style: tema.textTheme.titleSmall),
                Text(guvenAciklama, style: govdeIkincil),
              ],
            ),
          ),
        )),
        if (oneri.hedefDuzeltmesiz)
          kenarli(Text(Metinler.oneriHedefDuzeltmesiz, style: ikincil)),
        if (oneri.disDeger) ...[
          const SizedBox(height: Bosluk.b3),
          kenarli(const UyariKarti(
            ikon: Icons.info_outline,
            baslik: Metinler.disDegerBaslik,
            govde: Metinler.disDegerGovde,
          )),
        ],
        const SizedBox(height: Bosluk.b6),
        baslik(Metinler.onerilenPigmentler),
        const SizedBox(height: Bosluk.b1),
        // phr'nin ne olduğu (TASARIM 14.5).
        kenarli(Text(Metinler.phrAciklama, style: ikincil, maxLines: 3)),
        const SizedBox(height: Bosluk.b2),
        for (var i = 0; i < kalemler.length; i++) ...[
          if (i > 0) kenarli(const Divider(height: 1)),
          kenarli(_OneriKalemSatiri(kalem: kalemler[i])),
        ],
        if (kalemler.isNotEmpty) kenarli(const Divider(height: 1)),
        kenarli(_ToplamSatiri(
          pigmentSayisi: kalemler.length,
          toplamPhr: oneri.toplamPhr,
        )),
        if (arsivliVar) ...[
          const SizedBox(height: Bosluk.b2),
          kenarli(Text(Metinler.oneriArsivliNot, style: ikincil)),
        ],
        const SizedBox(height: Bosluk.b6),
        baslik(Metinler.kaynakReceteler),
        kenarli(Text(Metinler.kaynakRecetelerAciklama, style: ikincil)),
        const SizedBox(height: Bosluk.b2),
        for (var i = 0; i < kaynaklar.length; i++) ...[
          if (i > 0) const Divider(height: 1, indent: 76),
          KaynakSatiri(
            key: ValueKey(kaynaklar[i].detay.recete.id),
            kaynak: kaynaklar[i],
            yuzde: yuzdeler[i],
            onTap: () => TekGezinme.push<Object?>(
              context,
              Yollar.renkBulOneriReceteDetay(kaynaklar[i].detay.recete.id),
            ),
          ),
        ],
      ],
    );
  }
}

/// Renk kutusu (96 px, köşe 12) ve altında 8 px ile etiketi.
class _RenkSutunu extends StatelessWidget {
  const _RenkSutunu({required this.renk, required this.etiket});

  final Color renk;
  final String etiket;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RenkKutucugu.renk(
          renk,
          boyut: 96,
          genislik: double.infinity,
          kose: Kose.kMd,
        ),
        const SizedBox(height: Bosluk.b2),
        Text(
          etiket,
          style: tema.textTheme.bodySmall?.copyWith(
            color: tema.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// Önerilen kalem (9.6 detay kalem satırının biçimi, gram sütunu yok).
/// Dar ekranda ya da büyük yazıda phr adın altına iner.
class _OneriKalemSatiri extends StatelessWidget {
  const _OneriKalemSatiri({required this.kalem});

  final OneriKalemi kalem;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final pigment = kalem.pigment;
    final arsivde = pigment.arsivlendi;
    final stoktaYok = !arsivde && !pigment.stokta;
    final String? not = arsivde
        ? Metinler.arsivdeAktarilmaz
        : stoktaYok
            ? Metinler.stoktaYok
            : null;
    final phr = phrYaz(kalem.oranPhr);
    final phrMetni = '$phr ${Metinler.phr}';
    final darEkran = MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(1) >= 1.5;
    final phrStili = tema.textTheme.bodyLarge?.copyWith(
      fontFeatures: _tabular,
    );

    return Semantics(
      container: true,
      label: Metinler.oneriKalemEtiketi(
        pigment.kod,
        pigment.ad,
        phr,
        stoktaYok: stoktaYok,
        arsivde: arsivde,
      ),
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Bosluk.b2),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${pigment.kod} · ${pigment.ad}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: tema.textTheme.bodyLarge,
                    ),
                    if (darEkran) Text(phrMetni, style: phrStili),
                    if (not != null)
                      Text(
                        not,
                        style: tema.textTheme.bodySmall?.copyWith(
                          color: tema.colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              if (!darEkran) ...[
                const SizedBox(width: Bosluk.b3),
                Text(phrMetni, style: phrStili),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// "Toplam pigment (n)" — "`toplam` phr".
class _ToplamSatiri extends StatelessWidget {
  const _ToplamSatiri({required this.pigmentSayisi, required this.toplamPhr});

  final int pigmentSayisi;
  final double toplamPhr;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final phr = phrYaz(toplamPhr);
    final stil = tema.textTheme.titleSmall?.copyWith(fontFeatures: _tabular);
    return Semantics(
      container: true,
      label: Metinler.toplamSatiriEtiketi(pigmentSayisi, phr: '$phr phr'),
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.only(top: Bosluk.b2),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: Bosluk.b3,
          children: [
            Text(Metinler.toplamPigment(pigmentSayisi), style: stil),
            Text('$phr ${Metinler.phr}', style: stil),
          ],
        ),
      ),
    );
  }
}

/// Kapatılamaz bilgi kartı (11.4'teki "yaklaşık" kartının biçimi):
/// deneysel öneri ve dış değer.
class UyariKarti extends StatelessWidget {
  const UyariKarti({
    super.key,
    required this.ikon,
    required this.baslik,
    required this.govde,
  });

  final IconData ikon;
  final String baslik;
  final String govde;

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
              Icon(ikon, size: Olculer.ikon, color: renkler.onSurfaceVariant),
              const SizedBox(width: Bosluk.b3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(baslik, style: tema.textTheme.titleSmall),
                    Text(govde, style: tema.textTheme.bodyLarge),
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
