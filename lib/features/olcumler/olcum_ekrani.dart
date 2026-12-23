import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/cikis_korumasi.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/veri/girdi_sinirlari.dart';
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
import 'package:renk_recetesi/features/olcumler/olcum_alanlari.dart';
import 'package:renk_recetesi/features/olcumler/olcum_formu.dart';
import 'package:renk_recetesi/features/olcumler/olcum_saglayicilari.dart';
import 'package:renk_recetesi/features/olcumler/veri/olcum.dart';
import 'package:renk_recetesi/features/pigmentler/sayi_bicimi.dart';
import 'package:renk_recetesi/features/receteler/recete_saglayicilari.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';

/// Kayıtlı reçeteye ölçüm ekleme / ölçümü düzenleme (TASARIM 17.3).
class OlcumEkrani extends ConsumerWidget {
  const OlcumEkrani({
    super.key,
    required this.receteId,
    required this.konum,
    this.olcumId,
  });

  final String receteId;

  /// Düzenlenecek ölçüm; `null` ise yeni ölçüm.
  final String? olcumId;
  final ReceteKonumu konum;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recete = ref.watch(receteProvider(receteId));
    final olcumler = ref.watch(receteOlcumleriProvider(receteId));
    final varsayilan = ref.watch(olcumVarsayilaniProvider);
    final hepsi = [recete, olcumler, varsayilan];

    final Widget govde;
    if (hepsi.every((d) => d.hasValue)) {
      final detay = recete.value;
      final olcum = olcumId == null
          ? null
          : olcumler.value!.where((o) => o.id == olcumId).firstOrNull;
      if (detay != null && (olcumId == null || olcum != null)) {
        return _OlcumFormEkrani(
          key: ValueKey((receteId, olcumId)),
          detay: detay,
          olcum: olcum,
          ilkOlcum: olcumler.value!.isEmpty,
          varsayilan: varsayilan.value!,
          ustYol: konum.detay(receteId),
        );
      }
      govde = BosDurum(
        ikon: Icons.search_off,
        baslik: detay == null
            ? Metinler.receteBulunamadiBaslik
            : Metinler.olcumBulunamadi,
        aciklama: '',
      );
    } else if (hepsi.any((d) => d.hasError)) {
      govde = HataDurumu(
        hata: hepsi.firstWhere((d) => d.hasError).error,
        yeniliyor: hepsi.any((d) => d.isLoading),
        tekrarDene: () => ref
          ..invalidate(receteProvider(receteId))
          ..invalidate(receteOlcumleriProvider(receteId))
          ..invalidate(olcumVarsayilaniProvider),
      );
    } else {
      govde = const Yukleniyor();
    }
    return Scaffold(
      appBar: AppBar(
        leading: UstSayfaGeriButonu(ustYol: konum.detay(receteId)),
        title: const EkranBasligi(Metinler.cihazOlcumu),
        titleSpacing: IcerikAlani.baslikBoslugu(context),
      ),
      body: IcerikAlani(child: govde),
    );
  }
}

class _OlcumFormEkrani extends ConsumerStatefulWidget {
  const _OlcumFormEkrani({
    super.key,
    required this.detay,
    required this.olcum,
    required this.ilkOlcum,
    required this.varsayilan,
    required this.ustYol,
  });

  final ReceteDetayi detay;
  final CihazOlcum? olcum;
  final bool ilkOlcum;
  final OlcumVarsayilani varsayilan;
  final String ustYol;

  @override
  ConsumerState<_OlcumFormEkrani> createState() => _OlcumFormEkraniState();
}

class _OlcumFormEkraniState extends ConsumerState<_OlcumFormEkrani> {
  late final OlcumFormu _form;
  late final CikisSorusu _cikisSorusu = _cikisSor;

  /// Yeni ölçümün kimliği bir kez üretilir (TASARIM 15.4).
  final String _yeniId = yeniKimlik();
  bool _gecerli = false;
  bool _isleniyor = false;
  bool _cikisSerbest = false;

  @override
  void initState() {
    super.initState();
    final kalinlik = widget.detay.recete.numuneKalinligiMm;
    _form = OlcumFormu(
      olcum: widget.olcum,
      varsayilan: widget.varsayilan,
      kalinlikMm: kalinlik,
    )..addListener(() => setState(() {}));
    CikisKorumasi.kaydet(_cikisSorusu);
  }

  @override
  void dispose() {
    CikisKorumasi.kaldir(_cikisSorusu);
    _form.dispose();
    super.dispose();
  }

  bool get _degisti => _form.degisti || _gecerli;

  Future<bool> _cikisSor() async {
    if (_cikisSerbest || !mounted) return true;
    if (_isleniyor) return false;
    if (!_degisti) return true;
    final cik = await cikisOnayiSor(context);
    if (cik) _cikisSerbest = true;
    return cik;
  }

  Future<void> _geriIstendi(bool cikildi, Object? _) async {
    if (cikildi || _isleniyor) return;
    if (await _cikisSor() && mounted) Navigator.of(context).pop();
  }

  Future<void> _kaydet() async {
    if (_isleniyor) return;
    final hatali = _form.dogrula(zorunlu: true);
    if (hatali != null) {
      olcumAlaninaOdaklan(hatali);
      return;
    }
    final mesajci = ScaffoldMessenger.maybeOf(context);
    setState(() => _isleniyor = true);
    try {
      await ref.read(olcumDeposuProvider).kaydet(
            widget.detay.recete.id,
            _form.girdi(yeniId: _yeniId),
            gecerli: _gecerli,
          );
      if (!mounted) return;
      _cikisSerbest = true;
      bilgiGoster(mesajci, context, Metinler.olcumKaydedildi);
      Navigator.of(context).pop();
    } catch (hata) {
      if (!mounted) return;
      setState(() => _isleniyor = false);
      bilgiGoster(mesajci, context, Metinler.kaydetmeHatasi(hata));
    }
  }

  @override
  Widget build(BuildContext context) {
    final yeni = widget.olcum == null;
    return PopScope<Object?>(
      canPop: _cikisSerbest || !_degisti && !_isleniyor,
      onPopInvokedWithResult: _geriIstendi,
      child: KlavyeDuzeni(
        builder: (context, kisa) => Scaffold(
          appBar: AppBar(
            leading: UstSayfaGeriButonu(ustYol: widget.ustYol),
            title: EkranBasligi(
              yeni ? Metinler.olcumEkle : Metinler.olcumuDuzenle,
            ),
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
                      '${widget.detay.recete.kod} · '
                      '${widget.detay.recete.renkAdi}',
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    const SizedBox(height: Bosluk.b4),
                    OlcumAlanlari(
                      form: _form,
                      yogunlukOnemli:
                          widget.detay.bazMalzeme.tip.yogunlukOnemli,
                      etkin: !_isleniyor,
                      kalinlikSor: true,
                    ),
                    if (yeni && !widget.ilkOlcum) ...[
                      const SizedBox(height: Bosluk.b2),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(Metinler.gecerliOlcumYap),
                        subtitle: const Text(Metinler.gecerliOlcumYapYardim),
                        value: _gecerli,
                        onChanged: _isleniyor
                            ? null
                            : (v) => setState(() => _gecerli = v),
                      ),
                    ],
                    if (kisa)
                      KaydetCubugu(
                        kaydediliyor: _isleniyor,
                        onPressed: _kaydet,
                        govdede: true,
                      ),
                  ],
                ),
              ),
            ),
          ),
          bottomNavigationBar: kisa
              ? null
              : KaydetCubugu(kaydediliyor: _isleniyor, onPressed: _kaydet),
        ),
      ),
    );
  }
}

/// Ayarlar › Ölçüm koşulları (TASARIM 17.4): yeni ölçümlerin varsayılanı.
class OlcumKosullariEkrani extends ConsumerStatefulWidget {
  const OlcumKosullariEkrani({super.key});

  @override
  ConsumerState<OlcumKosullariEkrani> createState() =>
      _OlcumKosullariEkraniState();
}

class _OlcumKosullariEkraniState extends ConsumerState<OlcumKosullariEkrani> {
  OlcumFormu? _form;
  bool _isleniyor = false;
  bool _cikisSerbest = false;
  late final CikisSorusu _cikisSorusu = _cikisSor;

  @override
  void initState() {
    super.initState();
    CikisKorumasi.kaydet(_cikisSorusu);
  }

  bool get _cikisGuvenli =>
      _cikisSerbest || !_isleniyor && !(_form?.degisti ?? false);

  Future<bool> _cikisSor() async {
    if (_cikisGuvenli || !mounted) return true;
    if (_isleniyor) return false;
    final cik = await cikisOnayiSor(context);
    if (cik) _cikisSerbest = true;
    return cik;
  }

  Future<void> _geriIstendi(bool cikildi, Object? _) async {
    if (cikildi || _isleniyor) return;
    if (await _cikisSor() && mounted) Navigator.of(context).pop();
  }

  @override
  void dispose() {
    CikisKorumasi.kaldir(_cikisSorusu);
    _form?.dispose();
    super.dispose();
  }

  Future<void> _kaydet() async {
    final form = _form;
    if (form == null || _isleniyor) return;
    if (form.ayrintiHatasininOdagi case final odak?) {
      olcumAlaninaOdaklan(odak);
      return;
    }
    final mesajci = ScaffoldMessenger.maybeOf(context);
    setState(() => _isleniyor = true);
    try {
      await ref.read(olcumDeposuProvider).varsayilaniYaz(
            OlcumVarsayilani(
              kosullar: form.kosullar.copyWith(
                tekrar: int.parse(form.tekrar.text),
              ),
              cihazAdi: bosIseNull(form.cihazAdi.text),
              aciklikMm: fiyatCoz(form.aciklik.text),
              zemin: form.zemin,
            ),
          );
      if (!mounted) return;
      _cikisSerbest = true;
      bilgiGoster(mesajci, context, Metinler.olcumKosullariKaydedildi);
      Navigator.of(context).pop();
    } catch (hata) {
      if (!mounted) return;
      setState(() => _isleniyor = false);
      bilgiGoster(mesajci, context, Metinler.kaydetmeHatasi(hata));
    }
  }

  @override
  Widget build(BuildContext context) {
    final durum = ref.watch(olcumVarsayilaniProvider);
    final deger = durum.value;
    if (deger != null && _form == null) {
      _form = OlcumFormu(varsayilan: deger)
        ..addListener(() => setState(() {}));
    }
    final form = _form;
    final govde = Scaffold(
      appBar: AppBar(
        leading: const UstSayfaGeriButonu(ustYol: Yollar.ayarlar),
        title: const EkranBasligi(Metinler.olcumKosullari),
        titleSpacing: IcerikAlani.baslikBoslugu(context),
      ),
      body: IcerikAlani(
        child: form != null
            ? ListView(
                padding: const EdgeInsets.all(Bosluk.b4),
                children: [
                  Text(
                    Metinler.olcumKosullariGiris,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: Bosluk.b4),
                  ListenableBuilder(
                    listenable: form,
                    builder: (context, _) =>
                        KosulAlanlari(form: form, etkin: !_isleniyor),
                  ),
                ],
              )
            : durum.hasError
                ? HataDurumu(
                    hata: durum.error,
                    yeniliyor: durum.isLoading,
                    tekrarDene: () => ref.invalidate(olcumVarsayilaniProvider),
                  )
                : const Yukleniyor(),
      ),
      bottomNavigationBar: form == null
          ? null
          : KaydetCubugu(kaydediliyor: _isleniyor, onPressed: _kaydet),
    );
    return PopScope<Object?>(
      canPop: _cikisGuvenli,
      onPopInvokedWithResult: _geriIstendi,
      child: govde,
    );
  }
}
