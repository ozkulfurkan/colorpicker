// İki sabitli Kubelka-Munk modeli (docs/FORMULASYON.md). Saf Dart: ağ,
// veritabanı ve Flutter yok; aynı girdi her zaman aynı sonucu verir.
//
// Her kanalda (dalga boyu ya da X/Xn, Y/Yn, Z/Zn):
//   (K/S)·(1 + Σ c_p·S_p) = K_baz + Σ c_p·K_p      (S_baz = 1, c = phr)
// q = K/S ölçümden bilinir, bilinmeyenler K_baz, K_p, S_p ≥ 0:
//   K_baz + Σ c_p·K_p − q·Σ c_p·S_p = q

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/features/formulasyon/veri/nnls.dart';
import 'package:renk_recetesi/features/olcumler/veri/olcum.dart';

/// Yüzey yansıması (Saunderson) sabitleri: [k1] dış, [k2] iç yansıma.
typedef YuzeySabitleri = ({double k1, double k2});

/// Kanalların anlamı.
final class KanalDuzeni {
  /// 400–700 nm, 10 nm: dalga boyu verisi.
  const KanalDuzeni.spektral(this.mod)
      : spektral = true,
        isik = Isik.d65,
        gozlemci = 10;

  /// Beyaza bölünmüş XYZ: yalnız L\*a\*b\* bilinen ölçümler. Işık ve
  /// gözlemci sabittir.
  const KanalDuzeni.lab(this.mod, this.isik, this.gozlemci) : spektral = false;

  final bool spektral;
  final OlcumModu mod;
  final Isik isik;
  final int gozlemci;

  static const int nmBas = 400;
  static const int nmAdim = 10;
  static const int nmSayisi = 31;

  int get kanalSayisi => spektral ? nmSayisi : 3;

  @override
  bool operator ==(Object other) =>
      other is KanalDuzeni &&
      other.spektral == spektral &&
      other.mod == mod &&
      (spektral || other.isik == isik && other.gozlemci == gozlemci);

  @override
  int get hashCode => Object.hash(spektral, mod);

  /// Ölçümün kanal değerleri; bu düzende okunamıyorsa `null`.
  Float64List? oku({
    Reflektans? reflektans,
    required Lab? lab,
    required OlcumKosullari kosullar,
  }) {
    if (kosullar.mod != mod) return null;
    if (spektral) {
      if (reflektans == null) return null;
      return Float64List.fromList(
        reflektans.izgaraya(nmBas, nmAdim, nmSayisi).degerler,
      );
    }
    final l = kosullar.isik == isik && kosullar.gozlemci == gozlemci
        ? lab ?? reflektans?.lab(isik: isik, gozlemci: gozlemci)
        : reflektans?.lab(isik: isik, gozlemci: gozlemci);
    if (l == null) return null;
    final (x, y, z) = labdanOranlar(l);
    return Float64List.fromList([x, y, z]);
  }

  /// Kanal değerlerinin rengi. Lab düzeninde yalnız kendi koşulu.
  Lab lab(List<double> r, {Isik? isik, int? gozlemci}) => spektral
      ? RenkAgirliklari.al(isik ?? this.isik, gozlemci ?? this.gozlemci, nmBas,
              nmAdim, nmSayisi)
          .lab(r)
      : oranlardanLab(r[0], r[1], r[2]);
}

/// Modelin öğrendiği bir numune.
final class KmNumune {
  const KmNumune({
    required this.kanallar,
    required this.pigmentler,
    required this.phr,
    this.agirlik = 1,
  });

  final Float64List kanallar;

  /// Pigment sıra numaraları ve aynı sırada phr'leri (> 0).
  final List<int> pigmentler;
  final List<double> phr;
  final double agirlik;
}

/// Yüzey düzeltmesi ve K/S dönüşümleri. SCI'de dış yansıma ölçüme dahildir.
final class YuzeyDonusumu {
  YuzeyDonusumu(this.sabitler, {required bool sci})
      : _dis = sci ? sabitler.k1 : 0,
        _a = (1 - sabitler.k1) * (1 - sabitler.k2);

  final YuzeySabitleri sabitler;
  final double _dis;
  final double _a;

  static const double _enAz = 0.0005;

  /// Ölçülen → yüzeyden arındırılmış yansıma.
  double ice(double olculen) {
    final y = olculen - _dis;
    return (y / (_a + sabitler.k2 * y)).clamp(_enAz, 0.9995);
  }

  /// K/S → ölçülecek yansıma ve K/S'ye göre türevi.
  (double, double) disa(double q) {
    final k = math.sqrt(q * q + 2 * q);
    final r = 1 + q - k;
    final payda = 1 - sabitler.k2 * r;
    final olculen = _dis + _a * r / payda;
    if (k < 1e-9) return (olculen, -1e9);
    return (olculen, _a / (payda * payda) * (1 - (q + 1) / k));
  }

  static double ks(double r) => (1 - r) * (1 - r) / (2 * r);
}

/// Öğrenilmiş model: kanal başına [K_baz, K_1…K_P, S_1…S_P].
final class KmModeli {
  KmModeli._(
    this.duzen,
    this.pigmentSayisi,
    this.yuzey,
    this.lambda,
    this.katsayilar,
    this._denklemler,
  );

  final KanalDuzeni duzen;
  final int pigmentSayisi;
  final YuzeyDonusumu yuzey;
  final double lambda;
  final List<Float64List> katsayilar;
  final List<_Denklem> _denklemler;

  /// Yaklaşık algısal ağırlık için yineleme sayısı.
  static const int _yineleme = 3;

  static KmModeli ogren(
    List<KmNumune> numuneler, {
    required KanalDuzeni duzen,
    required int pigmentSayisi,
    required YuzeySabitleri yuzey,
    required double lambda,
  }) {
    final y = YuzeyDonusumu(yuzey, sci: duzen.mod == OlcumModu.sci);
    final katsayilar = <Float64List>[];
    final denklemler = <_Denklem>[];
    for (var k = 0; k < duzen.kanalSayisi; k++) {
      final d = _Denklem(numuneler, k, y, pigmentSayisi, lambda);
      Float64List? x;
      for (var t = 0; t < _yineleme; t++) {
        d.kur(x);
        x = negatifsizCoz(d.g, d.h, baslangic: x);
      }
      katsayilar.add(x!);
      denklemler.add(d);
    }
    return KmModeli._(duzen, pigmentSayisi, y, lambda, katsayilar, denklemler);
  }

  /// Verilen phr'lerin tahmini K/S'si.
  Float64List ksTahmin(
    List<int> pigmentler,
    List<double> phr, [
    List<Float64List>? katsayi,
  ]) {
    final x = katsayi ?? katsayilar;
    final sonuc = Float64List(x.length);
    for (var k = 0; k < x.length; k++) {
      var pay = x[k][0], payda = 1.0;
      for (var i = 0; i < pigmentler.length; i++) {
        pay += phr[i] * x[k][1 + pigmentler[i]];
        payda += phr[i] * x[k][1 + pigmentSayisi + pigmentler[i]];
      }
      sonuc[k] = pay / payda;
    }
    return sonuc;
  }

  /// K/S → ölçülecek kanal değerleri; [duzeltme] ln(K/S)'ye eklenir.
  Float64List ksdenKanala(Float64List ks, [Float64List? duzeltme]) {
    final r = Float64List(ks.length);
    for (var k = 0; k < r.length; k++) {
      final q = duzeltme == null ? ks[k] : ks[k] * math.exp(duzeltme[k]);
      r[k] = yuzey.disa(q).$1;
    }
    return r;
  }

  /// Verilen phr'lerin tahmini kanal değerleri.
  Float64List tahmin(
    List<int> pigmentler,
    List<double> phr, [
    List<Float64List>? katsayi,
  ]) =>
      ksdenKanala(ksTahmin(pigmentler, phr, katsayi));

  /// [i]. numunenin ölçülen K/S'si.
  Float64List olculenKs(int i) =>
      Float64List.fromList([for (final d in _denklemler) d._q[i]]);

  /// [disla] numuneleri hiç görülmemiş gibi öğrenilen katsayılar.
  List<Float64List> dislayarak(List<int> disla) => [
        for (final (k, d) in _denklemler.indexed)
          d.dislayarakCoz(disla, katsayilar[k]),
      ];
}

/// Bir kanalın normal denklemleri.
class _Denklem {
  _Denklem(
      List<KmNumune> numuneler, int kanal, YuzeyDonusumu y, this.p, this.lambda)
      : n = 1 + 2 * p,
        _numuneler = numuneler,
        _q = Float64List(numuneler.length),
        _taban = Float64List(numuneler.length),
        _w = Float64List(numuneler.length) {
    for (var i = 0; i < numuneler.length; i++) {
      final r = y.ice(numuneler[i].kanallar[kanal]);
      _q[i] = YuzeyDonusumu.ks(r);
      // Hata ölçümde eşit değil, gözün gördüğü ölçekte (R^⅓) eşit
      // tartılsın: |dq/dR| = (1−R²)/(2R²), dR ∝ R^⅔.
      final tR = math.max(r, 0.005);
      final egim = (1 - tR * tR) / (2 * tR * tR) * math.pow(tR, 2 / 3);
      _taban[i] = numuneler[i].agirlik / (egim * egim);
    }
  }

  final int p;
  final int n;
  final double lambda;
  final List<KmNumune> _numuneler;
  final Float64List _q;
  final Float64List _taban;
  final Float64List _w;
  late Float64List g;
  late Float64List h;
  late Float64List _duzen;

  void kur(Float64List? x) {
    g = Float64List(n * n);
    h = Float64List(n);
    for (var i = 0; i < _numuneler.length; i++) {
      var d = 1.0;
      if (x != null) {
        final u = _numuneler[i];
        for (var j = 0; j < u.phr.length; j++) {
          d += u.phr[j] * x[1 + p + u.pigmentler[j]];
        }
      }
      _w[i] = _taban[i] / (d * d);
      _ekle(g, h, i, _w[i]);
    }
    _duzen = Float64List(n);
    for (var j = 0; j < n; j++) {
      final kose = g[j * n + j];
      // Taban katsayısı da az miktarda; hiç görülmeyen sütun sıfır kalır.
      _duzen[j] = kose > 0 ? lambda * kose : 1;
      g[j * n + j] += _duzen[j];
    }
  }

  void _ekle(Float64List g, Float64List h, int i, double w) {
    final u = _numuneler[i];
    final m = u.phr.length;
    final sutun = List<int>.filled(1 + 2 * m, 0);
    final deger = Float64List(1 + 2 * m);
    deger[0] = 1;
    for (var j = 0; j < m; j++) {
      sutun[1 + j] = 1 + u.pigmentler[j];
      deger[1 + j] = u.phr[j];
      sutun[1 + m + j] = 1 + p + u.pigmentler[j];
      deger[1 + m + j] = -_q[i] * u.phr[j];
    }
    for (var a = 0; a < sutun.length; a++) {
      final wa = w * deger[a];
      h[sutun[a]] += wa * _q[i];
      for (var b = 0; b < sutun.length; b++) {
        g[sutun[a] * n + sutun[b]] += wa * deger[b];
      }
    }
  }

  Float64List dislayarakCoz(List<int> disla, Float64List baslangic) {
    final g2 = Float64List.fromList(g);
    final h2 = Float64List.fromList(h);
    for (final i in disla) {
      _ekle(g2, h2, i, -_w[i]);
    }
    for (var j = 0; j < n; j++) {
      // Çıkarmadan kalan yuvarlama artığı.
      if (g2[j * n + j] < _duzen[j]) g2[j * n + j] = _duzen[j];
    }
    return negatifsizCoz(g2, h2, baslangic: baslangic);
  }
}
