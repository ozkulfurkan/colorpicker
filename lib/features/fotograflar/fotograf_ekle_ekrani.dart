import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/veri/kimlik.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/core/router/cikis_korumasi.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/widgets/bilgi_cubugu.dart';
import 'package:renk_recetesi/core/widgets/ekran_basligi.dart';
import 'package:renk_recetesi/core/widgets/geri_butonu.dart';
import 'package:renk_recetesi/core/widgets/icerik_alani.dart';
import 'package:renk_recetesi/core/widgets/kaydet_cubugu.dart';
import 'package:renk_recetesi/core/widgets/onay_diyalogu.dart';
import 'package:renk_recetesi/core/widgets/renk_kutucugu.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_saglayicilari.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf_deposu_provider.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf_deposu.dart';
import 'package:renk_recetesi/features/fotograflar/numune_olcumu.dart';

/// Rakamlar alt alta hizalı.
const List<FontFeature> _tabular = [FontFeature.tabularFigures()];

/// Fotoğraf ekle sihirbazı (docs/TASARIM.md 10.3–10.6): tek rota, üç adım
/// (Numune bölgesi → Zemin → Sonuç ve kaydet). İlk iki adım Renk bul'la
/// ortaktır ([NumuneOlcumu], [OlcumAdimiGovdesi]).
///
/// Seçilen fotoğraf yalnız bellekte gelir ([bekleyenFotografProvider]);
/// adres doğrudan açılırsa fotoğraf yoktur ve reçete detayına dönülür.
/// Ölçüm hazırlanmış (kaydedilecek) JPEG'in pikselleri üzerinden yapılır.
/// Cihaz L\*a\*b\* hiçbir yerde gösterilmez ve yazılmaz.
class FotografEkleEkrani extends ConsumerStatefulWidget {
  const FotografEkleEkrani({
    super.key,
    required this.receteId,
    this.konum = ReceteKonumu.receteler,
  });

  final String receteId;

  /// Detayın açıldığı sekme (geri ve yönlendirme yolları).
  final ReceteKonumu konum;

  @override
  ConsumerState<FotografEkleEkrani> createState() => _FotografEkleEkraniState();
}

class _FotografEkleEkraniState extends ConsumerState<FotografEkleEkrani> {
  BekleyenFotograf? _foto;
  NumuneOlcumu? _olcum;

  /// 0: numune bölgesi, 1: zemin, 2: sonuç.
  int _adim = 0;

  bool _anaYap = false;
  bool _kaydediliyor = false;

  /// Yükleme oranı (yüzde 10'luk adımlarla; TASARIM 15.5). `null`: yükleme
  /// başlamadı.
  int? _yuzde;

  /// Fotoğrafın kimliği bir kez üretilir: bağlantı koparken yeniden
  /// kaydetmede yinelenen fotoğraf oluşmaz (TASARIM 15.4).
  final String _yeniId = yeniKimlik();
  bool _cikisSerbest = false;
  bool _soruAcik = false;

  /// Yükleme sırasında "Durdur" seçildi: sonraki ilerleme bildirimi hata
  /// atar ve depo satırı yazmadan durur (TASARIM 15.5).
  bool _durduruldu = false;

  final FocusNode _baslikOdak = FocusNode(debugLabel: 'adimBasligi');
  late final CikisSorusu _cikisSorusu = _cikisSor;

  @override
  void initState() {
    super.initState();
    final foto = ref.read(bekleyenFotografProvider);
    if (foto == null || foto.receteId != widget.receteId) {
      // Web'de adres doğrudan açıldı ya da sayfa yenilendi: sessizce detay.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.go(widget.konum.detay(widget.receteId));
      });
      return;
    }
    _foto = foto;
    _olcum = NumuneOlcumu(bayt: foto.hazir.bayt, pikseller: foto.pikseller);
    CikisKorumasi.kaydet(_cikisSorusu);
  }

  @override
  void dispose() {
    CikisKorumasi.kaldir(_cikisSorusu);
    _olcum?.dispose();
    _baslikOdak.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------
  // Çıkış ve adımlar

  /// Uygulama içi geri (AppBar, iOS kaydırma): önceki adım; Adım 1'de soru.
  Future<void> _geriIstendi(bool cikildi, Object? sonuc) async {
    if (cikildi || _cikisSerbest || _soruAcik) return;
    if (_kaydediliyor) {
      if (await _yuklemeyiDurdur() && mounted) Navigator.of(context).pop();
      return;
    }
    if (_adim > 0) {
      _adimaGec(_adim - 1);
      return;
    }
    _soruAcik = true;
    final cik = await _cikisOnayi();
    _soruAcik = false;
    if (!cik || !mounted) return;
    _cikisSerbest = true;
    Navigator.of(context).pop();
  }

  /// Web'de tarayıcı geri tuşu / adres değişikliği (`GoRoute.onExit`).
  Future<bool> _cikisSor() async {
    if (_cikisSerbest || _foto == null || !mounted) return true;
    if (_soruAcik) return false;
    if (_kaydediliyor) return _yuklemeyiDurdur();
    _soruAcik = true;
    final cik = await _cikisOnayi();
    _soruAcik = false;
    if (cik) _cikisSerbest = true;
    return cik;
  }

  /// Yükleme sürerken geri: "Yükleme durdurulsun mu?" (15.5). Onaylanırsa
  /// yükleme durdurulur ve ekrandan çıkılabilir.
  Future<bool> _yuklemeyiDurdur() async {
    _soruAcik = true;
    final durdur = await showDialog<bool>(
      context: context,
      builder: (context) => const OnayDiyalogu(
        baslik: Metinler.yuklemeDurdurulsunMu,
        icerik: [Metinler.fotografKaydedilmez],
        onayMetni: Metinler.durdur,
        vazgecMetni: Metinler.devamEt,
      ),
    );
    _soruAcik = false;
    // Soru açıkken yükleme bittiyse ekran zaten kapanıyor.
    if (durdur != true || !_kaydediliyor) return false;
    _durduruldu = true;
    _cikisSerbest = true;
    return true;
  }

  Future<bool> _cikisOnayi() async {
    final cik = await showDialog<bool>(
      context: context,
      builder: (context) => const OnayDiyalogu(
        baslik: Metinler.fotografCikBaslik,
        icerik: [Metinler.fotografCikAciklama],
        onayMetni: Metinler.cik,
      ),
    );
    return cik ?? false;
  }

  void _adimaGec(int adim) {
    setState(() => _adim = adim);
    // Adım değişince odak başlığa (TASARIM 10.10).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _baslikOdak.requestFocus();
    });
  }

  bool get _devamAcik => switch (_adim) {
        0 => true,
        1 => _olcum!.zeminSecildi,
        _ => !_kaydediliyor,
      };

  void _devam() {
    if (!_devamAcik) return;
    switch (_adim) {
      case 0:
        _olcum!.bolgeyiOlc();
        _adimaGec(1);
      case 1:
        if (_olcum!.zeminiDenetle()) _adimaGec(2);
      default:
        _kaydet();
    }
  }

  /// "Referans yok": düzeltmesiz Adım 3; seçilen tür ve nokta silinir.
  void _referansYok() {
    _olcum!.referansYok();
    _adimaGec(2);
  }

  Future<void> _kaydet() async {
    final foto = _foto;
    final olcum = _olcum;
    final sonuc = olcum?.bolgeSonucu;
    if (foto == null || olcum == null || sonuc == null || _kaydediliyor) {
      return;
    }
    final mesajci = ScaffoldMessenger.maybeOf(context);
    setState(() {
      _kaydediliyor = true;
      _yuzde = null;
    });
    try {
      await ref.read(fotografDeposuProvider).ekle(
            FotografGirdisi(
              receteId: widget.receteId,
              dosya: foto.hazir,
              bolge: olcum.bolge,
              duzeltme: olcum.duzeltmeBilgisi,
              hamOrtalama: NumuneOlcumu.kirp(sonuc.ortalama),
              fotoLab: olcum.fotoLabDegeri,
              anaYap: _anaYap,
            ),
            id: _yeniId,
            ilerleme: _ilerledi,
          );
    } catch (hata) {
      if (!mounted || _durduruldu) return;
      setState(() {
        _kaydediliyor = false;
        _yuzde = null;
      });
      switch (hata) {
        case BaglantiYokHatasi() || SunucuHatasi():
          // Ekran ve işaretlenen bölgeler kalır; yeniden denenebilir.
          bilgiGoster(
            mesajci,
            context,
            Metinler.fotografYuklenemedi,
            eylem: SnackBarAction(
              label: Metinler.tekrarDene,
              onPressed: _kaydet,
            ),
          );
        case VeriHatasi(:final mesaj):
          bilgiGoster(mesajci, context, mesaj);
        default:
          bilgiGoster(mesajci, context, Metinler.fotografKaydedilemedi);
      }
      return;
    }
    if (!mounted || _durduruldu) return;
    _cikisSerbest = true;
    Navigator.of(context).pop(true);
  }

  void _ilerledi(double oran) {
    if (_durduruldu) throw const YuklemeDurduruldu();
    if (!mounted) return;
    final yuzde = (oran.clamp(0, 1) * 10).floor() * 10;
    if (yuzde != _yuzde) setState(() => _yuzde = yuzde);
  }

  // ---------------------------------------------------------------------
  // Görünüm

  @override
  Widget build(BuildContext context) {
    final olcum = _olcum;
    final ekranGenisligi = MediaQuery.sizeOf(context).width;
    final fotograflar =
        ref.watch(receteFotograflariProvider(widget.receteId)).value;

    return PopScope<Object?>(
      canPop: olcum == null || _cikisSerbest,
      onPopInvokedWithResult: _geriIstendi,
      child: Scaffold(
        appBar: AppBar(
          leading: UstSayfaGeriButonu(
            ustYol: widget.konum.detay(widget.receteId),
          ),
          title: const EkranBasligi(Metinler.fotografEkle),
          titleSpacing: IcerikAlani.baslikBoslugu(context),
          actionsPadding: EdgeInsets.only(
            right: IcerikAlani.kenarBoslugu(ekranGenisligi) + Bosluk.b2,
          ),
        ),
        body: olcum == null
            ? const SizedBox.shrink()
            : LayoutBuilder(
                builder: (context, sinir) => SingleChildScrollView(
                  child: IcerikAlani(
                    child: Padding(
                      padding: const EdgeInsets.all(Bosluk.b4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _ustBlok(),
                          const SizedBox(height: Bosluk.b3),
                          if (_adim < 2)
                            OlcumAdimiGovdesi(
                              olcum: olcum,
                              adim: _adim == 0
                                  ? OlcumAdimi.bolge
                                  : OlcumAdimi.zemin,
                              sinir: sinir,
                              onDevam: _devam,
                              pasif: _kaydediliyor,
                            )
                          else
                            // UI-405: liste gelmeden "ilk" seçilmez.
                            ..._sonucSatirlari(
                              olcum,
                              ilk: fotograflar?.isEmpty,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
        bottomNavigationBar: olcum == null
            ? null
            : ListenableBuilder(
                listenable: olcum,
                builder: (context, _) => _YuklemeCubugu(
                  yuzde: _kaydediliyor ? _yuzde : null,
                  child: KaydetCubugu(
                    kaydediliyor: _kaydediliyor,
                    metin: _adim == 2 ? Metinler.kaydet : Metinler.devam,
                    onPressed: _devamAcik ? _devam : null,
                    ikincil: _adim == 1
                        ? TextButton(
                            style: TextButton.styleFrom(
                              minimumSize: const Size(
                                Olculer.butonYuksekligi,
                                Olculer.butonYuksekligi,
                              ),
                            ),
                            onPressed: _referansYok,
                            child: const Text(Metinler.referansYok),
                          )
                        : null,
                  ),
                ),
              ),
      ),
    );
  }

  Widget _ustBlok() {
    final (baslik, talimat) = switch (_adim) {
      0 => AdimBasligi.metinler(OlcumAdimi.bolge),
      1 => AdimBasligi.metinler(OlcumAdimi.zemin),
      _ => (Metinler.adimSonucBaslik, null),
    };
    return AdimBasligi(
      odak: _baslikOdak,
      sira: _adim + 1,
      toplam: 3,
      baslik: baslik,
      talimat: talimat,
    );
  }

  /// [ilk]: reçetenin ilk fotoğrafı mı; liste henüz yüklenmediyse ya da
  /// yüklenemediyse `null` (ne metin ne anahtar gösterilir; depo yine ilk
  /// fotoğrafı ana yapar).
  List<Widget> _sonucSatirlari(NumuneOlcumu olcum, {required bool? ilk}) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    final ikincil = tema.textTheme.bodySmall?.copyWith(
      color: renkler.onSurfaceVariant,
    );
    final lab = olcum.fotoLabDegeri;
    final duzeltmesiz = olcum.duzeltmeBilgisi is Duzeltmesiz;

    Widget satir(String etiket, double deger) => Row(
          children: [
            SizedBox(
              width: 48,
              child: Text(etiket, style: tema.textTheme.bodyLarge),
            ),
            SizedBox(
              width: 72,
              child: Text(
                labSayiYaz(deger),
                textAlign: TextAlign.right,
                style: tema.textTheme.bodyLarge?.copyWith(
                  fontFeatures: _tabular,
                ),
              ),
            ),
          ],
        );

    return [
      RenkKutucugu.renk(
        labRengi(lab),
        boyut: 160,
        genislik: double.infinity,
        kose: Kose.kMd,
      ),
      const SizedBox(height: Bosluk.b3),
      Semantics(
        container: true,
        label: fotoLabEtiketiYaz(lab),
        excludeSemantics: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(Metinler.fotoLabBaslik, style: tema.textTheme.titleSmall),
            satir('L*', lab.l),
            satir('a*', lab.a),
            satir('b*', lab.b),
          ],
        ),
      ),
      const SizedBox(height: Bosluk.b2),
      Text(duzeltmeEtiketi(olcum.duzeltmeBilgisi), style: ikincil),
      if (duzeltmesiz) Text(Metinler.duzeltmesizUyari, style: ikincil),
      const SizedBox(height: Bosluk.b4),
      if (ilk == true)
        Text(Metinler.ilkFotografAna, style: ikincil)
      else if (ilk == false)
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text(Metinler.anaFotografYap),
          value: _anaYap,
          onChanged: _kaydediliyor ? null : (v) => setState(() => _anaYap = v),
        ),
      const SizedBox(height: Bosluk.b2),
      Text(Metinler.fotoCihazNotu, style: ikincil),
    ];
  }
}

/// Kaydetme çubuğunun üstünde yükleme ilerlemesi (TASARIM 15.5):
/// belirli `LinearProgressIndicator` ve "Fotoğraf yükleniyor… %40". Ekran
/// okuyucu yalnız başta ve sonda bildirir (her adımı okumaz).
class _YuklemeCubugu extends StatelessWidget {
  const _YuklemeCubugu({required this.yuzde, required this.child});

  final int? yuzde;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final y = yuzde;
    if (y == null) return child;
    final tema = Theme.of(context);
    final metin = Metinler.fotografYukleniyor(y);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding:
              const EdgeInsets.fromLTRB(Bosluk.b4, Bosluk.b2, Bosluk.b4, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: LinearProgressIndicator(
                  value: y / 100,
                  minHeight: 4,
                  color: tema.colorScheme.primary,
                ),
              ),
              const SizedBox(height: Bosluk.b2),
              Semantics(
                liveRegion: y == 0 || y == 100,
                child: Text(metin, style: tema.textTheme.bodySmall),
              ),
            ],
          ),
        ),
        child,
      ],
    );
  }
}
