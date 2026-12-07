import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/widgets/icerik_alani.dart';
import 'package:renk_recetesi/features/oturum/oturum_saglayicilari.dart';
import 'package:renk_recetesi/features/oturum/veri/oturum.dart';

/// Giriş ekranı (docs/TASARIM.md 15.1): e-posta + parola, "Giriş yap".
/// Kayıt ol ve parolamı unuttum yok. Girişten sonra yönlendirici istenen
/// yola (yoksa Reçeteler'e) götürür.
class GirisEkrani extends ConsumerStatefulWidget {
  const GirisEkrani({super.key});

  @override
  ConsumerState<GirisEkrani> createState() => _GirisEkraniState();
}

class _GirisEkraniState extends ConsumerState<GirisEkrani> {
  final _eposta = TextEditingController();
  final _parola = TextEditingController();
  final _epostaOdak = FocusNode(debugLabel: 'E-posta');
  final _parolaOdak = FocusNode(debugLabel: 'Parola');

  bool _parolaGorunur = false;
  bool _gonderiliyor = false;
  String? _epostaHatasi;
  String? _parolaHatasi;

  /// Hata kartının metni (yalnız hata varsa).
  String? _kart;

  /// Bilgi satırı (oturum sona erdi).
  String? _bilgi;

  @override
  void initState() {
    super.initState();
    final durum = ref.read(oturumProvider);
    _eposta.text = durum.sonEposta ?? '';
    switch (durum.bildirim) {
      case OturumBildirimi.sonaErdi:
        _bilgi = Metinler.oturumSonaErdi;
      case OturumBildirimi.hesapEtkinDegil:
        _kart = Metinler.girisHesapEtkinDegil;
      case null:
        break;
    }
    _eposta.addListener(_alanDegisti);
    _parola.addListener(_alanDegisti);
  }

  String _sonEposta = '';
  String _sonParola = '';

  /// Alanlardan biri değişince kart ve bilgi kaybolur.
  void _alanDegisti() {
    if (_eposta.text == _sonEposta && _parola.text == _sonParola) return;
    _sonEposta = _eposta.text;
    _sonParola = _parola.text;
    if (_kart != null || _bilgi != null) {
      setState(() {
        _kart = null;
        _bilgi = null;
      });
    }
  }

  @override
  void dispose() {
    _eposta.dispose();
    _parola.dispose();
    _epostaOdak.dispose();
    _parolaOdak.dispose();
    super.dispose();
  }

  static String _hataMetni(GirisHatasiTuru tur) => switch (tur) {
        GirisHatasiTuru.yanlisBilgi => Metinler.girisYanlisBilgi,
        GirisHatasiTuru.baglantiYok => Metinler.girisBaglantiYok,
        GirisHatasiTuru.hesapEtkinDegil => Metinler.girisHesapEtkinDegil,
        GirisHatasiTuru.cokFazlaDeneme => Metinler.girisCokFazlaDeneme,
        GirisHatasiTuru.diger => Metinler.girisDiger,
      };

  Future<void> _girisYap() async {
    if (_gonderiliyor) return;
    final eposta = _eposta.text.trim();
    final parola = _parola.text;
    final epostaHatasi = eposta.isEmpty
        ? Metinler.epostaBos
        : (eposta.contains('@') ? null : Metinler.epostaGecersiz);
    final parolaHatasi = parola.isEmpty ? Metinler.parolaBos : null;
    setState(() {
      _epostaHatasi = epostaHatasi;
      _parolaHatasi = parolaHatasi;
    });
    if (epostaHatasi != null) {
      _epostaOdak.requestFocus();
      return;
    }
    if (parolaHatasi != null) {
      _parolaOdak.requestFocus();
      return;
    }
    if (eposta != _eposta.text) _eposta.text = eposta;
    setState(() {
      _gonderiliyor = true;
      _kart = null;
      _bilgi = null;
    });
    try {
      await ref
          .read(oturumProvider.notifier)
          .girisYap(eposta: eposta, parola: parola);
      // iOS anahtar zinciri / tarayıcı "parolayı kaydet" önerir.
      TextInput.finishAutofillContext();
    } on GirisHatasi catch (hata) {
      if (!mounted) return;
      setState(() => _kart = _hataMetni(hata.tur));
    } catch (_) {
      if (!mounted) return;
      setState(() => _kart = Metinler.girisDiger);
    } finally {
      if (mounted) setState(() => _gonderiliyor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    final ikincil = tema.textTheme.bodyLarge?.copyWith(
      color: renkler.onSurfaceVariant,
    );
    final buyukYazi = MediaQuery.textScalerOf(context).scale(10) >= 20;
    final kart = _kart;
    final bilgi = _bilgi;

    return Scaffold(
      body: SafeArea(
        child: IcerikAlani(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(Bosluk.b4),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: AutofillGroup(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: Bosluk.b12),
                      ExcludeSemantics(
                        child: Icon(
                          Icons.palette,
                          size: buyukYazi ? 48 : 72,
                          color: renkler.primary,
                        ),
                      ),
                      const SizedBox(height: Bosluk.b4),
                      Semantics(
                        header: true,
                        child: Text(
                          Metinler.uygulamaAdi,
                          textAlign: TextAlign.center,
                          style: tema.textTheme.headlineSmall,
                        ),
                      ),
                      const SizedBox(height: Bosluk.b2),
                      Text(
                        Metinler.girisAciklama,
                        textAlign: TextAlign.center,
                        style: ikincil,
                      ),
                      if (bilgi != null) ...[
                        const SizedBox(height: Bosluk.b4),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            bilgi,
                            textAlign: TextAlign.center,
                            style: ikincil,
                          ),
                        ),
                      ],
                      const SizedBox(height: Bosluk.b8),
                      TextField(
                        controller: _eposta,
                        focusNode: _epostaOdak,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.email],
                        autocorrect: false,
                        enableSuggestions: false,
                        textCapitalization: TextCapitalization.none,
                        decoration: InputDecoration(
                          labelText: Metinler.eposta,
                          errorText: _epostaHatasi,
                          errorMaxLines: 3,
                        ),
                        onSubmitted: (_) => _parolaOdak.requestFocus(),
                      ),
                      const SizedBox(height: Bosluk.b4),
                      TextField(
                        controller: _parola,
                        focusNode: _parolaOdak,
                        obscureText: !_parolaGorunur,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.password],
                        autocorrect: false,
                        enableSuggestions: false,
                        decoration: InputDecoration(
                          labelText: Metinler.parola,
                          errorText: _parolaHatasi,
                          errorMaxLines: 3,
                          suffixIcon: Padding(
                            padding: const EdgeInsets.only(right: Bosluk.b1),
                            child: Semantics(
                              label: _parolaGorunur
                                  ? Metinler.parolayiGizle
                                  : Metinler.parolayiGoster,
                              button: true,
                              excludeSemantics: true,
                              child: TextButton.icon(
                                style: TextButton.styleFrom(
                                  minimumSize: const Size(
                                    Olculer.butonYuksekligi,
                                    Olculer.butonYuksekligi,
                                  ),
                                ),
                                onPressed: () => setState(
                                  () => _parolaGorunur = !_parolaGorunur,
                                ),
                                icon: Icon(
                                  _parolaGorunur
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                ),
                                label: Text(
                                  _parolaGorunur
                                      ? Metinler.gizle
                                      : Metinler.goster,
                                ),
                              ),
                            ),
                          ),
                        ),
                        onSubmitted: (_) => _girisYap(),
                      ),
                      if (kart != null) ...[
                        const SizedBox(height: Bosluk.b2),
                        _HataKarti(metin: kart),
                      ],
                      const SizedBox(height: Bosluk.b6),
                      SizedBox(
                        height: Olculer.butonYuksekligi,
                        child: FilledButton(
                          onPressed: _gonderiliyor ? null : _girisYap,
                          child: _gonderiliyor
                              ? Semantics(
                                  label: Metinler.yukleniyor,
                                  liveRegion: true,
                                  child: SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: renkler.primary,
                                    ),
                                  ),
                                )
                              : const Text(Metinler.girisYap),
                        ),
                      ),
                      const SizedBox(height: Bosluk.b4),
                      Text(
                        Metinler.parolaUnutulduysa,
                        textAlign: TextAlign.center,
                        style: tema.textTheme.bodySmall?.copyWith(
                          color: renkler.onSurfaceVariant,
                        ),
                      ),
                    ],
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

/// Hata kartı (TASARIM 15.1): `errorContainer` zemin, `error_outline`.
class _HataKarti extends StatelessWidget {
  const _HataKarti({required this.metin});

  final String metin;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    return Semantics(
      liveRegion: true,
      container: true,
      child: Card(
        margin: EdgeInsets.zero,
        color: renkler.errorContainer,
        child: Padding(
          padding: const EdgeInsets.all(Bosluk.b4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.error_outline,
                size: Olculer.ikon,
                color: renkler.onErrorContainer,
              ),
              const SizedBox(width: Bosluk.b3),
              Expanded(
                child: Text(
                  metin,
                  style: tema.textTheme.bodyMedium?.copyWith(
                    color: renkler.onErrorContainer,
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
