import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';

/// Pigment satırının alt yazısı: `<renk ailesi> · <tip> · <tedarikçi>`;
/// boş alan atlanır (docs/TASARIM.md 4.3).
String pigmentAltYazisi(Pigment pigment) => [
      Metinler.renkAilesiAdi(pigment.renkAilesi),
      Metinler.pigmentTipiAdi(pigment.tip),
      if (pigment.tedarikci case final tedarikci? when tedarikci.isNotEmpty)
        tedarikci,
    ].join(' · ');

/// Pigment listesi satırı (docs/TASARIM.md 4.3, 7.2, 7.3).
///
/// [stokta] ve [stokDegistir] verilirse sağda stok anahtarı gösterilir
/// (liste biçimi); verilmezse yalnız `chevron_right` (arşiv biçimi).
/// İzleyicide (TASARIM 15.3) [onTap] ve [stokDegistir] `null`: satır
/// dokunulmaz, anahtarın yerinde yalnız "Stokta" / "Yok" yazar.
class PigmentListeSatiri extends StatelessWidget {
  const PigmentListeSatiri({
    super.key,
    required this.pigment,
    required this.onTap,
    this.stokta,
    this.stokDegistir,
  });

  final Pigment pigment;
  final VoidCallback? onTap;

  /// Ekranda gösterilecek stok durumu (iyimser güncelleme için depodaki
  /// değerden farklı olabilir). `null` ise arşiv biçimi.
  final bool? stokta;
  final VoidCallback? stokDegistir;

  bool get _arsivBicimi => stokta == null;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    final altYazi = pigmentAltYazisi(pigment);

    final metinler = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${pigment.kod} · ${pigment.ad}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: tema.textTheme.titleMedium?.copyWith(color: renkler.onSurface),
        ),
        if (altYazi.isNotEmpty)
          Text(
            altYazi,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: tema.textTheme.bodySmall?.copyWith(
              color: renkler.onSurfaceVariant,
            ),
          ),
      ],
    );

    final govde = Semantics(
      container: true,
      button: onTap != null,
      label: Metinler.pigmentSatiriEtiketi(
        pigment.kod,
        pigment.ad,
        altYazi,
        arsivde: _arsivBicimi,
      ),
      onTapHint: onTap == null ? null : Metinler.duzenle,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 72),
          alignment: Alignment.centerLeft,
          padding: EdgeInsets.fromLTRB(
            Bosluk.b4,
            Bosluk.b3,
            _arsivBicimi ? Bosluk.b4 : Bosluk.b2,
            Bosluk.b3,
          ),
          child: _arsivBicimi
              ? Row(
                  children: [
                    Expanded(child: metinler),
                    const SizedBox(width: Bosluk.b2),
                    Icon(
                      Icons.chevron_right,
                      size: Olculer.ikon,
                      color: renkler.onSurfaceVariant,
                    ),
                  ],
                )
              : metinler,
        ),
      ),
    );

    final stokDurumu = stokta;
    if (stokDurumu == null) return govde;

    // Stok bölgesi satır yüksekliğine uzar: üst/alt şeritte ölü alan
    // kalmaz (UI-107).
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: govde),
          _StokBolgesi(
            etiket: Metinler.stokEtiketi(pigment.kod, pigment.ad),
            stokta: stokDurumu,
            degistir: stokDegistir,
          ),
        ],
      ),
    );
  }
}

/// Metin + anahtar tek dokunma bölgesi (docs/TASARIM.md 7.2).
class _StokBolgesi extends StatelessWidget {
  const _StokBolgesi({
    required this.etiket,
    required this.stokta,
    required this.degistir,
  });

  final String etiket;
  final bool stokta;
  final VoidCallback? degistir;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final degistir = this.degistir;
    if (degistir == null) {
      // Salt okunur (izleyici): anahtar yok, yalnız metin.
      return Container(
        constraints: const BoxConstraints(minHeight: Olculer.butonYuksekligi),
        alignment: Alignment.center,
        padding: const EdgeInsets.only(left: Bosluk.b2, right: Bosluk.b4),
        child: Text(
          stokta ? Metinler.stokta : Metinler.stokYok,
          style: tema.textTheme.labelMedium?.copyWith(
            color: tema.colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }
    return MergeSemantics(
      child: Semantics(
        label: etiket,
        toggled: stokta,
        child: InkWell(
          onTap: degistir,
          child: Container(
            constraints: const BoxConstraints(
              minHeight: Olculer.butonYuksekligi,
            ),
            alignment: Alignment.center,
            padding: const EdgeInsets.only(left: Bosluk.b2, right: Bosluk.b4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Durum anahtarla birlikte okunur; metin ayrıca okunmaz.
                ExcludeSemantics(
                  child: Text(
                    stokta ? Metinler.stokta : Metinler.stokYok,
                    style: tema.textTheme.labelMedium?.copyWith(
                      color: tema.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(width: Bosluk.b2),
                // Bölge tek odak durağıdır (InkWell; Enter/Boşluk
                // değiştirir); anahtar ayrıca odak almaz (UI-208).
                ExcludeFocus(
                  child: Switch(
                    value: stokta,
                    onChanged: (_) => degistir(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
