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
import 'package:renk_recetesi/core/widgets/geri_butonu.dart';
import 'package:renk_recetesi/core/widgets/hata_durumu.dart';
import 'package:renk_recetesi/core/widgets/icerik_alani.dart';
import 'package:renk_recetesi/core/widgets/kaydet_cubugu.dart';
import 'package:renk_recetesi/core/widgets/onay_diyalogu.dart';
import 'package:renk_recetesi/core/widgets/sayacsiz.dart';
import 'package:renk_recetesi/core/widgets/yukleniyor.dart';
import 'package:renk_recetesi/features/baz_malzemeler/baz_malzeme_saglayicilari.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme_deposu_provider.dart';

/// Baz malzeme ekleme / düzenleme formu (docs/TASARIM.md 8.6, 8.7).
///
/// [id] yoksa yeni kayıt; varsa depodan yüklenip düzenlenir.
/// Kök gezgindedir: alt menü görünmez.
class BazMalzemeFormuEkrani extends ConsumerWidget {
  const BazMalzemeFormuEkrani({super.key, this.id});

  final String? id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = this.id;
    if (id == null) return const _BazMalzemeFormu();

    final durum = ref.watch(bazMalzemeProvider(id));
    return durum.when(
      data: (bazMalzeme) => bazMalzeme == null
          ? const _DurumSayfasi(
              baslik: Metinler.bazMalzeme,
              govde: BosDurum(
                ikon: Icons.layers_outlined,
                baslik: Metinler.bazMalzemeBulunamadiBaslik,
                aciklama: Metinler.bazMalzemeBulunamadiAciklama,
                buton: _BazMalzemelereDonButonu(),
              ),
            )
          : _BazMalzemeFormu(
              key: ValueKey(
                (bazMalzeme.id, ref.watch(formKusagiProvider(bazMalzeme.id))),
              ),
              baslangic: bazMalzeme,
            ),
      loading: () => const _DurumSayfasi(govde: Yukleniyor()),
      error: (hata, iz) => _DurumSayfasi(
        govde: HataDurumu(
          hata: hata,
          yeniliyor: durum.isLoading,
          tekrarDene: () => ref.invalidate(bazMalzemeProvider(id)),
        ),
      ),
    );
  }
}

/// Düzenleme formu yüklenirken, bulunamadığında ya da hata olduğunda.
class _DurumSayfasi extends StatelessWidget {
  const _DurumSayfasi({
    required this.govde,
    this.baslik = Metinler.bazMalzemeyiDuzenle,
  });

  final Widget govde;

  /// Bulunamadı sayfasında "Baz malzeme" (UI-106).
  final String baslik;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const UstSayfaGeriButonu(ustYol: Yollar.bazMalzemeler),
        title: EkranBasligi(baslik),
        titleSpacing: IcerikAlani.baslikBoslugu(context),
      ),
      body: IcerikAlani(child: govde),
    );
  }
}

class _BazMalzemelereDonButonu extends StatelessWidget {
  const _BazMalzemelereDonButonu();

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: () => context.go(Yollar.bazMalzemeler),
      child: const Text(Metinler.bazMalzemelereDon),
    );
  }
}

/// Formdaki değerlerin anlık görüntüsü (kaydedilmemiş değişiklik denetimi).
typedef _Degerler = (String kod, String ad, BazMalzemeTipi? tip, String notlar);

class _BazMalzemeFormu extends ConsumerStatefulWidget {
  const _BazMalzemeFormu({super.key, this.baslangic});

  /// Düzenlenen kayıt; `null` ise yeni baz malzeme.
  final BazMalzeme? baslangic;

  @override
  ConsumerState<_BazMalzemeFormu> createState() => _BazMalzemeFormuState();
}

class _BazMalzemeFormuState extends ConsumerState<_BazMalzemeFormu> {
  final _formAnahtari = GlobalKey<FormState>();
  final _mesajci = GlobalKey<ScaffoldMessengerState>();

  late final TextEditingController _kod;
  late final TextEditingController _ad;
  late final TextEditingController _notlar;

  final _kodOdak = FocusNode();
  final _adOdak = FocusNode();
  final _tipOdak = FocusNode();
  final _notlarOdak = FocusNode();

  BazMalzemeTipi? _tip;

  late final _Degerler _ilkDegerler;
  bool _degisti = false;

  AutovalidateMode _dogrulama = AutovalidateMode.disabled;

  /// Depodan dönen kod çakışması; kod değişince silinir.
  String? _kodHatasi;

  /// Kayıt, arşivleme ya da arşivden çıkarma sürüyor.
  bool _isleniyor = false;

  /// Yeni kaydın kimliği formda bir kez üretilir: bağlantı koparken
  /// "Kaydet"e yeniden basılırsa yinelenen kayıt oluşmaz (TASARIM 15.4).
  final String _yeniId = yeniKimlik();

  /// Çıkış onaylandı ya da form kendisi kapanıyor: yeniden sorulmaz.
  bool _cikisSerbest = false;

  /// Çıkış sorusu ekranda (iki kez açılmasın).
  bool _soruAcik = false;

  /// `GoRoute.onExit` için kaydedilen soru (UI-101).
  late final CikisSorusu _cikisSorusu = _cikisSor;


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
      final yeni = await ref.refresh(bazMalzemeProvider(id).future);
      if (!mounted) return;
      _cikisSerbest = true;
      if (yeni == null || yeni.arsivlendi && !eski.arsivlendi) {
        bilgiGoster(kokMesajci, context, Metinler.kayitArtikYok);
        context.go(Yollar.bazMalzemeler);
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
    final b = widget.baslangic;
    _kod = TextEditingController(text: b?.kod ?? '');
    _ad = TextEditingController(text: b?.ad ?? '');
    _notlar = TextEditingController(text: b?.notlar ?? '');
    _tip = b?.tip;
    _ilkDegerler = _degerler();
    for (final denetleyici in _denetleyiciler) {
      denetleyici.addListener(_degisiklikDenetle);
    }
    CikisKorumasi.kaydet(_cikisSorusu);
  }

  List<TextEditingController> get _denetleyiciler => [_kod, _ad, _notlar];

  @override
  void dispose() {
    CikisKorumasi.kaldir(_cikisSorusu);
    for (final denetleyici in _denetleyiciler) {
      denetleyici.dispose();
    }
    for (final odak in [_kodOdak, _adOdak, _tipOdak, _notlarOdak]) {
      odak.dispose();
    }
    super.dispose();
  }

  _Degerler _degerler() => (_kod.text, _ad.text, _tip, _notlar.text);

  void _degisiklikDenetle() {
    final degisti = _degerler() != _ilkDegerler;
    if (degisti != _degisti) setState(() => _degisti = degisti);
  }

  // Doğrulama (TASARIM 8.6).

  /// Depodaki kuralın aynısı (B4, B-201): normalleştirilmiş kod denetlenir.
  String? _kodDogrula(String? deger) =>
      kodDenetle(kodNormallestir(deger ?? '')) ?? _kodHatasi;

  String? _adDogrula(String? deger) => adDenetle((deger ?? '').trim());

  String? _notlarDogrula(String? deger) => uzunlukDenetle(
        (deger ?? '').trim(),
        Metinler.notlar,
        GirdiSinirlari.notlarEnCok,
      );

  String? _tipDogrula(BazMalzemeTipi? deger) =>
      deger == null ? Metinler.tipSecin : null;

  /// Hatalı ilk alana kaydırır ve odak verir.
  void _ilkHatayaOdaklan() {
    final sira = [
      (_kodDogrula(_kod.text), _kodOdak),
      (_adDogrula(_ad.text), _adOdak),
      (_tipDogrula(_tip), _tipOdak),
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

  /// Formu kapatır; `onExit` yeniden sormaz.
  void _kapat([BazMalzemeFormSonucu? sonuc]) {
    _cikisSerbest = true;
    Navigator.of(context).pop(sonuc);
  }

  Future<void> _kaydet() async {
    if (_isleniyor) return;
    final form = _formAnahtari.currentState;
    if (form == null) return;
    setState(() => _dogrulama = AutovalidateMode.onUserInteraction);
    if (!form.validate()) {
      _ilkHatayaOdaklan();
      return;
    }

    final girdi = BazMalzemeGirdisi(
      kod: _kod.text,
      ad: _ad.text,
      tip: _tip!,
      notlar: _notlar.text,
    );
    final depo = ref.read(bazMalzemeDeposuProvider);
    final duzenlenen = widget.baslangic;

    setState(() => _isleniyor = true);
    try {
      final bazMalzeme = duzenlenen == null
          ? await depo.ekle(girdi, id: _yeniId)
          : await depo.guncelle(
              duzenlenen.id,
              girdi,
              beklenen: duzenlenen.guncellemeZamani,
            );
      if (!mounted) return;
      _kapat(
        BazMalzemeFormSonucu(
          duzenlenen == null
              ? Metinler.eklendi(bazMalzeme.kod)
              : Metinler.kaydedildi(bazMalzeme.kod),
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
            : Metinler.bazMalzemeKaydedilemedi,
      );
    }
  }

  Future<void> _arsivle() async {
    final bazMalzeme = widget.baslangic;
    if (bazMalzeme == null || _isleniyor) return;
    final onay = await showDialog<bool>(
      context: context,
      builder: (context) => OnayDiyalogu(
        baslik: Metinler.bazArsivleOnayBaslik,
        icerik: [
          Metinler.bazArsivleOnayAciklama(bazMalzeme.kod, bazMalzeme.ad),
          if (_degisti) Metinler.kaydedilmemisUyari,
        ],
        onayMetni: Metinler.arsivle,
      ),
    );
    if (onay != true) return;
    if (!mounted) return;

    setState(() => _isleniyor = true);
    try {
      await ref.read(bazMalzemeDeposuProvider).arsivle(bazMalzeme.id);
      if (!mounted) return;
      _kapat(
        BazMalzemeFormSonucu(
          Metinler.arsivlendi(bazMalzeme.kod),
          geriAlId: bazMalzeme.id,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isleniyor = false);
      _mesajGoster(Metinler.bazMalzemeArsivlenemedi);
    }
  }

  Future<void> _arsivdenCikar() async {
    final bazMalzeme = widget.baslangic;
    if (bazMalzeme == null || _isleniyor) return;
    // Kaydedilmemiş değişiklik varsa "Arşivle"deki uyarının aynısı (UI-203).
    if (_degisti) {
      final onay = await showDialog<bool>(
        context: context,
        builder: (context) => const OnayDiyalogu(
          baslik: Metinler.bazArsivdenCikarOnayBaslik,
          icerik: [Metinler.kaydedilmemisUyari],
          onayMetni: Metinler.arsivdenCikar,
        ),
      );
      if (onay != true) return;
      if (!mounted) return;
    }
    setState(() => _isleniyor = true);
    try {
      await ref.read(bazMalzemeDeposuProvider).arsivdenCikar(bazMalzeme.id);
      if (!mounted) return;
      _kapat(BazMalzemeFormSonucu(Metinler.arsivdenCikarildi(bazMalzeme.kod)));
    } catch (_) {
      if (!mounted) return;
      setState(() => _isleniyor = false);
      _mesajGoster(Metinler.bazMalzemeArsivdenCikarilamadi);
    }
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
              leading: const UstSayfaGeriButonu(ustYol: Yollar.bazMalzemeler),
              title: EkranBasligi(
                _duzenleme
                    ? Metinler.bazMalzemeyiDuzenle
                    : Metinler.yeniBazMalzeme,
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
    final secinStili =
        tema.textTheme.bodyLarge?.copyWith(color: renkler.onSurfaceVariant);

    return [
      if (_arsivde) ...[
        const ArsivBilgiKutusu(Metinler.arsivdeBazMalzemeBilgi),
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
          hintText: Metinler.bazKodOrnek,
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
          hintText: Metinler.bazAdOrnek,
        ),
        validator: _adDogrula,
      ),
      const SizedBox(height: Bosluk.b4),
      // 3 Tip
      DropdownButtonFormField<BazMalzemeTipi>(
        initialValue: _tip,
        focusNode: _tipOdak,
        isExpanded: true,
        hint: Text(Metinler.secin, style: secinStili),
        decoration: const InputDecoration(labelText: Metinler.tip),
        items: [
          for (final tip in BazMalzemeTipi.values)
            DropdownMenuItem(
              value: tip,
              child: Text(Metinler.bazMalzemeTipiAdi(tip)),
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
      const SizedBox(height: Bosluk.b4),
      // 4 Notlar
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
            Metinler.bazArsivleAciklama,
            style: tema.textTheme.bodySmall?.copyWith(
              color: renkler.onSurfaceVariant,
            ),
          ),
        ],
      ],
    ];
  }
}
