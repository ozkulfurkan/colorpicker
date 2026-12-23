import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/core/router/tek_gezinme.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/widgets/bilgi_cubugu.dart';
import 'package:renk_recetesi/core/widgets/onay_diyalogu.dart';
import 'package:renk_recetesi/core/widgets/renk_kutucugu.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_saglayicilari.dart';
import 'package:renk_recetesi/features/olcumler/olcum_alanlari.dart';
import 'package:renk_recetesi/features/olcumler/olcum_saglayicilari.dart';
import 'package:renk_recetesi/features/olcumler/veri/olcum.dart';
import 'package:renk_recetesi/features/pigmentler/sayi_bicimi.dart';

/// Reçete detayındaki "Cihaz ölçümü" bölümü (TASARIM 17.2): geçerli ölçüm,
/// varsa diğerleri ve (yöneticide) "Ölçüm ekle".
class OlcumBolumu extends ConsumerWidget {
  const OlcumBolumu({
    super.key,
    required this.receteId,
    required this.gecerli,
    required this.konum,
    required this.yonetici,
  });

  final String receteId;

  /// Reçeteyle birlikte gelen geçerli ölçüm (liste yüklenene kadar).
  final CihazOlcum? gecerli;
  final ReceteKonumu konum;
  final bool yonetici;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tema = Theme.of(context);
    final durum = ref.watch(receteOlcumleriProvider(receteId));
    final olcumler = durum.value ?? [if (gecerli != null) gecerli!];
    final ana = olcumler.where((o) => o.gecerli).firstOrNull;
    final digerleri = [
      for (final o in olcumler)
        if (o != ana) o,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(Metinler.cihazOlcumu, style: tema.textTheme.titleMedium),
        ),
        if (durum.hasError && !durum.hasValue)
          Text(Metinler.olcumlerYuklenemedi, style: tema.textTheme.bodyLarge),
        if (ana != null) ...[
          const SizedBox(height: Bosluk.b2),
          _OlcumSatiri(
            olcum: ana,
            konum: konum,
            yonetici: yonetici,
            baskaVar: digerleri.isNotEmpty,
          ),
          if (ana.reflektans case final r?) ...[
            const SizedBox(height: Bosluk.b2),
            DalgaBoyuGrafigi(r),
          ],
        ],
        if (digerleri.isNotEmpty) ...[
          const SizedBox(height: Bosluk.b4),
          Text(Metinler.digerOlcumler, style: tema.textTheme.titleSmall),
          for (final o in digerleri) ...[
            const SizedBox(height: Bosluk.b2),
            _OlcumSatiri(
              olcum: o,
              gecerli: ana,
              konum: konum,
              yonetici: yonetici,
            ),
          ],
        ],
        if (yonetici) ...[
          const SizedBox(height: Bosluk.b2),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: () => TekGezinme.push<Object?>(
                context,
                konum.olcum(receteId),
              ),
              icon: const Icon(Icons.add),
              label: const Text(Metinler.olcumEkle),
            ),
          ),
        ],
      ],
    );
  }
}

/// Ölçümün geçerli ölçüme göre durumu; geçerli ölçümde `null`. Farklı
/// koşulda ölçülenler karşılaştırılmaz (dalga boyu verisi varsa ışık ve
/// gözlemci çevrilir, SCI/SCE çevrilmez).
String? olcumKarsilastirmasi(CihazOlcum olcum, CihazOlcum? gecerli) {
  if (gecerli == null) return null;
  final lab = olcum.labKosulda(gecerli.kosullar);
  return lab == null
      ? Metinler.farkliKosulKarsilastirilmadi
      : Metinler.gecerliyeGoreFark(labSayiYaz(deltaE2000(gecerli.lab, lab)));
}

enum _Eylem { duzenle, gecerliYap, modeleKat, arsivle }

class _OlcumSatiri extends ConsumerWidget {
  const _OlcumSatiri({
    required this.olcum,
    required this.konum,
    required this.yonetici,
    this.gecerli,
    this.baskaVar = false,
  });

  final CihazOlcum olcum;
  final CihazOlcum? gecerli;

  /// Reçetenin başka ölçümü var mı?
  final bool baskaVar;
  final ReceteKonumu konum;
  final bool yonetici;

  Future<void> _sec(BuildContext context, WidgetRef ref, _Eylem eylem) async {
    final depo = ref.read(olcumDeposuProvider);
    final mesajci = ScaffoldMessenger.maybeOf(context);
    switch (eylem) {
      case _Eylem.duzenle:
        await TekGezinme.push<Object?>(
          context,
          konum.olcum(olcum.receteId, olcum.id),
        );
        return;
      case _Eylem.arsivle:
        final onay = await showDialog<bool>(
          context: context,
          builder: (context) => OnayDiyalogu(
            baslik: Metinler.olcumArsivle,
            icerik: [
              Metinler.olcumArsivleAciklama,
              if (olcum.gecerli && baskaVar) Metinler.gecerliArsivAciklama,
            ],
            onayMetni: Metinler.arsivle,
          ),
        );
        if (onay != true) return;
      case _Eylem.gecerliYap || _Eylem.modeleKat:
    }
    String mesaj;
    try {
      if (eylem == _Eylem.arsivle) {
        await depo.arsivle(olcum.id);
        mesaj = Metinler.olcumArsivlendi;
      } else if (eylem == _Eylem.modeleKat) {
        await depo.modeleKat(olcum.id, dahil: !olcum.modeleDahil);
        mesaj = olcum.modeleDahil
            ? Metinler.modeldenCikarildi
            : Metinler.modeleKatildi;
      } else {
        await depo.gecerliYap(olcum.id);
        mesaj = Metinler.gecerliOlcumDegisti;
      }
    } catch (_) {
      mesaj = Metinler.islemYapilamadi;
    }
    if (!context.mounted) return;
    bilgiGoster(mesajci, context, mesaj);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tema = Theme.of(context);
    final ikincil = tema.textTheme.bodySmall?.copyWith(
      color: tema.colorScheme.onSurfaceVariant,
    );
    final o = olcum;
    final fark = o.hesapFarki;
    final yogunluk = o.yogunluk;
    final tarih = o.tarih;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: MergeSemantics(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RenkKutucugu.renk(labRengi(o.lab)),
                const SizedBox(width: Bosluk.b3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (o.gecerli)
                        Text(Metinler.cihazLabBaslik, style: ikincil),
                      Text(
                        fotoLabYaz(o.lab),
                        semanticsLabel: Metinler.labEtiketi(
                          labSayiYaz(o.lab.l),
                          labSayiYaz(o.lab.a),
                          labSayiYaz(o.lab.b),
                        ),
                        style: tema.textTheme.bodyLarge?.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      Text(
                        [
                          Metinler.kosulOzeti(o.kosullar),
                          if (o.reflektans != null) Metinler.dalgaBoyuVar,
                        ].join(' · '),
                        style: ikincil,
                      ),
                      if (yogunluk != null || tarih != null)
                        Text(
                          [
                            if (yogunluk != null)
                              '${fiyatYaz(yogunluk)} ${Metinler.yogunlukBirimi}',
                            if (tarih != null) takvimGunuYaz(tarih),
                          ].join(' · '),
                          style: ikincil,
                        ),
                      if (fark != null && fark > OlcumSinirlari.hesapFarkiEnCok)
                        Text(
                          Metinler.cihazHesapFarki(labSayiYaz(fark)),
                          style: ikincil,
                        ),
                      if (!o.modeleDahil)
                        Text(Metinler.modeleKatilmiyor, style: ikincil),
                      if (olcumKarsilastirmasi(o, gecerli) case final k?)
                        Text(k, style: ikincil),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (yonetici)
          PopupMenuButton<_Eylem>(
            tooltip: Metinler.olcumMenusu(fotoLabYaz(o.lab)),
            onSelected: (e) => _sec(context, ref, e),
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: _Eylem.duzenle,
                child: Text(Metinler.olcumuDuzenle),
              ),
              if (!o.gecerli)
                const PopupMenuItem(
                  value: _Eylem.gecerliYap,
                  child: Text(Metinler.gecerliYap),
                ),
              // Model yalnız geçerli ölçümü kullanır.
              if (o.gecerli)
                PopupMenuItem(
                  value: _Eylem.modeleKat,
                  child: Text(o.modeleDahil
                      ? Metinler.modeleKatma
                      : Metinler.modeleKat),
                ),
              const PopupMenuItem(
                value: _Eylem.arsivle,
                child: Text(Metinler.olcumArsivle),
              ),
            ],
          ),
      ],
    );
  }
}
