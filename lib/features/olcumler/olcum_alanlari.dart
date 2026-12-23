import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/veri/girdi_sinirlari.dart';
import 'package:renk_recetesi/core/widgets/renk_kutucugu.dart';
import 'package:renk_recetesi/core/widgets/sayacsiz.dart';
import 'package:renk_recetesi/features/aktarim/aktarim_bilesenleri.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_saglayicilari.dart';
import 'package:renk_recetesi/features/olcumler/olcum_formu.dart';
import 'package:renk_recetesi/features/olcumler/veri/olcum.dart';
import 'package:renk_recetesi/features/renk_bul/veri/renk_bul.dart';

final _labKarakterleri =
    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,\-−+ ]'));

/// Cihaz ölçümü alanları (TASARIM 17.1): L*, a*, b* yan yana; isteğe bağlı
/// dalga boyu kutusu; koşullar tek satırda kapalı. Köpüren bazda
/// ([yogunlukOnemli]) yoğunluk öne çıkar.
class OlcumAlanlari extends StatelessWidget {
  const OlcumAlanlari({
    super.key,
    required this.form,
    required this.yogunlukOnemli,
    this.etkin = true,
    this.kalinlikSor = false,
    this.yalnizRenk = false,
  });

  final OlcumFormu form;
  final bool yogunlukOnemli;
  final bool etkin;

  /// Reçete formunda kalınlık reçeteninkinden gelir, ayrıca sorulmaz.
  final bool kalinlikSor;

  /// Formülasyon hedefi: yoğunluk, tarih ve numune bilgisi sorulmaz.
  final bool yalnizRenk;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: form,
        builder: (context, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _labAlanlari(context),
            if (yogunlukOnemli) ...[
              const SizedBox(height: Bosluk.b4),
              _yogunluk(oneCikan: true),
            ],
            const SizedBox(height: Bosluk.b2),
            if (form.dalgaBoyuAcik)
              ..._dalgaBoyu(context)
            else
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: etkin ? form.dalgaBoyunuAc : null,
                  icon: const Icon(Icons.show_chart),
                  label: const Text(Metinler.dalgaBoyuEkle),
                ),
              ),
            _KosulSatiri(form: form, etkin: etkin),
            if (form.kosulFarkli && !form.bos) ...[
              const SizedBox(height: Bosluk.b2),
              const UyariKarti(govde: Metinler.kosulFarkliUyari),
            ],
            if (form.ayrintiAcik) ...[
              const SizedBox(height: Bosluk.b2),
              KosulAlanlari(form: form, etkin: etkin),
              const SizedBox(height: Bosluk.b4),
              if (!yogunlukOnemli && !yalnizRenk) ...[
                _yogunluk(oneCikan: false),
                const SizedBox(height: Bosluk.b4),
              ],
              if (kalinlikSor) ...[
                _SayiAlani(
                  denetci: form.kalinlik,
                  odak: form.kalinlikOdak,
                  etiket: Metinler.numuneKalinligi,
                  birim: Metinler.mm,
                  hata: form.kalinlikHatasi,
                  etkin: etkin,
                ),
                const SizedBox(height: Bosluk.b4),
              ],
              if (!yalnizRenk) _TarihSatiri(form: form, etkin: etkin),
            ],
          ],
        ),
      );

  Widget _yogunluk({required bool oneCikan}) => _SayiAlani(
        denetci: form.yogunluk,
        odak: form.yogunlukOdak,
        etiket: Metinler.yogunluk,
        birim: Metinler.yogunlukBirimi,
        hata: form.yogunlukHatasi,
        yardim: oneCikan ? Metinler.yogunlukOnemliYardim : null,
        etkin: etkin,
      );

  Widget _labAlanlari(BuildContext context) {
    final hatalar = {
      for (final b in LabBileseni.values)
        if (form.labHatasi(b) case final h?) b: h,
    };
    final alanlar = [
      for (final (denetci, odak, bilesen) in [
        (form.l, form.lOdak, LabBileseni.l),
        (form.a, form.aOdak, LabBileseni.a),
        (form.b, form.bOdak, LabBileseni.b),
      ])
        TextField(
          key: ValueKey('olcum-${bilesen.name}'),
          controller: denetci,
          focusNode: odak,
          enabled: etkin,
          keyboardType: const TextInputType.numberWithOptions(
            decimal: true,
            signed: true,
          ),
          inputFormatters: [
            _labKarakterleri,
            LengthLimitingTextInputFormatter(24),
          ],
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: bilesen.ad,
            // Metin satırın altında tam genişlikte; dar alanda kesilir.
            error: hatalar.containsKey(bilesen)
                ? const SizedBox.shrink()
                : null,
          ),
        ),
    ];
    // Büyük yazıda üç alan yan yana sığmaz.
    final altAlta = MediaQuery.textScalerOf(context).scale(1) >= 1.5;
    final Widget satir;
    if (altAlta) {
      satir = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, alan) in alanlar.indexed) ...[
            if (i > 0) const SizedBox(height: Bosluk.b3),
            alan,
          ],
        ],
      );
    } else {
      satir = Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (i, alan) in alanlar.indexed) ...[
            if (i > 0) const SizedBox(width: Bosluk.b2),
            Expanded(child: alan),
          ],
        ],
      );
    }
    final tema = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        satir,
        for (final h in hatalar.values)
          Semantics(
            liveRegion: true,
            child: Text(
              h,
              style: tema.textTheme.bodySmall?.copyWith(
                color: tema.colorScheme.error,
              ),
            ),
          ),
      ],
    );
  }

  List<Widget> _dalgaBoyu(BuildContext context) {
    final tema = Theme.of(context);
    final cozum = form.cozum;
    final r = cozum?.reflektans;
    final hesaplanan = form.hesaplanan;
    final fark = form.hesapFarkiUyarisi;
    return [
      const SizedBox(height: Bosluk.b2),
      TextField(
        key: const ValueKey('olcum-dalga-boyu'),
        controller: form.dalgaBoyu,
        focusNode: form.dalgaBoyuOdak,
        enabled: etkin,
        minLines: 2,
        maxLines: 5,
        keyboardType: TextInputType.multiline,
        inputFormatters: [LengthLimitingTextInputFormatter(20000)],
        decoration: InputDecoration(
          labelText: Metinler.dalgaBoyuVerisi,
          helper: const Text(Metinler.dalgaBoyuYardim),
          errorText: form.dalgaBoyuHatasi,
          errorMaxLines: 5,
          alignLabelWithHint: true,
        ),
      ),
      if (form.birimSorulsun) ...[
        const SizedBox(height: Bosluk.b3),
        Semantics(
          container: true,
          label: Metinler.dalgaBoyuBirimi,
          child: SegmentedButton<bool>(
            emptySelectionAllowed: true,
            segments: const [
              ButtonSegment(value: true, label: Text(Metinler.birimYuzde)),
              ButtonSegment(value: false, label: Text(Metinler.birimOran)),
            ],
            selected: {if (form.yuzde case final y?) y},
            onSelectionChanged: etkin
                ? (s) => form.yuzde = s.isEmpty ? form.yuzde : s.first
                : null,
          ),
        ),
      ],
      if (form.aralikSorulsun) ...[
        const SizedBox(height: Bosluk.b3),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (denetci, etiket) in [
              (form.baslangicNm, Metinler.dalgaBoyuBaslangic),
              (form.adimNm, Metinler.dalgaBoyuAdim),
            ]) ...[
              if (denetci == form.adimNm) const SizedBox(width: Bosluk.b2),
              Expanded(
                child: TextField(
                  key: ValueKey(etiket),
                  controller: denetci,
                  enabled: etkin,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(4),
                  ],
                  decoration: InputDecoration(
                    labelText: etiket,
                    suffixText: Metinler.nm,
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
      if (r != null && hesaplanan != null) ...[
        const SizedBox(height: Bosluk.b3),
        DalgaBoyuGrafigi(r),
        const SizedBox(height: Bosluk.b2),
        Row(
          children: [
            RenkKutucugu.renk(labRengi(hesaplanan)),
            const SizedBox(width: Bosluk.b3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    Metinler.hesaplananLab(fotoLabYaz(hesaplanan)),
                    style: tema.textTheme.bodyLarge,
                  ),
                  Text(
                    Metinler.dalgaBoyuOkundu(
                      r.degerler.length,
                      r.baslangicNm,
                      r.bitisNm,
                      r.adimNm,
                      yuzde: cozum!.yuzdeydi,
                    ),
                    style: tema.textTheme.bodySmall?.copyWith(
                      color: tema.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
      if (fark != null) ...[
        const SizedBox(height: Bosluk.b2),
        UyariKarti(govde: Metinler.hesapFarkiUyari(labSayiYaz(fark))),
      ],
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: etkin ? form.dalgaBoyunuKaldir : null,
          child: const Text(Metinler.dalgaBoyuKaldir),
        ),
      ),
    ];
  }
}

/// Işık, gözlemci, SCI/SCE, tekrar, açıklık, cihaz adı, zemin. Ayarlar'daki
/// varsayılanlar ekranı da bunu kullanır.
class KosulAlanlari extends StatelessWidget {
  const KosulAlanlari({super.key, required this.form, this.etkin = true});

  final OlcumFormu form;
  final bool etkin;

  @override
  Widget build(BuildContext context) {
    final k = form.kosullar;
    Widget secim<T>(
      String etiket,
      T deger,
      List<T> degerler,
      String Function(T) ad,
      ValueChanged<T> secildi,
    ) =>
        DropdownButtonFormField<T>(
          key: ValueKey((etiket, deger)),
          initialValue: deger,
          isExpanded: true,
          decoration: InputDecoration(labelText: etiket),
          items: [
            for (final d in degerler)
              DropdownMenuItem(
                value: d,
                child: Text(ad(d), overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: etkin ? (d) => secildi(d as T) : null,
        );
    const ara = SizedBox(height: Bosluk.b4);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        secim(Metinler.isik, k.isik, Isik.values, (i) => i.ad,
            (i) => form.kosullar = k.copyWith(isik: i)),
        ara,
        secim(Metinler.gozlemci, k.gozlemci, const [10, 2], Metinler.derece,
            (g) => form.kosullar = k.copyWith(gozlemci: g)),
        ara,
        secim(Metinler.olcumModu, k.mod, OlcumModu.values,
            Metinler.olcumModuAdi, (m) => form.kosullar = k.copyWith(mod: m)),
        ara,
        TextField(
          controller: form.tekrar,
          focusNode: form.tekrarOdak,
          enabled: etkin,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(3),
          ],
          decoration: InputDecoration(
            labelText: Metinler.tekrarSayisi,
            helperText: Metinler.tekrarYardim,
            errorText: form.tekrarHatasi,
            errorMaxLines: 3,
          ),
        ),
        ara,
        _SayiAlani(
          denetci: form.aciklik,
          odak: form.aciklikOdak,
          etiket: Metinler.aciklik,
          birim: Metinler.mm,
          hata: form.aciklikHatasi,
          etkin: etkin,
        ),
        ara,
        TextField(
          controller: form.cihazAdi,
          enabled: etkin,
          maxLength: GirdiSinirlari.adEnCok,
          buildCounter: sayacGosterme,
          decoration: const InputDecoration(
            labelText: Metinler.cihazAdi,
            helperText: Metinler.istegeBagli,
          ),
        ),
        ara,
        secim<OlcumZemini?>(
          Metinler.zemin,
          form.zemin,
          const [null, ...OlcumZemini.values],
          (z) => z == null ? Metinler.belirtilmedi : Metinler.zeminAdi(z),
          (z) => form.zemin = z,
        ),
      ],
    );
  }
}

class _SayiAlani extends StatelessWidget {
  const _SayiAlani({
    required this.denetci,
    required this.etiket,
    required this.birim,
    required this.hata,
    required this.etkin,
    this.odak,
    this.yardim,
  });

  final TextEditingController denetci;
  final FocusNode? odak;
  final String etiket;
  final String birim;
  final String? hata;
  final String? yardim;
  final bool etkin;

  @override
  Widget build(BuildContext context) => TextField(
        controller: denetci,
        focusNode: odak,
        enabled: etkin,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [LengthLimitingTextInputFormatter(15)],
        decoration: InputDecoration(
          labelText: etiket,
          helper: Text(yardim ?? Metinler.istegeBagli),
          suffixText: birim,
          errorText: hata,
          errorMaxLines: 3,
        ),
      );
}

/// "D65 · 10° · SCI · 3 tekrar": dokununca ayrıntılar açılır.
class _KosulSatiri extends StatelessWidget {
  const _KosulSatiri({required this.form, required this.etkin});

  final OlcumFormu form;
  final bool etkin;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final tekrar = int.tryParse(form.tekrar.text) ?? form.kosullar.tekrar;
    return Semantics(
      container: true,
      expanded: form.ayrintiAcik,
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        minTileHeight: 56,
        enabled: etkin,
        title: const Text(Metinler.olcumKosullari),
        subtitle: Text(
          Metinler.kosulOzeti(form.kosullar.copyWith(tekrar: tekrar)),
          style: tema.textTheme.bodySmall?.copyWith(
            color: tema.colorScheme.onSurfaceVariant,
          ),
        ),
        trailing:
            Icon(form.ayrintiAcik ? Icons.expand_less : Icons.expand_more),
        onTap: () => form.ayrintiAcik = !form.ayrintiAcik,
      ),
    );
  }
}

class _TarihSatiri extends StatelessWidget {
  const _TarihSatiri({required this.form, required this.etkin});

  final OlcumFormu form;
  final bool etkin;

  Future<void> _sec(BuildContext context) async {
    final bugun = DateTime.now();
    final t = form.tarih;
    final secilen = await showDatePicker(
      context: context,
      initialDate: t == null ? bugun : DateTime(t.year, t.month, t.day),
      firstDate: DateTime(GirdiSinirlari.receteTarihiIlkYil),
      lastDate: DateTime(bugun.year + GirdiSinirlari.receteTarihiIleriYil),
    );
    if (secilen == null) return;
    form.tarih = DateTime.utc(secilen.year, secilen.month, secilen.day);
  }

  @override
  Widget build(BuildContext context) {
    final t = form.tarih;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      minTileHeight: 56,
      enabled: etkin,
      title: const Text(Metinler.olcumTarihi),
      subtitle: Text(t == null ? Metinler.belirtilmedi : takvimGunuYaz(t)),
      trailing: const Icon(Icons.calendar_today_outlined),
      onTap: () => _sec(context),
    );
  }
}

/// UTC gün → GG.AA.YYYY.
String takvimGunuYaz(DateTime t) {
  String iki(int n) => n.toString().padLeft(2, '0');
  return '${iki(t.day)}.${iki(t.month)}.${t.year}';
}

/// Dalga boyu eğrisi: 0–%100 (daha parlaksa en büyük değere kadar), altta
/// ilk ve son dalga boyu. Yalnız göz denetimi içindir.
class DalgaBoyuGrafigi extends StatelessWidget {
  const DalgaBoyuGrafigi(this.veri, {super.key, this.yukseklik = 96});

  final Reflektans veri;
  final double yukseklik;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final stil = tema.textTheme.labelSmall?.copyWith(
      color: tema.colorScheme.onSurfaceVariant,
    );
    return Semantics(
      container: true,
      image: true,
      label: Metinler.dalgaBoyuGrafigi(veri.baslangicNm, veri.bitisNm),
      excludeSemantics: true,
      child: Column(
        children: [
          SizedBox(
            height: yukseklik,
            width: double.infinity,
            child: CustomPaint(
              painter: _EgriBoyacisi(
                veri,
                cizgi: tema.colorScheme.primary,
                izgara: tema.colorScheme.outlineVariant,
              ),
            ),
          ),
          const SizedBox(height: Bosluk.b1),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('${veri.baslangicNm} nm', style: stil),
              Text('${veri.bitisNm} nm', style: stil),
            ],
          ),
        ],
      ),
    );
  }
}

class _EgriBoyacisi extends CustomPainter {
  _EgriBoyacisi(this.veri, {required this.cizgi, required this.izgara});

  final Reflektans veri;
  final Color cizgi;
  final Color izgara;

  @override
  void paint(Canvas canvas, Size boyut) {
    final kalem = Paint()
      ..color = izgara
      ..strokeWidth = 1;
    for (final oran in const [0.0, 0.5, 1.0]) {
      final y = boyut.height * oran;
      canvas.drawLine(Offset(0, y), Offset(boyut.width, y), kalem);
    }
    final d = veri.degerler;
    final ust = d.fold(1.0, (t, v) => v > t ? v : t);
    final yol = Path();
    for (final (i, v) in d.indexed) {
      final x = boyut.width * i / (d.length - 1);
      final y = boyut.height * (1 - v / ust);
      i == 0 ? yol.moveTo(x, y) : yol.lineTo(x, y);
    }
    canvas.drawPath(
      yol,
      Paint()
        ..color = cizgi
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_EgriBoyacisi o) =>
      o.veri != veri || o.cizgi != cizgi || o.izgara != izgara;
}
