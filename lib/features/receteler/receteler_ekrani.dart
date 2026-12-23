import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/tek_gezinme.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/widgets/asagi_cek_yenile.dart';
import 'package:renk_recetesi/core/widgets/arsiv_baglanti_satiri.dart';
import 'package:renk_recetesi/core/widgets/bos_durum.dart';
import 'package:renk_recetesi/core/widgets/ekran_basligi.dart';
import 'package:renk_recetesi/core/widgets/hata_durumu.dart';
import 'package:renk_recetesi/core/widgets/icerik_alani.dart';
import 'package:renk_recetesi/core/widgets/renk_kutucugu.dart';
import 'package:renk_recetesi/core/widgets/yukleniyor.dart';
import 'package:renk_recetesi/features/olcumler/veri/eksikler.dart';
import 'package:renk_recetesi/features/oturum/oturum_saglayicilari.dart';
import 'package:renk_recetesi/features/receteler/recete_saglayicilari.dart';
import 'package:renk_recetesi/features/receteler/recete_satiri.dart';
import 'package:renk_recetesi/features/receteler/recete_suzgeci.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';
import 'package:renk_recetesi/features/tasima/tasima_karti.dart';

/// Reçete listesi (docs/TASARIM.md 9.3): arama, üç süzgeç çipi, koda göre
/// satırlar, sonda arşiv bağlantısı, FAB "Yeni reçete". AppBar'ın sağında
/// Ayarlar'a giriş butonu vardır (8.1). İzleyicide FAB ve arşiv yok,
/// boş durum ekleme çağırmaz (15.3).
class RecetelerEkrani extends ConsumerStatefulWidget {
  const RecetelerEkrani({super.key});

  @override
  ConsumerState<RecetelerEkrani> createState() => _RecetelerEkraniState();
}

class _RecetelerEkraniState extends ConsumerState<RecetelerEkrani> {
  late final TextEditingController _arama;

  @override
  void initState() {
    super.initState();
    _arama = TextEditingController(
      text: ref.read(receteSuzgeciProvider).arama,
    );
  }

  @override
  void dispose() {
    _arama.dispose();
    super.dispose();
  }

  ReceteSuzgeciDenetcisi get _suzgec =>
      ref.read(receteSuzgeciProvider.notifier);

  void _ac(String yol) => TekGezinme.push<Object?>(context, yol);

  void _aramayiTemizle() {
    _arama.clear();
    _suzgec.aramaYaz('');
  }

  void _filtreleriTemizle() {
    _arama.clear();
    _suzgec.temizle();
  }

  void _yenidenDene() {
    ref
      ..invalidate(etkinRecetelerProvider)
      ..invalidate(arsivRecetelerProvider);
  }

  @override
  Widget build(BuildContext context) {
    final etkin = ref.watch(etkinRecetelerProvider);
    final arsiv = ref.watch(arsivRecetelerProvider);
    final ekranGenisligi = MediaQuery.sizeOf(context).width;
    final yonetici = ref.watch(yoneticiMiProvider);

    final Widget govde;
    if (etkin.hasError || arsiv.hasError) {
      govde = HataDurumu(
        hata: etkin.error ?? arsiv.error,
        tekrarDene: _yenidenDene,
        yeniliyor: etkin.isLoading || arsiv.isLoading,
      );
    } else if (!etkin.hasValue || !arsiv.hasValue) {
      govde = const Yukleniyor();
    } else {
      // Arşiv yönetim işidir; izleyiciye gösterilmez (15.3).
      govde = _icerik(
        etkin.requireValue,
        yonetici ? arsiv.requireValue.length : 0,
        yonetici: yonetici,
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const EkranBasligi(Metinler.receteler),
        titleSpacing: IcerikAlani.baslikBoslugu(context),
        actionsPadding: EdgeInsets.only(
          right: IcerikAlani.kenarBoslugu(ekranGenisligi) + Bosluk.b2,
        ),
        actions: const [AyarlarButonu()],
      ),
      // Eski yerel veri varsa taşıma kartı listenin üstünde (TASARIM 15.6).
      body: IcerikAlani(
        child: yonetici
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const TasimaKarti(),
                  Expanded(child: govde),
                ],
              )
            : govde,
      ),
      // Geniş ekranda FAB içerik alanının sağ alt köşesine hizalanır.
      floatingActionButton: !yonetici
          ? null
          : Padding(
              padding: EdgeInsets.only(
                right: IcerikAlani.kenarBoslugu(ekranGenisligi),
              ),
              child: FloatingActionButton.extended(
                heroTag: null,
                onPressed: () => _ac(Yollar.receteYeni),
                icon: const Icon(Icons.add),
                label: const Text(Metinler.yeniRecete),
              ),
            ),
    );
  }

  Widget _icerik(
    List<ReceteDetayi> etkinler,
    int arsivSayisi, {
    required bool yonetici,
  }) {
    if (etkinler.isEmpty && arsivSayisi == 0) {
      return BosDurum(
        ikon: Icons.receipt_long_outlined,
        baslik: Metinler.recetelerBosBaslik,
        aciklama: yonetici
            ? Metinler.recetelerBosAciklama
            : Metinler.recetelerIzleyiciBosAciklama,
      );
    }
    if (etkinler.isEmpty) {
      // TASARIM 9.3: FAB varken buton konmaması kuralının istisnası (7.1).
      return BosDurum(
        ikon: Icons.receipt_long_outlined,
        baslik: Metinler.listedeReceteYokBaslik,
        aciklama: Metinler.listedeReceteYokAciklama,
        buton: TextButton(
          onPressed: () => _ac(Yollar.receteArsiv),
          child: Text(Metinler.arsivlenenReceteler(arsivSayisi)),
        ),
      );
    }

    var suzgec = ref.watch(receteSuzgeciProvider);
    final seciliBaz = suzgec.bazMalzemeId;
    if (seciliBaz != null &&
        !etkinler.any((d) => d.recete.bazMalzemeId == seciliBaz)) {
      // Seçili bazın etkin reçetesi kalmadı (ör. arşivlendi): baz süzgeci
      // "Tümü"ye döner (UI-305, KARARLAR).
      suzgec = suzgec.copyWith(bazMalzemeId: () => null);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (ref.read(receteSuzgeciProvider).bazMalzemeId == seciliBaz) {
          _suzgec.bazSec(null);
        }
      });
    }
    final sonuclar = receteleriSuz(etkinler, suzgec);

    final ogeler = <Widget>[
      const SizedBox(height: Bosluk.b2),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: Bosluk.b4),
        child: _AramaKutusu(
          denetleyici: _arama,
          degisti: _suzgec.aramaYaz,
          temizle: _aramayiTemizle,
        ),
      ),
      const SizedBox(height: Bosluk.b2),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: Bosluk.b4),
        child: _FiltreCipleri(suzgec: suzgec, etkinler: etkinler),
      ),
      const SizedBox(height: Bosluk.b2),
    ];

    final hazir = hazirReceteSayisi(etkinler);
    if (yonetici && suzgec.bosMu && hazir < etkinler.length) {
      ogeler.add(
        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: Bosluk.b4),
          minTileHeight: 56,
          leading: const Icon(Icons.checklist),
          title: Text(Metinler.hazirSayaci(etkinler.length, hazir)),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _ac(Yollar.receteEksikler),
        ),
      );
    }

    if (sonuclar.isEmpty) {
      ogeler.add(
        Padding(
          // BosDurum'un kendi 24 px'iyle birlikte üstten 32 px.
          padding: const EdgeInsets.only(top: Bosluk.b2),
          child: suzgec.filtreVar
              ? BosDurum(
                  ikon: Icons.search_off,
                  baslik: Metinler.sonucYok,
                  aciklama: Metinler.filtreSonucYok,
                  buton: TextButton(
                    onPressed: _filtreleriTemizle,
                    child: const Text(Metinler.filtreleriTemizle),
                  ),
                )
              : BosDurum(
                  ikon: Icons.search_off,
                  baslik: Metinler.sonucYok,
                  aciklama: Metinler.aramaSonucYok(suzgec.arama.trim()),
                ),
        ),
      );
    } else {
      for (var i = 0; i < sonuclar.length; i++) {
        final detay = sonuclar[i];
        if (i > 0) ogeler.add(const Divider(indent: 76));
        ogeler.add(
          ReceteSatiri(
            key: ValueKey(detay.recete.id),
            detay: detay,
            onTap: () => _ac(Yollar.receteDetay(detay.recete.id)),
          ),
        );
      }
      // Arama/filtre doluyken arşiv satırı sonuçlara karışmasın.
      if (arsivSayisi > 0 && suzgec.bosMu) {
        ogeler
          ..add(const Divider(indent: Bosluk.b4))
          ..add(
            ArsivBaglantiSatiri(
              metin: Metinler.arsivlenenReceteler(arsivSayisi),
              etiket: Metinler.receteArsivBaglantiEtiketi(arsivSayisi),
              onTap: () => _ac(Yollar.receteArsiv),
            ),
          );
      }
    }

    return AsagiCekYenile(
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        // FAB'ın altında son satır kalmasın.
        padding: const EdgeInsets.only(bottom: 88),
        children: ogeler,
      ),
    );
  }
}

/// Arama kutusu (TASARIM 4.7, 9.3): "×" yalnız metin varken.
class _AramaKutusu extends StatelessWidget {
  const _AramaKutusu({
    required this.denetleyici,
    required this.degisti,
    required this.temizle,
  });

  final TextEditingController denetleyici;
  final ValueChanged<String> degisti;
  final VoidCallback temizle;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: denetleyici,
      builder: (context, deger, _) => SearchBar(
        controller: denetleyici,
        hintText: Metinler.receteAra,
        leading: const Icon(Icons.search),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: Bosluk.b4),
        ),
        onChanged: degisti,
        trailing: [
          if (deger.text.isNotEmpty)
            IconButton(
              tooltip: Metinler.temizle,
              icon: const Icon(Icons.close),
              onPressed: temizle,
            ),
        ],
      ),
    );
  }
}

/// Üç süzgeç çipi (TASARIM 9.3): Baz malzeme ▾, Renk ailesi ▾, Şu an
/// yapılabilir. Açılır çipler yalnız etkin reçetelerde kullanılan değerleri
/// sunar.
class _FiltreCipleri extends ConsumerWidget {
  const _FiltreCipleri({required this.suzgec, required this.etkinler});

  final ReceteSuzgeci suzgec;
  final List<ReceteDetayi> etkinler;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final denetci = ref.read(receteSuzgeciProvider.notifier);
    final bazlar = kullanilanBazlar(etkinler);
    final aileler = kullanilanRenkAileleri(etkinler);

    // Seçili baz her zaman listededir: listede olmayan baz süzgeci
    // "Tümü"ye döndürülür (UI-305).
    String? bazAdi;
    final bazId = suzgec.bazMalzemeId;
    if (bazId != null) {
      for (final b in bazlar) {
        if (b.id == bazId) bazAdi = b.ad;
      }
    }
    final aile = suzgec.renkAilesi;
    final aileAdi = aile == null ? null : Metinler.renkAilesiAdi(aile);

    return Wrap(
      spacing: Bosluk.b2,
      runSpacing: Bosluk.b2,
      children: [
        _AcilirCip(
          etiket: bazAdi == null
              ? Metinler.filtreBaz
              : Metinler.filtreBazSecili(bazAdi),
          ekranOkuyucu: Metinler.filtreBazEtiketi(bazAdi ?? Metinler.tumu),
          secili: bazId != null,
          onTap: () async {
            final secim = await _secimSayfasiAc<String>(
              context,
              baslik: Metinler.bazMalzeme,
              secili: bazId,
              secenekler: [
                for (final b in bazlar) (deger: b.id, ad: b.ad, onIkon: null),
              ],
            );
            if (secim != null) denetci.bazSec(secim.$1);
          },
        ),
        _AcilirCip(
          etiket: aileAdi == null
              ? Metinler.filtreRenk
              : Metinler.filtreRenkSecili(aileAdi),
          ekranOkuyucu: Metinler.filtreRenkEtiketi(aileAdi ?? Metinler.tumu),
          secili: aile != null,
          onTap: () async {
            final secim = await _secimSayfasiAc<RenkAilesi>(
              context,
              baslik: Metinler.renkAilesi,
              secili: aile,
              secenekler: [
                for (final a in aileler)
                  (
                    deger: a,
                    ad: Metinler.renkAilesiAdi(a),
                    onIkon: ExcludeSemantics(
                      child: RenkKutucugu.aile(
                        a,
                        boyut: 24,
                        kose: Kose.kXs,
                        ikonBoyutu: 16,
                      ),
                    ),
                  ),
              ],
            );
            if (secim != null) denetci.renkSec(secim.$1);
          },
        ),
        Semantics(
          button: true,
          toggled: suzgec.yapilabilir,
          label: Metinler.filtreYapilabilirEtiketi,
          excludeSemantics: true,
          onTap: denetci.yapilabilirDegistir,
          child: FilterChip(
            label: const Text(Metinler.filtreYapilabilir),
            selected: suzgec.yapilabilir,
            showCheckmark: true,
            materialTapTargetSize: MaterialTapTargetSize.padded,
            onSelected: (_) => denetci.yapilabilirDegistir(),
          ),
        ),
      ],
    );
  }
}

/// Alt sayfa açan süzgeç çipi; etiketin sonunda aşağı ok.
class _AcilirCip extends StatelessWidget {
  const _AcilirCip({
    required this.etiket,
    required this.ekranOkuyucu,
    required this.secili,
    required this.onTap,
  });

  final String etiket;
  final String ekranOkuyucu;
  final bool secili;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: ekranOkuyucu,
      onTapHint: Metinler.sec,
      onTap: onTap,
      excludeSemantics: true,
      child: FilterChip(
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(child: Text(etiket)),
            Icon(
              Icons.arrow_drop_down,
              size: 18,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ],
        ),
        selected: secili,
        showCheckmark: true,
        materialTapTargetSize: MaterialTapTargetSize.padded,
        onSelected: (_) => onTap(),
      ),
    );
  }
}

typedef _Secenek<T> = ({T deger, String ad, Widget? onIkon});

/// Tek seçimli süzgeç alt sayfası (TASARIM 9.3). İlk seçenek "Tümü".
/// Dokunulan seçenek seçilir ve sayfa kapanır. Kapatılırsa `null`; seçim
/// yapılırsa kayıt (`null` değeri "Tümü").
Future<(T?,)?> _secimSayfasiAc<T extends Object>(
  BuildContext context, {
  required String baslik,
  required T? secili,
  required List<_Secenek<T>> secenekler,
}) async {
  final renkler = Theme.of(context).colorScheme;
  // 0: Tümü, i + 1: secenekler[i].
  final seciliSira =
      secili == null ? 0 : secenekler.indexWhere((s) => s.deger == secili) + 1;
  final sira = await showModalBottomSheet<int>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useRootNavigator: true,
    backgroundColor: renkler.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(Kose.kLg)),
    ),
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 0.6,
    ),
    builder: (context) {
      final tema = Theme.of(context);
      return SafeArea(
        child: RadioGroup<int>(
          groupValue: seciliSira,
          // Seçenekler `toggleable`: zaten seçili seçeneğe dokununca `null`
          // gelir; o da seçimdir, sayfa yine kapanır (UI-302).
          onChanged: (deger) => Navigator.of(context).pop(deger ?? seciliSira),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.only(bottom: Bosluk.b4),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Bosluk.b4,
                  0,
                  Bosluk.b4,
                  Bosluk.b2,
                ),
                child: Semantics(
                  header: true,
                  child: Text(
                    baslik,
                    style: tema.textTheme.titleMedium?.copyWith(
                      color: tema.colorScheme.onSurface,
                    ),
                  ),
                ),
              ),
              const RadioListTile<int>(
                value: 0,
                toggleable: true,
                minTileHeight: 56,
                title: Text(Metinler.tumu),
              ),
              for (final (i, s) in secenekler.indexed)
                RadioListTile<int>(
                  value: i + 1,
                  toggleable: true,
                  minTileHeight: 56,
                  title: s.onIkon == null
                      ? Text(s.ad)
                      : Row(
                          children: [
                            s.onIkon!,
                            const SizedBox(width: Bosluk.b3),
                            Expanded(child: Text(s.ad)),
                          ],
                        ),
                ),
            ],
          ),
        ),
      );
    },
  );
  if (sira == null) return null;
  return (sira == 0 ? null : secenekler[sira - 1].deger,);
}

/// Reçeteler AppBar'ındaki ikon + metinli "Ayarlar" butonu (TASARIM 8.1).
class AyarlarButonu extends StatelessWidget {
  const AyarlarButonu({super.key});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    return TextButton.icon(
      onPressed: () => TekGezinme.push<Object?>(context, Yollar.ayarlar),
      style: TextButton.styleFrom(
        foregroundColor: renkler.onSurface,
        iconColor: renkler.onSurfaceVariant,
        iconSize: 20,
        textStyle: tema.textTheme.labelLarge,
        minimumSize: const Size(
          Olculer.butonYuksekligi,
          Olculer.butonYuksekligi,
        ),
      ),
      icon: const Icon(Icons.settings_outlined),
      label: const Text(Metinler.ayarlar),
    );
  }
}
