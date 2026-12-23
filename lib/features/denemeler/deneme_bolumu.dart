import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/tek_gezinme.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/widgets/bilgi_cubugu.dart';
import 'package:renk_recetesi/core/widgets/onay_diyalogu.dart';
import 'package:renk_recetesi/core/widgets/renk_kutucugu.dart';
import 'package:renk_recetesi/features/denemeler/hedef_saglayicilari.dart';
import 'package:renk_recetesi/features/denemeler/veri/deneme_hesaplari.dart';
import 'package:renk_recetesi/features/formulasyon/formul_parcalari.dart';
import 'package:renk_recetesi/features/formulasyon/formulasyon_saglayicilari.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_saglayicilari.dart';
import 'package:renk_recetesi/features/oneri/recete_onerisi_ekrani.dart'
    show UyariKarti;
import 'package:renk_recetesi/features/oturum/oturum_saglayicilari.dart';
import 'package:renk_recetesi/features/receteler/recete_saglayicilari.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';
import 'package:renk_recetesi/features/receteler/veri/recete_deposu_provider.dart';
import 'package:renk_recetesi/features/renk_bul/sonuc_satiri.dart';

/// Reçete detayında deneme bölümü (TASARIM 19.1): istenen renk ile sonuç,
/// fark ve yönü, hedefin bütün denemeleri, "Düzelt" ve "Onayla".
class DenemeBolumu extends ConsumerStatefulWidget {
  const DenemeBolumu({super.key, required this.detay, required this.konum});

  /// Hedefi olan reçete.
  final ReceteDetayi detay;
  final ReceteKonumu konum;

  @override
  ConsumerState<DenemeBolumu> createState() => _DenemeBolumuState();
}

class _DenemeBolumuState extends ConsumerState<DenemeBolumu> {
  bool _isleniyor = false;

  Future<void> _onayla(DenemeFarki? fark) async {
    if (_isleniyor) return;
    final mesajci = ScaffoldMessenger.maybeOf(context);
    if (fark == null || !fark.tuttu) {
      final onay = await showDialog<bool>(
        context: context,
        builder: (context) => const OnayDiyalogu(
          baslik: Metinler.tutmadanOnayBaslik,
          icerik: [Metinler.tutmadanOnayAciklama],
          onayMetni: Metinler.onayla,
        ),
      );
      if (onay != true || !mounted) return;
    }
    setState(() => _isleniyor = true);
    String mesaj;
    try {
      await ref.read(receteDeposuProvider).onayla(widget.detay.recete.id);
      mesaj = Metinler.onaylandi;
    } catch (_) {
      mesaj = Metinler.islemYapilamadi;
    }
    if (!mounted) return;
    setState(() => _isleniyor = false);
    bilgiGoster(mesajci, context, mesaj);
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final detay = widget.detay;
    final hedef = detay.hedef!;
    final recete = detay.recete;
    final fark = DenemeFarki.hesapla(detay);
    final ikincil = tema.textTheme.bodySmall?.copyWith(
      color: tema.colorScheme.onSurfaceVariant,
    );
    final denemeler = hedefinDenemeleri([
      ...?ref.watch(etkinRecetelerProvider).value,
      ...?ref.watch(arsivRecetelerProvider).value,
    ], hedef.id);
    // Arşivlenen deneme döngüyü kilitlemesin.
    final etkinler = denemeler.where((d) => !d.recete.arsivlendi);
    final son = etkinler.isEmpty || etkinler.last.recete.id == recete.id;
    final yetkili = ref.watch(yoneticiMiProvider);
    final yonetici = yetkili && !recete.arsivlendi;
    final onaylanir = fark != null && recete.durum != ReceteDurumu.onayli;
    // Modelin kararı yalnız ölçülmüş denemede sorulur (hesap ister).
    final bekletildi = detay.gecerliOlcum != null &&
        (ref
                .watch(modelSecimiProvider(recete.bazMalzemeId))
                .value
                ?.bekletilen
                .any((r) => r.recete.id == recete.id) ??
            false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            Metinler.denemeNo(recete.denemeNo ?? 1),
            style: tema.textTheme.titleMedium,
          ),
        ),
        const SizedBox(height: Bosluk.b2),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: RenkSutunu(
                lab: fark?.istenen ?? hedef.renk.lab,
                ad: Metinler.istenen,
              ),
            ),
            const SizedBox(width: Bosluk.b3),
            Expanded(
              child: fark == null
                  ? const SizedBox.shrink()
                  : RenkSutunu(lab: fark.sonuc, ad: Metinler.sonuc),
            ),
          ],
        ),
        if (hedef.fotografVar) ...[
          const SizedBox(height: Bosluk.b2),
          _HedefFotografi(hedefId: hedef.id),
        ],
        const SizedBox(height: Bosluk.b3),
        if (fark == null)
          Text(
            detay.gecerliOlcum == null
                ? (yetkili
                    ? Metinler.denemeOlcumBekliyor
                    : Metinler.denemeOlculmedi)
                : Metinler.denemeKosulFarkli,
            style: tema.textTheme.bodyLarge,
          )
        else ...[
          Text(
            Metinler.sonucFarki(deltaESayisi(fark.deltaE), fark.yon),
            semanticsLabel:
                Metinler.sonucFarkiEtiketi(deltaESayisi(fark.deltaE), fark.yon),
            style: tema.textTheme.titleMedium?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          Text(
            fark.tuttu ? Metinler.denemeTuttu : Metinler.denemeTutmadi,
            style: tema.textTheme.bodyLarge,
          ),
        ],
        if (bekletildi) ...[
          const SizedBox(height: Bosluk.b3),
          const UyariKarti(
            ikon: Icons.info_outline,
            baslik: Metinler.modelDurumu,
            govde: Metinler.olcumBekletildi,
          ),
        ],
        // Tutan her deneme onaylanabilir; yalnız sonuncusu düzeltilir.
        if (yonetici && fark != null && (son || fark.tuttu && onaylanir)) ...[
          const SizedBox(height: Bosluk.b3),
          Wrap(
            spacing: Bosluk.b2,
            runSpacing: Bosluk.b2,
            children: [
              // Tutmayan denemede asıl iş düzeltmek, tutanda onaylamaktır.
              if (fark.tuttu) ...[
                if (onaylanir) _onayDugmesi(fark),
                if (son) _duzeltDugmesi(ana: false),
              ] else ...[
                _duzeltDugmesi(ana: true),
                if (onaylanir) _onayDugmesi(fark),
              ],
            ],
          ),
        ],
        if (denemeler.length > 1) ...[
          const SizedBox(height: Bosluk.b4),
          Text(Metinler.denemeler, style: tema.textTheme.titleSmall),
          for (final d in denemeler)
            _DenemeSatiri(
              detay: d,
              secili: d.recete.id == recete.id,
              ikincil: ikincil,
              konum: widget.konum,
            ),
        ],
      ],
    );
  }

  Widget _duzeltDugmesi({required bool ana}) {
    void git() {
      // "Ölçüm kaydedildi" çubuğu sonraki ekranın kaydet düğmesini örtmesin.
      ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
      TekGezinme.push<Object?>(
          context, widget.konum.duzeltme(widget.detay.recete.id));
    }

    const metin = Text(Metinler.denemeyiDuzelt);
    return ana
        ? FilledButton(onPressed: git, child: metin)
        : OutlinedButton(onPressed: git, child: metin);
  }

  Widget _onayDugmesi(DenemeFarki fark) {
    final bas = _isleniyor ? null : () => _onayla(fark);
    const metin = Text(Metinler.onayla);
    return fark.tuttu
        ? FilledButton(onPressed: bas, child: metin)
        : OutlinedButton(onPressed: bas, child: metin);
  }
}

class _DenemeSatiri extends StatelessWidget {
  const _DenemeSatiri({
    required this.detay,
    required this.secili,
    required this.ikincil,
    required this.konum,
  });

  final ReceteDetayi detay;
  final bool secili;
  final TextStyle? ikincil;
  final ReceteKonumu konum;

  @override
  Widget build(BuildContext context) {
    final fark = DenemeFarki.hesapla(detay);
    final r = detay.recete;
    return ListTile(
      key: ValueKey('deneme-${r.id}'),
      contentPadding: EdgeInsets.zero,
      minTileHeight: 64,
      selected: secili,
      leading: fark == null
          ? const RenkKutucugu.aile(RenkAilesi.diger)
          : RenkKutucugu.renk(labRengi(fark.sonuc)),
      title: Text('${Metinler.denemeNo(r.denemeNo ?? 1)} · ${r.kod}'),
      subtitle: Text(
        [
          fark == null
              ? Metinler.olculmedi
              : Metinler.sonucFarki(deltaESayisi(fark.deltaE), fark.yon),
          if (r.durum == ReceteDurumu.onayli) Metinler.receteDurumuAdi(r.durum),
          if (r.arsivlendi) Metinler.denemeArsivde,
        ].join(' · '),
        style: ikincil,
      ),
      trailing: secili ? null : const Icon(Icons.chevron_right),
      onTap: secili
          ? null
          : () => TekGezinme.push<Object?>(context, konum.detay(r.id)),
    );
  }
}

/// İstenen rengin fotoğrafı (yalnız görsel kayıt); indirilemezse gösterilmez.
class _HedefFotografi extends ConsumerWidget {
  const _HedefFotografi({required this.hedefId});

  final String hedefId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bayt = ref.watch(hedefFotografiProvider(hedefId)).value;
    if (bayt == null) return const SizedBox(height: 72);
    return Align(
      alignment: Alignment.centerLeft,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Kose.kMd),
        child: Image.memory(
          bayt,
          width: 72,
          height: 72,
          cacheWidth: 216,
          fit: BoxFit.cover,
          semanticLabel: Metinler.hedefFotografiEtiketi,
        ),
      ),
    );
  }
}
