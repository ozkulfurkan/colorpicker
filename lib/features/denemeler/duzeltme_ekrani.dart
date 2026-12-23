import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/tek_gezinme.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/widgets/bos_durum.dart';
import 'package:renk_recetesi/core/widgets/ekran_basligi.dart';
import 'package:renk_recetesi/core/widgets/geri_butonu.dart';
import 'package:renk_recetesi/core/widgets/hata_durumu.dart';
import 'package:renk_recetesi/core/widgets/icerik_alani.dart';
import 'package:renk_recetesi/core/widgets/kaydet_cubugu.dart';
import 'package:renk_recetesi/core/widgets/yukleniyor.dart';
import 'package:renk_recetesi/features/denemeler/veri/deneme_hesaplari.dart';
import 'package:renk_recetesi/features/formulasyon/formul_parcalari.dart';
import 'package:renk_recetesi/features/formulasyon/formulasyon_saglayicilari.dart';
import 'package:renk_recetesi/features/formulasyon/veri/baz_modeli.dart';
import 'package:renk_recetesi/features/formulasyon/veri/recete_ara.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_saglayicilari.dart';
import 'package:renk_recetesi/features/oturum/oturum_saglayicilari.dart';
import 'package:renk_recetesi/features/receteler/recete_saglayicilari.dart';
import 'package:renk_recetesi/features/receteler/veri/miktar_hesaplari.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';

typedef _Hesap = ({
  ReceteDetayi deneme,
  int sonrakiNo,
  BazModeli model,
  DuzeltmeSonucu sonuc,
});

/// Tutmayan denemeyi düzelt (TASARIM 19.2): aynı şarja eklenecek gramlar ya
/// da düzeltilmiş tam reçete. Açılışta bir kez hesaplanır.
class DuzeltmeEkrani extends ConsumerStatefulWidget {
  const DuzeltmeEkrani({
    super.key,
    required this.receteId,
    required this.konum,
  });

  final String receteId;
  final ReceteKonumu konum;

  @override
  ConsumerState<DuzeltmeEkrani> createState() => _DuzeltmeEkraniState();
}

class _DuzeltmeEkraniState extends ConsumerState<DuzeltmeEkrani> {
  _Hesap? _hesap;
  Object? _hata;
  bool _bulunamadi = false;
  bool _hesaplaniyor = false;
  bool _yeniSarj = false;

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
    // Hesap sürerken autoDispose sağlayıcılar kapanmasın.
    final aboneler = <ProviderSubscription<Object?>>[
      ref.listenManual(etkinRecetelerProvider, (_, __) {}),
      ref.listenManual(arsivRecetelerProvider, (_, __) {}),
    ];
    try {
      final deneme = await ref.read(receteProvider(widget.receteId).future);
      if (!mounted) return;
      final hedef = deneme?.hedef;
      if (deneme == null || hedef == null) {
        setState(() => _bulunamadi = true);
        return;
      }
      final modelSaglayici = bazModeliProvider(deneme.recete.bazMalzemeId);
      aboneler.add(ref.listenManual(modelSaglayici, (_, __) {}));
      final model = await ref.read(modelSaglayici.future);
      final sonuc = await denemeyiDuzelt(
        model: model,
        hedef: hedef.renk,
        deneme: deneme,
      );
      if (!mounted) return;
      final hepsi = hedefinDenemeleri([
        ...await ref.read(etkinRecetelerProvider.future),
        ...await ref.read(arsivRecetelerProvider.future),
      ], hedef.id);
      if (!mounted) return;
      setState(() {
        _yeniSarj = sonuc.ekleme == null;
        _hesap = (
          deneme: deneme,
          sonrakiNo: ((hepsi.lastOrNull ?? deneme).recete.denemeNo ?? 1) + 1,
          model: model,
          sonuc: sonuc,
        );
      });
    } catch (hata) {
      if (mounted) setState(() => _hata = hata);
    } finally {
      for (final a in aboneler) {
        a.close();
      }
      _hesaplaniyor = false;
    }
  }

  void _tekrarDene() {
    ref
      ..invalidate(receteProvider(widget.receteId))
      ..invalidate(etkinRecetelerProvider)
      ..invalidate(arsivRecetelerProvider);
    _hesapla();
  }

  void _kaydet(_Hesap h) {
    final ekleme = _yeniSarj ? null : h.sonuc.ekleme;
    final secenek = ekleme?.sonuc ?? h.sonuc.yeniSarj!;
    final r = h.deneme.recete;
    final bugun = DateTime.now();
    String iki(int n) => '$n'.padLeft(2, '0');
    ref.read(denemeFormuProvider.notifier).koy(DenemeFormu(
          hedef: h.deneme.hedef!,
          kod: sonrakiDenemeKodu(r, h.sonrakiNo),
          renkAdi: r.renkAdi,
          renkAilesi: r.renkAilesi,
          musteri: r.musteri,
          bazMalzemeId: r.bazMalzemeId,
          partiKg: _binde(r.partiMiktariKg! + (ekleme?.ekBazKg ?? 0)),
          gramlar: [
            for (final k in secenek.kalemler) (k.pigment.id, _binde(k.gram)),
          ],
          ustYol: widget.konum.duzeltme(widget.receteId),
          bilgi: ekleme == null
              ? Metinler.denemeFormYeniSarj
              : Metinler.denemeFormEkleme,
          notlar: Metinler.duzeltmeNotu(
            kod: r.kod,
            tarih: '${iki(bugun.day)}.${iki(bugun.month)}.${bugun.year}',
            istenen: fotoLabYaz(h.deneme.hedef!.renk.lab),
            islem: ekleme == null
                ? Metinler.islemYeniSarj
                : Metinler.islemEkleme([
                    if (ekleme.ekBazKg > 0)
                      '${Metinler.hamBaz} ${kgYaz(ekleme.ekBazKg)} kg',
                    for (final k in ekleme.eklenecekler)
                      '${k.pigment.kod} ${miktarYaz(k.gram, MiktarBirimi.g)}',
                  ].join(', ')),
          ),
        ));
    TekGezinme.push<Object?>(context, Yollar.yeniDeneme);
  }

  /// Şarjda bulunan ama artık arşivde olan pigmentler: form bunları kabul
  /// etmez, onlarsız kayıt da yanlış olur.
  static List<String> _arsivliler(_Hesap h) => [
        for (final k in h.deneme.kalemler)
          if (k.pigment.arsivlendi && k.oranPhr > 0) k.pigment.kod,
      ];

  /// Toplamalarda oluşan kayan nokta artığını siler.
  static double _binde(double x) => (x * 1000).round() / 1000;

  @override
  Widget build(BuildContext context) {
    final h = _hesap;
    final Widget govde;
    if (_bulunamadi) {
      govde = const BosDurum(
        ikon: Icons.search_off,
        baslik: Metinler.receteBulunamadiBaslik,
        aciklama: Metinler.receteBulunamadiAciklama,
      );
    } else if (h != null) {
      govde = ListView(
        padding: const EdgeInsets.all(Bosluk.b4),
        children: _icerik(context, h),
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
    final kaydedilir = h != null &&
        ref.watch(yoneticiMiProvider) &&
        (_yeniSarj
            ? h.sonuc.yeniSarj != null
            : h.sonuc.ekleme != null &&
                _arsivliler(h).isEmpty &&
                (h.sonuc.ekleme!.ekBazKg > 0 ||
                    h.sonuc.ekleme!.eklenecekler.isNotEmpty));
    return Scaffold(
      appBar: AppBar(
        leading:
            UstSayfaGeriButonu(ustYol: widget.konum.detay(widget.receteId)),
        title: const EkranBasligi(Metinler.duzeltmeBaslik),
        titleSpacing: IcerikAlani.baslikBoslugu(context),
      ),
      body: IcerikAlani(child: govde),
      bottomNavigationBar: kaydedilir
          ? KaydetCubugu(
              kaydediliyor: false,
              metin: Metinler.sonrakiDenemeKaydet(h.sonrakiNo),
              onPressed: () => _kaydet(h),
            )
          : null,
    );
  }

  List<Widget> _icerik(BuildContext context, _Hesap h) {
    final tema = Theme.of(context);
    final engel = h.sonuc.engel;
    if (engel != null) {
      return [
        Text(
          switch (engel) {
            DuzeltmeEngeli.eksikBilgi => h.deneme.gecerliOlcum == null
                ? Metinler.duzeltmeEksikBilgi
                : Metinler.duzeltmePartiYok,
            DuzeltmeEngeli.kosul => Metinler.kosulUyusmuyor,
            DuzeltmeEngeli.pigment => Metinler.duzeltmePigment,
            DuzeltmeEngeli.modelYetersiz =>
              h.model.eksik == ModelEksigi.hataBuyuk
                  ? Metinler.hataBuyukAciklama
                  : Metinler.azReceteAciklama(h.model.dogrulama?.sayi ?? 0,
                      FormulasyonAyarlari.numuneEnAz),
          },
          style: tema.textTheme.bodyLarge,
        ),
      ];
    }
    final ekleme = h.sonuc.ekleme, yeni = h.sonuc.yeniSarj;
    return [
      Text(
        '${Metinler.denemeNo(h.deneme.recete.denemeNo ?? 1)} · '
        '${h.deneme.recete.kod} · '
        '${kgYaz(h.deneme.recete.partiMiktariKg!)} ${Metinler.kg}',
        style: tema.textTheme.bodyLarge?.copyWith(
          color: tema.colorScheme.onSurfaceVariant,
        ),
      ),
      const SizedBox(height: Bosluk.b3),
      SegmentedButton<bool>(
        segments: const [
          ButtonSegment(value: false, label: Text(Metinler.ayniSarjaEkle)),
          ButtonSegment(value: true, label: Text(Metinler.yeniSarj)),
        ],
        selected: {_yeniSarj},
        showSelectedIcon: false,
        // Büyük yazıda iki üç satıra inen metin yuvarlak köşede kesilmesin.
        style: SegmentedButton.styleFrom(
          padding: const EdgeInsets.all(Bosluk.b2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Kose.kMd),
          ),
        ),
        onSelectionChanged: (v) => setState(() => _yeniSarj = v.single),
      ),
      const SizedBox(height: Bosluk.b4),
      if (_yeniSarj)
        if (yeni == null)
          Text(Metinler.yeniSarjYok, style: tema.textTheme.bodyLarge)
        else ...[
          ..._renkler(yeni),
          _baslik(Metinler.tartilacaklar),
          for (final k in yeni.kalemler) ...[
            FormulKalemSatiri(kalem: k),
            const Divider(height: 1),
          ],
        ]
      else if (_arsivliler(h).isNotEmpty)
        Text(Metinler.eklemeArsivli(_arsivliler(h).join(', ')),
            style: tema.textTheme.bodyLarge)
      else if (ekleme == null)
        Text(Metinler.eklemeTutmuyor, style: tema.textTheme.bodyLarge)
      else ...[
        ..._renkler(ekleme.sonuc),
        _baslik(Metinler.eklenecekler),
        if (ekleme.ekBazKg > 0) ...[
          TartimSatiri(
            ad: Metinler.hamBaz,
            miktar: '${kgYaz(ekleme.ekBazKg)} ${Metinler.kg}',
            notlar: const [Metinler.hamBazNedeni],
          ),
          const Divider(height: 1),
        ],
        for (final k in ekleme.eklenecekler) ...[
          TartimSatiri(
            ad: '${k.pigment.kod} · ${k.pigment.ad}',
            miktar: miktarYaz(k.gram, MiktarBirimi.g),
          ),
          const Divider(height: 1),
        ],
        if (ekleme.eklenecekler.isEmpty && ekleme.ekBazKg == 0)
          Text(Metinler.eklemeGerekmiyor, style: tema.textTheme.bodyLarge),
        if (ekleme.ekBazKg > 0) ...[
          const SizedBox(height: Bosluk.b2),
          Text(Metinler.eklemeSonrasi(
              kgYaz(_binde(h.deneme.recete.partiMiktariKg! + ekleme.ekBazKg)))),
        ],
      ],
    ];
  }

  Widget _baslik(String metin) => Padding(
        padding: const EdgeInsets.only(top: Bosluk.b6),
        child: Semantics(
          header: true,
          child: Text(metin, style: Theme.of(context).textTheme.titleMedium),
        ),
      );

  List<Widget> _renkler(FormulSecenegi s) => [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: RenkSutunu(lab: s.istenenLab, ad: Metinler.istenen),
            ),
            const SizedBox(width: Bosluk.b3),
            Expanded(
              child: RenkSutunu(lab: s.tahminiLab, ad: Metinler.tahmini),
            ),
          ],
        ),
        const SizedBox(height: Bosluk.b3),
        FormulBeklentisi(s),
        Text(
          Metinler.duzeltmeAciklama,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
      ];
}
