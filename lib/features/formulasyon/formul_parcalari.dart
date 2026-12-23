import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/widgets/renk_kutucugu.dart';
import 'package:renk_recetesi/features/formulasyon/veri/recete_ara.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_saglayicilari.dart';
import 'package:renk_recetesi/features/receteler/veri/miktar_hesaplari.dart';
import 'package:renk_recetesi/features/renk_bul/sonuc_satiri.dart';

const List<FontFeature> _tabular = [FontFeature.tabularFigures()];

/// Renk kutusu, adı ve L*a*b* değerleri; yan yana karşılaştırmak için.
class RenkSutunu extends StatelessWidget {
  const RenkSutunu({super.key, required this.lab, required this.ad});

  final Lab lab;
  final String ad;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Semantics(
      container: true,
      label: '$ad. ${Metinler.labEtiketi(
        labSayiYaz(lab.l),
        labSayiYaz(lab.a),
        labSayiYaz(lab.b),
      )}',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RenkKutucugu.renk(
            labRengi(lab),
            boyut: 96,
            genislik: double.infinity,
            kose: Kose.kMd,
          ),
          const SizedBox(height: Bosluk.b2),
          Text(ad, style: tema.textTheme.titleSmall),
          Text(
            fotoLabYaz(lab),
            style: tema.textTheme.bodySmall?.copyWith(
              color: tema.colorScheme.onSurfaceVariant,
              fontFeatures: _tabular,
            ),
          ),
        ],
      ),
    );
  }
}

/// Tahmini fark ve doğrulamadan gelen beklenti (TASARIM 18.2).
class FormulBeklentisi extends StatelessWidget {
  const FormulBeklentisi(this.secenek, {super.key});

  final FormulSecenegi secenek;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final s = secenek;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          Metinler.tahminiFarkKisa(deltaESayisi(s.tahminiDeltaE)),
          semanticsLabel:
              Metinler.tahminiFarkEtiketi(deltaESayisi(s.tahminiDeltaE)),
          style: tema.textTheme.titleMedium?.copyWith(fontFeatures: _tabular),
        ),
        Text(
          Metinler.beklenenHata(
            deltaESayisi(s.beklenen.ortanca),
            deltaESayisi(s.beklenen.yuzde90),
          ),
          style: tema.textTheme.bodyLarge,
        ),
        Text(
          Metinler.beklenenHataAciklama,
          style: tema.textTheme.bodySmall?.copyWith(
            color: tema.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// Pigment (ya da baz) adı ve tartılacak miktar; sığmazsa miktar alta iner.
class TartimSatiri extends StatelessWidget {
  const TartimSatiri({
    super.key,
    required this.ad,
    required this.miktar,
    this.notlar = const [],
  });

  final String ad;
  final String miktar;
  final List<String> notlar;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return MergeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Bosluk.b2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: Bosluk.b3,
                children: [
                  Text(ad, style: tema.textTheme.bodyLarge),
                  Text(
                    miktar,
                    style: tema.textTheme.titleMedium?.copyWith(
                      fontFeatures: _tabular,
                    ),
                  ),
                ],
              ),
              for (final n in notlar)
                Text(
                  n,
                  style: tema.textTheme.bodySmall?.copyWith(
                    color: tema.colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Önerideki pigment: gram ve varsa uyarıları.
class FormulKalemSatiri extends StatelessWidget {
  const FormulKalemSatiri({super.key, required this.kalem});

  final FormulKalemi kalem;

  @override
  Widget build(BuildContext context) => TartimSatiri(
        ad: '${kalem.pigment.kod} · ${kalem.pigment.ad}',
        miktar: miktarYaz(kalem.gram, MiktarBirimi.g),
        notlar: [
          if (kalem.aralikDisi)
            Metinler.aralikDisi(
              _gram(kalem.aralik.enAz),
              _gram(kalem.aralik.enCok),
            ),
          if (kalem.azVeri) Metinler.pigmentVerisiAz,
        ],
      );

  /// Aralık, bu şarjın gramı olarak (phr yazılmaz).
  String _gram(double phr) =>
      miktarYaz(gramYuvarla(kalem.gram * phr / kalem.phr), MiktarBirimi.g);
}
