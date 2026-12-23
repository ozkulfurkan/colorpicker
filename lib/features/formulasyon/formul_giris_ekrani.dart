import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/cikis_korumasi.dart';
import 'package:renk_recetesi/core/router/tek_gezinme.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/veri/kimlik.dart';
import 'package:renk_recetesi/core/widgets/bilgi_cubugu.dart';
import 'package:renk_recetesi/core/widgets/bos_durum.dart';
import 'package:renk_recetesi/core/widgets/ekran_basligi.dart';
import 'package:renk_recetesi/core/widgets/geri_butonu.dart';
import 'package:renk_recetesi/core/widgets/hata_durumu.dart';
import 'package:renk_recetesi/core/widgets/icerik_alani.dart';
import 'package:renk_recetesi/core/widgets/kaydet_cubugu.dart';
import 'package:renk_recetesi/core/widgets/onay_diyalogu.dart';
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
    final etkin = [
      for (final b in bazlar.value ?? const <BazMalzeme>[])
        if (!b.arsivlendi) b,
    ];
    if (bazlar.hasValue && varsayilan.hasValue && etkin.isNotEmpty) {
      return _Form(
        bazlar: etkin,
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
            : bazlar.hasValue && etkin.isEmpty
                ? const EtkinBazYok()
                : const Yukleniyor(),
      ),
    );
  }
}

/// Etkin baz malzeme kalmamış.
class EtkinBazYok extends StatelessWidget {
  const EtkinBazYok({super.key});

  @override
  Widget build(BuildContext context) => const BosDurum(
        ikon: Icons.layers_outlined,
        baslik: Metinler.etkinBazYok,
        aciklama: Metinler.etkinBazYokAciklama,
      );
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
  bool _isleniyor = false;
  bool _cikisSerbest = false;
  late final CikisSorusu _cikisSorusu = _cikisSor;

  bool get _degisti =>
      _olcum.degisti || _sarj.text.trim().isNotEmpty || _fotograf != null;

  Future<bool> _cikisSor() async {
    if (_cikisSerbest || !_degisti || !mounted) return true;
    final cik = await cikisOnayiSor(context);
    if (cik) _cikisSerbest = true;
    return cik;
  }

  Future<void> _geriIstendi(bool cikildi, Object? _) async {
    if (cikildi) return;
    if (await _cikisSor() && mounted) Navigator.of(context).pop();
  }

  @override
  void initState() {
    super.initState();
    if (widget.bazlar.length == 1) _bazId = widget.bazlar.single.id;
    _sarj.addListener(() => setState(() {}));
    CikisKorumasi.kaydet(_cikisSorusu);
  }

  @override
  void dispose() {
    CikisKorumasi.kaldir(_cikisSorusu);
    _olcum.dispose();
    _sarj.dispose();
    _sarjOdak.dispose();
    _bazOdak.dispose();
    super.dispose();
  }

  BazMalzeme? get _baz =>
      widget.bazlar.where((b) => b.id == _bazId).firstOrNull;

  String? get _sarjHatasi {
    // "1.000" bin mi bir mi belli değil; bin kat yanlış gram yazılmasın.
    if (RegExp(r'^\d{1,3}([.,]\d{3})+$').hasMatch(_sarj.text.trim()) &&
        !_sarj.text.trim().startsWith('0')) {
      return Metinler.sarjBinlik;
    }
    final kg = fiyatCoz(_sarj.text);
    if (kg == null) return Metinler.sarjGirin;
    return partiHatasi(kg) ?? (kg < 0.01 ? Metinler.sarjCokKucuk : null);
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
    setState(() =>
        _fotograf = RenkBulFotografi(bayt: hazir.bayt, pikseller: pikseller));
  }

  Future<void> _hesapla() async {
    if (_hazirlaniyor || _isleniyor) return;
    _isleniyor = true;
    try {
      await _devam();
    } finally {
      _isleniyor = false;
    }
  }

  Future<void> _devam() async {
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
        bilgiGoster(
            ScaffoldMessenger.maybeOf(context), context, Metinler.hedefGirin);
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
    _cikisSerbest = true; // hesaplandı; çıkarken sorulmaz
    await TekGezinme.push<Object?>(context, Yollar.formulSonuc);
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final ikincil = tema.textTheme.bodySmall?.copyWith(
      color: tema.colorScheme.onSurfaceVariant,
    );
    final fotograf = _fotograf;
    return PopScope<Object?>(
      canPop: _cikisSerbest || !_degisti,
      onPopInvokedWithResult: _geriIstendi,
      child: KlavyeDuzeni(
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
                      // Seçili baz bu arada arşivlenmiş olabilir.
                      key: ValueKey(_baz?.id),
                      initialValue: _baz?.id,
                      focusNode: _bazOdak,
                      isExpanded: true,
                      hint: const Text(Metinler.secin),
                      decoration: InputDecoration(
                        labelText: Metinler.bazMalzeme,
                        errorText: _denendi && _baz == null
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
