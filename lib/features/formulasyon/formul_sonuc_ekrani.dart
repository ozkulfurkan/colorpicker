import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/core/router/tek_gezinme.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/widgets/ekran_basligi.dart';
import 'package:renk_recetesi/core/widgets/geri_butonu.dart';
import 'package:renk_recetesi/core/widgets/hata_durumu.dart';
import 'package:renk_recetesi/core/widgets/icerik_alani.dart';
import 'package:renk_recetesi/core/widgets/kaydet_cubugu.dart';
import 'package:renk_recetesi/core/widgets/renk_kutucugu.dart';
import 'package:renk_recetesi/core/widgets/yukleniyor.dart';
import 'package:renk_recetesi/features/formulasyon/formulasyon_saglayicilari.dart';
import 'package:renk_recetesi/features/formulasyon/olculen_recete_satiri.dart';
import 'package:renk_recetesi/features/formulasyon/veri/baz_modeli.dart';
import 'package:renk_recetesi/features/formulasyon/veri/recete_ara.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_saglayicilari.dart';
import 'package:renk_recetesi/features/olcumler/olcum_saglayicilari.dart';
import 'package:renk_recetesi/features/oneri/recete_onerisi_ekrani.dart'
    show UyariKarti;
import 'package:renk_recetesi/features/oturum/oturum_saglayicilari.dart';
import 'package:renk_recetesi/features/pigmentler/sayi_bicimi.dart';
import 'package:renk_recetesi/features/receteler/recete_saglayicilari.dart';
import 'package:renk_recetesi/features/receteler/veri/miktar_hesaplari.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';
import 'package:renk_recetesi/features/renk_bul/sonuc_satiri.dart';

const List<FontFeature> _tabular = [FontFeature.tabularFigures()];

typedef _Sonuc = ({
  BazModeli model,
  List<FormulSecenegi> secenekler,
  List<({ReceteDetayi detay, double deltaE})> yakinlar,
});

/// "Renk formüle et" sonucu (docs/TASARIM.md 18.2): istenen ve tahmini renk,
/// en çok üç seçenek, tartılacak gramlar ve dürüst beklenti. Açılışta bir
/// kez hesaplanır; ekran açıkken sayılar değişmez.
class FormulSonucEkrani extends ConsumerStatefulWidget {
  const FormulSonucEkrani({super.key});

  @override
  ConsumerState<FormulSonucEkrani> createState() => _FormulSonucEkraniState();
}

class _FormulSonucEkraniState extends ConsumerState<FormulSonucEkrani> {
  late final FormulIstegi _istek = ref.read(formulIstegiProvider)!;
  _Sonuc? _sonuc;
  Object? _hata;
  bool _hesaplaniyor = false;
  int _secili = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _hesapla());
  }

  Future<void> _hesapla() async {
    if (_hesaplaniyor || !mounted) return;
    setState(() {
      _hesaplaniyor = true;
      _hata = null;
    });
    // Hesap sürerken sağlayıcı (autoDispose) kapanmasın.
    final model = bazModeliProvider(_istek.baz.id);
    final abone = ref.listenManual(model, (_, __) {});
    final receteler = ref.listenManual(etkinRecetelerProvider, (_, __) {});
    try {
      final m = await ref.read(model.future);
      if (!mounted) return;
      final secenekler = await receteAra(
        model: m,
        hedef: _istek.hedef.renk,
        sarjKg: _istek.sarjKg,
      );
      if (!mounted) return;
      final hepsi = await ref.read(etkinRecetelerProvider.future);
      if (!mounted) return;
      final yakinlar = enYakinOlculenler(
        hepsi.where((r) => r.recete.bazMalzemeId == _istek.baz.id),
        _istek.hedef.renk,
      );
      setState(() => _sonuc =
          (model: m, secenekler: secenekler, yakinlar: yakinlar));
    } catch (hata) {
      if (mounted) setState(() => _hata = hata);
    } finally {
      abone.close();
      receteler.close();
      _hesaplaniyor = false;
    }
  }

  void _tekrarDene() {
    ref
      ..invalidate(etkinRecetelerProvider)
      ..invalidate(olcumVarsayilaniProvider)
      ..invalidate(bazModeliProvider(_istek.baz.id));
    _hesapla();
  }

  void _kaydet(FormulSecenegi s) {
    final h = _istek.hedef;
    final bugun = DateTime.now();
    String iki(int n) => '$n'.padLeft(2, '0');
    ref.read(denemeFormuProvider.notifier).koy(DenemeFormu(
          hedef: h,
          bazMalzemeId: _istek.baz.id,
          partiKg: _istek.sarjKg,
          gramlar: [for (final k in s.kalemler) (k.pigment.id, k.gram)],
          hedefFotografi: _istek.hedefFotografi,
          ustYol: Yollar.formulSonuc,
          notlar: Metinler.formulNotu(
            tarih: '${iki(bugun.day)}.${iki(bugun.month)}.${bugun.year}',
            hedef: fotoLabYaz(h.renk.lab),
            deltaE: deltaESayisi(s.tahminiDeltaE),
            ortanca: deltaESayisi(s.beklenen.ortanca),
            enCok: deltaESayisi(s.beklenen.yuzde90),
          ),
        ));
    TekGezinme.push<Object?>(context, Yollar.formulKaydet);
  }

  @override
  Widget build(BuildContext context) {
    final sonuc = _sonuc;
    final secenek = sonuc == null || sonuc.secenekler.isEmpty
        ? null
        : sonuc.secenekler[_secili];
    final Widget govde;
    if (sonuc != null) {
      govde = ListView(
        padding: const EdgeInsets.symmetric(vertical: Bosluk.b4),
        children: secenek == null
            ? _yetersiz(context, sonuc)
            : _oneri(context, sonuc, secenek),
      );
    } else if (_hata != null) {
      govde = HataDurumu(
        hata: _hata,
        aciklama: Metinler.formulHesaplanamadi,
        tekrarDene: _tekrarDene,
      );
    } else {
      govde = const Yukleniyor(metin: Metinler.modelOgreniyor);
    }
    return Scaffold(
      appBar: AppBar(
        leading: const UstSayfaGeriButonu(ustYol: Yollar.formul),
        title: const EkranBasligi(Metinler.receteOnerisi),
        titleSpacing: IcerikAlani.baslikBoslugu(context),
      ),
      body: IcerikAlani(child: govde),
      // İzleyici öneriyi görür ama kaydedemez (TASARIM 15.3).
      bottomNavigationBar: secenek != null && ref.watch(yoneticiMiProvider)
          ? KaydetCubugu(
              kaydediliyor: false,
              metin: Metinler.denemeOlarakKaydet,
              onPressed: () => _kaydet(secenek),
            )
          : null,
    );
  }

  static Widget _kenarli(Widget w) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: Bosluk.b4),
        child: w,
      );

  Widget _baslik(String metin) => _kenarli(Semantics(
        header: true,
        child: Text(metin, style: Theme.of(context).textTheme.titleMedium),
      ));

  Widget _modelDurumu() => _kenarli(Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: () => TekGezinme.push<Object?>(
              context, Yollar.modelDurumuBaz(_istek.baz.id)),
          child: const Text(Metinler.modelDurumu),
        ),
      ));

  List<Widget> _receteler(
    List<({ReceteDetayi detay, double deltaE})> liste,
  ) =>
      [
        for (final r in liste)
          OlculenReceteSatiri(
            key: ValueKey(r.detay.recete.id),
            detay: r.detay,
            deltaE: r.deltaE,
            onTap: () => TekGezinme.push<Object?>(
                context, ReceteKonumu.formul.detay(r.detay.recete.id)),
          ),
      ];

  List<Widget> _yetersiz(BuildContext context, _Sonuc s) {
    final tema = Theme.of(context);
    final model = s.model;
    final aciklama = switch (model.eksik) {
      ModelEksigi.azRecete => Metinler.azReceteAciklama(
          model.dogrulama?.sayi ?? 0, FormulasyonAyarlari.numuneEnAz),
      ModelEksigi.hataBuyuk => Metinler.hataBuyukAciklama,
      null when _istek.hedef.renk.kosullar.mod != model.kosullar.mod =>
        Metinler.kosulUyusmuyor,
      null when model.pigmentler.every((p) => !p.stokta || p.arsivlendi) =>
        Metinler.pigmentYokAciklama,
      null => Metinler.uzakRenkVerisiYok,
    };
    return [
      _baslik(Metinler.yeterliVeriYok),
      const SizedBox(height: Bosluk.b2),
      _kenarli(Text(aciklama, style: tema.textTheme.bodyLarge)),
      _modelDurumu(),
      if (s.yakinlar.isNotEmpty) ...[
        const SizedBox(height: Bosluk.b4),
        _baslik(Metinler.enYakinOlculenler),
        ..._receteler(s.yakinlar),
      ],
    ];
  }

  List<Widget> _oneri(BuildContext context, _Sonuc sonuc, FormulSecenegi s) {
    final tema = Theme.of(context);
    final ikincil = tema.textTheme.bodySmall?.copyWith(
      color: tema.colorScheme.onSurfaceVariant,
    );
    final maliyet = s.maliyet;
    return [
      _kenarli(Text(
        Metinler.formulBaslik(_istek.baz.ad, kgYaz(_istek.sarjKg)),
        style: tema.textTheme.bodyLarge?.copyWith(
          color: tema.colorScheme.onSurfaceVariant,
        ),
      )),
      const SizedBox(height: Bosluk.b3),
      if (sonuc.secenekler.length > 1) ...[
        _kenarli(SegmentedButton<int>(
          segments: [
            for (var i = 0; i < sonuc.secenekler.length; i++)
              ButtonSegment(
                value: i,
                label: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(Metinler.secenekNo(i + 1), maxLines: 1),
                ),
              ),
          ],
          selected: {_secili},
          showSelectedIcon: false,
          onSelectionChanged: (v) => setState(() => _secili = v.single),
        )),
        const SizedBox(height: Bosluk.b4),
      ],
      _kenarli(Row(
        children: [
          for (final (i, (lab, ad)) in [
            (s.istenenLab, Metinler.istenen),
            (s.tahminiLab, Metinler.tahmini),
          ].indexed) ...[
            if (i > 0) const SizedBox(width: Bosluk.b3),
            Expanded(child: _RenkSutunu(lab: lab, ad: ad)),
          ],
        ],
      )),
      const SizedBox(height: Bosluk.b3),
      _kenarli(Text(
        Metinler.tahminiFarkKisa(deltaESayisi(s.tahminiDeltaE)),
        semanticsLabel:
            Metinler.tahminiFarkEtiketi(deltaESayisi(s.tahminiDeltaE)),
        style: tema.textTheme.titleMedium?.copyWith(fontFeatures: _tabular),
      )),
      _kenarli(Text(
        Metinler.beklenenHata(
          deltaESayisi(s.beklenen.ortanca),
          deltaESayisi(s.beklenen.yuzde90),
        ),
        style: tema.textTheme.bodyLarge,
      )),
      _kenarli(Text(Metinler.beklenenHataAciklama, style: ikincil)),
      if (s.tahminiDeltaE > FormulasyonAyarlari.hedefDeltaE) ...[
        const SizedBox(height: Bosluk.b3),
        _kenarli(const UyariKarti(
          ikon: Icons.info_outline,
          baslik: Metinler.uzakRenkBaslik,
          govde: Metinler.uzakRenkGovde,
        )),
      ],
      if (sonuc.model.dusukHassasiyet) ...[
        const SizedBox(height: Bosluk.b3),
        _kenarli(const UyariKarti(
          ikon: Icons.info_outline,
          baslik: Metinler.dusukHassasiyetBaslik,
          govde: Metinler.dusukHassasiyetGovde,
        )),
      ],
      const SizedBox(height: Bosluk.b6),
      _baslik(Metinler.tartilacaklar),
      const SizedBox(height: Bosluk.b1),
      for (final k in s.kalemler) ...[
        _kenarli(_KalemSatiri(kalem: k)),
        _kenarli(const Divider(height: 1)),
      ],
      const SizedBox(height: Bosluk.b2),
      _kenarli(Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: Bosluk.b3,
        children: [
          Text(Metinler.toplamPigment(s.kalemler.length),
              style: tema.textTheme.titleSmall),
          Text(miktarYaz(s.toplamGram, MiktarBirimi.g),
              style:
                  tema.textTheme.titleSmall?.copyWith(fontFeatures: _tabular)),
        ],
      )),
      const SizedBox(height: Bosluk.b2),
      _kenarli(Text(maliyet == null
          ? Metinler.maliyetBilinmiyor
          : Metinler.pigmentMaliyeti(fiyatYaz((maliyet * 100).round() / 100)))),
      if (s.isiklar.isNotEmpty) ...[
        const SizedBox(height: Bosluk.b6),
        _baslik(Metinler.baskaIsikta),
        for (final i in s.isiklar)
          _kenarli(Text(
            Metinler.isikFarki(i.isik, deltaESayisi(i.deltaE)),
            style: tema.textTheme.bodyLarge?.copyWith(fontFeatures: _tabular),
          )),
      ],
      const SizedBox(height: Bosluk.b6),
      _baslik(Metinler.dayandigiReceteler),
      ..._receteler(s.dayanaklar),
      _modelDurumu(),
    ];
  }
}

class _RenkSutunu extends StatelessWidget {
  const _RenkSutunu({required this.lab, required this.ad});

  final Lab lab;
  final String ad;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Semantics(
      container: true,
      label: '$ad. ${Metinler.labEtiketi(
        labSayiYaz(lab.l),
        labSayiYaz(lab.a),
        labSayiYaz(lab.b),
      )}',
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
          const SizedBox(height: Bosluk.b2),
          Text(ad, style: tema.textTheme.titleSmall),
          Text(
            fotoLabYaz(lab),
            style: tema.textTheme.bodySmall?.copyWith(
              color: tema.colorScheme.onSurfaceVariant,
              fontFeatures: _tabular,
            ),
          ),
        ],
      ),
    );
  }
}

/// Pigment ve tartılacak gram; varsa uyarıları.
class _KalemSatiri extends StatelessWidget {
  const _KalemSatiri({required this.kalem});

  final FormulKalemi kalem;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final uyari = tema.textTheme.bodySmall?.copyWith(
      color: tema.colorScheme.onSurfaceVariant,
    );
    return MergeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Bosluk.b2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Sığmazsa gram alt satıra iner (dar ekran, büyük yazı).
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: Bosluk.b3,
                children: [
                  Text('${kalem.pigment.kod} · ${kalem.pigment.ad}',
                      style: tema.textTheme.bodyLarge),
                  Text(
                    miktarYaz(kalem.gram, MiktarBirimi.g),
                    style: tema.textTheme.titleMedium?.copyWith(
                      fontFeatures: _tabular,
                    ),
                  ),
                ],
              ),
              if (kalem.aralikDisi)
                Text(
                  Metinler.aralikDisi(
                    _gram(kalem.aralik.enAz),
                    _gram(kalem.aralik.enCok),
                  ),
                  style: uyari,
                ),
              if (kalem.azVeri) Text(Metinler.pigmentVerisiAz, style: uyari),
            ],
          ),
        ),
      ),
    );
  }

  /// Aralık, bu şarjın gramı olarak (phr yazılmaz).
  String _gram(double phr) => miktarYaz(
      gramYuvarla(kalem.gram * phr / kalem.phr), MiktarBirimi.g);
}
