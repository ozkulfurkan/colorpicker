import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/veri/kimlik.dart';
import 'package:renk_recetesi/core/router/cikis_korumasi.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/veri/girdi_sinirlari.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/core/widgets/arsiv_bilgi_kutusu.dart';
import 'package:renk_recetesi/core/widgets/bilgi_cubugu.dart';
import 'package:renk_recetesi/core/widgets/bos_durum.dart';
import 'package:renk_recetesi/core/widgets/cakisma_karti.dart';
import 'package:renk_recetesi/core/widgets/ekran_basligi.dart';
import 'package:renk_recetesi/core/widgets/hata_durumu.dart';
import 'package:renk_recetesi/core/widgets/icerik_alani.dart';
import 'package:renk_recetesi/core/widgets/kaydet_cubugu.dart';
import 'package:renk_recetesi/core/widgets/onay_diyalogu.dart';
import 'package:renk_recetesi/core/widgets/sayacsiz.dart';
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
              baslik: Metinler.pigment,
              govde: BosDurum(
                ikon: Icons.search_off,
                baslik: Metinler.pigmentBulunamadiBaslik,
                aciklama: Metinler.pigmentBulunamadiAciklama,
                buton: _PigmentlereDonButonu(),
              ),
            )
          : _PigmentFormu(
              key: ValueKey(
                (pigment.id, ref.watch(formKusagiProvider(pigment.id))),
              ),
              baslangic: pigment,
            ),
      loading: () => const _DurumSayfasi(govde: Yukleniyor()),
      error: (hata, iz) => _DurumSayfasi(
        govde: HataDurumu(
          hata: hata,
          yeniliyor: durum.isLoading,
          tekrarDene: () => ref.invalidate(pigmentProvider(id)),
        ),
      ),
    );
  }
}

/// Düzenleme formu yüklenirken, bulunamadığında ya da hata olduğunda.
class _DurumSayfasi extends StatelessWidget {
  const _DurumSayfasi({
    required this.govde,
    this.baslik = Metinler.pigmentiDuzenle,
  });

  final Widget govde;

  /// Bulunamadı sayfasında "Pigment" (UI-106), diğerlerinde
  /// "Pigmenti düzenle".
  final String baslik;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: EkranBasligi(baslik),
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
  final _tedarikciOdak = FocusNode();
  final _fiyatOdak = FocusNode();
  final _isiOdak = FocusNode();
  final _notlarOdak = FocusNode();

  RenkAilesi? _aile;
  PigmentTipi? _tip;
  late bool _stokta;

  late final _Degerler _ilkDegerler;
  bool _degisti = false;

  /// Açılıştaki fiyat metni: kayıtlı değer değişmedikçe ondalık sınırı
  /// yeniden sorulmaz (ör. içe aktarılmış "0,125").
  late final String _ilkFiyat;

  AutovalidateMode _dogrulama = AutovalidateMode.disabled;

  /// Depodan dönen kod çakışması; kod değişince silinir.
  String? _kodHatasi;

  /// Kayıt, arşivleme ya da arşivden çıkarma sürüyor.
  bool _isleniyor = false;

  /// Çıkış onaylandı ya da form kendisi kapanıyor: yeniden sorulmaz.
  bool _cikisSerbest = false;

  /// Çıkış sorusu ekranda (iki kez açılmasın).
  bool _soruAcik = false;

  /// `GoRoute.onExit` için kaydedilen soru (UI-101).
  late final CikisSorusu _cikisSorusu = _cikisSor;

  /// Yeni kaydın kimliği formda bir kez üretilir: bağlantı koparken
  /// "Kaydet"e yeniden basılırsa yinelenen kayıt oluşmaz (TASARIM 15.4).
  final String _yeniId = yeniKimlik();

  /// Kaydetme çakışmaya düştü (TASARIM 15.4): formun üstünde kart.
  bool _cakisma = false;
  final GlobalKey _cakismaAnahtari = GlobalKey();

  void _cakismaGoster() {
    setState(() {
      _isleniyor = false;
      _cakisma = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final kart = _cakismaAnahtari.currentContext;
      if (kart != null) Scrollable.ensureVisible(kart);
    });
  }

  /// "Güncel hâlini yükle": onaydan sonra kayıt yeniden okunur ve form
  /// onunla yeniden kurulur; kayıt yoksa ya da arşivlendiyse üst listeye.
  Future<void> _guncelHaliniYukle() async {
    final eski = widget.baslangic;
    if (eski == null || _isleniyor) return;
    if (!await guncelHaliniYukleOnayi(context) || !mounted) return;
    final id = eski.id;
    final kokMesajci = ScaffoldMessenger.maybeOf(context);
    setState(() => _isleniyor = true);
    try {
      final yeni = await ref.refresh(pigmentProvider(id).future);
      if (!mounted) return;
      _cikisSerbest = true;
      if (yeni == null || yeni.arsivlendi && !eski.arsivlendi) {
        bilgiGoster(kokMesajci, context, Metinler.kayitArtikYok);
        context.go(Yollar.pigmentler);
        return;
      }
      ref.read(formKusagiProvider(id).notifier).yenile();
    } catch (_) {
      if (!mounted) return;
      _cikisSerbest = false;
      setState(() => _isleniyor = false);
      _mesajGoster(Metinler.baglantiYok);
    }
  }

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
    _ilkFiyat = fiyat == null ? '' : fiyatYaz(fiyat);
    _fiyat = TextEditingController(text: _ilkFiyat);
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
    CikisKorumasi.kaydet(_cikisSorusu);
  }

  List<TextEditingController> get _denetleyiciler =>
      [_kod, _ad, _tedarikci, _fiyat, _isi, _notlar];

  @override
  void dispose() {
    CikisKorumasi.kaldir(_cikisSorusu);
    for (final denetleyici in _denetleyiciler) {
      denetleyici.dispose();
    }
    for (final odak in [
      _kodOdak,
      _adOdak,
      _aileOdak,
      _tipOdak,
      _tedarikciOdak,
      _fiyatOdak,
      _isiOdak,
      _notlarOdak,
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

  /// Depodaki kuralın aynısı (B4, B-201): normalleştirilmiş kod denetlenir.
  String? _kodDogrula(String? deger) =>
      kodDenetle(kodNormallestir(deger ?? '')) ?? _kodHatasi;

  String? _adDogrula(String? deger) => adDenetle((deger ?? '').trim());

  String? _tedarikciDogrula(String? deger) => uzunlukDenetle(
        (deger ?? '').trim(),
        Metinler.tedarikci,
        GirdiSinirlari.tedarikciEnCok,
      );

  String? _notlarDogrula(String? deger) => uzunlukDenetle(
        (deger ?? '').trim(),
        Metinler.notlar,
        GirdiSinirlari.notlarEnCok,
      );

  String? _aileDogrula(RenkAilesi? deger) =>
      deger == null ? Metinler.renkAilesiSecin : null;

  String? _tipDogrula(PigmentTipi? deger) =>
      deger == null ? Metinler.tipSecin : null;

  String? _fiyatDogrula(String? deger) {
    final metin = (deger ?? '').trim();
    if (metin.isEmpty) return null;
    final fiyat = fiyatCoz(metin);
    if (fiyat == null) return Metinler.fiyatGecersiz;
    final sinirHatasi = kgFiyatiDenetle(fiyat);
    if (sinirHatasi != null) return sinirHatasi;
    if (metin != _ilkFiyat &&
        fiyatOndalikSayisi(metin) > GirdiSinirlari.kgFiyatiOndalikEnCok) {
      return Metinler.kgFiyatiOndalik;
    }
    return null;
  }

  String? _isiDogrula(String? deger) {
    final metin = (deger ?? '').trim();
    if (metin.isEmpty) return null;
    final isi = sicaklikCoz(metin);
    if (isi == null) return Metinler.sicaklikGecersiz;
    return isiDayanimiDenetle(isi);
  }

  /// Hatalı ilk alana kaydırır ve odak verir.
  void _ilkHatayaOdaklan() {
    final sira = [
      (_kodDogrula(_kod.text), _kodOdak),
      (_adDogrula(_ad.text), _adOdak),
      (_aileDogrula(_aile), _aileOdak),
      (_tipDogrula(_tip), _tipOdak),
      (_tedarikciDogrula(_tedarikci.text), _tedarikciOdak),
      (_fiyatDogrula(_fiyat.text), _fiyatOdak),
      (_isiDogrula(_isi.text), _isiOdak),
      (_notlarDogrula(_notlar.text), _notlarOdak),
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
          ? await depo.ekle(girdi, id: _yeniId)
          : await depo.guncelle(
              duzenlenen.id,
              girdi,
              beklenen: duzenlenen.guncellemeZamani,
            );
      if (!mounted) return;
      _kapat(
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
    } on CakismaHatasi {
      if (!mounted) return;
      _cakismaGoster();
    } on GecersizVeriHatasi catch (hata) {
      // Form denetiminden kaçan depo kuralı: mesaj olduğu gibi gösterilir.
      if (!mounted) return;
      setState(() => _isleniyor = false);
      _mesajGoster(hata.mesaj);
    } catch (hata) {
      if (!mounted) return;
      setState(() => _isleniyor = false);
      _mesajGoster(
        hata is VeriHatasi
            ? Metinler.kaydetmeHatasi(hata)
            : Metinler.pigmentKaydedilemedi,
      );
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
      _kapat(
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
    // Kaydedilmemiş değişiklik varsa "Arşivle"deki uyarının aynısı (UI-203).
    if (_degisti) {
      final onay = await showDialog<bool>(
        context: context,
        builder: (context) => const OnayDiyalogu(
          baslik: Metinler.arsivdenCikarOnayBaslik,
          icerik: [Metinler.kaydedilmemisUyari],
          onayMetni: Metinler.arsivdenCikar,
        ),
      );
      if (onay != true) return;
      if (!mounted) return;
    }
    setState(() => _isleniyor = true);
    try {
      await ref.read(pigmentDeposuProvider).arsivdenCikar(pigment.id);
      if (!mounted) return;
      _kapat(PigmentFormSonucu(Metinler.arsivdenCikarildi(pigment.kod)));
    } catch (_) {
      if (!mounted) return;
      setState(() => _isleniyor = false);
      _mesajGoster(Metinler.pigmentArsivdenCikarilamadi);
    }
  }

  /// Formu kapatır; `onExit` yeniden sormaz.
  void _kapat([PigmentFormSonucu? sonuc]) {
    _cikisSerbest = true;
    Navigator.of(context).pop(sonuc);
  }

  /// Uygulama içi geri (AppBar geri oku, iOS kaydırma): `PopScope`.
  Future<void> _geriIstendi(bool cikildi, Object? sonuc) async {
    if (cikildi || _cikisSerbest || !_degisti) return;
    if (_isleniyor || _soruAcik) return;
    _soruAcik = true;
    final cik = await cikisOnayiSor(context);
    _soruAcik = false;
    if (!cik || !mounted) return;
    _kapat();
  }

  /// Web'de tarayıcı geri tuşu / adres değişikliği: `GoRoute.onExit`.
  Future<bool> _cikisSor() async {
    if (_cikisSerbest || !mounted) return true;
    if (_isleniyor || _soruAcik) return false;
    if (!_degisti) return true;
    _soruAcik = true;
    final cik = await cikisOnayiSor(context);
    _soruAcik = false;
    if (cik) _cikisSerbest = true;
    return cik;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<Object?>(
      canPop: !_degisti && !_isleniyor,
      onPopInvokedWithResult: _geriIstendi,
      child: ScaffoldMessenger(
        key: _mesajci,
        child: KlavyeDuzeni(
          builder: (context, kisa) => Scaffold(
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
                      children: [
                        if (_cakisma) ...[
                          CakismaKarti(
                            key: _cakismaAnahtari,
                            guncelHaliniYukle:
                                _isleniyor ? null : _guncelHaliniYukle,
                          ),
                          const SizedBox(height: Bosluk.b4),
                        ],
                        ..._alanlar(context),
                        if (kisa)
                          KaydetCubugu(
                            kaydediliyor: _isleniyor,
                            onPressed: _kaydet,
                            govdede: true,
                          ),
                        ..._arsivBolumu(context),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            bottomNavigationBar: kisa
                ? null
                : KaydetCubugu(kaydediliyor: _isleniyor, onPressed: _kaydet),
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
        const ArsivBilgiKutusu(Metinler.arsivdePigmentBilgi),
        const SizedBox(height: Bosluk.b4),
      ],
      // 1 Kod
      TextFormField(
        controller: _kod,
        focusNode: _kodOdak,
        enabled: etkin,
        autofocus: !_duzenleme,
        maxLength: GirdiSinirlari.kodEnCok,
        buildCounter: sayacGosterme,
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
        maxLength: GirdiSinirlari.adEnCok,
        buildCounter: sayacGosterme,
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
        focusNode: _tedarikciOdak,
        enabled: etkin,
        maxLength: GirdiSinirlari.tedarikciEnCok,
        buildCounter: sayacGosterme,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.next,
        decoration: const InputDecoration(
          labelText: Metinler.tedarikci,
          helperText: Metinler.istegeBagli,
        ),
        validator: _tedarikciDogrula,
      ),
      const SizedBox(height: Bosluk.b4),
      // 7 Kg fiyatı
      TextFormField(
        controller: _fiyat,
        focusNode: _fiyatOdak,
        enabled: etkin,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textInputAction: TextInputAction.next,
        // Uzunluk sınırı: aşırı uzun rakam dizisi girilmesin (G-201).
        inputFormatters: [LengthLimitingTextInputFormatter(15)],
        decoration: const InputDecoration(
          labelText: Metinler.kgFiyati,
          helperText: Metinler.istegeBagli,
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
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          // 0–500 °C: üç hane yeter; web'de tamsayı taşması da olmaz (G-202).
          LengthLimitingTextInputFormatter(3),
        ],
        decoration: const InputDecoration(
          labelText: Metinler.isiDayanimi,
          helperText: Metinler.istegeBagli,
          suffixText: Metinler.santigrat,
        ),
        validator: _isiDogrula,
      ),
      const SizedBox(height: Bosluk.b4),
      // 9 Notlar
      TextFormField(
        controller: _notlar,
        focusNode: _notlarOdak,
        enabled: etkin,
        maxLength: GirdiSinirlari.notlarEnCok,
        buildCounter: sayacGosterme,
        minLines: 3,
        maxLines: 6,
        keyboardType: TextInputType.multiline,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(
          labelText: Metinler.notlar,
          helperText: Metinler.istegeBagli,
          alignLabelWithHint: true,
        ),
        validator: _notlarDogrula,
      ),
    ];
  }

  /// Arşivle / arşivden çıkar bölümü. Kısa ekranda gövdedeki Kaydet bu
  /// bölümden önce gelir (UI-K7-02, TASARIM 7.4).
  List<Widget> _arsivBolumu(BuildContext context) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    final etkin = !_isleniyor;

    return [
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

/// "Pigment arşivlensin mi?" onayı (TASARIM 7.5).
class _ArsivleOnayi extends StatelessWidget {
  const _ArsivleOnayi({required this.pigment, required this.kaydedilmemisVar});

  final Pigment pigment;
  final bool kaydedilmemisVar;

  @override
  Widget build(BuildContext context) {
    return OnayDiyalogu(
      baslik: Metinler.arsivleOnayBaslik,
      icerik: [
        Metinler.arsivleOnayAciklama(pigment.kod, pigment.ad),
        if (kaydedilmemisVar) Metinler.kaydedilmemisUyari,
      ],
      onayMetni: Metinler.arsivle,
    );
  }
}
