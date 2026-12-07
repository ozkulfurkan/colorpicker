import 'dart:math' as math;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/foto/numune_bolgesi.dart';
import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';

/// Ekranda en az bu çapta çizilir (TASARIM 10.5).
const double _zeminIsaretiEnAz = 24;

/// [alan] içine `BoxFit.contain` ile yerleşen [genislik] × [yukseklik]
/// fotoğrafın dikdörtgeni (ortalı).
Rect fotografDikdortgeni(Size alan, int genislik, int yukseklik) {
  if (alan.isEmpty || genislik <= 0 || yukseklik <= 0) return Rect.zero;
  final olcek = math.min(alan.width / genislik, alan.height / yukseklik);
  final w = genislik * olcek;
  final h = yukseklik * olcek;
  return Rect.fromLTWH((alan.width - w) / 2, (alan.height - h) / 2, w, h);
}

/// Zemin örnek dairesinin yarıçapı, fotoğraf oranında (0–1, genişliğe ve
/// yüksekliğe göre ayrı).
(double, double) zeminYaricapOrani(int genislik, int yukseklik) {
  final r = math.min(genislik, yukseklik) * zeminDaireCapOrani / 2;
  return (r / genislik, r / yukseklik);
}

/// Fotoğraf ve üzerindeki işaretler (TASARIM 10.3, 10.7): numune kutusu ve
/// zemin dairesi, her zeminde görünsün diye çift çizgi (içte 2 px beyaz,
/// dışta 1 px `onSurface`). Etkileşim yok; sihirbaz bunu sarar.
class FotografGorunumu extends StatelessWidget {
  const FotografGorunumu({
    super.key,
    required this.bayt,
    required this.genislik,
    required this.yukseklik,
    this.bolge,
    this.bolgeSoluk = false,
    this.zemin,
    this.odakta = false,
  });

  final Uint8List bayt;
  final int genislik;
  final int yukseklik;
  final NumuneBolgesi? bolge;

  /// Adım 2'de numune kutusu yalnız 1 px dış çizgiyle (soluk) çizilir.
  final bool bolgeSoluk;

  /// Zemin noktası (0–1).
  final (double, double)? zemin;

  /// Klavye odağında 2 px `primary` çerçeve (TASARIM 10.10).
  final bool odakta;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    return LayoutBuilder(
      builder: (context, sinir) {
        final alan = Size(sinir.maxWidth, sinir.maxHeight);
        final d = fotografDikdortgeni(alan, genislik, yukseklik);
        final z = zemin;
        final (rx, _) = zeminYaricapOrani(genislik, yukseklik);
        final zeminR = math.max(_zeminIsaretiEnAz / 2, rx * d.width);
        return DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Kose.kMd),
            border:
                odakta ? Border.all(color: renkler.primary, width: 2) : null,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(Kose.kMd),
            child: ColoredBox(
              color: renkler.surfaceContainerHighest,
              child: Stack(
                children: [
                  Positioned.fromRect(
                    rect: d,
                    child: Image.memory(
                      bayt,
                      fit: BoxFit.fill,
                      gaplessPlayback: true,
                      excludeFromSemantics: true,
                      errorBuilder: (context, hata, iz) =>
                          const FotografOkunamadi(),
                    ),
                  ),
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _IsaretBoyacisi(
                        foto: d,
                        bolge: bolge,
                        bolgeSoluk: bolgeSoluk,
                        zemin: z,
                        zeminYaricap: zeminR,
                        koyu: renkler.onSurface,
                      ),
                    ),
                  ),
                  if (z != null)
                    Positioned(
                      // Sağ kenara yakın noktada etiket dairenin soluna.
                      left: z.$1 > 0.7
                          ? null
                          : d.left + z.$1 * d.width + zeminR + Bosluk.b1,
                      right: z.$1 > 0.7
                          ? alan.width -
                              (d.left + z.$1 * d.width - zeminR - Bosluk.b1)
                          : null,
                      top: d.top + z.$2 * d.height - 10,
                      child: ExcludeSemantics(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: Bosluk.b1,
                          ),
                          decoration: BoxDecoration(
                            color: renkler.surface.withValues(alpha: 0.8),
                            borderRadius: BorderRadius.circular(Kose.kXs),
                          ),
                          child: Text(
                            Metinler.zeminEtiket,
                            style: tema.textTheme.labelMedium,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Fotoğraf okunamadığında ya da sunucudan yüklenemediğinde görselin
/// yerine (TASARIM 10.9, 15.5): `broken_image_outlined` ve [metin]
/// varsa altında `bodySmall`.
class FotografOkunamadi extends StatelessWidget {
  const FotografOkunamadi({
    super.key,
    this.ikonBoyutu = Olculer.buyukIkon,
    this.metin,
  });

  final double ikonBoyutu;
  final String? metin;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    final yazi = metin;
    return ColoredBox(
      color: renkler.surfaceContainerHighest,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(Bosluk.b1),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.broken_image_outlined,
                size: ikonBoyutu,
                color: renkler.onSurfaceVariant,
              ),
              if (yazi != null)
                Flexible(
                  child: Text(
                    yazi,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: tema.textTheme.bodySmall?.copyWith(
                      color: renkler.onSurfaceVariant,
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

/// Fotoğraf sunucudan inerken (TASARIM 15.5): `surfaceContainerHighest`
/// zemin, ortada 24 px gösterge.
class FotografYukleniyor extends StatelessWidget {
  const FotografYukleniyor({super.key});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: const Center(
        child: SizedBox.square(
          dimension: 24,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }
}

class _IsaretBoyacisi extends CustomPainter {
  _IsaretBoyacisi({
    required this.foto,
    required this.bolge,
    required this.bolgeSoluk,
    required this.zemin,
    required this.zeminYaricap,
    required this.koyu,
  });

  final Rect foto;
  final NumuneBolgesi? bolge;
  final bool bolgeSoluk;
  final (double, double)? zemin;
  final double zeminYaricap;
  final Color koyu;

  static const Color _beyaz = Color(0xFFFFFFFF);

  @override
  void paint(Canvas canvas, Size size) {
    final dis = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = koyu;
    final ic = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = _beyaz;
    final b = bolge;
    if (b != null) {
      final r = Rect.fromLTWH(
        foto.left + b.x * foto.width,
        foto.top + b.y * foto.height,
        b.gen * foto.width,
        b.yuk * foto.height,
      );
      if (bolgeSoluk) {
        canvas.drawRect(r, dis..color = koyu.withValues(alpha: 0.6));
        dis.color = koyu;
      } else {
        canvas.drawRect(r.deflate(1), ic);
        canvas.drawRect(r.inflate(0.5), dis);
      }
    }
    final z = zemin;
    if (z != null) {
      final m = Offset(
        foto.left + z.$1 * foto.width,
        foto.top + z.$2 * foto.height,
      );
      canvas.drawCircle(m, zeminYaricap - 1, ic);
      canvas.drawCircle(m, zeminYaricap + 0.5, dis);
    }
  }

  @override
  bool shouldRepaint(_IsaretBoyacisi eski) =>
      eski.foto != foto ||
      eski.bolge != bolge ||
      eski.bolgeSoluk != bolgeSoluk ||
      eski.zemin != zemin ||
      eski.zeminYaricap != zeminYaricap ||
      eski.koyu != koyu;
}
