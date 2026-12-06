import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/core/widgets/bilgi_cubugu.dart';
import 'package:renk_recetesi/core/widgets/bos_durum.dart';
import 'package:renk_recetesi/core/widgets/ekran_basligi.dart';
import 'package:renk_recetesi/core/widgets/hata_durumu.dart';
import 'package:renk_recetesi/core/widgets/icerik_alani.dart';
import 'package:renk_recetesi/core/widgets/yukleniyor.dart';
import 'package:renk_recetesi/features/pigmentler/pigment_saglayicilari.dart';
import 'package:renk_recetesi/features/pigmentler/sayi_bicimi.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment_deposu_provider.dart';

/// Pigment ekleme / düzenleme formu (docs/TASARIM.md 7.4–7.6).
///
/// [id] yoksa yeni pigment; varsa pigment depodan yüklenip düzenlenir.
/// Kök gezgindedir: alt menü görünmez.
class PigmentFormuEkrani extends ConsumerWidget {
  const PigmentFormuEkrani({super.key, this.id});

  final String? id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = this.id;
    if (id == null) return const _PigmentFormu();

    final durum = ref.watch(pigmentProvider(id));
    return durum.when(
      data: (pigment) => pigment == null
          ? const _DurumSayfasi(
              govde: BosDurum(
                ikon: Icons.search_off,
                baslik: Metinler.pigmentBulunamadiBaslik,
                aciklama: Metinler.pigmentBulunamadiAciklama,
                buton: _PigmentlereDonButonu(),
              ),
            )
          : _PigmentFormu(key: ValueKey(pigment.id), baslangic: pigment),
      loading: () => const _DurumSayfasi(govde: Yukleniyor()),
      error: (hata, iz) => _DurumSayfasi(
        govde: HataDurumu(
          tekrarDene: () => ref.invalidate(pigmentProvider(id)),
        ),
      ),
    );
  }
}

/// Düzenleme formu yüklenirken, bulunamadığında ya da hata olduğunda.
class _DurumSayfasi extends StatelessWidget {
  const _DurumSayfasi({required this.govde});

  final Widget govde;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const EkranBasligi(Metinler.pigmentiDuzenle),
        titleSpacing: IcerikAlani.baslikBoslugu(context),
      ),
      body: IcerikAlani(child: govde),
    );
  }
}

class _PigmentlereDonButonu extends StatelessWidget {
  const _PigmentlereDonButonu();

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: () => context.go(Yollar.pigmentler),
      child: const Text(Metinler.pigmentlereDon),
    );
  }
}

/// Formdaki değerlerin anlık görüntüsü (kaydedilmemiş değişiklik denetimi).
typedef _Degerler = (
  String kod,
  String ad,
  RenkAilesi? renkAilesi,
  PigmentTipi? tip,
  bool stokta,
  String tedarikci,
  String fiyat,
  String isi,
  String notlar,
);

class _PigmentFormu extends ConsumerStatefulWidget {
  const _PigmentFormu({super.key, this.baslangic});

  /// Düzenlenen pigment; `null` ise yeni pigment.
  final Pigment? baslangic;

  @override
  ConsumerState<_PigmentFormu> createState() => _PigmentFormuState();
}

class _PigmentFormuState extends ConsumerState<_PigmentFormu> {
  final _formAnahtari = GlobalKey<FormState>();
  final _mesajci = GlobalKey<ScaffoldMessengerState>();

  late final TextEditingController _kod;
  late final TextEditingController _ad;
  late final TextEditingController _tedarikci;
  late final TextEditingController _fiyat;
  late final TextEditingController _isi;
  late final TextEditingController _notlar;

  final _kodOdak = FocusNode();
  final _adOdak = FocusNode();
  final _aileOdak = FocusNode();
  final _tipOdak = FocusNode();
  final _fiyatOdak = FocusNode();
  final _isiOdak = FocusNode();

  RenkAilesi? _aile;
  PigmentTipi? _tip;
  late bool _stokta;

  late final _Degerler _ilkDegerler;
  bool _degisti = false;

  AutovalidateMode _dogrulama = AutovalidateMode.disabled;

  /// Depodan dönen kod çakışması; kod değişince silinir.
  String? _kodHatasi;

  /// Kayıt, arşivleme ya da arşivden çıkarma sürüyor.
  bool _isleniyor = false;

  bool get _duzenleme => widget.baslangic != null;
  bool get _arsivde => widget.baslangic?.arsivlendi ?? false;

  @override
  void initState() {
    super.initState();
    final p = widget.baslangic;
    _kod = TextEditingController(text: p?.kod ?? '');
    _ad = TextEditingController(text: p?.ad ?? '');
    _tedarikci = TextEditingController(text: p?.tedarikci ?? '');
    final fiyat = p?.kgFiyati;
    _fiyat = TextEditingController(text: fiyat == null ? '' : fiyatYaz(fiyat));
    _isi = TextEditingController(text: p?.isiDayanimiC?.toString() ?? '');
    _notlar = TextEditingController(text: p?.notlar ?? '');
    _aile = p?.renkAilesi;
    _tip = p?.tip;
    // KARARLAR: `stokta` varsayılanı true.
    _stokta = p?.stokta ?? true;
    _ilkDegerler = _degerler();
    for (final denetleyici in _denetleyiciler) {
      denetleyici.addListener(_degisiklikDenetle);
    }
  }

  List<TextEditingController> get _denetleyiciler =>
      [_kod, _ad, _tedarikci, _fiyat, _isi, _notlar];

  @override
  void dispose() {
    for (final denetleyici in _denetleyiciler) {
      denetleyici.dispose();
    }
    for (final odak in [
      _kodOdak,
      _adOdak,
      _aileOdak,
      _tipOdak,
      _fiyatOdak,
      _isiOdak,
    ]) {
      odak.dispose();
    }
    super.dispose();
  }

  _Degerler _degerler() => (
        _kod.text,
        _ad.text,
        _aile,
        _tip,
        _stokta,
        _tedarikci.text,
        _fiyat.text,
        _isi.text,
        _notlar.text,
      );

  void _degisiklikDenetle() {
    final degisti = _degerler() != _ilkDegerler;
    if (degisti != _degisti) setState(() => _degisti = degisti);
  }

  // Doğrulama (TASARIM 7.4 "Doğrulama").

  String? _kodDogrula(String? deger) {
    if ((deger ?? '').trim().isEmpty) return Metinler.kodBos;
    return _kodHatasi;
  }

  String? _adDogrula(String? deger) =>
      (deger ?? '').trim().isEmpty ? Metinler.adBos : null;

  String? _aileDogrula(RenkAilesi? deger) =>
      deger == null ? Metinler.renkAilesiSecin : null;

  String? _tipDogrula(PigmentTipi? deger) =>
      deger == null ? Metinler.tipSecin : null;

  String? _fiyatDogrula(String? deger) {
    final metin = (deger ?? '').trim();
    if (metin.isEmpty) return null;
    final fiyat = fiyatCoz(metin);
    if (fiyat == null) return Metinler.fiyatGecersiz;
    if (fiyat < 0) return Metinler.kgFiyatiGecersiz;
    return null;
  }

  String? _isiDogrula(String? deger) {
    final metin = (deger ?? '').trim();
    if (metin.isEmpty) return null;
    return sicaklikCoz(metin) == null ? Metinler.sicaklikGecersiz : null;
  }

  /// Hatalı ilk alana kaydırır ve odak verir.
  void _ilkHatayaOdaklan() {
    final sira = [
      (_kodDogrula(_kod.text), _kodOdak),
      (_adDogrula(_ad.text), _adOdak),
      (_aileDogrula(_aile), _aileOdak),
      (_tipDogrula(_tip), _tipOdak),
      (_fiyatDogrula(_fiyat.text), _fiyatOdak),
      (_isiDogrula(_isi.text), _isiOdak),
    ];
    for (final (hata, odak) in sira) {
      if (hata != null) {
        _odakla(odak);
        return;
      }
    }
  }

  void _odakla(FocusNode odak) {
    odak.requestFocus();
    final alan = odak.context;
    if (alan != null) Scrollable.ensureVisible(alan, alignment: 0.1);
  }

  void _mesajGoster(String mesaj) =>
      bilgiGoster(_mesajci.currentState, context, mesaj);

  Future<void> _kaydet() async {
    if (_isleniyor) return;
    final form = _formAnahtari.currentState;
    if (form == null) return;
    setState(() => _dogrulama = AutovalidateMode.onUserInteraction);
    if (!form.validate()) {
      _ilkHatayaOdaklan();
      return;
    }

    final girdi = PigmentGirdisi(
      kod: _kod.text,
      ad: _ad.text,
      renkAilesi: _aile!,
      tip: _tip!,
      tedarikci: _tedarikci.text,
      kgFiyati: fiyatCoz(_fiyat.text),
      stokta: _stokta,
      isiDayanimiC: sicaklikCoz(_isi.text),
      notlar: _notlar.text,
    );
    final depo = ref.read(pigmentDeposuProvider);
    final duzenlenen = widget.baslangic;

    setState(() => _isleniyor = true);
    try {
      final pigment = duzenlenen == null
          ? await depo.ekle(girdi)
          : await depo.guncelle(duzenlenen.id, girdi);
      if (!mounted) return;
      Navigator.of(context).pop(
        PigmentFormSonucu(
          duzenlenen == null
              ? Metinler.eklendi(pigment.kod)
              : Metinler.kaydedildi(pigment.kod),
        ),
      );
    } on KodZatenVarHatasi catch (hata) {
      if (!mounted) return;
      setState(() {
        _isleniyor = false;
        _kodHatasi = Metinler.kodZatenVar(hata.kod);
      });
      // Alanlar yeniden etkinleşince hata gösterilir ve odak Kod'a gider.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _formAnahtari.currentState?.validate();
        _odakla(_kodOdak);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isleniyor = false);
      _mesajGoster(Metinler.pigmentKaydedilemedi);
    }
  }

  Future<void> _arsivle() async {
    final pigment = widget.baslangic;
    if (pigment == null || _isleniyor) return;
    final onay = await showDialog<bool>(
      context: context,
      builder: (context) => _ArsivleOnayi(
        pigment: pigment,
        kaydedilmemisVar: _degisti,
      ),
    );
    if (onay != true) return;
    if (!mounted) return;

    setState(() => _isleniyor = true);
    try {
      await ref.read(pigmentDeposuProvider).arsivle(pigment.id);
      if (!mounted) return;
      Navigator.of(context).pop(
        PigmentFormSonucu(
          Metinler.arsivlendi(pigment.kod),
          geriAlId: pigment.id,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isleniyor = false);
      _mesajGoster(Metinler.pigmentArsivlenemedi);
    }
  }

  Future<void> _arsivdenCikar() async {
    final pigment = widget.baslangic;
    if (pigment == null || _isleniyor) return;
    setState(() => _isleniyor = true);
    try {
      await ref.read(pigmentDeposuProvider).arsivdenCikar(pigment.id);
      if (!mounted) return;
      Navigator.of(context).pop(
        PigmentFormSonucu(Metinler.arsivdenCikarildi(pigment.kod)),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isleniyor = false);
      _mesajGoster(Metinler.pigmentArsivdenCikarilamadi);
    }
  }

  Future<void> _geriIstendi(bool cikildi, Object? sonuc) async {
    if (cikildi || _isleniyor) return;
    final cik = await showDialog<bool>(
      context: context,
      builder: (context) => const _CikisOnayi(),
    );
    if (cik != true) return;
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<Object?>(
      canPop: !_degisti && !_isleniyor,
      onPopInvokedWithResult: _geriIstendi,
      child: ScaffoldMessenger(
        key: _mesajci,
        child: Scaffold(
          resizeToAvoidBottomInset: true,
          appBar: AppBar(
            title: EkranBasligi(
              _duzenleme ? Metinler.pigmentiDuzenle : Metinler.yeniPigment,
            ),
            titleSpacing: IcerikAlani.baslikBoslugu(context),
          ),
          body: Form(
            key: _formAnahtari,
            autovalidateMode: _dogrulama,
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(
                top: Bosluk.b4,
                bottom: Bosluk.b6,
              ),
              child: IcerikAlani(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Bosluk.b4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: _alanlar(context),
                  ),
                ),
              ),
            ),
          ),
          bottomNavigationBar: _KaydetCubugu(
            kaydediliyor: _isleniyor,
            onPressed: _kaydet,
          ),
        ),
      ),
    );
  }

  List<Widget> _alanlar(BuildContext context) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    final etkin = !_isleniyor;
    final menuYuksekligi = MediaQuery.sizeOf(context).height / 2;
    final secinStili =
        tema.textTheme.bodyLarge?.copyWith(color: renkler.onSurfaceVariant);

    return [
      if (_arsivde) ...[
        const _ArsivBilgiKutusu(),
        const SizedBox(height: Bosluk.b4),
      ],
      // 1 Kod
      TextFormField(
        controller: _kod,
        focusNode: _kodOdak,
        enabled: etkin,
        autofocus: !_duzenleme,
        textCapitalization: TextCapitalization.characters,
        textInputAction: TextInputAction.next,
        decoration: const InputDecoration(
          labelText: Metinler.kod,
          hintText: Metinler.kodOrnek,
        ),
        validator: _kodDogrula,
        onChanged: (_) {
          if (_kodHatasi != null) setState(() => _kodHatasi = null);
        },
      ),
      const SizedBox(height: Bosluk.b4),
      // 2 Ad
      TextFormField(
        controller: _ad,
        focusNode: _adOdak,
        enabled: etkin,
        textCapitalization: TextCapitalization.sentences,
        textInputAction: TextInputAction.next,
        decoration: const InputDecoration(
          labelText: Metinler.ad,
          hintText: Metinler.adOrnek,
        ),
        validator: _adDogrula,
      ),
      const SizedBox(height: Bosluk.b4),
      // 3 Renk ailesi
      DropdownButtonFormField<RenkAilesi>(
        initialValue: _aile,
        focusNode: _aileOdak,
        isExpanded: true,
        menuMaxHeight: menuYuksekligi,
        hint: Text(Metinler.secin, style: secinStili),
        decoration: const InputDecoration(labelText: Metinler.renkAilesi),
        items: [
          for (final aile in RenkAilesi.values)
            DropdownMenuItem(
              value: aile,
              child: Text(Metinler.renkAilesiAdi(aile)),
            ),
        ],
        validator: _aileDogrula,
        onChanged: etkin
            ? (deger) {
                setState(() => _aile = deger);
                _degisiklikDenetle();
              }
            : null,
      ),
      const SizedBox(height: Bosluk.b4),
      // 4 Tip
      DropdownButtonFormField<PigmentTipi>(
        initialValue: _tip,
        focusNode: _tipOdak,
        isExpanded: true,
        menuMaxHeight: menuYuksekligi,
        hint: Text(Metinler.secin, style: secinStili),
        decoration: const InputDecoration(labelText: Metinler.tip),
        items: [
          for (final tip in PigmentTipi.values)
            DropdownMenuItem(
              value: tip,
              child: Text(Metinler.pigmentTipiAdi(tip)),
            ),
        ],
        validator: _tipDogrula,
        onChanged: etkin
            ? (deger) {
                setState(() => _tip = deger);
                _degisiklikDenetle();
              }
            : null,
      ),
      const SizedBox(height: Bosluk.b2),
      // 5 Stokta var
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(
          Metinler.stokVar,
          style: tema.textTheme.bodyLarge?.copyWith(color: renkler.onSurface),
        ),
        value: _stokta,
        onChanged: etkin
            ? (deger) {
                setState(() => _stokta = deger);
                _degisiklikDenetle();
              }
            : null,
      ),
      const SizedBox(height: Bosluk.b2),
      // 6 Tedarikçi
      TextFormField(
        controller: _tedarikci,
        enabled: etkin,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.next,
        decoration: const InputDecoration(
          labelText: Metinler.tedarikciIstegeBagli,
        ),
      ),
      const SizedBox(height: Bosluk.b4),
      // 7 Kg fiyatı
      TextFormField(
        controller: _fiyat,
        focusNode: _fiyatOdak,
        enabled: etkin,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textInputAction: TextInputAction.next,
        decoration: const InputDecoration(
          labelText: Metinler.kgFiyatiIstegeBagli,
          suffixText: Metinler.tlKg,
        ),
        validator: _fiyatDogrula,
      ),
      const SizedBox(height: Bosluk.b4),
      // 8 Isı dayanımı
      TextFormField(
        controller: _isi,
        focusNode: _isiOdak,
        enabled: etkin,
        keyboardType: TextInputType.number,
        textInputAction: TextInputAction.next,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: const InputDecoration(
          labelText: Metinler.isiDayanimiIstegeBagli,
          suffixText: Metinler.santigrat,
        ),
        validator: _isiDogrula,
      ),
      const SizedBox(height: Bosluk.b4),
      // 9 Notlar
      TextFormField(
        controller: _notlar,
        enabled: etkin,
        minLines: 3,
        maxLines: 6,
        keyboardType: TextInputType.multiline,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(
          labelText: Metinler.notlarIstegeBagli,
          alignLabelWithHint: true,
        ),
      ),
      if (_duzenleme) ...[
        const SizedBox(height: Bosluk.b6),
        const Divider(),
        const SizedBox(height: Bosluk.b6),
        if (_arsivde)
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: etkin ? _arsivdenCikar : null,
              icon: const Icon(Icons.unarchive_outlined),
              label: const Text(Metinler.arsivdenCikar),
            ),
          )
        else ...[
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: etkin ? _arsivle : null,
              icon: const Icon(Icons.archive_outlined),
              label: const Text(Metinler.arsivle),
            ),
          ),
          const SizedBox(height: Bosluk.b2),
          Text(
            Metinler.arsivleAciklama,
            style: tema.textTheme.bodySmall?.copyWith(
              color: renkler.onSurfaceVariant,
            ),
          ),
        ],
      ],
    ];
  }
}

/// Formun en üstündeki arşiv bilgi kutusu (TASARIM 7.6).
class _ArsivBilgiKutusu extends StatelessWidget {
  const _ArsivBilgiKutusu();

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    return Semantics(
      container: true,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(Bosluk.b4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.inventory_2_outlined,
                size: Olculer.ikon,
                color: renkler.onSurfaceVariant,
              ),
              const SizedBox(width: Bosluk.b3),
              Expanded(
                child: Text(
                  Metinler.arsivdePigmentBilgi,
                  style: tema.textTheme.bodyLarge?.copyWith(
                    color: renkler.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Sabit alt çubuk: tam genişlik "Kaydet" (TASARIM 7.4).
class _KaydetCubugu extends StatelessWidget {
  const _KaydetCubugu({required this.kaydediliyor, required this.onPressed});

  final bool kaydediliyor;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final renkler = Theme.of(context).colorScheme;
    return Padding(
      // Klavye açılınca çubuk klavyenin üstüne çıkar.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: renkler.outlineVariant)),
        ),
        child: ColoredBox(
          color: renkler.surface,
          child: SafeArea(
            top: false,
            child: Align(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: Olculer.icerikEnGenis,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(Bosluk.b4),
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(
                        Olculer.butonYuksekligi,
                      ),
                    ),
                    onPressed: kaydediliyor ? null : onPressed,
                    child: kaydediliyor
                        ? Semantics(
                            label: Metinler.kaydediliyor,
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: renkler.onPrimary,
                              ),
                            ),
                          )
                        : const Text(Metinler.kaydet),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Kaydetmeden çıkılsın mı?" onayı (TASARIM 7.4).
class _CikisOnayi extends StatelessWidget {
  const _CikisOnayi();

  @override
  Widget build(BuildContext context) {
    return const _Diyalog(
      baslik: Metinler.kaydetmedenCikBaslik,
      icerik: [Metinler.kaydetmedenCikAciklama],
      onayMetni: Metinler.cik,
    );
  }
}

/// "Pigment arşivlensin mi?" onayı (TASARIM 7.5).
class _ArsivleOnayi extends StatelessWidget {
  const _ArsivleOnayi({required this.pigment, required this.kaydedilmemisVar});

  final Pigment pigment;
  final bool kaydedilmemisVar;

  @override
  Widget build(BuildContext context) {
    return _Diyalog(
      baslik: Metinler.arsivleOnayBaslik,
      icerik: [
        Metinler.arsivleOnayAciklama(pigment.kod, pigment.ad),
        if (kaydedilmemisVar) Metinler.kaydedilmemisUyari,
      ],
      onayMetni: Metinler.arsivle,
    );
  }
}

/// Ortak onay diyaloğu: en çok 400 px, köşe 16, "Vazgeç" varsayılan odak.
/// `true` → onay, `false`/`null` → vazgeç.
class _Diyalog extends StatelessWidget {
  const _Diyalog({
    required this.baslik,
    required this.icerik,
    required this.onayMetni,
  });

  final String baslik;
  final List<String> icerik;
  final String onayMetni;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Kose.kLg),
          ),
          title: Text(baslik),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < icerik.length; i++) ...[
                if (i > 0) const SizedBox(height: Bosluk.b2),
                Text(icerik[i]),
              ],
            ],
          ),
          actions: [
            TextButton(
              autofocus: true,
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text(Metinler.vazgec),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(onayMetni),
            ),
          ],
        ),
      ),
    );
  }
}
