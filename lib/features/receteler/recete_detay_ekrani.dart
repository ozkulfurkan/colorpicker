import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/core/router/tek_gezinme.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/widgets/arsiv_bilgi_kutusu.dart';
import 'package:renk_recetesi/core/widgets/bilgi_cubugu.dart';
import 'package:renk_recetesi/core/widgets/bos_durum.dart';
import 'package:renk_recetesi/core/widgets/ekran_basligi.dart';
import 'package:renk_recetesi/core/widgets/geri_butonu.dart';
import 'package:renk_recetesi/core/widgets/hata_durumu.dart';
import 'package:renk_recetesi/core/widgets/icerik_alani.dart';
import 'package:renk_recetesi/core/widgets/onay_diyalogu.dart';
import 'package:renk_recetesi/core/widgets/renk_kutucugu.dart';
import 'package:renk_recetesi/core/widgets/yukleniyor.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_saglayicilari.dart';
import 'package:renk_recetesi/features/fotograflar/fotograflar_bolumu.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf.dart';
import 'package:renk_recetesi/features/pigmentler/sayi_bicimi.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';
import 'package:renk_recetesi/features/receteler/recete_saglayicilari.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';
import 'package:renk_recetesi/features/receteler/veri/recete_deposu.dart';
import 'package:renk_recetesi/features/receteler/veri/recete_deposu_provider.dart';
import 'package:renk_recetesi/features/receteler/veri/recete_hesaplari.dart';

/// Rakamlar alt alta hizalı (TASARIM 9.7).
const List<FontFeature> _tabular = [FontFeature.tabularFigures()];

/// Reçete detayı (docs/TASARIM.md 9.6): reçeteyi okumak ve girilen baz
/// malzeme miktarına göre pigment gramlarını görmek.
///
/// Reçete depodan izlenir: pigment stoğu, arşiv durumu ya da düzenleme
/// değişince sayfa kendiliğinden güncellenir. Baz malzeme miktarı
/// kaydedilmez; sayfadan çıkınca silinir (karar 5).
class ReceteDetayEkrani extends ConsumerStatefulWidget {
  const ReceteDetayEkrani({
    super.key,
    required this.id,
    this.konum = ReceteKonumu.receteler,
  });

  final String id;

  /// Detayın açıldığı sekme: Reçeteler ya da Renk bul sonuçları (TASARIM
  /// 11.4). Geri, arşivleme ve alt sayfa yolları bu sekmede kalır.
  final ReceteKonumu konum;

  @override
  ConsumerState<ReceteDetayEkrani> createState() => _ReceteDetayEkraniState();
}

class _ReceteDetayEkraniState extends ConsumerState<ReceteDetayEkrani> {
  final _miktar = TextEditingController();

  /// Arşivle / arşivden çıkar sürerken butonlar pasif (çift dokunuş).
  bool _isleniyor = false;

  @override
  void dispose() {
    _miktar.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final durum = ref.watch(receteIzleProvider(widget.id));
    // Önce eldeki veri: akış sonradan hata verse de sayfa kaybolmasın.
    final detay = durum.value;

    final Widget govde;
    if (detay != null) {
      govde = _icerik(detay);
    } else if (durum.hasValue) {
      govde = const BosDurum(
        ikon: Icons.search_off,
        baslik: Metinler.receteBulunamadiBaslik,
        aciklama: Metinler.receteBulunamadiAciklama,
        buton: _RecetelereDonButonu(),
      );
    } else if (durum.hasError) {
      govde = HataDurumu(
        tekrarDene: () => ref.invalidate(receteIzleProvider(widget.id)),
      );
    } else {
      govde = const Yukleniyor();
    }

    final ekranGenisligi = MediaQuery.sizeOf(context).width;
    return Scaffold(
      appBar: AppBar(
        leading: UstSayfaGeriButonu(ustYol: widget.konum.ust),
        title: EkranBasligi(detay?.recete.kod ?? Metinler.recete),
        titleSpacing: IcerikAlani.baslikBoslugu(context),
        actionsPadding: EdgeInsets.only(
          right: IcerikAlani.kenarBoslugu(ekranGenisligi) + Bosluk.b2,
        ),
        actions: [
          if (detay != null)
            _DuzenleButonu(yol: widget.konum.duzenle(widget.id)),
        ],
      ),
      body: detay == null
          ? IcerikAlani(child: govde)
          : SingleChildScrollView(child: IcerikAlani(child: govde)),
    );
  }

  Widget _icerik(ReceteDetayi detay) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    final recete = detay.recete;
    final ikincil = tema.textTheme.bodySmall?.copyWith(
      color: renkler.onSurfaceVariant,
    );
    final fotoDurumu = ref.watch(receteFotograflariProvider(recete.id));
    // Yeniden denemede (önceki hata korunurken) yükleniyor sayılır.
    final fotoYukleniyor = fotoDurumu.isLoading && !fotoDurumu.hasValue;
    final fotoHatasi = !fotoYukleniyor && fotoDurumu.hasError;
    final fotograflar = fotoYukleniyor || fotoHatasi ? null : fotoDurumu.value;
    final anaFoto = fotograflar?.where((f) => f.ana).firstOrNull;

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
          if (recete.arsivlendi) ...[
            const ArsivBilgiKutusu(Metinler.arsivdeReceteBilgi),
            const SizedBox(height: Bosluk.b4),
          ],
          // UI-405: ana fotoğrafı olan reçetede liste gelene kadar 160 px
          // yer tutulur (96 → 160 zıplaması yok).
          if (fotoYukleniyor && recete.anaFotografId != null)
            const _RenkKutusuYeri()
          else
            ..._renkKutusu(recete, anaFoto, ikincil),
          const SizedBox(height: Bosluk.b4),
          Semantics(
            header: true,
            child: Text(recete.renkAdi, style: tema.textTheme.headlineMedium),
          ),
          Text(
            '${detay.bazMalzeme.ad} · '
            '${Metinler.receteDurumuAdi(recete.durum)}',
            style: tema.textTheme.bodyLarge?.copyWith(
              color: renkler.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: Bosluk.b4),
          _YapilabilirlikKarti(detay: detay),
          const SizedBox(height: Bosluk.b6),
          _baslik(Metinler.pigmentlerBaslik),
          const SizedBox(height: Bosluk.b2),
          ..._pigmentler(detay),
          const SizedBox(height: Bosluk.b6),
          FotograflarBolumu(
            receteId: recete.id,
            fotograflar: fotograflar,
            yuklenemedi: fotoHatasi,
            konum: widget.konum,
          ),
          const SizedBox(height: Bosluk.b6),
          ..._bilgiler(recete),
          const SizedBox(height: Bosluk.b6),
          const Divider(),
          const SizedBox(height: Bosluk.b6),
          ..._arsivBolumu(detay),
        ],
      ),
    );
  }

  /// Renk kutusu (TASARIM 10.1): ana fotoğraf varsa onun düzeltilmiş
  /// Foto L*a*b* rengi (160 px) ve değerleri; yoksa 9.6'daki renk ailesi
  /// rengi (96 px) ve notu. Cihaz L*a*b* gösterilmez.
  List<Widget> _renkKutusu(
      Recete recete, Fotograf? anaFoto, TextStyle? ikincil) {
    final tema = Theme.of(context);
    if (anaFoto == null) {
      return [
        RenkKutucugu.aile(
          recete.renkAilesi,
          boyut: 96,
          genislik: double.infinity,
          kose: Kose.kMd,
          ikonBoyutu: Olculer.buyukIkon,
          renkYokYazisi: Metinler.renkBilgisiYok,
        ),
        if (recete.renkAilesi != RenkAilesi.diger) ...[
          const SizedBox(height: Bosluk.b2),
          Text(Metinler.renkAilesiRengiNotu, style: ikincil),
        ],
      ];
    }
    final lab = anaFoto.fotoLab;
    return [
      RenkKutucugu.renk(
        labRengi(lab),
        boyut: 160,
        genislik: double.infinity,
        kose: Kose.kMd,
      ),
      const SizedBox(height: Bosluk.b2),
      Semantics(
        container: true,
        label: fotoLabEtiketiYaz(lab),
        excludeSemantics: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(Metinler.fotoLabBaslik, style: ikincil),
            Text(
              fotoLabYaz(lab),
              style: tema.textTheme.bodyLarge?.copyWith(
                fontFeatures: _tabular,
              ),
            ),
          ],
        ),
      ),
      if (anaFoto.duzeltmesiz) Text(Metinler.duzeltmesiz, style: ikincil),
    ];
  }

  Widget _baslik(String metin) => Semantics(
        header: true,
        child: Text(metin, style: Theme.of(context).textTheme.titleMedium),
      );

  List<Widget> _pigmentler(ReceteDetayi detay) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    if (detay.kalemler.isEmpty) {
      final stil = tema.textTheme.bodyLarge?.copyWith(
        color: renkler.onSurfaceVariant,
      );
      return [
        Text(Metinler.detayKalemYok, style: stil),
        Text(Metinler.detayKalemYokAciklama, style: stil),
      ];
    }

    final cozum = bazMiktariCoz(_miktar.text);
    final bazGram = cozum.gram;
    final toplamGram =
        bazGram == null ? null : toplamGramHesapla(detay.kalemler, bazGram);
    // Kesin toplam (B-401): baz + pigmentler, kayan nokta artığı olmadan.
    final karisim =
        bazGram == null ? null : toplamKarisimHesapla(detay.kalemler, bazGram);

    return [
      TextField(
        controller: _miktar,
        onChanged: (_) => setState(() {}),
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[0-9.,\-]')),
        ],
        textInputAction: TextInputAction.done,
        decoration: InputDecoration(
          labelText: Metinler.bazMiktari,
          hintText: Metinler.bazMiktariOrnek,
          helperText: Metinler.bazMiktariYardim,
          suffixText: Metinler.gram,
          errorText: cozum.hata,
        ),
      ),
      const SizedBox(height: Bosluk.b2),
      for (final (i, kalem) in detay.kalemler.indexed) ...[
        if (i > 0) const Divider(height: 1),
        _KalemSatiri(kalem: kalem, bazGram: bazGram),
      ],
      const Divider(height: 1),
      _ToplamSatiri(
        pigmentSayisi: detay.pigmentSayisi,
        toplamPhr: detay.toplamPhr,
        toplamGram: toplamGram,
      ),
      if (karisim != null)
        Padding(
          padding: const EdgeInsets.only(top: Bosluk.b2),
          // Ekran okuyucu "g" değil "gram" der (UI-304).
          child: Semantics(
            container: true,
            label: Metinler.toplamKarisimEtiketi(_gramEtiketi(karisim)),
            excludeSemantics: true,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    Metinler.toplamKarisim,
                    style: tema.textTheme.bodyLarge,
                  ),
                ),
                Text(
                  gramYaz(karisim),
                  style: tema.textTheme.bodyLarge?.copyWith(
                    fontFeatures: _tabular,
                  ),
                ),
              ],
            ),
          ),
        ),
    ];
  }

  List<Widget> _bilgiler(Recete recete) {
    final musteri = recete.musteri;
    final tarih = recete.tarih;
    final kalinlik = recete.numuneKalinligiMm;
    final notlar = recete.notlar;
    final satirlar = <(String, String)>[
      (Metinler.renkAilesi, Metinler.renkAilesiAdi(recete.renkAilesi)),
      if (musteri != null) (Metinler.musteri, musteri),
      if (tarih != null) (Metinler.tarih, _tarihYaz(tarih)),
      if (kalinlik != null)
        (Metinler.numuneKalinligi, '${fiyatYaz(kalinlik)} ${Metinler.mm}'),
      if (notlar != null) (Metinler.notlar, notlar),
    ];
    return [
      _baslik(Metinler.bilgiler),
      for (final (etiket, deger) in satirlar) ...[
        const SizedBox(height: Bosluk.b2),
        _BilgiSatiri(etiket: etiket, deger: deger),
      ],
    ];
  }

  List<Widget> _arsivBolumu(ReceteDetayi detay) {
    final tema = Theme.of(context);
    if (detay.recete.arsivlendi) {
      return [
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: _isleniyor ? null : () => _arsivdenCikar(detay),
            icon: const Icon(Icons.unarchive_outlined),
            label: const Text(Metinler.arsivdenCikar),
          ),
        ),
      ];
    }
    return [
      Align(
        alignment: Alignment.centerLeft,
        child: OutlinedButton.icon(
          onPressed: _isleniyor ? null : () => _arsivle(detay),
          icon: const Icon(Icons.archive_outlined),
          label: const Text(Metinler.arsivle),
        ),
      ),
      const SizedBox(height: Bosluk.b2),
      Text(
        Metinler.receteArsivleAciklama,
        style: tema.textTheme.bodySmall?.copyWith(
          color: tema.colorScheme.onSurfaceVariant,
        ),
      ),
    ];
  }

  Future<void> _arsivle(ReceteDetayi detay) async {
    final recete = detay.recete;
    final onay = await showDialog<bool>(
      context: context,
      builder: (context) => OnayDiyalogu(
        baslik: Metinler.receteArsivleOnayBaslik,
        icerik: [
          Metinler.receteArsivleOnayAciklama(recete.kod, recete.renkAdi)
        ],
        onayMetni: Metinler.arsivle,
      ),
    );
    if (onay != true || !mounted) return;
    final depo = ref.read(receteDeposuProvider);
    final mesajci = ScaffoldMessenger.maybeOf(context);
    setState(() => _isleniyor = true);
    try {
      await depo.arsivle(recete.id);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isleniyor = false);
      bilgiGoster(mesajci, context, Metinler.receteArsivlenemedi);
      return;
    }
    if (!mounted) return;
    bilgiGoster(
      mesajci,
      context,
      Metinler.arsivlendi(recete.kod),
      eylem: SnackBarAction(
        label: Metinler.geriAl,
        onPressed: () => _geriAl(depo, mesajci, recete.id),
      ),
    );
    final gezgin = Navigator.of(context);
    if (gezgin.canPop()) {
      gezgin.pop();
    } else {
      context.go(widget.konum.ust);
    }
  }

  /// Bilgi çubuğundaki "Geri al": sayfa kapanmış olabilir; depo ve mesajcı
  /// önceden alınır.
  static Future<void> _geriAl(
    ReceteDeposu depo,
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
        Metinler.receteArsivdenCikarilamadi,
      );
    }
  }

  Future<void> _arsivdenCikar(ReceteDetayi detay) async {
    final mesajci = ScaffoldMessenger.maybeOf(context);
    setState(() => _isleniyor = true);
    String mesaj;
    try {
      await ref.read(receteDeposuProvider).arsivdenCikar(detay.recete.id);
      mesaj = Metinler.arsivdenCikarildi(detay.recete.kod);
    } catch (_) {
      mesaj = Metinler.receteArsivdenCikarilamadi;
    }
    if (!mounted) return;
    setState(() => _isleniyor = false);
    bilgiGoster(mesajci, context, mesaj);
  }

  static String _tarihYaz(DateTime tarih) {
    String iki(int sayi) => sayi.toString().padLeft(2, '0');
    return '${iki(tarih.day)}.${iki(tarih.month)}.${tarih.year}';
  }
}

/// AppBar'daki "Düzenle" (TASARIM 9.6; Ayarlar butonunun biçimi, 8.1).
class _DuzenleButonu extends StatelessWidget {
  const _DuzenleButonu({required this.yol});

  /// Düzenleme formunun yolu.
  final String yol;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    return TextButton.icon(
      onPressed: () => TekGezinme.push<Object?>(context, yol),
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
      icon: const Icon(Icons.edit_outlined),
      label: const Text(Metinler.duzenleButonu),
    );
  }
}

class _RecetelereDonButonu extends StatelessWidget {
  const _RecetelereDonButonu();

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: () => context.go(Yollar.receteler),
      child: const Text(Metinler.recetelereDon),
    );
  }
}

/// "Şu an yapılabilir" kartı (TASARIM 9.6): renk değil metin anlatır.
class _YapilabilirlikKarti extends StatelessWidget {
  const _YapilabilirlikKarti({required this.detay});

  final ReceteDetayi detay;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    final IconData ikon;
    final String baslik;
    final List<String> satirlar;
    if (detay.kalemler.isEmpty) {
      ikon = Icons.info_outline;
      baslik = Metinler.kalemYokBaslik;
      satirlar = const [Metinler.kalemYokAciklama];
    } else if (detay.yapilabilir) {
      ikon = Icons.check_circle_outline;
      baslik = Metinler.yapilabilirBaslik;
      satirlar = const [Metinler.yapilabilirAciklama];
    } else {
      ikon = Icons.info_outline;
      baslik = Metinler.yapilamazBaslik;
      satirlar = [
        for (final e in eksikPigmentler(detay.kalemler))
          e.arsivde
              ? Metinler.eksikArsivde(e.pigment.kod, e.pigment.ad)
              : Metinler.eksikStokta(e.pigment.kod, e.pigment.ad),
      ];
    }
    return Semantics(
      container: true,
      child: Card(
        margin: EdgeInsets.zero,
        color: renkler.surfaceContainerLow,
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
                    for (final satir in satirlar)
                      Text(satir, style: tema.textTheme.bodyLarge),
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

/// Gram metninin ekran okuyucu karşılığı: "12,50 gram", "0,01 gramdan az".
String _gramEtiketi(double gram) {
  final metin = gramYaz(gram);
  if (metin == Metinler.gramCokAz) return Metinler.gramAzEtiketi;
  return metin.endsWith(' g')
      ? '${metin.substring(0, metin.length - 2)} gram'
      : metin;
}

/// Detaydaki bir pigment kalemi: solda `<kod> · <ad>` (ve gerekirse not),
/// sağda gram (miktar girildiyse) ve phr.
class _KalemSatiri extends StatelessWidget {
  const _KalemSatiri({required this.kalem, required this.bazGram});

  final ReceteKalemi kalem;
  final double? bazGram;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    final Pigment pigment = kalem.pigment;
    final String? not = pigment.arsivlendi
        ? Metinler.kalemArsivde
        : (pigment.stokta ? null : Metinler.stoktaYok);
    final baz = bazGram;
    final gram = baz == null ? null : gramHesapla(kalem.oranPhr, baz);
    final phr = phrYaz(kalem.oranPhr);
    final ikincil = tema.textTheme.bodySmall?.copyWith(
      color: renkler.onSurfaceVariant,
      fontFeatures: _tabular,
    );

    return Semantics(
      container: true,
      label: Metinler.detayKalemEtiketi(
        pigment.kod,
        pigment.ad,
        gram: gram == null ? null : _gramEtiketi(gram),
        phr: phr,
        not: not?.toLowerCase(),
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
                    if (not != null) Text(not, style: ikincil),
                  ],
                ),
              ),
              const SizedBox(width: Bosluk.b3),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: gram == null
                    ? [
                        Text(
                          '$phr ${Metinler.phr}',
                          style: tema.textTheme.bodyLarge?.copyWith(
                            fontFeatures: _tabular,
                          ),
                        ),
                      ]
                    : [
                        Text(
                          gramYaz(gram),
                          style: tema.textTheme.titleSmall?.copyWith(
                            fontFeatures: _tabular,
                          ),
                        ),
                        Text('$phr ${Metinler.phr}', style: ikincil),
                      ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Toplam pigment (n)": toplam gram yuvarlanmamış gramların toplamıdır.
class _ToplamSatiri extends StatelessWidget {
  const _ToplamSatiri({
    required this.pigmentSayisi,
    required this.toplamPhr,
    required this.toplamGram,
  });

  final int pigmentSayisi;
  final double toplamPhr;
  final double? toplamGram;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final gram = toplamGram;
    final phr = phrYaz(toplamPhr);
    return Semantics(
      container: true,
      label: Metinler.toplamSatiriEtiketi(
        pigmentSayisi,
        gram: gram == null ? null : _gramEtiketi(gram),
        phr: phr,
      ),
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.only(top: Bosluk.b2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                Metinler.toplamPigment(pigmentSayisi),
                style: tema.textTheme.titleSmall,
              ),
            ),
            const SizedBox(width: Bosluk.b3),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (gram != null)
                  Text(
                    gramYaz(gram),
                    style: tema.textTheme.titleSmall?.copyWith(
                      fontFeatures: _tabular,
                    ),
                  ),
                Text(
                  '$phr ${Metinler.phr}',
                  style: (gram == null
                          ? tema.textTheme.titleSmall
                          : tema.textTheme.bodySmall?.copyWith(
                              color: tema.colorScheme.onSurfaceVariant,
                            ))
                      ?.copyWith(fontFeatures: _tabular),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// "Bilgiler" satırı: etiket 136 px solda, değer sağda; 1,3× yazıda ya da
/// 360 px'ten dar ekranda alt alta (TASARIM 9.6).
class _BilgiSatiri extends StatelessWidget {
  const _BilgiSatiri({required this.etiket, required this.deger});

  final String etiket;
  final String deger;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final etiketMetni = Text(
      etiket,
      style: tema.textTheme.bodySmall?.copyWith(
        color: tema.colorScheme.onSurfaceVariant,
      ),
    );
    final degerMetni = Text(deger, style: tema.textTheme.bodyLarge);
    final altAlta = MediaQuery.textScalerOf(context).scale(10) > 12 ||
        MediaQuery.sizeOf(context).width < 360;
    return MergeSemantics(
      child: altAlta
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [etiketMetni, degerMetni],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 136, child: etiketMetni),
                Expanded(child: degerMetni),
              ],
            ),
    );
  }
}

/// Fotoğraflar yüklenirken renk kutusunun yeri (UI-405): 160 px nötr kutu
/// ve altında değer satırlarıyla aynı yükseklikte görünmez metin (yazı
/// büyüklüğüne göre doğru yer tutulsun).
class _RenkKutusuYeri extends StatelessWidget {
  const _RenkKutusuYeri();

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final ikincil = tema.textTheme.bodySmall;
    return ExcludeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 160,
            decoration: BoxDecoration(
              color: tema.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(Kose.kMd),
            ),
          ),
          const SizedBox(height: Bosluk.b2),
          Opacity(
            opacity: 0,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(Metinler.fotoLabBaslik, style: ikincil),
                Text(
                  fotoLabYaz(const Lab(0, 0, 0)),
                  style: tema.textTheme.bodyLarge,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
