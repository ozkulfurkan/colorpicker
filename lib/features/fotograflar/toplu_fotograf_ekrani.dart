import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/dosya/gecici_kopya.dart';
import 'package:renk_recetesi/core/foto/fotograf_hazirlama.dart';
import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/core/router/cikis_korumasi.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/core/widgets/bilgi_cubugu.dart';
import 'package:renk_recetesi/core/widgets/ekran_basligi.dart';
import 'package:renk_recetesi/core/widgets/geri_butonu.dart';
import 'package:renk_recetesi/core/widgets/hata_durumu.dart';
import 'package:renk_recetesi/core/widgets/icerik_alani.dart';
import 'package:renk_recetesi/core/widgets/kaydet_cubugu.dart';
import 'package:renk_recetesi/core/widgets/onay_diyalogu.dart';
import 'package:renk_recetesi/core/widgets/yukleniyor.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_saglayicilari.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_secici.dart';
import 'package:renk_recetesi/features/fotograflar/numune_olcumu.dart';
import 'package:renk_recetesi/features/fotograflar/toplu_fotograf.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf_deposu.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf_deposu_provider.dart';
import 'package:renk_recetesi/features/receteler/recete_saglayicilari.dart';
import 'package:renk_recetesi/features/receteler/recete_suzgeci.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';

/// Toplu fotoğraf (TASARIM 17.8): birden çok kartela fotoğrafı seçilir,
/// dosya adı reçete koduysa kendiliğinden eşleşir, kalanları kullanıcı
/// listeden seçer; ön izlemeden sonra sırayla yüklenir.
class TopluFotografEkrani extends ConsumerStatefulWidget {
  const TopluFotografEkrani({super.key});

  /// Hazır fotoğraflar yüklenene kadar bellekte durur: adet ve toplam bayt
  /// sınırı.
  static const int enCokFotograf = 100;
  static const int enCokBayt = 60 * 1024 * 1024;

  @override
  ConsumerState<TopluFotografEkrani> createState() =>
      _TopluFotografEkraniState();
}

class _TopluFotografEkraniState extends ConsumerState<TopluFotografEkrani> {
  final List<TopluFotografSatiri> _satirlar = [];

  /// Hazırlanan ya da yüklenen: (yapılan, toplam).
  (int, int)? _hazirlaniyor;
  (int, int)? _yukleniyor;
  int _secilen = 0;
  int _cikarilan = 0;
  bool _durdur = false;
  bool _soruAcik = false;
  bool _cikisSerbest = false;

  late final CikisSorusu _soru = _cikisSor;

  @override
  void initState() {
    super.initState();
    CikisKorumasi.kaydet(_soru);
  }

  @override
  void dispose() {
    _durdur = true;
    CikisKorumasi.kaldir(_soru);
    super.dispose();
  }

  bool get _mesgul => _hazirlaniyor != null || _yukleniyor != null;
  int get _yuklenebilir => _satirlar.where((s) => s.yuklenebilir).length;
  int get _yuklenen => _satirlar.where((s) => s.yuklendi).length;

  /// Kaybolacak iş yoksa sorulmaz.
  bool get _cikisGuvenli =>
      _cikisSerbest || (!_mesgul && _satirlar.every((s) => !s.yuklenebilir));

  Future<bool> _cikisSor() async {
    if (_cikisGuvenli || !mounted) return true;
    if (_soruAcik) return false;
    _soruAcik = true;
    final cik = await showDialog<bool>(
      context: context,
      builder: (_) => const OnayDiyalogu(
        baslik: Metinler.fotografCikBaslik,
        icerik: [Metinler.topluCikAciklama],
        onayMetni: Metinler.cik,
      ),
    );
    _soruAcik = false;
    if (cik != true) return false;
    _durdur = true;
    _cikisSerbest = true;
    return true;
  }

  Future<void> _geriIstendi(bool cikildi, Object? sonuc) async {
    if (cikildi) return;
    if (await _cikisSor() && mounted) Navigator.of(context).pop();
  }

  Future<void> _sec(List<ReceteDetayi> receteler) async {
    final mesajci = ScaffoldMessenger.maybeOf(context);
    final secici = ref.read(fotografSeciciProvider);
    var dosyalardan = true;
    if (secici.kaynakSecimiVar) {
      final secilen = await _kaynakSor();
      if (secilen == null || !mounted) return;
      dosyalardan = secilen;
    }
    final List<XFile> dosyalar;
    try {
      dosyalar = await secici.cokluSec(dosyalardan: dosyalardan);
    } catch (hata) {
      if (mounted) {
        bilgiGoster(
          mesajci,
          context,
          hata is GaleriIzniHatasi
              ? Metinler.galeriIzniAciklama
              : Metinler.fotografAcilamadi,
        );
      }
      return;
    }
    try {
      await _hepsiniHazirla(dosyalar, receteler);
    } finally {
      // Yarıda çıkılsa da geçici kopya kalmaz.
      for (final d in dosyalar) {
        await geciciKopyayiSil(d.path);
      }
    }
  }

  Future<void> _hepsiniHazirla(
    List<XFile> dosyalar,
    List<ReceteDetayi> receteler,
  ) async {
    if (dosyalar.isEmpty || !mounted) return;
    const enCok = TopluFotografEkrani.enCokFotograf;
    final alinan = dosyalar.take(enCok).toList();
    final kodaGore = {for (final r in receteler) r.recete.kod: r};
    setState(() {
      _satirlar.clear();
      _secilen = dosyalar.length;
      _cikarilan = 0;
      _hazirlaniyor = (0, alinan.length);
    });
    var bayt = 0;
    for (final (i, dosya) in alinan.indexed) {
      if (bayt > TopluFotografEkrani.enCokBayt) break;
      final satir = await _hazirla(dosya, kodaGore);
      if (!mounted || _durdur) return;
      bayt += satir.hazir?.bayt.length ?? 0;
      setState(() {
        _satirlar.add(satir);
        _hazirlaniyor = (i + 1, alinan.length);
      });
    }
    // Seçim isteyenler üstte: 100 satırın arasında aranmasın.
    int sira(TopluFotografSatiri s) =>
        s.acilamadi ? 0 : (s.receteBekliyor ? 1 : 2);
    setState(() {
      _hazirlaniyor = null;
      final sirali = [
        for (var o = 0; o < 3; o++) ..._satirlar.where((s) => sira(s) == o),
      ];
      _satirlar
        ..clear()
        ..addAll(sirali);
    });
  }

  Future<TopluFotografSatiri> _hazirla(
    XFile dosya,
    Map<String, ReceteDetayi> kodaGore,
  ) async {
    try {
      if (await dosya.length() > FotografSinirlari.girdiBaytEnCok) {
        throw const FotografIslemeHatasi(FotografHatasi.cokBuyuk);
      }
      final (hazir, pikseller) = await ref
          .read(fotografHazirlayiciProvider)(await dosya.readAsBytes());
      final olcum = NumuneOlcumu(bayt: hazir.bayt, pikseller: pikseller);
      final sonuc = olcum.bolgeSonucu!;
      final satir = TopluFotografSatiri(
        dosya.name,
        hazir: hazir,
        olcum: (
          bolge: olcum.bolge,
          hamOrtalama: NumuneOlcumu.kirp(sonuc.ortalama),
          fotoLab: olcum.fotoLabDegeri,
          uyari: sonuc.uyari,
        ),
        recete: dosyaAdiylaEslesen(dosya.name, kodaGore),
      );
      olcum.dispose();
      return satir;
    } on FotografIslemeHatasi catch (h) {
      return TopluFotografSatiri(dosya.name, hata: h.mesaj);
    } catch (_) {
      return TopluFotografSatiri(
        dosya.name,
        hata: Metinler.fotografHazirlanamadi,
      );
    } finally {
      await geciciKopyayiSil(dosya.path);
    }
  }

  Future<bool?> _kaynakSor() => showModalBottomSheet<bool>(
        context: context,
        showDragHandle: true,
        useRootNavigator: true,
        isScrollControlled: true,
        builder: (context) => SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  minTileHeight: 64,
                  leading: const Icon(Icons.folder_outlined),
                  title: const Text(Metinler.dosyalardanSec),
                  subtitle: const Text(Metinler.dosyalardanSecAciklama),
                  onTap: () => Navigator.of(context).pop(true),
                ),
                ListTile(
                  minTileHeight: 64,
                  leading: const Icon(Icons.photo_library_outlined),
                  title: const Text(Metinler.galeridenSec),
                  subtitle: const Text(Metinler.topluGaleriAciklama),
                  onTap: () => Navigator.of(context).pop(false),
                ),
                const SizedBox(height: Bosluk.b2),
              ],
            ),
          ),
        ),
      );

  Future<void> _receteSec(
    TopluFotografSatiri satir,
    List<ReceteDetayi> receteler,
  ) async {
    final secilen = await showModalBottomSheet<ReceteDetayi>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useRootNavigator: true,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      builder: (_) => _ReceteSecimi(satir: satir, receteler: receteler),
    );
    if (secilen != null && mounted && !_mesgul) {
      setState(() => satir
        ..recete = secilen
        ..hata = null);
    }
  }

  /// Sırayla yükler. Tek satırın hatası ötekileri durdurmaz; bağlantı ya da
  /// oturum gittiyse durulur, kalanlar listede bekler.
  Future<void> _yukle() async {
    final sira = [
      for (final s in _satirlar)
        if (s.yuklenebilir) s,
    ];
    final depo = ref.read(fotografDeposuProvider);
    setState(() {
      _durdur = false;
      _yukleniyor = (0, sira.length);
    });
    String? genelHata;
    for (final (i, satir) in sira.indexed) {
      try {
        await depo.ekle(
          satir.girdi,
          id: satir.id,
          ilerleme: (_) {
            if (_durdur) throw const YuklemeDurduruldu();
          },
        );
        satir
          ..yuklendi = true
          ..hazir = null
          ..hata = null;
      } on YuklemeDurduruldu {
        return;
      } on VeriHatasi catch (h) {
        satir.hata = h.mesaj;
        if (h is BaglantiYokHatasi || h is OturumSonaErdiHatasi) {
          genelHata = h.mesaj;
        }
      } catch (_) {
        satir.hata = Metinler.fotografKaydedilemedi;
      }
      if (!mounted || _durdur) return;
      setState(() => _yukleniyor = (i + 1, sira.length));
      if (genelHata != null) break;
    }
    setState(() => _yukleniyor = null);
    bilgiGoster(
      ScaffoldMessenger.maybeOf(context),
      context,
      genelHata ??
          (_yuklenebilir == 0
              ? Metinler.topluYuklendi(_yuklenen)
              : Metinler.topluKalan(_yuklenebilir)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final durum = ref.watch(etkinRecetelerProvider);
    final receteler = durum.value;
    return PopScope<Object?>(
      canPop: _cikisGuvenli,
      onPopInvokedWithResult: _geriIstendi,
      child: Scaffold(
        appBar: AppBar(
          leading: const UstSayfaGeriButonu(ustYol: Yollar.ayarlar),
          title: const EkranBasligi(Metinler.topluFotograf),
          titleSpacing: IcerikAlani.baslikBoslugu(context),
        ),
        body: IcerikAlani(
          child: receteler != null
              ? _govde(receteler)
              : durum.hasError
                  ? HataDurumu(
                      hata: durum.error,
                      yeniliyor: durum.isLoading,
                      tekrarDene: () => ref.invalidate(etkinRecetelerProvider),
                    )
                  : const Yukleniyor(),
        ),
        bottomNavigationBar: receteler == null ? null : _altCubuk(receteler),
      ),
    );
  }

  Widget? _altCubuk(List<ReceteDetayi> receteler) {
    if (_hazirlaniyor != null) return null;
    final n = _yuklenebilir;
    if (n > 0 || _yukleniyor != null) {
      return KaydetCubugu(
        kaydediliyor: _yukleniyor != null,
        metin: Metinler.topluYukle(n),
        beklemeEtiketi: Metinler.fotografYukleniyorKisa,
        onPressed: _yukle,
      );
    }
    if (_satirlar.any((s) => s.receteBekliyor)) return null;
    return KaydetCubugu(
      kaydediliyor: false,
      metin: Metinler.fotograflariSec,
      ikon: Icons.photo_library_outlined,
      onPressed: () => _sec(receteler),
    );
  }

  Widget _govde(List<ReceteDetayi> receteler) {
    final tema = Theme.of(context);
    final ikincil = tema.textTheme.bodyLarge
        ?.copyWith(color: tema.colorScheme.onSurfaceVariant);
    final ilerleme = _hazirlaniyor ?? _yukleniyor;
    final eslesmeyen =
        _satirlar.where((s) => s.receteBekliyor).length;
    return ListView.separated(
      itemCount: _satirlar.length + 1,
      separatorBuilder: (_, i) =>
          i == 0 ? const SizedBox.shrink() : const Divider(indent: Bosluk.b4),
      itemBuilder: (context, i) {
        if (i > 0) return _satir(_satirlar[i - 1], receteler);
        return Padding(
          padding: const EdgeInsets.all(Bosluk.b4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_satirlar.isEmpty && ilerleme == null) ...[
                Text(Metinler.topluGiris, style: tema.textTheme.bodyLarge),
                const SizedBox(height: Bosluk.b2),
                const Text(Metinler.topluGirisOlcum),
              ] else if (ilerleme case (final yapilan, final toplam)) ...[
                Semantics(
                  liveRegion: yapilan == 0,
                  child: Text(
                    _hazirlaniyor != null
                        ? Metinler.topluHazirlaniyor(yapilan, toplam)
                        : Metinler.topluYukleniyor(yapilan, toplam),
                    style: tema.textTheme.titleMedium,
                  ),
                ),
                const SizedBox(height: Bosluk.b2),
                ExcludeSemantics(
                  child: LinearProgressIndicator(
                    value: toplam == 0 ? 0 : yapilan / toplam,
                  ),
                ),
                const SizedBox(height: Bosluk.b2),
                Text(Metinler.topluAcikTutun, style: ikincil),
              ] else ...[
                Semantics(
                  liveRegion: true,
                  child: Text(
                    Metinler.topluOzet(
                      hazir: _yuklenebilir,
                      secilecek: eslesmeyen,
                      hatali: _satirlar.where((s) => s.acilamadi).length,
                      yuklenen: _yuklenen,
                    ),
                    style: tema.textTheme.titleMedium,
                  ),
                ),
                if (_secilen > _satirlar.length + _cikarilan) ...[
                  const SizedBox(height: Bosluk.b1),
                  Text(
                    Metinler.topluAlinmayan(
                      _secilen,
                      _satirlar.length + _cikarilan,
                    ),
                  ),
                ],
                if (eslesmeyen > 0) ...[
                  const SizedBox(height: Bosluk.b1),
                  Text(Metinler.topluEslesmeyenAciklama, style: ikincil),
                ],
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _satir(TopluFotografSatiri s, List<ReceteDetayi> receteler) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    final r = s.recete;
    final uyari = s.hazir == null
        ? null
        : switch (s.olcum?.uyari) {
            BolgeUyarisi.cokParlak => Metinler.topluCokParlak,
            BolgeUyarisi.karisik => Metinler.topluKarisik,
            null => null,
          };
    final notlar = [
      if (!s.yuklendi && r?.recete.anaFotografId != null)
        Metinler.topluFotografiVar,
      if (uyari != null) uyari,
    ];
    final baslik = s.acilamadi
        ? s.ad
        : r == null
            ? Metinler.receteSecin
            : '${r.recete.kod} · ${r.recete.renkAdi}';
    final secilebilir = s.hazir != null && !s.yuklendi && !_mesgul;
    return ListTile(
      key: ValueKey(s.id),
      minTileHeight: 72,
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(Kose.kSm),
        child: SizedBox.square(
          dimension: 48,
          child: s.hazir == null
              ? s.yuklendi
                  ? const Icon(Icons.image_outlined)
                  : Icon(Icons.broken_image_outlined, color: renkler.error)
              : Image.memory(
                  s.hazir!.bayt,
                  fit: BoxFit.cover,
                  cacheWidth: 144,
                  gaplessPlayback: true,
                  excludeFromSemantics: true,
                ),
        ),
      ),
      title: Text(
        baslik,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: s.receteBekliyor
            ? TextStyle(color: renkler.primary)
            : null,
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!s.acilamadi)
            Text(s.ad, maxLines: 1, overflow: TextOverflow.ellipsis),
          for (final n in notlar) Text(n),
          if (s.hata case final h?)
            Text(h, style: TextStyle(color: renkler.error)),
        ],
      ),
      trailing: s.yuklendi
          ? const Icon(Icons.check, semanticLabel: Metinler.topluEklendi)
          : _mesgul
              ? null
              : IconButton(
                  tooltip: Metinler.topluCikar(s.ad),
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(() {
                    _satirlar.remove(s);
                    _cikarilan++;
                  }),
                ),
      onTap: secilebilir ? () => _receteSec(s, receteler) : null,
    );
  }
}

/// Fotoğrafın reçetesini seçme sayfası: büyük fotoğraf, arama, liste
/// (önce fotoğrafsızlar).
class _ReceteSecimi extends StatefulWidget {
  const _ReceteSecimi({required this.satir, required this.receteler});

  final TopluFotografSatiri satir;
  final List<ReceteDetayi> receteler;

  @override
  State<_ReceteSecimi> createState() => _ReceteSecimiState();
}

class _ReceteSecimiState extends State<_ReceteSecimi> {
  final _arama = TextEditingController();

  @override
  void dispose() {
    _arama.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final bulunan = receteleriSuz(
      widget.receteler,
      ReceteSuzgeci(arama: _arama.text),
    );
    final sirali = [
      ...bulunan.where((r) => r.recete.anaFotografId == null),
      ...bulunan.where((r) => r.recete.anaFotografId != null),
    ];
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: CustomScrollView(
          shrinkWrap: true,
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Bosluk.b4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        Metinler.topluHangiRecete,
                        style: tema.textTheme.titleMedium,
                      ),
                    ),
                    Text(widget.satir.ad, style: tema.textTheme.bodySmall),
                    const SizedBox(height: Bosluk.b2),
                    SizedBox(
                      height: 160,
                      child: Image.memory(
                        widget.satir.hazir!.bayt,
                        cacheHeight: 480,
                        fit: BoxFit.contain,
                        semanticLabel: widget.satir.ad,
                      ),
                    ),
                    const SizedBox(height: Bosluk.b2),
                    SearchBar(
                      controller: _arama,
                      hintText: Metinler.receteAra,
                      leading: const Icon(Icons.search),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: Bosluk.b2),
                    if (sirali.isEmpty)
                      Text(
                        Metinler.topluReceteBulunamadi,
                        style: tema.textTheme.bodyLarge,
                      ),
                  ],
                ),
              ),
            ),
            SliverList.builder(
              itemCount: sirali.length,
              itemBuilder: (context, i) {
                final r = sirali[i].recete;
                return ListTile(
                  minTileHeight: 56,
                  title: Text('${r.kod} · ${r.renkAdi}'),
                  subtitle: r.anaFotografId == null
                      ? null
                      : const Text(Metinler.topluFotografiVar),
                  onTap: () => Navigator.of(context).pop(sirali[i]),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
