import 'package:flutter/gestures.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/foto/fotograf_pikselleri.dart';
import 'package:renk_recetesi/core/foto/numune_bolgesi.dart';
import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/widgets/renk_kutucugu.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_alani.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_saglayicilari.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf.dart';

/// Sürükleme sırasında canlı önizleme en çok bu sıklıkta hesaplanır
/// (TASARIM 10.4: ~10 kez/sn); bırakınca kesin değer.
const Duration _onizlemeAraligi = Duration(milliseconds: 100);

/// Ok tuşu / yön düğmesi adımı: kısa kenarın %2'si; Shift ile %10.
const double _kucukAdim = 0.02;
const double _buyukAdim = 0.10;

/// Ölçüm sihirbazının fotoğraf üzerindeki iki adımı (TASARIM 10.4, 10.5).
enum OlcumAdimi { bolge, zemin }

/// Numune bölgesi ve zemin adımlarının ortak durumu. Fotoğraf ekle
/// sihirbazı (K3, TASARIM 10.3–10.6) ve Renk bul'un "Fotoğraftan" akışı
/// (K4, TASARIM 11.3) aynı durumu ve aynı adım görünümünü
/// ([OlcumAdimiGovdesi]) kullanır; ekranlar yalnız çerçeveyi (başlık, adım
/// sayısı, son adım) belirler.
///
/// Ölçüm [pikseller] üzerinden yapılır; [bayt] yalnız gösterim içindir.
class NumuneOlcumu extends ChangeNotifier {
  NumuneOlcumu({required this.bayt, required this.pikseller}) {
    bolge = NumuneBolgesi.kare(
      merkezX: 0.5,
      merkezY: 0.5,
      boyut: _boyut,
      genislik: pikseller.genislik,
      yukseklik: pikseller.yukseklik,
    );
    _bolgeSonucu = pikseller.bolgeyiOrnekle(bolge);
  }

  /// Gösterilecek (hazırlanmış) JPEG.
  final Uint8List bayt;

  /// [bayt]'ın çözülmüş pikselleri (ölçüm bunlardan yapılır).
  final FotografPikselleri pikseller;

  KutuBoyutu _boyut = KutuBoyutu.orta;
  KutuBoyutu get boyut => _boyut;

  late NumuneBolgesi bolge;
  BolgeSonucu? _bolgeSonucu;

  /// Bölgenin son ölçümü (sürüklerken en çok ~10 kez/sn güncellenir).
  BolgeSonucu? get bolgeSonucu => _bolgeSonucu;
  DateTime _sonOnizleme = DateTime.fromMillisecondsSinceEpoch(0);

  ZeminTuru? _zeminTuru;
  ZeminTuru? get zeminTuru => _zeminTuru;
  (double, double)? _zemin;

  /// Zemin noktası (0–1); konulmadıysa `null`.
  (double, double)? get zemin => _zemin;
  Srgb? _zeminOnizleme;
  Srgb? get zeminOnizleme => _zeminOnizleme;
  ReferansHatasi? _zeminHatasi;
  ReferansHatasi? get zeminHatasi => _zeminHatasi;

  ReferansDuzeltmesi _duzeltme = ReferansDuzeltmesi.yok;
  ReferansDuzeltmesi get duzeltme => _duzeltme;
  DuzeltmeBilgisi _duzeltmeBilgisi = const Duzeltmesiz();
  DuzeltmeBilgisi get duzeltmeBilgisi => _duzeltmeBilgisi;

  bool _dugmelerAcik = false;

  /// "Düğmelerle taşı" açık mı (adımlar arasında korunur).
  bool get dugmelerAcik => _dugmelerAcik;

  /// Zemin adımında "Devam" / "Renk bul" etkin mi.
  bool get zeminSecildi => _zeminTuru != null && _zemin != null;

  /// Düzeltilmiş Foto L\*a\*b\* (bölge ortalaması + seçilen düzeltme).
  Lab get fotoLabDegeri => fotoLab(_bolgeSonucu!.ortalama, duzeltme: _duzeltme);

  /// Kayan nokta artığı (ör. 1,0000000000000002) depo denetimini bozmasın.
  static Srgb kirp(Srgb s) => Srgb(
        s.r.clamp(0.0, 1.0),
        s.g.clamp(0.0, 1.0),
        s.b.clamp(0.0, 1.0),
      );

  void dugmeleriDegistir() {
    _dugmelerAcik = !_dugmelerAcik;
    notifyListeners();
  }

  /// Bölgeyi kesin olarak ölçer (adım geçişinde ve bırakınca).
  void bolgeyiOlc() {
    _bolgeSonucu = pikseller.bolgeyiOrnekle(bolge);
    _sonOnizleme = DateTime.now();
    notifyListeners();
  }

  void bolgeyiTasi(double merkezX, double merkezY, {required bool kesin}) {
    bolge = NumuneBolgesi.kare(
      merkezX: merkezX.clamp(0.0, 1.0),
      merkezY: merkezY.clamp(0.0, 1.0),
      boyut: _boyut,
      genislik: pikseller.genislik,
      yukseklik: pikseller.yukseklik,
    );
    if (kesin ||
        DateTime.now().difference(_sonOnizleme) >= _onizlemeAraligi) {
      bolgeyiOlc();
    } else {
      notifyListeners();
    }
  }

  void boyutSec(KutuBoyutu boyut) {
    _boyut = boyut;
    bolgeyiTasi(bolge.merkezX, bolge.merkezY, kesin: true);
  }

  void zeminKoy(double x, double y) {
    final (rx, ry) = zeminYaricapOrani(pikseller.genislik, pikseller.yukseklik);
    double sinirla(double v, double r) => r >= 0.5 ? 0.5 : v.clamp(r, 1.0 - r);
    final nx = sinirla(x, rx);
    final ny = sinirla(y, ry);
    _zemin = (nx, ny);
    _zeminHatasi = null;
    _zeminOnizleme = pikseller.zeminOrnegi(x: nx, y: ny).ortalama;
    notifyListeners();
  }

  void zeminTuruSec(ZeminTuru? tur) {
    _zeminTuru = tur;
    _zeminHatasi = null;
    notifyListeners();
  }

  /// Klavye, ekran okuyucu ve yön düğmeleri: kısa kenarın [oran]'ı kadar.
  void tasi(OlcumAdimi adim, int yonX, int yonY, double oran) {
    final adimBoyu = pikseller.kisaKenar * oran;
    final dx = yonX * adimBoyu / pikseller.genislik;
    final dy = yonY * adimBoyu / pikseller.yukseklik;
    switch (adim) {
      case OlcumAdimi.bolge:
        bolgeyiTasi(bolge.merkezX + dx, bolge.merkezY + dy, kesin: true);
      case OlcumAdimi.zemin:
        final z = _zemin;
        // Nokta yokken ilk basış noktayı merkeze koyar.
        if (z == null) {
          zeminKoy(0.5, 0.5);
        } else {
          zeminKoy(z.$1 + dx, z.$2 + dy);
        }
    }
  }

  /// Zemin kontrolü (`tekReferansKur`, TASARIM 10.5). Geçerliyse düzeltme
  /// kurulur ve `true` döner; değilse hata gösterilir, adım geçmez.
  bool zeminiDenetle() {
    final tur = _zeminTuru;
    final z = _zemin;
    if (tur == null || z == null) return false;
    final (x, y) = z;
    final ornek = pikseller.zeminOrnegi(x: x, y: y);
    final sonuc = ReferansDuzeltmesi.tekReferansKur(
      zemin: ornek.ortalama,
      tur: tur,
      zeminDoymusOran: ornek.doymusOran,
    );
    switch (sonuc) {
      case ReferansHatali(:final hata):
        _zeminHatasi = hata;
        notifyListeners();
        return false;
      case ReferansGecerli(:final duzeltme):
        _duzeltme = duzeltme;
        _duzeltmeBilgisi = ZeminDuzeltmesi(
          tur: tur,
          zemin: ReferansNoktasi(x: x, y: y, rgb: kirp(ornek.ortalama)),
        );
        notifyListeners();
        return true;
    }
  }

  /// "Referans yok": düzeltmesiz; seçilen tür ve nokta silinir.
  void referansYok() {
    _zeminTuru = null;
    _zemin = null;
    _zeminOnizleme = null;
    _zeminHatasi = null;
    _duzeltme = ReferansDuzeltmesi.yok;
    _duzeltmeBilgisi = const Duzeltmesiz();
    notifyListeners();
  }
}

/// Sihirbaz adımının üst bloğu: "Adım n / toplam", başlık (ekran
/// okuyucuda başlık) ve talimat. [odak] adım değişince başlığa odak için.
class AdimBasligi extends StatelessWidget {
  const AdimBasligi({
    super.key,
    required this.odak,
    required this.sira,
    required this.toplam,
    required this.baslik,
    this.talimat,
  });

  final FocusNode odak;
  final int sira;
  final int toplam;
  final String baslik;
  final String? talimat;

  /// [adim]'ın başlık ve talimat metinleri (TASARIM 10.4, 10.5).
  static (String, String) metinler(OlcumAdimi adim) => switch (adim) {
        OlcumAdimi.bolge => (
            Metinler.adimBolgeBaslik,
            Metinler.adimBolgeTalimat
          ),
        OlcumAdimi.zemin => (
            Metinler.adimZeminBaslik,
            Metinler.adimZeminTalimat
          ),
      };

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    final t = talimat;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Focus(
          focusNode: odak,
          child: MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  Metinler.adim(sira, toplam),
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
        if (t != null)
          Text(
            t,
            style: tema.textTheme.bodyLarge?.copyWith(
              color: renkler.onSurfaceVariant,
            ),
          ),
      ],
    );
  }
}

/// Bölge ya da zemin adımının gövdesi: fotoğraf alanı (dokunma, sürükleme,
/// ok tuşları, ekran okuyucu eylemleri) ve adımın satırları (kutu boyutu /
/// zemin türü, önizleme, uyarı ya da hata, "Düğmelerle taşı").
///
/// [sinir] gövdenin (kaydırma alanının) sınırıdır; fotoğraf alanının
/// yüksekliği buna göre seçilir (TASARIM 10.3). Enter [onDevam]'ı çağırır.
class OlcumAdimiGovdesi extends StatefulWidget {
  const OlcumAdimiGovdesi({
    super.key,
    required this.olcum,
    required this.adim,
    required this.sinir,
    required this.onDevam,
    this.pasif = false,
  });

  final NumuneOlcumu olcum;
  final OlcumAdimi adim;
  final BoxConstraints sinir;
  final VoidCallback onDevam;

  /// Kayıt / hesap sürerken dokunuşlar yok sayılır.
  final bool pasif;

  @override
  State<OlcumAdimiGovdesi> createState() => _OlcumAdimiGovdesiState();
}

class _OlcumAdimiGovdesiState extends State<OlcumAdimiGovdesi> {
  final FocusNode _alanOdak = FocusNode(debugLabel: 'fotografAlani');

  // Fotoğraf alanındaki tek parmak.
  int? _isaretci;
  Offset _basNokta = Offset.zero;
  (double, double)? _basMerkez;
  bool _suruklendi = false;
  Rect _fotoDikdortgeni = Rect.zero;

  NumuneOlcumu get _o => widget.olcum;
  bool get _bolgeAdimi => widget.adim == OlcumAdimi.bolge;

  @override
  void initState() {
    super.initState();
    _alanOdak.addListener(_odakDegisti);
  }

  @override
  void didUpdateWidget(OlcumAdimiGovdesi eski) {
    super.didUpdateWidget(eski);
    if (eski.adim != widget.adim) _isaretci = null;
  }

  @override
  void dispose() {
    _alanOdak.dispose();
    super.dispose();
  }

  void _odakDegisti() => setState(() {});

  (double, double)? _oran(Offset p) {
    final d = _fotoDikdortgeni;
    if (d.isEmpty) return null;
    return (
      ((p.dx - d.left) / d.width).clamp(0.0, 1.0),
      ((p.dy - d.top) / d.height).clamp(0.0, 1.0),
    );
  }

  void _basildi(PointerDownEvent e) {
    if (_isaretci != null || widget.pasif) return;
    _isaretci = e.pointer;
    _basNokta = e.localPosition;
    _suruklendi = false;
    _basMerkez = _bolgeAdimi ? (_o.bolge.merkezX, _o.bolge.merkezY) : _o.zemin;
  }

  void _hareketEtti(PointerMoveEvent e) {
    if (e.pointer != _isaretci) return;
    final fark = e.localPosition - _basNokta;
    if (!_suruklendi && fark.distance < kTouchSlop) return;
    _suruklendi = true;
    final d = _fotoDikdortgeni;
    if (d.isEmpty) return;
    if (_bolgeAdimi) {
      // Kutu parmağın hareketi kadar taşınır (içinden ya da dışından).
      final m = _basMerkez!;
      _o.bolgeyiTasi(
        m.$1 + fark.dx / d.width,
        m.$2 + fark.dy / d.height,
        kesin: false,
      );
    } else {
      final o = _oran(e.localPosition);
      if (o != null) _o.zeminKoy(o.$1, o.$2);
    }
  }

  void _birakildi(PointerUpEvent e) {
    if (e.pointer != _isaretci) return;
    _isaretci = null;
    if (_suruklendi) {
      if (_bolgeAdimi) _o.bolgeyiOlc();
      return;
    }
    // Dokunma: kutunun merkezi / zemin noktası dokunulan yere.
    final o = _oran(e.localPosition);
    if (o == null) return;
    if (_bolgeAdimi) {
      _o.bolgeyiTasi(o.$1, o.$2, kesin: true);
    } else {
      _o.zeminKoy(o.$1, o.$2);
    }
  }

  void _iptal(PointerCancelEvent e) {
    if (e.pointer != _isaretci) return;
    _isaretci = null;
    if (_bolgeAdimi) _o.bolgeyiOlc();
  }

  void _tasi(int x, int y, double oran) => _o.tasi(widget.adim, x, y, oran);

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
      if (e is KeyDownEvent) widget.onDevam();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _o,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _fotografAlani(),
          const SizedBox(height: Bosluk.b3),
          ...switch (widget.adim) {
            OlcumAdimi.bolge => _bolgeSatirlari(),
            OlcumAdimi.zemin => _zeminSatirlari(),
          },
        ],
      ),
    );
  }

  String get _alanEtiketi {
    int yuzde(double v) => (v * 100).round();
    if (_bolgeAdimi) {
      return Metinler.bolgeEtiketi(
        yuzde(_o.bolge.merkezX),
        yuzde(_o.bolge.merkezY),
        Metinler.kutuBoyutuAdi(_o.boyut),
      );
    }
    final z = _o.zemin;
    return z == null
        ? Metinler.zeminNoktaKonulmadi
        : Metinler.zeminNoktaEtiketi(yuzde(z.$1), yuzde(z.$2));
  }

  Widget _fotografAlani() {
    final p = _o.pikseller;
    final sinir = widget.sinir;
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
                      bayt: _o.bayt,
                      genislik: p.genislik,
                      yukseklik: p.yukseklik,
                      bolge: _o.bolge,
                      bolgeSoluk: !_bolgeAdimi,
                      zemin: _bolgeAdimi ? null : _o.zemin,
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
    final sonuc = _o.bolgeSonucu;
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
          selected: {_o.boyut},
          onSelectionChanged: (s) => _o.boyutSec(s.first),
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
    final hata = switch (_o.zeminHatasi) {
      ReferansHatasi.zeminCokParlak => Metinler.zeminCokParlak,
      ReferansHatasi.zeminCokKoyu => Metinler.zeminCokKoyu,
      ReferansHatasi.zeminUyumsuz => Metinler.zeminUyumsuz,
      // İki kareli yöntemin hataları bu adımda oluşmaz.
      ReferansHatasi.beyazCokParlak => Metinler.zeminCokParlak,
      ReferansHatasi.referansUyumsuz => Metinler.zeminCokKoyu,
      null => null,
    };
    final tur = _o.zeminTuru;
    final onizleme = _o.zeminOnizleme;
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
          onSelectionChanged: (s) =>
              _o.zeminTuruSec(s.isEmpty ? null : s.first),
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
          onPressed: _o.dugmeleriDegistir,
          icon: const Icon(Icons.keyboard_outlined),
          label: Text(
            _o.dugmelerAcik ? Metinler.dugmeleriGizle : Metinler.dugmelerleTasi,
          ),
        ),
      ),
      if (_o.dugmelerAcik) ...[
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
}
