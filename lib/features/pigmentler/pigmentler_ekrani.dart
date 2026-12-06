import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/widgets/bilgi_cubugu.dart';
import 'package:renk_recetesi/core/widgets/bos_durum.dart';
import 'package:renk_recetesi/core/widgets/ekran_basligi.dart';
import 'package:renk_recetesi/core/widgets/hata_durumu.dart';
import 'package:renk_recetesi/core/widgets/icerik_alani.dart';
import 'package:renk_recetesi/core/widgets/yukleniyor.dart';
import 'package:renk_recetesi/features/pigmentler/pigment_liste_satiri.dart';
import 'package:renk_recetesi/features/pigmentler/pigment_saglayicilari.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment_deposu_provider.dart';

/// Pigment listesi (docs/TASARIM.md 7.1, 7.2): etkin pigmentler koda göre,
/// satırda stok anahtarı, sonda arşiv bağlantısı, FAB "Yeni pigment".
class PigmentlerEkrani extends ConsumerStatefulWidget {
  const PigmentlerEkrani({super.key});

  @override
  ConsumerState<PigmentlerEkrani> createState() => _PigmentlerEkraniState();
}

class _PigmentlerEkraniState extends ConsumerState<PigmentlerEkrani> {
  /// Bilgi çubukları bu sayfanın kendi Scaffold'unda (FAB'ın üstünde) çıksın.
  final _mesajci = GlobalKey<ScaffoldMessengerState>();

  /// İyimser stok değerleri: kimlik → ekranda gösterilen değer.
  final Map<String, bool> _iyimserStok = {};

  /// Kaydı süren stok anahtarları; tekrar basış yok sayılır.
  final Set<String> _surenStok = {};

  Future<void> _stokDegistir(Pigment pigment, bool mevcut) async {
    if (_surenStok.contains(pigment.id)) return;
    final yeni = !mevcut;
    setState(() {
      _surenStok.add(pigment.id);
      _iyimserStok[pigment.id] = yeni;
    });
    try {
      await ref
          .read(pigmentDeposuProvider)
          .stokDegistir(pigment.id, stokta: yeni);
      if (!mounted) return;
      // İyimser değer, akış yeni değeri getirene kadar korunur (build'de
      // temizlenir); böylece anahtar bir kare bile eski konuma dönmez.
      setState(() => _surenStok.remove(pigment.id));
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _surenStok.remove(pigment.id);
        _iyimserStok.remove(pigment.id);
      });
      bilgiGoster(_mesajci.currentState, context, Metinler.stokKaydedilemedi);
    }
  }

  /// Akıştan gelen değer iyimser değere ulaştıysa iyimser kaydı siler.
  bool _gosterilenStok(Pigment pigment) {
    final iyimser = _iyimserStok[pigment.id];
    if (iyimser == null) return pigment.stokta;
    if (!_surenStok.contains(pigment.id) && pigment.stokta == iyimser) {
      _iyimserStok.remove(pigment.id);
    }
    return iyimser;
  }

  Future<void> _formuAc(String yol) async {
    final sonuc = await context.push<PigmentFormSonucu>(yol);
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

  /// Bilgi çubuğundaki "Geri al": arşivlenen pigmenti arşivden çıkarır.
  Future<void> _geriAl(String id) async {
    try {
      await ref.read(pigmentDeposuProvider).arsivdenCikar(id);
    } catch (_) {
      if (!mounted) return;
      bilgiGoster(
        _mesajci.currentState,
        context,
        Metinler.pigmentArsivdenCikarilamadi,
      );
    }
  }

  void _arsiviAc() => context.push(Yollar.pigmentArsiv);

  void _yenidenDene() => ref.invalidate(tumPigmentlerProvider);

  @override
  Widget build(BuildContext context) {
    final durum = ref.watch(tumPigmentlerProvider);
    final ekranGenisligi = MediaQuery.sizeOf(context).width;

    final Widget govde;
    if (durum.hasError) {
      govde = HataDurumu(tekrarDene: _yenidenDene);
    } else if (!durum.hasValue) {
      govde = const Yukleniyor();
    } else {
      final tumu = durum.requireValue;
      final etkinler = [
        for (final p in tumu)
          if (!p.arsivlendi) p,
      ];
      final arsivSayisi = tumu.length - etkinler.length;
      govde = _icerik(etkinler, arsivSayisi);
    }

    return ScaffoldMessenger(
      key: _mesajci,
      child: Scaffold(
        appBar: AppBar(
          title: const EkranBasligi(Metinler.pigmentler),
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
            onPressed: () => _formuAc(Yollar.pigmentYeni),
            icon: const Icon(Icons.add),
            label: const Text(Metinler.yeniPigment),
          ),
        ),
      ),
    );
  }

  Widget _icerik(List<Pigment> etkinler, int arsivSayisi) {
    if (etkinler.isEmpty && arsivSayisi == 0) {
      return const BosDurum(
        ikon: Icons.palette_outlined,
        baslik: Metinler.pigmentlerBosBaslik,
        aciklama: Metinler.pigmentlerBosAciklama,
      );
    }
    if (etkinler.isEmpty) {
      // TASARIM 7.1: FAB varken buton konmaması kuralının tek istisnası.
      return BosDurum(
        ikon: Icons.palette_outlined,
        baslik: Metinler.listedePigmentYokBaslik,
        aciklama: Metinler.listedePigmentYokAciklama,
        buton: TextButton(
          onPressed: _arsiviAc,
          child: Text(Metinler.arsivlenenPigmentler(arsivSayisi)),
        ),
      );
    }

    final satirlar = <Widget>[];
    for (var i = 0; i < etkinler.length; i++) {
      final pigment = etkinler[i];
      final stokta = _gosterilenStok(pigment);
      if (i > 0) satirlar.add(const Divider(indent: Bosluk.b4));
      satirlar.add(
        PigmentListeSatiri(
          key: ValueKey(pigment.id),
          pigment: pigment,
          stokta: stokta,
          stokDegistir: () => _stokDegistir(pigment, stokta),
          onTap: () => _formuAc(Yollar.pigmentDuzenle(pigment.id)),
        ),
      );
    }
    if (arsivSayisi > 0) {
      satirlar
        ..add(const Divider(indent: Bosluk.b4))
        ..add(_ArsivBaglantisi(sayi: arsivSayisi, onTap: _arsiviAc));
    }

    return ListView(
      // FAB'ın altında son satır kalmasın.
      padding: const EdgeInsets.only(bottom: 88),
      children: satirlar,
    );
  }
}

/// Listenin sonundaki "Arşivlenen pigmentler (n)" satırı (TASARIM 7.1).
class _ArsivBaglantisi extends StatelessWidget {
  const _ArsivBaglantisi({required this.sayi, required this.onTap});

  final int sayi;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    return Semantics(
      container: true,
      button: true,
      label: Metinler.arsivBaglantiEtiketi(sayi),
      onTap: onTap,
      excludeSemantics: true,
      child: ListTile(
        minTileHeight: 56,
        contentPadding: const EdgeInsets.symmetric(horizontal: Bosluk.b4),
        leading: Icon(
          Icons.inventory_2_outlined,
          size: Olculer.ikon,
          color: renkler.onSurfaceVariant,
        ),
        title: Text(
          Metinler.arsivlenenPigmentler(sayi),
          style: tema.textTheme.bodyLarge?.copyWith(color: renkler.onSurface),
        ),
        trailing: Icon(
          Icons.chevron_right,
          size: Olculer.ikon,
          color: renkler.onSurfaceVariant,
        ),
        onTap: onTap,
      ),
    );
  }
}
