import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/widgets/ekran_basligi.dart';
import 'package:renk_recetesi/core/widgets/geri_butonu.dart';
import 'package:renk_recetesi/core/widgets/icerik_alani.dart';
import 'package:renk_recetesi/core/widgets/kaydet_cubugu.dart';
import 'package:renk_recetesi/features/fotograflar/numune_olcumu.dart';
import 'package:renk_recetesi/features/renk_bul/renk_bul_saglayicilari.dart';
import 'package:renk_recetesi/features/renk_bul/veri/renk_bul.dart';

/// Fotoğraftan renk bul (docs/TASARIM.md 11.3): K3 sihirbazının Numune
/// bölgesi ve Zemin adımları ([OlcumAdimiGovdesi]) aynen; son adımın
/// butonu "Renk bul". Hiçbir şey kaydedilmez: hedef (düzeltilmiş Foto
/// L\*a\*b\* ve zemin türü) bellekteki son aramaya yazılır, fotoğraf
/// bellekten silinir ve sonuçlar açılır.
///
/// Fotoğraf yalnız bellekte gelir ([renkBulFotografiProvider]); adres
/// doğrudan açılırsa yönlendirici Renk bul başlangıcına döndürür.
class RenkBulFotografEkrani extends ConsumerStatefulWidget {
  const RenkBulFotografEkrani({super.key});

  @override
  ConsumerState<RenkBulFotografEkrani> createState() =>
      _RenkBulFotografEkraniState();
}

class _RenkBulFotografEkraniState extends ConsumerState<RenkBulFotografEkrani> {
  NumuneOlcumu? _olcum;
  OlcumAdimi _adim = OlcumAdimi.bolge;
  bool _hesaplaniyor = false;

  final FocusNode _baslikOdak = FocusNode(debugLabel: 'adimBasligi');

  @override
  void initState() {
    super.initState();
    final foto = ref.read(renkBulFotografiProvider);
    if (foto == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.go(Yollar.renkBul);
      });
      return;
    }
    _olcum = NumuneOlcumu(bayt: foto.bayt, pikseller: foto.pikseller);
  }

  @override
  void dispose() {
    _olcum?.dispose();
    _baslikOdak.dispose();
    super.dispose();
  }

  /// Geri (AppBar, iOS kaydırma, tarayıcı): Adım 2'de Adım 1'e; Adım 1'de
  /// onaysız çıkış (kaydedilecek bir şey yok, TASARIM 11.3).
  void _geriIstendi(bool cikildi, Object? sonuc) {
    if (cikildi || _hesaplaniyor) return;
    if (_adim == OlcumAdimi.zemin) _adimaGec(OlcumAdimi.bolge);
  }

  void _adimaGec(OlcumAdimi adim) {
    setState(() => _adim = adim);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _baslikOdak.requestFocus();
    });
  }

  void _devam() {
    final olcum = _olcum;
    if (olcum == null || _hesaplaniyor) return;
    switch (_adim) {
      case OlcumAdimi.bolge:
        olcum.bolgeyiOlc();
        _adimaGec(OlcumAdimi.zemin);
      case OlcumAdimi.zemin:
        if (!olcum.zeminSecildi) return;
        if (olcum.zeminiDenetle()) _bitir(zemin: olcum.zeminTuru);
    }
  }

  void _referansYok() {
    if (_hesaplaniyor) return;
    _olcum!.referansYok();
    _bitir(zemin: null);
  }

  /// Hedefi belleğe yazar, fotoğrafı siler ve sonuçları açar.
  Future<void> _bitir({required ZeminTuru? zemin}) async {
    final olcum = _olcum!;
    setState(() => _hesaplaniyor = true);
    // Buton içi bekleme bir kare görünsün (TASARIM 4.6).
    await Future<void>.delayed(Duration.zero);
    if (!mounted) return;
    final arama = RenkBulAramasi.fotograf(olcum.fotoLabDegeri, zemin: zemin);
    ref.read(sonAramaProvider.notifier).koy(arama);
    ref.read(renkBulFotografiProvider.notifier).temizle();
    context.go(Yollar.renkBulSonuc);
  }

  @override
  Widget build(BuildContext context) {
    final olcum = _olcum;
    final ekranGenisligi = MediaQuery.sizeOf(context).width;
    final (baslik, talimat) = AdimBasligi.metinler(_adim);
    return PopScope<Object?>(
      canPop: olcum == null || (_adim == OlcumAdimi.bolge && !_hesaplaniyor),
      onPopInvokedWithResult: _geriIstendi,
      child: Scaffold(
        appBar: AppBar(
          leading: const UstSayfaGeriButonu(ustYol: Yollar.renkBul),
          title: const EkranBasligi(Metinler.fotograftanRenkBul),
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
                          AdimBasligi(
                            odak: _baslikOdak,
                            sira: _adim.index + 1,
                            toplam: 2,
                            baslik: baslik,
                            talimat: talimat,
                          ),
                          const SizedBox(height: Bosluk.b3),
                          OlcumAdimiGovdesi(
                            olcum: olcum,
                            adim: _adim,
                            sinir: sinir,
                            onDevam: _devam,
                            pasif: _hesaplaniyor,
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
                builder: (context, _) {
                  final zemin = _adim == OlcumAdimi.zemin;
                  return KaydetCubugu(
                    kaydediliyor: _hesaplaniyor,
                    beklemeEtiketi: Metinler.hesaplaniyor,
                    metin: zemin ? Metinler.renkBulButon : Metinler.devam,
                    onPressed: !zemin || olcum.zeminSecildi ? _devam : null,
                    ikincil: zemin
                        ? TextButton(
                            style: TextButton.styleFrom(
                              minimumSize: const Size(
                                Olculer.butonYuksekligi,
                                Olculer.butonYuksekligi,
                              ),
                            ),
                            onPressed: _hesaplaniyor ? null : _referansYok,
                            child: const Text(Metinler.referansYok),
                          )
                        : null,
                  );
                },
              ),
      ),
    );
  }
}
