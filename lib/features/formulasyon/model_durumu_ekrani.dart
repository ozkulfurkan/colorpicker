import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/widgets/bilgi_cubugu.dart';
import 'package:renk_recetesi/core/widgets/ekran_basligi.dart';
import 'package:renk_recetesi/core/widgets/geri_butonu.dart';
import 'package:renk_recetesi/core/widgets/hata_durumu.dart';
import 'package:renk_recetesi/core/widgets/icerik_alani.dart';
import 'package:renk_recetesi/core/widgets/yukleniyor.dart';
import 'package:renk_recetesi/features/baz_malzemeler/baz_malzeme_saglayicilari.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme.dart';
import 'package:renk_recetesi/features/denemeler/veri/deneme_hesaplari.dart';
import 'package:renk_recetesi/features/formulasyon/formul_giris_ekrani.dart'
    show EtkinBazYok;
import 'package:renk_recetesi/features/formulasyon/formulasyon_saglayicilari.dart';
import 'package:renk_recetesi/features/formulasyon/veri/baz_modeli.dart';
import 'package:renk_recetesi/features/formulasyon/veri/model_kaydi.dart';
import 'package:renk_recetesi/features/olcumler/olcum_saglayicilari.dart';
import 'package:renk_recetesi/features/oneri/recete_onerisi_ekrani.dart'
    show UyariKarti;
import 'package:renk_recetesi/features/oturum/oturum_saglayicilari.dart';
import 'package:renk_recetesi/features/receteler/recete_saglayicilari.dart';
import 'package:renk_recetesi/features/renk_bul/sonuc_satiri.dart';

/// Model durumu (docs/TASARIM.md 18.3): baz başına dürüst doğrulama, eski
/// yöntemle karşılaştırma ve hangi pigmentten numune basılacağı.
class ModelDurumuEkrani extends ConsumerStatefulWidget {
  const ModelDurumuEkrani({super.key, this.bazId});

  final String? bazId;

  @override
  ConsumerState<ModelDurumuEkrani> createState() => _ModelDurumuEkraniState();
}

class _ModelDurumuEkraniState extends ConsumerState<ModelDurumuEkrani> {
  late String? _bazId = widget.bazId;

  /// Seçilmemişse en çok ölçülmüş reçetesi olan baz.
  String? _secili(List<BazMalzeme> bazlar) {
    if (bazlar.any((b) => b.id == _bazId)) return _bazId;
    final sayilar = <String, int>{};
    for (final r in ref.watch(etkinRecetelerProvider).value ?? const []) {
      if (r.gecerliOlcum == null) continue;
      final id = r.recete.bazMalzemeId as String;
      sayilar[id] = (sayilar[id] ?? 0) + 1;
    }
    BazMalzeme? enCok;
    for (final b in bazlar) {
      if (enCok == null || (sayilar[b.id] ?? 0) > (sayilar[enCok.id] ?? 0)) {
        enCok = b;
      }
    }
    return enCok?.id;
  }

  @override
  Widget build(BuildContext context) {
    final bazlar = ref.watch(tumBazMalzemelerProvider);
    final receteler = ref.watch(etkinRecetelerProvider);
    final etkin = [
      for (final b in bazlar.value ?? const <BazMalzeme>[])
        if (!b.arsivlendi) b,
    ];
    final secili = _secili(etkin);
    final AsyncValue<ModelSecimi>? model =
        secili == null ? null : ref.watch(modelSecimiProvider(secili));
    final hata = bazlar.error ?? receteler.error ?? model?.error;

    final Widget govde;
    if (bazlar.hasValue && etkin.isEmpty) {
      govde = const EtkinBazYok();
    } else if (!bazlar.hasValue || !receteler.hasValue || model == null) {
      govde = hata != null ? _hataDurumu(hata, secili) : const Yukleniyor();
    } else {
      govde = ListView(
        padding: const EdgeInsets.all(Bosluk.b4),
        children: [
          DropdownButtonFormField<String>(
            key: ValueKey(secili),
            initialValue: secili,
            isExpanded: true,
            decoration: const InputDecoration(labelText: Metinler.bazMalzeme),
            items: [
              for (final b in etkin)
                DropdownMenuItem(
                  value: b.id,
                  child: Text(b.ad, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (id) => setState(() => _bazId = id),
          ),
          const SizedBox(height: Bosluk.b4),
          ...switch (model) {
            AsyncValue(:final value?) => [
                ..._durum(context, value.model),
                ..._bekletilenler(context, secili!, value),
                ..._ilkDenemeler(context, secili),
              ],
            AsyncValue(hasError: true) => [
                _hataDurumu(model.error!, secili),
              ],
            _ => const [Yukleniyor(metin: Metinler.modelOgreniyor)],
          },
        ],
      );
    }
    return Scaffold(
      appBar: AppBar(
        leading: const UstSayfaGeriButonu(ustYol: Yollar.renkBul),
        title: const EkranBasligi(Metinler.modelDurumu),
        titleSpacing: IcerikAlani.baslikBoslugu(context),
      ),
      body: IcerikAlani(child: govde),
    );
  }

  Widget _hataDurumu(Object hata, String? bazId) => HataDurumu(
        hata: hata,
        tekrarDene: () {
          ref
            ..invalidate(tumBazMalzemelerProvider)
            ..invalidate(etkinRecetelerProvider)
            ..invalidate(olcumVarsayilaniProvider);
          if (bazId != null) ref.invalidate(modelSecimiProvider(bazId));
        },
      );

  List<Widget> _bekletilenler(
      BuildContext context, String bazId, ModelSecimi s) {
    if (s.bekletilen.isEmpty) return const [];
    return [
      const SizedBox(height: Bosluk.b6),
      UyariKarti(
        ikon: Icons.info_outline,
        baslik: Metinler.bekletilenOlcum(s.bekletilen.length),
        govde: s.bekletilen
            .map((r) => '${r.recete.kod} · ${r.recete.renkAdi}')
            .join('\n'),
      ),
      if (ref.watch(yoneticiMiProvider))
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () => _yineDeKat(bazId, s),
            child: const Text(Metinler.yineDeModeleKat),
          ),
        ),
    ];
  }

  Future<void> _yineDeKat(String bazId, ModelSecimi s) async {
    final mesajci = ScaffoldMessenger.maybeOf(context);
    final zamanlar =
        s.bekletilen.map((r) => r.gecerliOlcum!.guncellemeZamani).followedBy([
      for (final n in s.model.numuneler) n.detay.gecerliOlcum!.guncellemeZamani,
    ]);
    try {
      await ref.read(modelKaydiDeposuProvider).yaz(
            bazId,
            ModelKaydi(
              bilinen: zamanlar.reduce((x, y) => x.isAfter(y) ? x : y),
            ),
          );
    } catch (_) {
      if (!mounted) return;
      bilgiGoster(mesajci, context, Metinler.islemYapilamadi);
    }
  }

  /// İlk denemede tutma oranı, ay ay (en yeni 12 ay).
  List<Widget> _ilkDenemeler(BuildContext context, String bazId) {
    final tema = Theme.of(context);
    final aylar = ilkDenemeOzeti([
      ...?ref.watch(etkinRecetelerProvider).value,
      ...?ref.watch(arsivRecetelerProvider).value,
    ], bazId);
    return [
      const SizedBox(height: Bosluk.b6),
      Semantics(
        header: true,
        child:
            Text(Metinler.ilkDenemedeTutan, style: tema.textTheme.titleMedium),
      ),
      const SizedBox(height: Bosluk.b2),
      if (aylar.isEmpty)
        Text(Metinler.ilkDenemeYok, style: tema.textTheme.bodyLarge),
      for (final a in aylar.take(12))
        Padding(
          padding: const EdgeInsets.symmetric(vertical: Bosluk.b1),
          child: MergeSemantics(
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: Bosluk.b3,
              children: [
                Text(Metinler.ayAdi(a.yil, a.ay),
                    style: tema.textTheme.bodyLarge),
                Text(
                  Metinler.ilkDenemeOrani(
                      a.sayi, a.tutan, (a.tutan * 100 / a.sayi).round()),
                  style: tema.textTheme.titleMedium?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ),
    ];
  }

  List<Widget> _durum(BuildContext context, BazModeli m) {
    final tema = Theme.of(context);
    final ikincil = tema.textTheme.bodySmall?.copyWith(
      color: tema.colorScheme.onSurfaceVariant,
    );
    final d = m.dogrulama;
    final oneriler =
        m.zayifPigmentler.where((z) => z.pigment.stokta).take(5).toList();
    return [
      if (m.numuneler.isEmpty)
        Text(Metinler.modelVerisiYok, style: tema.textTheme.bodyLarge)
      else ...[
        Semantics(
          header: true,
          child: Text(Metinler.modelDurumuAciklama,
              style: tema.textTheme.titleMedium),
        ),
        const SizedBox(height: Bosluk.b1),
        Text(Metinler.modelNasilSinandi, style: ikincil),
        const SizedBox(height: Bosluk.b3),
        if (m.eksik != null) ...[
          UyariKarti(
            ikon: Icons.info_outline,
            baslik: Metinler.yeterliVeriYok,
            govde: m.eksik == ModelEksigi.azRecete
                ? Metinler.azReceteAciklama(
                    d?.sayi ?? 0, FormulasyonAyarlari.numuneEnAz)
                : Metinler.hataBuyukAciklama,
          ),
          const SizedBox(height: Bosluk.b3),
        ],
        if (d != null) ...[
          _Karsilastirma(yeni: d, eski: m.eskiYontem),
          const SizedBox(height: Bosluk.b2),
          Text(Metinler.sinananRecete(d.sayi)),
        ],
        if (m.sinanamayan > 0)
          Text(Metinler.sinanamayanRecete(m.sinanamayan), style: ikincil),
      ],
      if (m.farkliKosul > 0)
        Text(Metinler.farkliKosulRecete(m.farkliKosul), style: ikincil),
      if (m.dusukHassasiyet) ...[
        const SizedBox(height: Bosluk.b3),
        const UyariKarti(
          ikon: Icons.info_outline,
          baslik: Metinler.dusukHassasiyetBaslik,
          govde: Metinler.dusukHassasiyetGovde,
        ),
      ],
      if (oneriler.isNotEmpty) ...[
        const SizedBox(height: Bosluk.b6),
        Semantics(
          header: true,
          child: Text(Metinler.numuneOnerisi(oneriler.length),
              style: tema.textTheme.titleMedium),
        ),
        const SizedBox(height: Bosluk.b1),
        Text(Metinler.numuneOnerisiAciklama, style: ikincil),
        for (final z in oneriler)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('${z.pigment.kod} · ${z.pigment.ad}'),
            subtitle: Text(
              z.receteSayisi < FormulasyonAyarlari.pigmentYeterli
                  ? Metinler.azRecetedeKullanilmis(z.receteSayisi)
                  : z.birlikte == null
                      ? Metinler.miktariHepAyni
                      : Metinler.hepBirlikte(z.birlikte!.kod),
            ),
          ),
      ],
    ];
  }
}

/// Ortanca, %90 dilimi ve ΔE ≤ 2 oranı; eski yöntemle yan yana.
class _Karsilastirma extends StatelessWidget {
  const _Karsilastirma({required this.yeni, required this.eski});

  final DogrulamaOzeti yeni;
  final DogrulamaOzeti? eski;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final satirlar = <(String, String Function(DogrulamaOzeti))>[
      (Metinler.ortancaFark, (o) => Metinler.deltaE(deltaESayisi(o.ortanca))),
      (Metinler.onda9Fark, (o) => Metinler.deltaE(deltaESayisi(o.yuzde90))),
      (Metinler.tutanOran, (o) => Metinler.yuzde((o.tutanOran * 100).round())),
    ];
    final baslik = tema.textTheme.labelMedium?.copyWith(
      color: tema.colorScheme.onSurfaceVariant,
    );
    final deger = tema.textTheme.titleMedium?.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    Widget hucre(Widget w) => Padding(
          padding: const EdgeInsets.symmetric(
            vertical: Bosluk.b2,
            horizontal: Bosluk.b1,
          ),
          child: w,
        );
    // Büyük yazıda ya da dar ekranda sütunlar sığmaz: alt alta.
    if (MediaQuery.textScalerOf(context).scale(1) >= 1.5) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (ad, yaz) in satirlar) ...[
            Text(ad, style: baslik),
            Text('${Metinler.yeniYontem}: ${yaz(yeni)}', style: deger),
            if (eski case final e?) Text('${Metinler.eskiYontem}: ${yaz(e)}'),
            const SizedBox(height: Bosluk.b3),
          ],
        ],
      );
    }
    return Table(
      columnWidths: const {
        0: FlexColumnWidth(4),
        1: FlexColumnWidth(3),
        2: FlexColumnWidth(3),
      },
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      border: TableBorder(
        horizontalInside: BorderSide(color: tema.colorScheme.outlineVariant),
      ),
      children: [
        TableRow(children: [
          const SizedBox.shrink(),
          hucre(Text(Metinler.yeniYontem, style: baslik)),
          hucre(Text(eski == null ? '' : Metinler.eskiYontem, style: baslik)),
        ]),
        for (final (ad, yaz) in satirlar)
          TableRow(children: [
            hucre(Text(ad)),
            hucre(Text(yaz(yeni), style: deger)),
            hucre(Text(eski == null ? '' : yaz(eski!),
                style: tema.textTheme.bodyLarge)),
          ]),
      ],
    );
  }
}
