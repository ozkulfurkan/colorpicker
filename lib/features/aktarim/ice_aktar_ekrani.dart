import 'dart:typed_data';

import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/widgets/bilgi_cubugu.dart';
import 'package:renk_recetesi/core/widgets/bos_durum.dart';
import 'package:renk_recetesi/core/widgets/ekran_basligi.dart';
import 'package:renk_recetesi/core/widgets/geri_butonu.dart';
import 'package:renk_recetesi/core/widgets/icerik_alani.dart';
import 'package:renk_recetesi/core/widgets/kaydet_cubugu.dart';
import 'package:renk_recetesi/core/widgets/yukleniyor.dart';
import 'package:renk_recetesi/features/aktarim/aktarim_bilesenleri.dart';
import 'package:renk_recetesi/features/aktarim/aktarim_saglayicilari.dart';
import 'package:renk_recetesi/features/aktarim/veri/aktarim_bicimi.dart';
import 'package:renk_recetesi/features/aktarim/veri/aktarim_deposu.dart';
import 'package:renk_recetesi/features/aktarim/veri/aktarim_deposu_provider.dart';
import 'package:renk_recetesi/features/aktarim/veri/csv.dart';
import 'package:renk_recetesi/features/aktarim/veri/disa_aktarma.dart';
import 'package:renk_recetesi/features/aktarim/veri/ice_aktarma.dart';

/// İçe aktar (TASARIM 13.2–13.6): tek ekran, sırayla değişen durumlar.
/// Dosya seçilince hiçbir şey yazılmaz; ön izleme onay adımıdır.
class IceAktarEkrani extends ConsumerStatefulWidget {
  const IceAktarEkrani({super.key});

  @override
  ConsumerState<IceAktarEkrani> createState() => _IceAktarEkraniState();
}

sealed class _Durum {
  const _Durum();
}

final class _Baslangic extends _Durum {
  const _Baslangic();
}

final class _Okunuyor extends _Durum {
  const _Okunuyor();
}

final class _OnIzlemede extends _Durum {
  const _OnIzlemede(this.on, {this.ekleniyor = false});

  final OnIzleme on;
  final bool ekleniyor;
}

final class _Bitti extends _Durum {
  const _Bitti(this.sonuc, this.on);

  final EklemeSonucu sonuc;
  final OnIzleme on;
}

class _IceAktarEkraniState extends ConsumerState<IceAktarEkrani> {
  _Durum _durum = const _Baslangic();

  /// Süren okuma; geri ya da yeni seçimde eski sonuç yok sayılır.
  int _okuma = 0;

  bool get _ekleniyor => switch (_durum) {
        _OnIzlemede(:final ekleniyor) => ekleniyor,
        _ => false,
      };

  void _duyur(String mesaj) {
    SemanticsService.sendAnnouncement(
      View.of(context),
      mesaj,
      TextDirection.ltr,
    );
  }

  Future<void> _dosyaSec() async {
    final List<SecilenDosya>? secilen;
    try {
      secilen = await ref.read(dosyaSeciciProvider).sec();
    } catch (_) {
      // Seçici hata attı (UI-7): sessiz kalma.
      if (mounted) {
        bilgiGoster(
          ScaffoldMessenger.maybeOf(context),
          context,
          Metinler.csvOkunamadi,
        );
      }
      return;
    }
    if (!mounted || secilen == null || secilen.isEmpty) return;
    final onceki = _durum;
    final okuma = ++_okuma;
    setState(() => _durum = const _Okunuyor());
    try {
      final mevcut = await ref.read(aktarimDeposuProvider).mevcutKayitlar();
      final on = await ref.read(onIzlemeHazirlayiciProvider)(
        secilen,
        mevcut,
        ref.read(aktarimSaatiProvider)(),
      );
      if (!mounted || okuma != _okuma) return;
      setState(() => _durum = _OnIzlemede(on));
      _duyur(
        on.veri.hicbiriOkunamadi
            ? Metinler.dosyaOkunamadiBaslik
            : Metinler.dosyalarOkunduDuyuru(
                on.plan.kayitSayisi,
                on.hataliSatirSayisi,
              ),
      );
    } catch (_) {
      if (!mounted || okuma != _okuma) return;
      setState(() => _durum = onceki);
      bilgiGoster(
        ScaffoldMessenger.maybeOf(context),
        context,
        Metinler.csvOkunamadi,
      );
    }
  }

  Future<void> _ekle(OnIzleme on) async {
    setState(() => _durum = _OnIzlemede(on, ekleniyor: true));
    try {
      final sonuc = await ref.read(aktarimDeposuProvider).ekle(
            on.veri,
            simdi: ref.read(aktarimSaatiProvider)(),
          );
      if (!mounted) return;
      setState(() => _durum = _Bitti(sonuc, on));
      _duyur(Metinler.iceAktarmaTamamlandi);
    } catch (_) {
      if (!mounted) return;
      setState(() => _durum = _OnIzlemede(on));
      bilgiGoster(
        ScaffoldMessenger.maybeOf(context),
        context,
        Metinler.kayitlarEklenemedi,
      );
    }
  }

  Future<void> _paylas(
    BuildContext butonBaglami,
    String ad,
    Future<Uint8List> Function() uret,
    String mime,
    String hataMetni,
  ) async {
    final konum = ekranKonumu(butonBaglami);
    final mesajci = ScaffoldMessenger.maybeOf(context);
    final paylasici = ref.read(dosyaPaylasiciProvider);
    try {
      final bayt = await uret();
      await paylasici.paylas(ad, bayt, mime: mime, konum: konum);
    } catch (_) {
      if (!mounted) return;
      bilgiGoster(mesajci, context, hataMetni);
    }
  }

  void _sablonIndir(BuildContext b) => _paylas(
        b,
        sablonDosyaAdi,
        () async => sablonZipUret(),
        zipMime,
        Metinler.sablonHazirlanamadi,
      );

  void _raporuKaydet(BuildContext b, OnIzleme on) => _paylas(
        b,
        raporDosyaAdi(ref.read(aktarimSaatiProvider)()),
        () => raporCsvParcali(on.rapor),
        csvMime,
        Metinler.raporHazirlanamadi,
      );

  @override
  Widget build(BuildContext context) {
    final durum = _durum;
    return PopScope(
      canPop: !_ekleniyor,
      child: Scaffold(
        appBar: AppBar(
          leading: UstSayfaGeriButonu(
            ustYol: Yollar.ayarlar,
            etkin: !_ekleniyor,
          ),
          title: const EkranBasligi(Metinler.iceAktar),
          titleSpacing: IcerikAlani.baslikBoslugu(context),
        ),
        body: IcerikAlani(child: _govde(durum)),
        bottomNavigationBar: _altCubuk(durum),
      ),
    );
  }

  Widget _govde(_Durum durum) => switch (durum) {
        _Baslangic() => _BaslangicGovdesi(onSablon: _sablonIndir),
        _Okunuyor() => const Yukleniyor(metin: Metinler.dosyalarOkunuyor),
        _OnIzlemede(:final on) when on.veri.hicbiriOkunamadi =>
          _DosyaHatasi(on.veri),
        _OnIzlemede(:final on) => _OnIzlemeGovdesi(
            on: on,
            onRapor: _ekleniyor ? null : (b) => _raporuKaydet(b, on),
            onBaskaDosya: _ekleniyor ? null : _dosyaSec,
          ),
        _Bitti(:final sonuc, :final on) => _SonucGovdesi(
            sonuc: sonuc,
            on: on,
            onRapor: (b) => _raporuKaydet(b, on),
          ),
      };

  Widget? _altCubuk(_Durum durum) => switch (durum) {
        _Baslangic() => KaydetCubugu(
            kaydediliyor: false,
            metin: Metinler.dosyaSec,
            ikon: Icons.description_outlined,
            onPressed: _dosyaSec,
          ),
        _Okunuyor() => null,
        _OnIzlemede(:final on) when on.veri.hicbiriOkunamadi => KaydetCubugu(
            kaydediliyor: false,
            metin: Metinler.baskaDosyaSec,
            ikon: Icons.description_outlined,
            onPressed: _dosyaSec,
          ),
        _OnIzlemede(:final on, :final ekleniyor) => on.plan.bos
            ? null
            : KaydetCubugu(
                kaydediliyor: ekleniyor,
                metin: Metinler.kayitlariEkle,
                beklemeEtiketi: Metinler.ekleniyor,
                onPressed: () => _ekle(on),
              ),
        _Bitti() => KaydetCubugu(
            kaydediliyor: false,
            metin: Metinler.recetelereGit,
            onPressed: () => context.go(Yollar.receteler),
          ),
      };
}

/// 13.2: açıklama, dosyalar, "Şablonu indir", bilmeniz gerekenler.
class _BaslangicGovdesi extends StatelessWidget {
  const _BaslangicGovdesi({required this.onSablon});

  final void Function(BuildContext butonBaglami) onSablon;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: Bosluk.b4),
      children: [
        const SizedBox(height: Bosluk.b4),
        Text(Metinler.iceAktarGiris, style: tema.textTheme.bodyLarge),
        const SizedBox(height: Bosluk.b4),
        const BolumBasligi(Metinler.dosyalar),
        const SizedBox(height: Bosluk.b2),
        const MaddeListesi([
          Metinler.dosyaPigmentler,
          Metinler.dosyaReceteler,
          Metinler.dosyaRecetePigmentleri,
          Metinler.dosyaOlcumler,
        ]),
        const SizedBox(height: Bosluk.b1),
        Text(
          Metinler.dosyaSecimAciklama,
          style: tema.textTheme.bodySmall?.copyWith(
            color: renkler.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: Bosluk.b3),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Builder(
            builder: (b) => OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, Olculer.butonYuksekligi),
              ),
              onPressed: () => onSablon(b),
              icon: const Icon(Icons.download_outlined),
              label: const Text(Metinler.sablonuIndir),
            ),
          ),
        ),
        const SizedBox(height: Bosluk.b6),
        const UyariKarti(
          baslik: Metinler.bilmenizGerekenler,
          govdeWidget: MaddeListesi([
            Metinler.iceAktarKuralKod,
            Metinler.iceAktarKuralFoto,
            Metinler.iceAktarKuralBaz,
          ]),
        ),
        const SizedBox(height: Bosluk.b6),
      ],
    );
  }
}

/// 13.4.1: hiçbir dosya okunamadı.
class _DosyaHatasi extends StatelessWidget {
  const _DosyaHatasi(this.veri);

  final OkunanVeri veri;

  @override
  Widget build(BuildContext context) {
    final dosyalar = veri.dosyalar;
    final aciklama = dosyalar.length == 1
        ? dosyalar.single.hata ?? Metinler.csvOkunamadi
        : [
            for (final d in dosyalar) '${d.ad}: ${d.hata ?? ''}',
          ].join('\n');
    return BosDurum(
      ikon: Icons.error_outline,
      ikonRengi: Theme.of(context).colorScheme.error,
      baslik: Metinler.dosyaOkunamadiBaslik,
      aciklama: aciklama,
    );
  }
}

/// 13.4: seçilen dosyalar, özet, uyarılar, hatalı satırlar.
class _OnIzlemeGovdesi extends StatelessWidget {
  const _OnIzlemeGovdesi({
    required this.on,
    required this.onRapor,
    required this.onBaskaDosya,
  });

  final OnIzleme on;

  /// `null` ise "Raporu kaydet" pasiftir (ekleme sürerken, UI-2).
  final void Function(BuildContext butonBaglami)? onRapor;
  final VoidCallback? onBaskaDosya;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    final hatalar = on.hatalar;
    final gosterilen = hatalar.take(AktarimSinirlari.ekrandaHataEnCok);
    final uyarilar = <String>[
      if (on.cihazSutunlari.isNotEmpty)
        Metinler.cihazSutunlariOkunmadi(
          Metinler.sutunAdlari(on.cihazSutunlari),
        ),
      if (on.fotoSutunlari.isNotEmpty)
        Metinler.fotoSutunlariOkunmadi(Metinler.sutunAdlari(on.fotoSutunlari)),
      if (on.taninmayanSutunlar.isNotEmpty)
        Metinler.taninmayanSutunlar(
          Metinler.sutunAdlari(on.taninmayanSutunlar),
        ),
      if (on.yalnizKalemDosyasi) Metinler.yalnizKalemDosyasi,
    ];
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: Bosluk.b4),
      children: [
        const SizedBox(height: Bosluk.b4),
        const BolumBasligi(Metinler.secilenDosyalar),
        const SizedBox(height: Bosluk.b2),
        for (final d in on.veri.dosyalar) _DosyaSatiri(d),
        const SizedBox(height: Bosluk.b6),
        if (on.plan.bos) ...[
          Text(Metinler.eklenecekKayitYok, style: tema.textTheme.bodyLarge),
          const SizedBox(height: Bosluk.b3),
        ],
        if (on.ozet.isNotEmpty) ...[
          const BolumBasligi(Metinler.ozet),
          const SizedBox(height: Bosluk.b2),
          _OzetKarti(on.ozet),
        ],
        for (final u in uyarilar) ...[
          const SizedBox(height: Bosluk.b2),
          UyariKarti(govde: u),
        ],
        if (hatalar.isNotEmpty) ...[
          const SizedBox(height: Bosluk.b6),
          BolumBasligi(Metinler.hataliSatirlar(on.hataliSatirSayisi)),
          Text(
            Metinler.hataliSatirlarAciklama,
            style: tema.textTheme.bodySmall?.copyWith(
              color: renkler.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: Bosluk.b2),
          for (final h in gosterilen) _HataOgesi(h),
          if (hatalar.length > AktarimSinirlari.ekrandaHataEnCok) ...[
            const SizedBox(height: Bosluk.b2),
            Text(
              Metinler.dahaFazlaHata(
                hatalar.length - AktarimSinirlari.ekrandaHataEnCok,
              ),
              style: tema.textTheme.bodyLarge,
            ),
          ],
        ],
        const SizedBox(height: Bosluk.b2),
        if (on.rapor.isNotEmpty)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Builder(
              builder: (b) => TextButton.icon(
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, Olculer.butonYuksekligi),
                ),
                onPressed: onRapor == null ? null : () => onRapor!(b),
                icon: const Icon(Icons.upload_outlined),
                label: const Text(Metinler.raporuKaydet),
              ),
            ),
          ),
        const SizedBox(height: Bosluk.b3),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, Olculer.butonYuksekligi),
            ),
            onPressed: onBaskaDosya,
            icon: const Icon(Icons.description_outlined),
            label: const Text(Metinler.baskaDosyaSec),
          ),
        ),
        const SizedBox(height: Bosluk.b6),
      ],
    );
  }
}

class _DosyaSatiri extends StatelessWidget {
  const _DosyaSatiri(this.dosya);

  final OkunanDosya dosya;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    final tur = dosya.tur;
    final hata = dosya.hata;
    final altYazi =
        hata ?? Metinler.dosyaTurSatir(tur?.turAdi ?? '', dosya.satirSayisi);
    final etiket = hata == null
        ? Metinler.dosyaSatiriEtiketi(
            dosya.ad,
            tur?.turAdi ?? '',
            dosya.satirSayisi,
          )
        : Metinler.dosyaHataEtiketi(dosya.ad, hata);
    return Semantics(
      container: true,
      label: etiket,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Bosluk.b1),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.description_outlined,
              size: Olculer.ikon,
              color: renkler.onSurfaceVariant,
            ),
            const SizedBox(width: Bosluk.b4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    dosya.ad,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: tema.textTheme.bodyLarge,
                  ),
                  Text(
                    altYazi,
                    style: tema.textTheme.bodySmall?.copyWith(
                      color: hata == null
                          ? renkler.onSurfaceVariant
                          : renkler.error,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Özet satırı: "40 eklenecek · 1 zaten var · 1 hatalı"; sıfırlar yazılmaz.
List<String> ozetParcalari(DosyaTuru tur, TurOzeti o) => [
      if (o.eklenecek > 0) Metinler.eklenecek(o.eklenecek),
      if (o.zatenVar > 0)
        tur == DosyaTuru.recetePigmentleri
            ? Metinler.atlanacak(o.zatenVar)
            : Metinler.zatenVar(o.zatenVar),
      if (o.hatali > 0) Metinler.hatali(o.hatali),
    ];

class _OzetKarti extends StatelessWidget {
  const _OzetKarti(this.ozet);

  final Map<DosyaTuru, TurOzeti> ozet;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final turler = [
      for (final t in DosyaTuru.values)
        if (ozet.containsKey(t)) t,
    ];
    return Card(
      color: tema.colorScheme.surfaceContainerLow,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Kose.kMd),
      ),
      child: Padding(
        padding: const EdgeInsets.all(Bosluk.b4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, t) in turler.indexed) ...[
              if (i > 0) const SizedBox(height: Bosluk.b3),
              _ozetSatiri(tema, t, ozet[t]!),
            ],
          ],
        ),
      ),
    );
  }

  Widget _ozetSatiri(ThemeData tema, DosyaTuru tur, TurOzeti o) {
    final parcalar = ozetParcalari(tur, o);
    final satir = parcalar.isEmpty ? Metinler.satirYok : parcalar.join(' · ');
    return Semantics(
      container: true,
      label: '${tur.turAdi}: '
          '${parcalar.isEmpty ? Metinler.satirYok : parcalar.join(', ')}',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tur.turAdi, style: tema.textTheme.titleSmall),
          Text(
            satir,
            style: tema.textTheme.bodyLarge?.copyWith(
              fontFeatures: tabularRakamlar,
            ),
          ),
        ],
      ),
    );
  }
}

class _HataOgesi extends StatelessWidget {
  const _HataOgesi(this.hata);

  final RaporSatiri hata;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final sutun = hata.sutun;
    final neden =
        sutun == null ? hata.neden : Metinler.sutunNeden(sutun, hata.neden);
    return Semantics(
      container: true,
      label: Metinler.hataOgesiEtiketi(hata.dosya, hata.satir, neden),
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: Bosluk.b3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    Metinler.dosyaSatir(hata.dosya, hata.satir),
                    style: tema.textTheme.titleSmall,
                  ),
                  Text(neden, style: tema.textTheme.bodyLarge),
                ],
              ),
            ),
          ),
          const Divider(height: 1),
        ],
      ),
    );
  }
}

/// 13.6: sonuç.
class _SonucGovdesi extends StatelessWidget {
  const _SonucGovdesi({
    required this.sonuc,
    required this.on,
    required this.onRapor,
  });

  final EklemeSonucu sonuc;
  final OnIzleme on;
  final void Function(BuildContext butonBaglami) onRapor;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    final toplamSatir = on.ozet.values.fold(
      0,
      (t, o) => t + o.eklenecek + o.zatenVar + o.hatali,
    );
    final eklenmeyen = (toplamSatir - sonuc.toplam).clamp(0, toplamSatir);
    final ikincil = tema.textTheme.bodyLarge?.copyWith(
      color: renkler.onSurfaceVariant,
    );
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: Bosluk.b8),
      children: [
        const SizedBox(height: Bosluk.b12),
        Icon(
          Icons.task_alt,
          size: Olculer.buyukIkon,
          color: renkler.onSurfaceVariant,
        ),
        const SizedBox(height: Bosluk.b4),
        Semantics(
          header: true,
          child: Text(
            Metinler.iceAktarmaTamamlandi,
            textAlign: TextAlign.center,
            style: tema.textTheme.headlineSmall?.copyWith(
              color: renkler.onSurface,
            ),
          ),
        ),
        const SizedBox(height: Bosluk.b2),
        Text(
          Metinler.eklendiOzeti(
            pigment: sonuc.pigment,
            baz: sonuc.baz,
            recete: sonuc.recete,
            kalem: sonuc.kalem,
            olcum: sonuc.olcum,
          ),
          textAlign: TextAlign.center,
          style: ikincil,
        ),
        if (eklenmeyen > 0)
          Text(
            Metinler.eklenmeyenSatir(eklenmeyen),
            textAlign: TextAlign.center,
            style: ikincil,
          ),
        const SizedBox(height: Bosluk.b4),
        Text(
          Metinler.fotograflariDetaydanEkleyin,
          textAlign: TextAlign.center,
          style: tema.textTheme.bodySmall?.copyWith(
            color: renkler.onSurfaceVariant,
          ),
        ),
        if (eklenmeyen > 0 && on.rapor.isNotEmpty) ...[
          const SizedBox(height: Bosluk.b6),
          Center(
            child: Builder(
              builder: (b) => TextButton.icon(
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, Olculer.butonYuksekligi),
                ),
                onPressed: () => onRapor(b),
                icon: const Icon(Icons.upload_outlined),
                label: const Text(Metinler.raporuKaydet),
              ),
            ),
          ),
        ],
        const SizedBox(height: Bosluk.b6),
      ],
    );
  }
}
