import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:renk_recetesi/core/foto/numune_bolgesi.dart';
import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/renk/renk.dart';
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
import 'package:renk_recetesi/features/fotograflar/fotograf_alani.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_saglayicilari.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf_deposu_provider.dart';

/// Rakamlar alt alta hizalı.
const List<FontFeature> _tabular = [FontFeature.tabularFigures()];

/// Sürükleme sırasında canlı önizleme en çok bu sıklıkta hesaplanır
/// (TASARIM 10.4: ~10 kez/sn); bırakınca kesin değer.
const Duration _onizlemeAraligi = Duration(milliseconds: 100);

/// Ok tuşu / yön düğmesi adımı: kısa kenarın %2'si; Shift ile %10.
const double _kucukAdim = 0.02;
const double _buyukAdim = 0.10;

/// Fotoğraf ekle sihirbazı (docs/TASARIM.md 10.3–10.6): tek rota, üç adım
/// (Numune bölgesi → Zemin → Sonuç ve kaydet).
///
/// Seçilen fotoğraf yalnız bellekte gelir ([bekleyenFotografProvider]);
/// adres doğrudan açılırsa fotoğraf yoktur ve reçete detayına dönülür.
/// Ölçüm hazırlanmış (kaydedilecek) JPEG'in pikselleri üzerinden yapılır.
/// Cihaz L\*a\*b\* hiçbir yerde gösterilmez ve yazılmaz.
class FotografEkleEkrani extends ConsumerStatefulWidget {
  const FotografEkleEkrani({super.key, required this.receteId});

  final String receteId;

  @override
  ConsumerState<FotografEkleEkrani> createState() => _FotografEkleEkraniState();
}

class _FotografEkleEkraniState extends ConsumerState<FotografEkleEkrani> {
  BekleyenFotograf? _foto;

  /// 0: numune bölgesi, 1: zemin, 2: sonuç.
  int _adim = 0;

  KutuBoyutu _boyut = KutuBoyutu.orta;
  late NumuneBolgesi _bolge;
  BolgeSonucu? _bolgeSonucu;
  DateTime _sonOnizleme = DateTime.fromMillisecondsSinceEpoch(0);

  ZeminTuru? _zeminTuru;
  (double, double)? _zemin;
  Srgb? _zeminOnizleme;
  ReferansHatasi? _zeminHatasi;

  ReferansDuzeltmesi _duzeltme = ReferansDuzeltmesi.yok;
  DuzeltmeBilgisi _duzeltmeBilgisi = const Duzeltmesiz();

  bool _anaYap = false;
  bool _dugmelerAcik = false;
  bool _kaydediliyor = false;
  bool _cikisSerbest = false;
  bool _soruAcik = false;

  final FocusNode _alanOdak = FocusNode(debugLabel: 'fotografAlani');
  final FocusNode _baslikOdak = FocusNode(debugLabel: 'adimBasligi');
  late final CikisSorusu _cikisSorusu = _cikisSor;

  // Fotoğraf alanındaki tek parmak.
  int? _isaretci;
  Offset _basNokta = Offset.zero;
  (double, double)? _basMerkez;
  bool _suruklendi = false;
  Rect _fotoDikdortgeni = Rect.zero;

  @override
  void initState() {
    super.initState();
    final foto = ref.read(bekleyenFotografProvider);
    if (foto == null || foto.receteId != widget.receteId) {
      // Web'de adres doğrudan açıldı ya da sayfa yenilendi: sessizce detay.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.go(Yollar.receteDetay(widget.receteId));
      });
      return;
    }
    _foto = foto;
    _bolge = NumuneBolgesi.kare(
      merkezX: 0.5,
      merkezY: 0.5,
      boyut: _boyut,
      genislik: foto.pikseller.genislik,
      yukseklik: foto.pikseller.yukseklik,
    );
    _bolgeSonucu = foto.pikseller.bolgeyiOrnekle(_bolge);
    _alanOdak.addListener(_odakDegisti);
    CikisKorumasi.kaydet(_cikisSorusu);
  }

  @override
  void dispose() {
    CikisKorumasi.kaldir(_cikisSorusu);
    _alanOdak.dispose();
    _baslikOdak.dispose();
    super.dispose();
  }

  void _odakDegisti() => setState(() {});

  // ---------------------------------------------------------------------
  // Çıkış ve adımlar

  /// Uygulama içi geri (AppBar, iOS kaydırma): önceki adım; Adım 1'de soru.
  Future<void> _geriIstendi(bool cikildi, Object? sonuc) async {
    if (cikildi || _cikisSerbest || _kaydediliyor || _soruAcik) return;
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
    if (_kaydediliyor || _soruAcik) return false;
    _soruAcik = true;
    final cik = await _cikisOnayi();
    _soruAcik = false;
    if (cik) _cikisSerbest = true;
    return cik;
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
    setState(() {
      _adim = adim;
      _isaretci = null;
    });
    // Adım değişince odak başlığa (TASARIM 10.10).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _baslikOdak.requestFocus();
    });
  }

  bool get _devamAcik => switch (_adim) {
        0 => true,
        1 => _zeminTuru != null && _zemin != null,
        _ => !_kaydediliyor,
      };

  void _devam() {
    if (!_devamAcik) return;
    switch (_adim) {
      case 0:
        _bolgeyiOlc();
        _adimaGec(1);
      case 1:
        _zeminiDenetle();
      default:
        _kaydet();
    }
  }

  void _zeminiDenetle() {
    final foto = _foto!;
    final tur = _zeminTuru!;
    final (x, y) = _zemin!;
    final ornek = foto.pikseller.zeminOrnegi(x: x, y: y);
    final sonuc = ReferansDuzeltmesi.tekReferansKur(
      zemin: ornek.ortalama,
      tur: tur,
      zeminDoymusOran: ornek.doymusOran,
    );
    switch (sonuc) {
      case ReferansHatali(:final hata):
        setState(() => _zeminHatasi = hata);
      case ReferansGecerli(:final duzeltme):
        _duzeltme = duzeltme;
        _duzeltmeBilgisi = ZeminDuzeltmesi(
          tur: tur,
          zemin: ReferansNoktasi(x: x, y: y, rgb: _kirp(ornek.ortalama)),
        );
        _adimaGec(2);
    }
  }

  /// "Referans yok": düzeltmesiz Adım 3; seçilen tür ve nokta silinir.
  void _referansYok() {
    _zeminTuru = null;
    _zemin = null;
    _zeminOnizleme = null;
    _zeminHatasi = null;
    _duzeltme = ReferansDuzeltmesi.yok;
    _duzeltmeBilgisi = const Duzeltmesiz();
    _adimaGec(2);
  }

  Future<void> _kaydet() async {
    final foto = _foto;
    final sonuc = _bolgeSonucu;
    if (foto == null || sonuc == null || _kaydediliyor) return;
    final mesajci = ScaffoldMessenger.maybeOf(context);
    setState(() => _kaydediliyor = true);
    try {
      await ref.read(fotografDeposuProvider).ekle(
            FotografGirdisi(
              receteId: widget.receteId,
              dosya: foto.hazir,
              bolge: _bolge,
              duzeltme: _duzeltmeBilgisi,
              hamOrtalama: _kirp(sonuc.ortalama),
              fotoLab: fotoLab(sonuc.ortalama, duzeltme: _duzeltme),
              anaYap: _anaYap,
            ),
          );
    } catch (_) {
      if (!mounted) return;
      setState(() => _kaydediliyor = false);
      bilgiGoster(mesajci, context, Metinler.fotografKaydedilemedi);
      return;
    }
    if (!mounted) return;
    _cikisSerbest = true;
    Navigator.of(context).pop(true);
  }

  /// Kayan nokta artığı (ör. 1,0000000000000002) depo denetimini bozmasın.
  static Srgb _kirp(Srgb s) => Srgb(
        s.r.clamp(0.0, 1.0),
        s.g.clamp(0.0, 1.0),
        s.b.clamp(0.0, 1.0),
      );

  // ---------------------------------------------------------------------
  // Bölge ve zemin noktası

  void _bolgeyiOlc() {
    _bolgeSonucu = _foto!.pikseller.bolgeyiOrnekle(_bolge);
    _sonOnizleme = DateTime.now();
  }

  void _bolgeyiTasi(double merkezX, double merkezY, {required bool kesin}) {
    final p = _foto!.pikseller;
    setState(() {
      _bolge = NumuneBolgesi.kare(
        merkezX: merkezX.clamp(0.0, 1.0),
        merkezY: merkezY.clamp(0.0, 1.0),
        boyut: _boyut,
        genislik: p.genislik,
        yukseklik: p.yukseklik,
      );
      if (kesin ||
          DateTime.now().difference(_sonOnizleme) >= _onizlemeAraligi) {
        _bolgeyiOlc();
      }
    });
  }

  void _boyutSec(KutuBoyutu boyut) {
    _boyut = boyut;
    _bolgeyiTasi(_bolge.merkezX, _bolge.merkezY, kesin: true);
  }

  void _zeminKoy(double x, double y) {
    final p = _foto!.pikseller;
    final (rx, ry) = zeminYaricapOrani(p.genislik, p.yukseklik);
    double sinirla(double v, double r) => r >= 0.5 ? 0.5 : v.clamp(r, 1.0 - r);
    final nx = sinirla(x, rx);
    final ny = sinirla(y, ry);
    setState(() {
      _zemin = (nx, ny);
      _zeminHatasi = null;
      _zeminOnizleme = p.zeminOrnegi(x: nx, y: ny).ortalama;
    });
  }

  void _zeminTuruSec(ZeminTuru? tur) => setState(() {
        _zeminTuru = tur;
        _zeminHatasi = null;
      });

  /// Klavye, ekran okuyucu ve yön düğmeleri: kısa kenarın [oran]'ı kadar.
  void _tasi(int yonX, int yonY, double oran) {
    final p = _foto!.pikseller;
    final adim = p.kisaKenar * oran;
    final dx = yonX * adim / p.genislik;
    final dy = yonY * adim / p.yukseklik;
    if (_adim == 0) {
      _bolgeyiTasi(_bolge.merkezX + dx, _bolge.merkezY + dy, kesin: true);
    } else if (_adim == 1) {
      final z = _zemin;
      // Nokta yokken ilk basış noktayı merkeze koyar.
      if (z == null) {
        _zeminKoy(0.5, 0.5);
      } else {
        _zeminKoy(z.$1 + dx, z.$2 + dy);
      }
    }
  }

  (double, double)? _oran(Offset p) {
    final d = _fotoDikdortgeni;
    if (d.isEmpty) return null;
    return (
      ((p.dx - d.left) / d.width).clamp(0.0, 1.0),
      ((p.dy - d.top) / d.height).clamp(0.0, 1.0),
    );
  }

  void _basildi(PointerDownEvent e) {
    if (_isaretci != null || _kaydediliyor) return;
    _isaretci = e.pointer;
    _basNokta = e.localPosition;
    _suruklendi = false;
    _basMerkez = _adim == 0 ? (_bolge.merkezX, _bolge.merkezY) : _zemin;
  }

  void _hareketEtti(PointerMoveEvent e) {
    if (e.pointer != _isaretci) return;
    final fark = e.localPosition - _basNokta;
    if (!_suruklendi && fark.distance < kTouchSlop) return;
    _suruklendi = true;
    final d = _fotoDikdortgeni;
    if (d.isEmpty) return;
    if (_adim == 0) {
      // Kutu parmağın hareketi kadar taşınır (içinden ya da dışından).
      final m = _basMerkez!;
      _bolgeyiTasi(
        m.$1 + fark.dx / d.width,
        m.$2 + fark.dy / d.height,
        kesin: false,
      );
    } else {
      final o = _oran(e.localPosition);
      if (o != null) _zeminKoy(o.$1, o.$2);
    }
  }

  void _birakildi(PointerUpEvent e) {
    if (e.pointer != _isaretci) return;
    _isaretci = null;
    if (_suruklendi) {
      if (_adim == 0) setState(_bolgeyiOlc);
      return;
    }
    // Dokunma: kutunun merkezi / zemin noktası dokunulan yere.
    final o = _oran(e.localPosition);
    if (o == null) return;
    if (_adim == 0) {
      _bolgeyiTasi(o.$1, o.$2, kesin: true);
    } else {
      _zeminKoy(o.$1, o.$2);
    }
  }

  void _iptal(PointerCancelEvent e) {
    if (e.pointer != _isaretci) return;
    _isaretci = null;
    if (_adim == 0) setState(_bolgeyiOlc);
  }

  KeyEventResult _tus(FocusNode node, KeyEvent e) {
    if (e is! KeyDownEvent && e is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final oran =
        HardwareKeyboard.instance.isShiftPressed ? _buyukAdim : _kucukAdim;
    final k = e.logicalKey;
    if (k == LogicalKeyboardKey.arrowUp) {
      _tasi(0, -1, oran);
    } else if (k == LogicalKeyboardKey.arrowDown) {
      _tasi(0, 1, oran);
    } else if (k == LogicalKeyboardKey.arrowLeft) {
      _tasi(-1, 0, oran);
    } else if (k == LogicalKeyboardKey.arrowRight) {
      _tasi(1, 0, oran);
    } else if (k == LogicalKeyboardKey.enter ||
        k == LogicalKeyboardKey.numpadEnter) {
      if (e is KeyDownEvent) _devam();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  // ---------------------------------------------------------------------
  // Görünüm

  @override
  Widget build(BuildContext context) {
    final foto = _foto;
    final ekranGenisligi = MediaQuery.sizeOf(context).width;
    final fotograflar =
        ref.watch(receteFotograflariProvider(widget.receteId)).value;

    return PopScope<Object?>(
      canPop: foto == null || _cikisSerbest,
      onPopInvokedWithResult: _geriIstendi,
      child: Scaffold(
        appBar: AppBar(
          leading: UstSayfaGeriButonu(
            ustYol: Yollar.receteDetay(widget.receteId),
          ),
          title: const EkranBasligi(Metinler.fotografEkle),
          titleSpacing: IcerikAlani.baslikBoslugu(context),
          actionsPadding: EdgeInsets.only(
            right: IcerikAlani.kenarBoslugu(ekranGenisligi) + Bosluk.b2,
          ),
        ),
        body: foto == null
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
                          if (_adim < 2) ...[
                            _fotografAlani(foto, sinir),
                            const SizedBox(height: Bosluk.b3),
                          ],
                          ...switch (_adim) {
                            0 => _bolgeSatirlari(),
                            1 => _zeminSatirlari(),
                            // UI-405: liste gelmeden "ilk" seçilmez.
                            _ => _sonucSatirlari(
                                ilk: fotograflar?.isEmpty,
                              ),
                          },
                        ],
                      ),
                    ),
                  ),
                ),
              ),
        bottomNavigationBar: foto == null
            ? null
            : KaydetCubugu(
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
    );
  }

  Widget _ustBlok() {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    final (baslik, talimat) = switch (_adim) {
      0 => (Metinler.adimBolgeBaslik, Metinler.adimBolgeTalimat),
      1 => (Metinler.adimZeminBaslik, Metinler.adimZeminTalimat),
      _ => (Metinler.adimSonucBaslik, null),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Focus(
          focusNode: _baslikOdak,
          child: MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  Metinler.adim(_adim + 1, 3),
                  style: tema.textTheme.bodySmall?.copyWith(
                    color: renkler.onSurfaceVariant,
                  ),
                ),
                Semantics(
                  header: true,
                  child: Text(baslik, style: tema.textTheme.titleMedium),
                ),
              ],
            ),
          ),
        ),
        if (talimat != null)
          Text(
            talimat,
            style: tema.textTheme.bodyLarge?.copyWith(
              color: renkler.onSurfaceVariant,
            ),
          ),
      ],
    );
  }

  String get _alanEtiketi {
    int yuzde(double v) => (v * 100).round();
    if (_adim == 0) {
      return Metinler.bolgeEtiketi(
        yuzde(_bolge.merkezX),
        yuzde(_bolge.merkezY),
        Metinler.kutuBoyutuAdi(_boyut),
      );
    }
    final z = _zemin;
    return z == null
        ? Metinler.zeminNoktaKonulmadi
        : Metinler.zeminNoktaEtiketi(yuzde(z.$1), yuzde(z.$2));
  }

  Widget _fotografAlani(BekleyenFotograf foto, BoxConstraints sinir) {
    final p = foto.pikseller;
    final icerikGenisligi =
        (sinir.maxWidth.clamp(0.0, Olculer.icerikEnGenis)) - 2 * Bosluk.b4;
    final dogal = icerikGenisligi * p.yukseklik / p.genislik;
    // Kalan yüksekliği doldurur; en az 240, en çok 640 (TASARIM 10.3).
    final enCok = (sinir.maxHeight - 320).clamp(240.0, Olculer.icerikEnGenis);
    final yukseklik = dogal.clamp(240.0, enCok);

    void yon(int x, int y) => _tasi(x, y, _kucukAdim);
    return Semantics(
      container: true,
      liveRegion: true,
      label: _alanEtiketi,
      customSemanticsActions: {
        const CustomSemanticsAction(label: Metinler.yukariTasi): () =>
            yon(0, -1),
        const CustomSemanticsAction(label: Metinler.asagiTasi): () => yon(0, 1),
        const CustomSemanticsAction(label: Metinler.solaTasi): () => yon(-1, 0),
        const CustomSemanticsAction(label: Metinler.sagaTasi): () => yon(1, 0),
      },
      child: Focus(
        focusNode: _alanOdak,
        onKeyEvent: _tus,
        child: RawGestureDetector(
          // Fotoğraf alanındaki sürükleme kaydırmaya verilmez (10.3).
          gestures: {
            EagerGestureRecognizer:
                GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(
              EagerGestureRecognizer.new,
              (_) {},
            ),
          },
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: _basildi,
            onPointerMove: _hareketEtti,
            onPointerUp: _birakildi,
            onPointerCancel: _iptal,
            child: SizedBox(
              height: yukseklik,
              child: LayoutBuilder(
                builder: (context, s) {
                  _fotoDikdortgeni = fotografDikdortgeni(
                    Size(s.maxWidth, s.maxHeight),
                    p.genislik,
                    p.yukseklik,
                  );
                  return ExcludeSemantics(
                    child: FotografGorunumu(
                      bayt: foto.hazir.bayt,
                      genislik: p.genislik,
                      yukseklik: p.yukseklik,
                      bolge: _bolge,
                      bolgeSoluk: _adim == 1,
                      zemin: _adim == 1 ? _zemin : null,
                      odakta: _alanOdak.hasFocus,
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _secenekSatiri(String etiket, Widget secim) {
    final tema = Theme.of(context);
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: Bosluk.b3,
      runSpacing: Bosluk.b2,
      children: [
        ExcludeSemantics(
          child: Text(etiket, style: tema.textTheme.bodyLarge),
        ),
        Semantics(label: etiket, container: true, child: secim),
      ],
    );
  }

  Widget _onizleme(Color? renk, String baslik, {String? alt}) {
    final tema = Theme.of(context);
    return MergeSemantics(
      child: Row(
        children: [
          RenkKutucugu.renk(renk),
          const SizedBox(width: Bosluk.b3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(baslik, style: tema.textTheme.bodyLarge),
                if (alt != null)
                  Text(
                    alt,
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

  List<Widget> _bolgeSatirlari() {
    final tema = Theme.of(context);
    final sonuc = _bolgeSonucu;
    final uyari = switch (sonuc?.uyari) {
      BolgeUyarisi.cokParlak => Metinler.bolgeCokParlak,
      BolgeUyarisi.karisik => Metinler.bolgeKarisik,
      null => null,
    };
    return [
      _secenekSatiri(
        Metinler.kutuBoyutu,
        SegmentedButton<KutuBoyutu>(
          showSelectedIcon: false,
          segments: [
            for (final b in KutuBoyutu.values)
              ButtonSegment(
                value: b,
                label: Text(Metinler.kutuBoyutuAdi(b)),
              ),
          ],
          selected: {_boyut},
          onSelectionChanged: (s) => _boyutSec(s.first),
        ),
      ),
      const SizedBox(height: Bosluk.b3),
      _onizleme(
        sonuc == null ? null : srgbRengi(sonuc.ortalama),
        Metinler.secilenBolgeRengi,
        alt: Metinler.duzeltmedenOnce,
      ),
      if (uyari != null)
        Padding(
          padding: const EdgeInsets.only(top: Bosluk.b2),
          child: Semantics(
            liveRegion: true,
            child: Text(
              uyari,
              style: tema.textTheme.bodySmall?.copyWith(
                color: tema.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ..._dugmeler(),
    ];
  }

  List<Widget> _zeminSatirlari() {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    final hata = switch (_zeminHatasi) {
      ReferansHatasi.zeminCokParlak => Metinler.zeminCokParlak,
      ReferansHatasi.zeminCokKoyu => Metinler.zeminCokKoyu,
      ReferansHatasi.zeminUyumsuz => Metinler.zeminUyumsuz,
      // İki kareli yöntemin hataları bu adımda oluşmaz.
      ReferansHatasi.beyazCokParlak => Metinler.zeminCokParlak,
      ReferansHatasi.referansUyumsuz => Metinler.zeminCokKoyu,
      null => null,
    };
    final tur = _zeminTuru;
    final onizleme = _zeminOnizleme;
    return [
      _secenekSatiri(
        Metinler.zeminTuru,
        SegmentedButton<ZeminTuru>(
          showSelectedIcon: false,
          emptySelectionAllowed: true,
          segments: const [
            ButtonSegment(
              value: ZeminTuru.beyaz,
              label: Text(Metinler.beyazZemin),
            ),
            ButtonSegment(
              value: ZeminTuru.gri,
              label: Text(Metinler.griZemin),
            ),
          ],
          selected: {if (tur != null) tur},
          onSelectionChanged: (s) => _zeminTuruSec(s.isEmpty ? null : s.first),
        ),
      ),
      const SizedBox(height: Bosluk.b1),
      Text(
        Metinler.zeminIpucu,
        style: tema.textTheme.bodySmall?.copyWith(
          color: renkler.onSurfaceVariant,
        ),
      ),
      const SizedBox(height: Bosluk.b3),
      _onizleme(
        onizleme == null ? null : srgbRengi(onizleme),
        Metinler.secilenZemin,
      ),
      if (hata != null)
        Padding(
          padding: const EdgeInsets.only(top: Bosluk.b2),
          child: Semantics(
            liveRegion: true,
            child: Text(
              hata,
              style: tema.textTheme.bodySmall?.copyWith(color: renkler.error),
            ),
          ),
        ),
      ..._dugmeler(),
    ];
  }

  /// "Düğmelerle taşı" ve açılan 2 × 2 yön düğmeleri (TASARIM 10.10).
  List<Widget> _dugmeler() {
    Widget yon(String metin, IconData ikon, int x, int y) => Expanded(
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(Olculer.butonYuksekligi),
            ),
            onPressed: () => _tasi(x, y, _kucukAdim),
            icon: Icon(ikon),
            label: Text(metin),
          ),
        );
    return [
      const SizedBox(height: Bosluk.b2),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          style: TextButton.styleFrom(
            minimumSize: const Size(
              Olculer.butonYuksekligi,
              Olculer.butonYuksekligi,
            ),
          ),
          onPressed: () => setState(() => _dugmelerAcik = !_dugmelerAcik),
          icon: const Icon(Icons.keyboard_outlined),
          label: Text(
            _dugmelerAcik ? Metinler.dugmeleriGizle : Metinler.dugmelerleTasi,
          ),
        ),
      ),
      if (_dugmelerAcik) ...[
        const SizedBox(height: Bosluk.b2),
        Row(
          children: [
            yon(Metinler.yukari, Icons.arrow_upward, 0, -1),
            const SizedBox(width: Bosluk.b2),
            yon(Metinler.asagi, Icons.arrow_downward, 0, 1),
          ],
        ),
        const SizedBox(height: Bosluk.b2),
        Row(
          children: [
            yon(Metinler.sola, Icons.arrow_back, -1, 0),
            const SizedBox(width: Bosluk.b2),
            yon(Metinler.saga, Icons.arrow_forward, 1, 0),
          ],
        ),
      ],
    ];
  }

  /// [ilk]: reçetenin ilk fotoğrafı mı; liste henüz yüklenmediyse ya da
  /// yüklenemediyse `null` (ne metin ne anahtar gösterilir; depo yine ilk
  /// fotoğrafı ana yapar).
  List<Widget> _sonucSatirlari({required bool? ilk}) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    final ikincil = tema.textTheme.bodySmall?.copyWith(
      color: renkler.onSurfaceVariant,
    );
    final sonuc = _bolgeSonucu!;
    final lab = fotoLab(sonuc.ortalama, duzeltme: _duzeltme);
    final duzeltmesiz = _duzeltmeBilgisi is Duzeltmesiz;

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
      Text(duzeltmeEtiketi(_duzeltmeBilgisi), style: ikincil),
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
