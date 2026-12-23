import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/tek_gezinme.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/veri/kimlik.dart';
import 'package:renk_recetesi/core/widgets/bilgi_cubugu.dart';
import 'package:renk_recetesi/core/widgets/ekran_basligi.dart';
import 'package:renk_recetesi/core/widgets/geri_butonu.dart';
import 'package:renk_recetesi/core/widgets/hata_durumu.dart';
import 'package:renk_recetesi/core/widgets/icerik_alani.dart';
import 'package:renk_recetesi/core/widgets/kaydet_cubugu.dart';
import 'package:renk_recetesi/core/widgets/yukleniyor.dart';
import 'package:renk_recetesi/features/baz_malzemeler/baz_malzeme_saglayicilari.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme.dart';
import 'package:renk_recetesi/features/formulasyon/formulasyon_saglayicilari.dart';
import 'package:renk_recetesi/features/formulasyon/veri/hedef.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_secme.dart';
import 'package:renk_recetesi/features/olcumler/olcum_alanlari.dart';
import 'package:renk_recetesi/features/olcumler/olcum_formu.dart';
import 'package:renk_recetesi/features/olcumler/olcum_saglayicilari.dart';
import 'package:renk_recetesi/features/olcumler/veri/olcum.dart';
import 'package:renk_recetesi/features/pigmentler/sayi_bicimi.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';
import 'package:renk_recetesi/features/renk_bul/renk_bul_saglayicilari.dart';

/// "Renk formüle et" girişi (docs/TASARIM.md 18.1): baz, şarj, istenen
/// rengin cihaz ölçümü ve isteğe bağlı fotoğrafı. Yalnız fotoğraf varsa
/// eski yaklaşık yönteme (Renk bul, "Fotoğraftan") geçilir.
class FormulGirisEkrani extends ConsumerWidget {
  const FormulGirisEkrani({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bazlar = ref.watch(tumBazMalzemelerProvider);
    final varsayilan = ref.watch(olcumVarsayilaniProvider);
    if (bazlar.hasValue && varsayilan.hasValue) {
      return _Form(
        bazlar: [
          for (final b in bazlar.value!)
            if (!b.arsivlendi) b,
        ],
        varsayilan: varsayilan.value!,
      );
    }
    return Scaffold(
      appBar: _ustCubuk(context),
      body: IcerikAlani(
        child: bazlar.hasError || varsayilan.hasError
            ? HataDurumu(
                hata: bazlar.error ?? varsayilan.error,
                yeniliyor: bazlar.isLoading || varsayilan.isLoading,
                tekrarDene: () => ref
                  ..invalidate(tumBazMalzemelerProvider)
                  ..invalidate(olcumVarsayilaniProvider),
              )
            : const Yukleniyor(),
      ),
    );
  }
}

AppBar _ustCubuk(BuildContext context) => AppBar(
      leading: const UstSayfaGeriButonu(ustYol: Yollar.renkBul),
      title: const EkranBasligi(Metinler.renkFormuleEt),
      titleSpacing: IcerikAlani.baslikBoslugu(context),
    );

class _Form extends ConsumerStatefulWidget {
  const _Form({required this.bazlar, required this.varsayilan});

  final List<BazMalzeme> bazlar;
  final OlcumVarsayilani varsayilan;

  @override
  ConsumerState<_Form> createState() => _FormState();
}

class _FormState extends ConsumerState<_Form> {
  late final _olcum = OlcumFormu(varsayilan: widget.varsayilan)
    ..addListener(() => setState(() {}));
  final _sarj = TextEditingController();
  final _sarjOdak = FocusNode(debugLabel: 'sarj');
  final _bazOdak = FocusNode(debugLabel: 'baz');
  String? _bazId;
  RenkBulFotografi? _fotograf;
  bool _hazirlaniyor = false;
  bool _denendi = false;

  @override
  void initState() {
    super.initState();
    if (widget.bazlar.length == 1) _bazId = widget.bazlar.single.id;
    _sarj.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _olcum.dispose();
    _sarj.dispose();
    _sarjOdak.dispose();
    _bazOdak.dispose();
    super.dispose();
  }

  BazMalzeme? get _baz =>
      widget.bazlar.where((b) => b.id == _bazId).firstOrNull;

  String? get _sarjHatasi {
    final kg = fiyatCoz(_sarj.text);
    return kg == null ? Metinler.sarjGirin : partiHatasi(kg);
  }

  /// Hiç renk değeri yazılmadı: yalnız fotoğrafla devam edilir.
  bool get _renkYok => _olcum.labBos && _olcum.dalgaBoyu.text.trim().isEmpty;

  Future<void> _fotografSec() async {
    final secilen = await fotografSecVeHazirla(
      this,
      baslik: Metinler.hedefFotografi,
      hazirlaniyor: (h) => setState(() => _hazirlaniyor = h),
    );
    if (secilen == null || !mounted) return;
    final (hazir, pikseller) = secilen;
    setState(() => _fotograf =
        RenkBulFotografi(bayt: hazir.bayt, pikseller: pikseller));
  }

  Future<void> _hesapla() async {
    if (_hazirlaniyor) return;
    final fotograf = _fotograf;
    if (_renkYok && fotograf != null) {
      // Eski yaklaşık yöntem: baz sonuçlarda seçilir.
      final tasiyici = ref.read(renkBulFotografiProvider.notifier)
        ..koy(fotograf);
      try {
        await TekGezinme.push<Object?>(context, Yollar.renkBulFotograf);
      } finally {
        tasiyici.temizle();
      }
      return;
    }
    setState(() => _denendi = true);
    final baz = _baz;
    if (baz == null) return olcumAlaninaOdaklan(_bazOdak);
    if (_sarjHatasi != null) return olcumAlaninaOdaklan(_sarjOdak);
    final hatali = _olcum.dogrula(zorunlu: true);
    if (hatali != null) {
      if (_renkYok) {
        bilgiGoster(ScaffoldMessenger.maybeOf(context), context,
            Metinler.hedefGirin);
      }
      return olcumAlaninaOdaklan(hatali);
    }
    FocusScope.of(context).unfocus();
    final g = _olcum.girdi();
    ref.read(formulIstegiProvider.notifier).koy(FormulIstegi(
          baz: baz,
          sarjKg: fiyatCoz(_sarj.text)!,
          hedef: RenkHedefi(
            id: yeniKimlik(),
            renk: FormulasyonHedefi(
              lab: g.kullanilanLab!,
              reflektans: g.reflektans,
              kosullar: g.kosullar,
            ),
          ),
          hedefFotografi: fotograf?.bayt,
        ));
    await TekGezinme.push<Object?>(context, Yollar.formulSonuc);
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final ikincil = tema.textTheme.bodySmall?.copyWith(
      color: tema.colorScheme.onSurfaceVariant,
    );
    final fotograf = _fotograf;
    return KlavyeDuzeni(
      builder: (context, kisa) => Scaffold(
        appBar: _ustCubuk(context),
        bottomNavigationBar: kisa ? null : _cubuk(govdede: false),
        body: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: Bosluk.b4),
          child: IcerikAlani(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Bosluk.b4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: _bazId,
                    focusNode: _bazOdak,
                    isExpanded: true,
                    hint: const Text(Metinler.secin),
                    decoration: InputDecoration(
                      labelText: Metinler.bazMalzeme,
                      errorText: _denendi && _bazId == null
                          ? Metinler.bazMalzemeSecin
                          : null,
                    ),
                    items: [
                      for (final b in widget.bazlar)
                        DropdownMenuItem(
                          value: b.id,
                          child: Text(b.ad, overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: (id) => setState(() => _bazId = id),
                  ),
                  const SizedBox(height: Bosluk.b4),
                  TextField(
                    key: const ValueKey('sarj'),
                    controller: _sarj,
                    focusNode: _sarjOdak,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
                      LengthLimitingTextInputFormatter(12),
                    ],
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: Metinler.sarjMiktari,
                      suffixText: Metinler.kg,
                      errorText: _denendi ? _sarjHatasi : null,
                      errorMaxLines: 3,
                    ),
                  ),
                  const SizedBox(height: Bosluk.b6),
                  Semantics(
                    header: true,
                    child: Text(Metinler.istenenRenk,
                        style: tema.textTheme.titleMedium),
                  ),
                  Text(Metinler.istenenRenkYardim, style: ikincil),
                  const SizedBox(height: Bosluk.b3),
                  OlcumAlanlari(
                    form: _olcum,
                    yogunlukOnemli: false,
                    yalnizRenk: true,
                  ),
                  const SizedBox(height: Bosluk.b4),
                  if (fotograf == null)
                    OutlinedButton.icon(
                      onPressed: _hazirlaniyor ? null : _fotografSec,
                      icon: const Icon(Icons.photo_camera_outlined),
                      label: Text(_hazirlaniyor
                          ? Metinler.fotografHazirlaniyor
                          : Metinler.hedefFotografi),
                    )
                  else
                    Row(
                      children: [
                        Semantics(
                          image: true,
                          label: Metinler.hedefFotografiSecili,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(Kose.kMd),
                            child: Image.memory(
                              fotograf.bayt,
                              width: 72,
                              height: 72,
                              cacheWidth: 216,
                              fit: BoxFit.cover,
                              excludeFromSemantics: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: Bosluk.b3),
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton(
                              onPressed: () =>
                                  setState(() => _fotograf = null),
                              child: const Text(Metinler.fotografiKaldir),
                            ),
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: Bosluk.b1),
                  Text(Metinler.hedefFotografiYardim, style: ikincil),
                  if (kisa) _cubuk(govdede: true),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _cubuk({required bool govdede}) => KaydetCubugu(
        kaydediliyor: false,
        metin: Metinler.receteHesapla,
        onPressed: _hazirlaniyor ? null : _hesapla,
        govdede: govdede,
      );
}
