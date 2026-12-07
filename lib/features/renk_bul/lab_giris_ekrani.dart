import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/widgets/ekran_basligi.dart';
import 'package:renk_recetesi/core/widgets/geri_butonu.dart';
import 'package:renk_recetesi/core/widgets/icerik_alani.dart';
import 'package:renk_recetesi/core/widgets/kaydet_cubugu.dart';
import 'package:renk_recetesi/core/widgets/renk_kutucugu.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_saglayicilari.dart';
import 'package:renk_recetesi/features/renk_bul/renk_bul_saglayicilari.dart';
import 'package:renk_recetesi/features/renk_bul/veri/renk_bul.dart';

/// Yazılabilen karakterler: rakam, virgül, nokta, eksi ("-" ve "−"), artı
/// ve boşluk (kırpılır). Asıl denetim [labAlaniCoz]'dadır.
final _izinli = FilteringTextInputFormatter.allow(RegExp(r'[0-9.,\-−+ ]'));

/// L\*a\*b\* gir (docs/TASARIM.md 11.2): üç alan alt alta, önizleme ve
/// "Renk bul". Doğrulama ilk basışta, sonra yazdıkça. Girilen değer
/// kaydedilmez; yalnız bellekteki son aramaya yazılır ve sonuçlar açılır.
class LabGirisEkrani extends ConsumerStatefulWidget {
  const LabGirisEkrani({super.key});

  @override
  ConsumerState<LabGirisEkrani> createState() => _LabGirisEkraniState();
}

class _LabGirisEkraniState extends ConsumerState<LabGirisEkrani> {
  final _l = TextEditingController();
  final _a = TextEditingController();
  final _b = TextEditingController();
  final _lOdak = FocusNode(debugLabel: 'labL');
  final _aOdak = FocusNode(debugLabel: 'labA');
  final _bOdak = FocusNode(debugLabel: 'labB');

  /// "Renk bul"a en az bir kez basıldı: hatalar yazdıkça gösterilir.
  bool _denendi = false;

  @override
  void dispose() {
    for (final c in [_l, _a, _b]) {
      c.dispose();
    }
    for (final f in [_lOdak, _aOdak, _bOdak]) {
      f.dispose();
    }
    super.dispose();
  }

  LabGirisiSonucu get _cozum => labGirisiCoz(_l.text, _a.text, _b.text);

  void _renkBul() {
    final c = _cozum;
    final lab = c.lab;
    if (lab == null) {
      setState(() => _denendi = true);
      // Hatalı ilk alana odak.
      final odak = c.lHata != null
          ? _lOdak
          : c.aHata != null
              ? _aOdak
              : _bOdak;
      odak.requestFocus();
      return;
    }
    ref.read(sonAramaProvider.notifier).koy(RenkBulAramasi.elle(lab));
    // Form yığından çıkar; sonuçtan geri başlangıca döner (TASARIM 11.2).
    context.go(Yollar.renkBulSonuc);
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    final c = _cozum;
    final lab = c.lab;
    final ikincil = tema.textTheme.bodySmall?.copyWith(
      color: renkler.onSurfaceVariant,
    );

    Widget alan({
      required TextEditingController denetci,
      required FocusNode odak,
      required String etiket,
      required String yardim,
      required String? hata,
      required bool son,
      bool otomatikOdak = false,
    }) =>
        TextField(
          controller: denetci,
          focusNode: odak,
          autofocus: otomatikOdak,
          keyboardType: const TextInputType.numberWithOptions(
            decimal: true,
            signed: true,
          ),
          // Uzun girdi ayrıştırıcıya ulaşmaz (G-503).
          inputFormatters: [_izinli, LengthLimitingTextInputFormatter(10)],
          textInputAction: son ? TextInputAction.done : TextInputAction.next,
          onSubmitted: son ? (_) => _renkBul() : null,
          onChanged: (_) => setState(() {}),
          style: tema.textTheme.bodyLarge?.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
          decoration: InputDecoration(
            labelText: etiket,
            helperText: yardim,
            errorText: _denendi ? hata : null,
            errorMaxLines: 3,
            helperMaxLines: 2,
          ),
        );

    return KlavyeDuzeni(
        builder: (context, kisa) => Scaffold(
              appBar: AppBar(
                leading: const UstSayfaGeriButonu(ustYol: Yollar.renkBul),
                title: const EkranBasligi(Metinler.labGir),
                titleSpacing: IcerikAlani.baslikBoslugu(context),
              ),
              body: SingleChildScrollView(
                child: IcerikAlani(
                  child: Padding(
                    padding: const EdgeInsets.all(Bosluk.b4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          Metinler.labGirTalimat,
                          style: tema.textTheme.bodyLarge?.copyWith(
                            color: renkler.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: Bosluk.b4),
                        alan(
                          denetci: _l,
                          odak: _lOdak,
                          etiket: Metinler.labL,
                          yardim: Metinler.labLAraligi,
                          hata: c.lHata,
                          son: false,
                          otomatikOdak: true,
                        ),
                        const SizedBox(height: Bosluk.b3),
                        alan(
                          denetci: _a,
                          odak: _aOdak,
                          etiket: Metinler.labA,
                          yardim: Metinler.labAbAraligi,
                          hata: c.aHata,
                          son: false,
                        ),
                        const SizedBox(height: Bosluk.b3),
                        alan(
                          denetci: _b,
                          odak: _bOdak,
                          etiket: Metinler.labB,
                          yardim: Metinler.labAbAraligi,
                          hata: c.bHata,
                          son: true,
                        ),
                        if (lab != null) ...[
                          const SizedBox(height: Bosluk.b4),
                          _onizleme(lab),
                        ],
                        const SizedBox(height: Bosluk.b4),
                        Text(Metinler.labKarsilastirmaNotu, style: ikincil),
                        if (kisa)
                          KaydetCubugu(
                            kaydediliyor: false,
                            metin: Metinler.renkBulButon,
                            onPressed: _renkBul,
                            govdede: true,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              bottomNavigationBar: kisa
                  ? null
                  : KaydetCubugu(
                      kaydediliyor: false,
                      metin: Metinler.renkBulButon,
                      onPressed: _renkBul,
                    ),
            ));
  }

  Widget _onizleme(Lab lab) {
    final tema = Theme.of(context);
    final disinda = ekranDisinda(lab);
    final etiket = Metinler.labEtiketi(
      labSayiYaz(lab.l),
      labSayiYaz(lab.a),
      labSayiYaz(lab.b),
    );
    return Semantics(
      container: true,
      label: '${Metinler.onizleme}, $etiket. '
          '${disinda ? Metinler.labEkrandaGosterilemez : Metinler.labOnizlemeNotu}',
      excludeSemantics: true,
      child: Row(
        children: [
          RenkKutucugu.renk(labRengi(lab)),
          const SizedBox(width: Bosluk.b3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(Metinler.onizleme, style: tema.textTheme.bodyLarge),
                Text(
                  disinda
                      ? Metinler.labEkrandaGosterilemez
                      : Metinler.labOnizlemeNotu,
                  style: tema.textTheme.bodySmall?.copyWith(
                    color: tema.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
