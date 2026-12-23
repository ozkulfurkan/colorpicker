import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr/qr.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/core/widgets/bilgi_cubugu.dart';
import 'package:renk_recetesi/core/widgets/hata_durumu.dart';
import 'package:renk_recetesi/core/widgets/icerik_alani.dart';
import 'package:renk_recetesi/core/widgets/yukleniyor.dart';
import 'package:renk_recetesi/features/aktarim/aktarim_bilesenleri.dart'
    show UyariKarti;
import 'package:renk_recetesi/features/oturum/oturum_saglayicilari.dart';
import 'package:renk_recetesi/features/oturum/veri/oturum.dart';
import 'package:renk_recetesi/features/oturum/veri/oturum_deposu_provider.dart';

String _hataMetni(IkinciAdimHatasiTuru tur) => switch (tur) {
      IkinciAdimHatasiTuru.yanlisKod => Metinler.ikinciAdimYanlisKod,
      IkinciAdimHatasiTuru.baglantiYok => Metinler.girisBaglantiYok,
      IkinciAdimHatasiTuru.cokFazlaDeneme => Metinler.girisCokFazlaDeneme,
      IkinciAdimHatasiTuru.diger => Metinler.ikinciAdimDiger,
    };

/// Yazısı sütunun sol kenarında başlayan metin düğmesi.
final ButtonStyle _hizali = TextButton.styleFrom(padding: EdgeInsets.zero);

/// Girişin ikinci adımı (TASARIM 16.1): doğrulama uygulamasındaki kod.
class IkinciAdimKodEkrani extends StatelessWidget {
  const IkinciAdimKodEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return _Iskelet(
      baslik: Metinler.ikinciAdimKodBaslik,
      cocuklar: [
        Text(Metinler.ikinciAdimKodAciklama, style: tema.textTheme.bodyLarge),
        const SizedBox(height: Bosluk.b6),
        const _KodFormu(),
        const SizedBox(height: Bosluk.b4),
        Text(
          Metinler.ikinciAdimTelefonYok,
          style: tema.textTheme.bodySmall?.copyWith(
            color: tema.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// Yöneticinin ilk girişinde bir kez yapılan kurulum (TASARIM 16.2).
class IkinciAdimKurulumEkrani extends ConsumerStatefulWidget {
  const IkinciAdimKurulumEkrani({super.key});

  @override
  ConsumerState<IkinciAdimKurulumEkrani> createState() =>
      _IkinciAdimKurulumEkraniState();
}

class _IkinciAdimKurulumEkraniState
    extends ConsumerState<IkinciAdimKurulumEkrani> {
  IkinciAdimKurulumu? _kurulum;
  Object? _hata;
  bool _yukleniyor = false;

  @override
  void initState() {
    super.initState();
    unawaited(_baslat());
  }

  Future<void> _baslat() async {
    if (_yukleniyor) return;
    _yukleniyor = true;
    if (_hata != null) setState(() {});
    try {
      final kurulum = await ref.read(oturumDeposuProvider).ikinciAdimKur();
      if (!mounted) return;
      setState(() {
        _kurulum = kurulum;
        _hata = null;
      });
    } catch (hata) {
      if (mounted) setState(() => _hata = hata);
    } finally {
      _yukleniyor = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> _uygulamayiAc(String adres) async {
    final mesajci = ScaffoldMessenger.maybeOf(context);
    var acildi = false;
    try {
      final uri = Uri.parse(adres);
      // Sunucudan gelen adres: yalnız doğrulama uygulaması açılabilir.
      acildi = uri.isScheme('otpauth') && await launchUrl(uri);
    } catch (_) {}
    if (acildi || !mounted) return;
    bilgiGoster(mesajci, context, Metinler.ikinciAdimUygulamaYok);
  }

  Future<void> _kopyala(String anahtar) async {
    final mesajci = ScaffoldMessenger.maybeOf(context);
    await Clipboard.setData(ClipboardData(text: anahtar));
    if (!mounted) return;
    bilgiGoster(mesajci, context, Metinler.anahtarKopyalandi);
  }

  @override
  Widget build(BuildContext context) {
    final kurulum = _kurulum;
    if (kurulum == null) {
      return Scaffold(
        body: _hata != null
            ? HataDurumu(
                hata: switch (_hata) {
                  IkinciAdimHatasi(tur: IkinciAdimHatasiTuru.baglantiYok) =>
                    BaglantiYokHatasi(),
                  final hata => hata,
                },
                aciklama: Metinler.sunucuyaUlasilamadi,
                yeniliyor: _yukleniyor,
                tekrarDene: _baslat,
              )
            : const Yukleniyor(),
      );
    }
    final tema = Theme.of(context);
    final govde = tema.textTheme.bodyLarge;
    // Telefonda (tarayıcıda da) kendi ekranı taranamaz: uygulama düğmeyle
    // açılır.
    final telefonda = defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.android;
    return _Iskelet(
      baslik: Metinler.ikinciAdimKurBaslik,
      cocuklar: [
        Text(Metinler.ikinciAdimKurAciklama, style: govde),
        if (kurulum.yenilendi) ...[
          const SizedBox(height: Bosluk.b4),
          const UyariKarti(govde: Metinler.ikinciAdimYenilendi),
        ],
        const SizedBox(height: Bosluk.b6),
        const _AdimBasligi(Metinler.ikinciAdimKurAdim1),
        const SizedBox(height: Bosluk.b2),
        Text(
          telefonda
              ? Metinler.ikinciAdimKurTelefon
              : Metinler.ikinciAdimKurTara,
          style: govde,
        ),
        const SizedBox(height: Bosluk.b4),
        if (telefonda)
          OutlinedButton.icon(
            onPressed: () => _uygulamayiAc(kurulum.adres),
            icon: const Icon(Icons.open_in_new),
            label: const Text(Metinler.ikinciAdimUygulamayiAc),
          )
        else
          Center(child: Karekod(icerik: kurulum.adres)),
        const SizedBox(height: Bosluk.b4),
        Text(
          Metinler.ikinciAdimAnahtar,
          style: tema.textTheme.bodySmall?.copyWith(
            color: tema.colorScheme.onSurfaceVariant,
          ),
        ),
        // Web'de seçilebilir metin adsız bir alan olarak okunurdu (UI-K8-05).
        Semantics(
          label: '${Metinler.ikinciAdimAnahtar}: '
              '${_dortluBol(kurulum.anahtar)}',
          excludeSemantics: true,
          child: SelectableText(_dortluBol(kurulum.anahtar), style: govde),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            style: _hizali,
            onPressed: () => _kopyala(kurulum.anahtar),
            icon: const Icon(Icons.copy_outlined),
            label: const Text(Metinler.kopyala),
          ),
        ),
        const SizedBox(height: Bosluk.b2),
        Text(
          Metinler.ikinciAdimAnahtarSakla,
          style: tema.textTheme.bodySmall?.copyWith(
            color: tema.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: Bosluk.b6),
        const _AdimBasligi(Metinler.ikinciAdimKurAdim2),
        const SizedBox(height: Bosluk.b3),
        const _KodFormu(),
      ],
    );
  }

  /// Anahtar elle yazılırken okunabilsin: "ABCD EFGH …".
  static String _dortluBol(String anahtar) =>
      anahtar.replaceAllMapped(RegExp('.{4}(?=.)'), (m) => '${m[0]} ');
}

/// İki ekranın ortak yerleşimi: giriş ekranıyla aynı 400 px sütun; en altta
/// "Çıkış yap" (başka hesapla girebilmek için).
class _Iskelet extends ConsumerWidget {
  const _Iskelet({required this.baslik, required this.cocuklar});

  final String baslik;
  final List<Widget> cocuklar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: SafeArea(
        child: IcerikAlani(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: Bosluk.b4,
                vertical: Bosluk.b8,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        baslik,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                    const SizedBox(height: Bosluk.b2),
                    ...cocuklar,
                    const SizedBox(height: Bosluk.b4),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        style: _hizali,
                        onPressed: () =>
                            ref.read(oturumProvider.notifier).cikisYap(),
                        child: const Text(Metinler.cikisYap),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AdimBasligi extends StatelessWidget {
  const _AdimBasligi(this.metin);

  final String metin;

  @override
  Widget build(BuildContext context) => Semantics(
        header: true,
        child: Text(metin, style: Theme.of(context).textTheme.titleMedium),
      );
}

/// Kod alanı ve "Doğrula". Altıncı hanede kendiliğinden doğrular.
class _KodFormu extends ConsumerStatefulWidget {
  const _KodFormu();

  @override
  ConsumerState<_KodFormu> createState() => _KodFormuState();
}

class _KodFormuState extends ConsumerState<_KodFormu> {
  static const int _uzunluk = 6;

  final _kod = TextEditingController();
  final _odak = FocusNode(debugLabel: 'Doğrulama kodu');
  bool _gonderiliyor = false;
  String? _hata;

  @override
  void dispose() {
    _kod.dispose();
    _odak.dispose();
    super.dispose();
  }

  void _degisti(String deger) {
    if (_hata != null) setState(() => _hata = null);
    if (deger.length == _uzunluk) unawaited(_dogrula());
  }

  Future<void> _dogrula() async {
    if (_gonderiliyor) return;
    if (_kod.text.length != _uzunluk) {
      setState(() => _hata = Metinler.ikinciAdimKodEksik);
      _odak.requestFocus();
      return;
    }
    setState(() {
      _gonderiliyor = true;
      _hata = null;
    });
    try {
      await ref.read(oturumDeposuProvider).ikinciAdimDogrula(_kod.text);
      if (!mounted) return;
      // Kapı uygulamayı açar; gösterge o ana kadar kalır.
      ref.invalidate(ikinciAdimProvider);
      return;
    } on IkinciAdimHatasi catch (hata) {
      _hataGoster(_hataMetni(hata.tur), hata.tur);
    } catch (_) {
      _hataGoster(Metinler.ikinciAdimDiger, IkinciAdimHatasiTuru.diger);
    }
  }

  void _hataGoster(String metin, IkinciAdimHatasiTuru tur) {
    if (!mounted) return;
    if (tur == IkinciAdimHatasiTuru.yanlisKod) _kod.clear();
    setState(() {
      _gonderiliyor = false;
      _hata = metin;
    });
    _odak.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _kod,
          focusNode: _odak,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.oneTimeCode],
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(_uzunluk),
          ],
          style: tema.textTheme.titleLarge?.copyWith(
            letterSpacing: 4,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
          decoration: InputDecoration(
            labelText: Metinler.ikinciAdimKod,
            errorText: _hata,
            errorMaxLines: 3,
          ),
          onChanged: _degisti,
          // Boş: Enter odağı bırakmaz, eksik kodda yazmaya devam edilir.
          onEditingComplete: () {},
          onSubmitted: (_) => _dogrula(),
        ),
        const SizedBox(height: Bosluk.b4),
        SizedBox(
          height: Olculer.butonYuksekligi,
          child: FilledButton(
            onPressed: _gonderiliyor ? null : _dogrula,
            child: _gonderiliyor
                ? Semantics(
                    label: Metinler.yukleniyor,
                    liveRegion: true,
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: tema.colorScheme.primary,
                      ),
                    ),
                  )
                : const Text(Metinler.ikinciAdimDogrula),
          ),
        ),
      ],
    );
  }
}

/// Karekod: her temada beyaz zemin, siyah kareler (tarayıcılar için), dört
/// modül sessiz bölge.
class Karekod extends StatelessWidget {
  const Karekod({super.key, required this.icerik, this.boyut = 200});

  final String icerik;
  final double boyut;

  @override
  Widget build(BuildContext context) {
    final resim = QrImage(
      QrCode(
        payload: QrPayload.fromString(icerik),
        errorCorrectLevel: QrErrorCorrectLevel.medium,
      ),
    );
    return Semantics(
      label: Metinler.ikinciAdimKarekod,
      image: true,
      child: CustomPaint(
        size: Size.square(boyut),
        painter: _KarekodCizici(resim),
      ),
    );
  }
}

class _KarekodCizici extends CustomPainter {
  const _KarekodCizici(this.resim);

  static const int _sessizBolge = 4;

  final QrImage resim;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    final n = resim.moduleCount;
    final kare = size.width / (n + 2 * _sessizBolge);
    final yol = Path();
    for (var y = 0; y < n; y++) {
      for (var x = 0; x < n; x++) {
        if (!resim.isDark(y, x)) continue;
        yol.addRect(Rect.fromLTWH(
          (x + _sessizBolge) * kare,
          (y + _sessizBolge) * kare,
          kare,
          kare,
        ));
      }
    }
    canvas.drawPath(
      yol,
      Paint()
        ..color = Colors.black
        ..isAntiAlias = false,
    );
  }

  @override
  bool shouldRepaint(_KarekodCizici eski) => eski.resim != resim;
}
