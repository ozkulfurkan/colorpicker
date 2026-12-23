import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/tek_gezinme.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/widgets/asagi_cek_yenile.dart';
import 'package:renk_recetesi/core/widgets/arsiv_baglanti_satiri.dart';
import 'package:renk_recetesi/core/widgets/bilgi_cubugu.dart';
import 'package:renk_recetesi/core/widgets/bos_durum.dart';
import 'package:renk_recetesi/core/widgets/ekran_basligi.dart';
import 'package:renk_recetesi/core/widgets/geri_butonu.dart';
import 'package:renk_recetesi/core/widgets/hata_durumu.dart';
import 'package:renk_recetesi/core/widgets/icerik_alani.dart';
import 'package:renk_recetesi/core/widgets/yukleniyor.dart';
import 'package:renk_recetesi/features/baz_malzemeler/baz_malzeme_liste_satiri.dart';
import 'package:renk_recetesi/features/baz_malzemeler/baz_malzeme_saglayicilari.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme_deposu_provider.dart';

/// Baz malzeme listesi (docs/TASARIM.md 8.4): etkin kayıtlar koda göre,
/// sonda arşiv bağlantısı, FAB "Yeni baz malzeme". Alt menü yok.
class BazMalzemelerEkrani extends ConsumerStatefulWidget {
  const BazMalzemelerEkrani({super.key});

  @override
  ConsumerState<BazMalzemelerEkrani> createState() =>
      _BazMalzemelerEkraniState();
}

class _BazMalzemelerEkraniState extends ConsumerState<BazMalzemelerEkrani> {
  /// Bilgi çubukları bu sayfanın kendi Scaffold'unda (FAB'ın üstünde) çıksın.
  final _mesajci = GlobalKey<ScaffoldMessengerState>();

  Future<void> _formuAc(String yol) async {
    final sonuc = await TekGezinme.push<BazMalzemeFormSonucu>(context, yol);
    if (!mounted) return;
    if (sonuc == null) return;
    final geriAlId = sonuc.geriAlId;
    bilgiGoster(
      _mesajci.currentState,
      context,
      sonuc.mesaj,
      eylem: geriAlId == null
          ? null
          : SnackBarAction(
              label: Metinler.geriAl,
              onPressed: () => _geriAl(geriAlId),
            ),
    );
  }

  /// Bilgi çubuğundaki "Geri al": arşivlenen kaydı arşivden çıkarır.
  Future<void> _geriAl(String id) async {
    try {
      await ref.read(bazMalzemeDeposuProvider).arsivdenCikar(id);
    } catch (_) {
      if (!mounted) return;
      bilgiGoster(
        _mesajci.currentState,
        context,
        Metinler.bazMalzemeArsivdenCikarilamadi,
      );
    }
  }

  void _arsiviAc() =>
      TekGezinme.push<Object?>(context, Yollar.bazMalzemeArsiv);

  void _yenidenDene() => ref.invalidate(tumBazMalzemelerProvider);

  @override
  Widget build(BuildContext context) {
    final durum = ref.watch(tumBazMalzemelerProvider);
    final ekranGenisligi = MediaQuery.sizeOf(context).width;

    final Widget govde;
    if (durum.hasError) {
      govde = HataDurumu(
        hata: durum.error,
        tekrarDene: _yenidenDene,
        yeniliyor: durum.isLoading,
      );
    } else if (!durum.hasValue) {
      govde = const Yukleniyor();
    } else {
      final tumu = durum.requireValue;
      final etkinler = [
        for (final b in tumu)
          if (!b.arsivlendi) b,
      ];
      govde = _icerik(etkinler, tumu.length - etkinler.length);
    }

    return ScaffoldMessenger(
      key: _mesajci,
      child: Scaffold(
        appBar: AppBar(
          leading: const UstSayfaGeriButonu(ustYol: Yollar.ayarlar),
          title: const EkranBasligi(Metinler.bazMalzemeler),
          titleSpacing: IcerikAlani.baslikBoslugu(context),
        ),
        body: IcerikAlani(child: govde),
        // Geniş ekranda FAB içerik alanının sağ alt köşesine hizalanır.
        floatingActionButton: Padding(
          padding: EdgeInsets.only(
            right: IcerikAlani.kenarBoslugu(ekranGenisligi),
          ),
          child: FloatingActionButton.extended(
            heroTag: null,
            onPressed: () => _formuAc(Yollar.bazMalzemeYeni),
            icon: const Icon(Icons.add),
            label: const Text(Metinler.yeniBazMalzeme),
          ),
        ),
      ),
    );
  }

  Widget _icerik(List<BazMalzeme> etkinler, int arsivSayisi) {
    if (etkinler.isEmpty && arsivSayisi == 0) {
      return const BosDurum(
        ikon: Icons.layers_outlined,
        baslik: Metinler.bazMalzemelerBosBaslik,
        aciklama: Metinler.bazMalzemelerBosAciklama,
      );
    }
    if (etkinler.isEmpty) {
      // TASARIM 8.4: 7.1'deki istisnanın aynısı (arşive başka yol yok).
      return BosDurum(
        ikon: Icons.layers_outlined,
        baslik: Metinler.listedeBazMalzemeYokBaslik,
        aciklama: Metinler.listedeBazMalzemeYokAciklama,
        buton: TextButton(
          onPressed: _arsiviAc,
          child: Text(Metinler.arsivlenenBazMalzemeler(arsivSayisi)),
        ),
      );
    }

    final satirlar = <Widget>[];
    for (var i = 0; i < etkinler.length; i++) {
      final bazMalzeme = etkinler[i];
      if (i > 0) satirlar.add(const Divider(indent: Bosluk.b4));
      satirlar.add(
        BazMalzemeListeSatiri(
          key: ValueKey(bazMalzeme.id),
          bazMalzeme: bazMalzeme,
          onTap: () => _formuAc(Yollar.bazMalzemeDuzenle(bazMalzeme.id)),
        ),
      );
    }
    if (arsivSayisi > 0) {
      satirlar
        ..add(const Divider(indent: Bosluk.b4))
        ..add(
          ArsivBaglantiSatiri(
            metin: Metinler.arsivlenenBazMalzemeler(arsivSayisi),
            etiket: Metinler.bazArsivBaglantiEtiketi(arsivSayisi),
            onTap: _arsiviAc,
          ),
        );
    }

    return AsagiCekYenile(
      mesajci: _mesajci,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        // FAB'ın altında son satır kalmasın.
        padding: const EdgeInsets.only(bottom: 88),
        children: satirlar,
      ),
    );
  }
}
