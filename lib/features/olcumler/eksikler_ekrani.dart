import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/router/tek_gezinme.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/widgets/asagi_cek_yenile.dart';
import 'package:renk_recetesi/core/widgets/bos_durum.dart';
import 'package:renk_recetesi/core/widgets/ekran_basligi.dart';
import 'package:renk_recetesi/core/widgets/geri_butonu.dart';
import 'package:renk_recetesi/core/widgets/hata_durumu.dart';
import 'package:renk_recetesi/core/widgets/icerik_alani.dart';
import 'package:renk_recetesi/core/widgets/yukleniyor.dart';
import 'package:renk_recetesi/features/olcumler/veri/eksikler.dart';
import 'package:renk_recetesi/features/receteler/recete_saglayicilari.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';

/// Eksikler (TASARIM 17.6): fotoğrafı, ölçümü ya da pigmenti olmayan
/// reçeteler ve "240 reçetenin 180'i hazır" sayacı.
class EksiklerEkrani extends ConsumerStatefulWidget {
  const EksiklerEkrani({super.key});

  @override
  ConsumerState<EksiklerEkrani> createState() => _EksiklerEkraniState();
}

class _EksiklerEkraniState extends ConsumerState<EksiklerEkrani> {
  /// `null`: bütün eksikler.
  Eksik? _secili;

  @override
  Widget build(BuildContext context) {
    final durum = ref.watch(etkinRecetelerProvider);
    final receteler = durum.value;
    return Scaffold(
      appBar: AppBar(
        leading: const UstSayfaGeriButonu(ustYol: Yollar.receteler),
        title: const EkranBasligi(Metinler.eksikler),
        titleSpacing: IcerikAlani.baslikBoslugu(context),
      ),
      body: IcerikAlani(
        child: receteler != null
            ? _icerik(receteler)
            : durum.hasError
                ? HataDurumu(
                    hata: durum.error,
                    yeniliyor: durum.isLoading,
                    tekrarDene: () => ref.invalidate(etkinRecetelerProvider),
                  )
                : const Yukleniyor(),
      ),
    );
  }

  Widget _icerik(List<ReceteDetayi> receteler) {
    final tema = Theme.of(context);
    final eksikliler = [
      for (final d in receteler)
        if (receteEksikleri(d) case final e when e.isNotEmpty) (d, e),
    ];
    if (eksikliler.isEmpty) {
      return const BosDurum(
        ikon: Icons.task_alt,
        baslik: Metinler.eksikYok,
        aciklama: Metinler.eksikYokAciklama,
      );
    }
    final sayilar = {
      for (final e in Eksik.values)
        e: eksikliler.where((x) => x.$2.contains(e)).length,
    };
    // Seçili eksik bu arada tamamlandıysa hepsi gösterilir.
    final secili = (sayilar[_secili] ?? 0) == 0 ? null : _secili;
    final gosterilen = [
      for (final x in eksikliler)
        if (secili == null || x.$2.contains(secili)) x,
    ];
    final hazir = receteler.length - eksikliler.length;
    final ust = Padding(
      padding: const EdgeInsets.all(Bosluk.b4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            Metinler.hazirSayaci(receteler.length, hazir),
            style: tema.textTheme.headlineSmall,
          ),
          const SizedBox(height: Bosluk.b2),
          ExcludeSemantics(
            child: LinearProgressIndicator(value: hazir / receteler.length),
          ),
          const SizedBox(height: Bosluk.b2),
          Text(
            Metinler.eksiklerAciklama,
            style: tema.textTheme.bodySmall?.copyWith(
              color: tema.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: Bosluk.b3),
          Wrap(
            spacing: Bosluk.b2,
            runSpacing: Bosluk.b2,
            children: [
              for (final e in Eksik.values)
                if (sayilar[e]! > 0)
                  FilterChip(
                    label: Text('${Metinler.eksikAdi(e)} (${sayilar[e]})'),
                    selected: secili == e,
                    onSelected: (v) => setState(() => _secili = v ? e : null),
                  ),
            ],
          ),
          if (sayilar[Eksik.fotograf]! > 0) ...[
            const SizedBox(height: Bosluk.b3),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: () => TekGezinme.push<Object?>(
                  context,
                  Yollar.topluFotograf,
                ),
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text(Metinler.topluFotograf),
              ),
            ),
          ],
        ],
      ),
    );
    return AsagiCekYenile(
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: gosterilen.length + 1,
        separatorBuilder: (_, i) =>
            i == 0 ? const SizedBox.shrink() : const Divider(indent: Bosluk.b4),
        itemBuilder: (context, i) {
          if (i == 0) return ust;
          final (d, eksikler) = gosterilen[i - 1];
          return ListTile(
            key: ValueKey(d.recete.id),
            minTileHeight: 72,
            title: Text(
              '${d.recete.kod} · ${d.recete.renkAdi}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(eksikler.map(Metinler.eksikAdi).join(' · ')),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => TekGezinme.push<Object?>(
              context,
              Yollar.receteDetay(d.recete.id),
            ),
          );
        },
      ),
    );
  }
}
