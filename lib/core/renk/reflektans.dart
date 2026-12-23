// Dalga boyu (reflektans) verisinden L*a*b* (K9). Saf Dart.
//
// XYZ = k · Σ R(λ)·S(λ)·x̄(λ), 360–780 nm, 5 nm adım (CIE 015). Ölçüm 5 nm'ye
// komşu dört noktadan geçen üçüncü derece eğriyle ara değerlenir; ölçüm
// aralığının dışında en uçtaki değer kullanılır (ASTM E308 ile aynı kural).

import 'dart:typed_data';

import 'cie_tablolari.dart';
import 'renk_uzayi.dart';

/// Ölçümün ışık kaynağı. [ad] veritabanındaki ve ekrandaki yazılışıdır.
enum Isik {
  d65('D65'),
  d50('D50'),
  a('A'),
  c('C'),
  tl84('TL84');

  const Isik(this.ad);

  final String ad;

  static Isik? addan(String metin) {
    final aranan = metin.trim().toUpperCase();
    for (final i in values) {
      if (i.ad == aranan) return i;
    }
    return aranan == 'F11' ? tl84 : null;
  }
}

/// Eşit adımlı reflektans dizisi; değerler 0–1 oranıdır (parlak ya da
/// floresan yüzeyde 1'i biraz aşabilir).
final class Reflektans {
  Reflektans({
    required this.baslangicNm,
    required this.adimNm,
    required List<double> degerler,
  }) : degerler = List.unmodifiable(degerler);

  final int baslangicNm;
  final int adimNm;
  final List<double> degerler;

  /// Renk hesabı görünür bölgenin tamamını ister (400–700 nm, en çok 20 nm
  /// adım); eksik bölge uydurulmaz.
  static const int enAzDeger = 16;
  static const int enCokAdim = 20;
  static const int kapsamBas = 400;
  static const int kapsamBitis = 700;
  static const int enCokDeger = 401;
  static const double enCokOran = 2;

  int get bitisNm => baslangicNm + adimNm * (degerler.length - 1);

  /// Veritabanı sınırlarıyla aynı (göç 0003).
  bool get gecerli =>
      degerler.length >= enAzDeger &&
      degerler.length <= enCokDeger &&
      adimNm >= 1 &&
      adimNm <= enCokAdim &&
      baslangicNm >= 300 &&
      baslangicNm <= kapsamBas &&
      bitisNm >= kapsamBitis &&
      bitisNm <= 1100 &&
      degerler.every((d) => d >= 0 && d <= enCokOran);

  /// Verilen ışık ve gözlemcide L*a*b* (beyaz: aynı ışıkta kusursuz yansıtıcı).
  Lab lab({Isik isik = Isik.d65, int gozlemci = 10}) {
    final a = RenkAgirliklari.al(isik, gozlemci, baslangicNm, adimNm,
        degerler.length);
    return a.lab(degerler);
  }

  bool ayniIzgara(Reflektans o) =>
      baslangicNm == o.baslangicNm &&
      adimNm == o.adimNm &&
      degerler.length == o.degerler.length;

  /// Başka bir ızgaraya ara değerler.
  Reflektans izgaraya(int baslangic, int adim, int sayi) => Reflektans(
        baslangicNm: baslangic,
        adimNm: adim,
        degerler: [
          for (var i = 0; i < sayi; i++) _deger((baslangic + adim * i).toDouble()),
        ],
      );

  double _deger(double nm) {
    var toplam = 0.0;
    for (final (i, w) in _araDeger(nm, baslangicNm, adimNm, degerler.length)) {
      toplam += w * degerler[i];
    }
    return toplam < 0 ? 0 : toplam;
  }

  @override
  bool operator ==(Object other) {
    if (other is! Reflektans || !ayniIzgara(other)) return false;
    for (var i = 0; i < degerler.length; i++) {
      if (degerler[i] != other.degerler[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode =>
      Object.hash(baslangicNm, adimNm, Object.hashAll(degerler));
}

/// Bir ızgara için XYZ ağırlıkları: X = Σ wx[i]·R[i]. Aynı koşul için bir
/// kez hesaplanıp saklanır (formülasyon binlerce kez kullanır).
final class RenkAgirliklari {
  RenkAgirliklari._(this.x, this.y, this.z, this.beyaz);

  final Float64List x;
  final Float64List y;
  final Float64List z;

  /// Kusursuz yansıtıcının XYZ'si (Y = 1).
  final Xyz beyaz;

  static final Map<(Isik, int, int, int, int), RenkAgirliklari> _hazir = {};

  static RenkAgirliklari al(
    Isik isik,
    int gozlemci,
    int baslangicNm,
    int adimNm,
    int sayi,
  ) =>
      _hazir[(isik, gozlemci, baslangicNm, adimNm, sayi)] ??=
          _hesapla(isik, gozlemci, baslangicNm, adimNm, sayi);

  static RenkAgirliklari _hesapla(
      Isik isik, int gozlemci, int baslangic, int adim, int sayi) {
    final s = switch (isik) {
      Isik.d65 => isikD65,
      Isik.d50 => isikD50,
      Isik.a => isikA,
      Isik.c => isikC,
      Isik.tl84 => isikTl84,
    };
    final (cx, cy, cz) = gozlemci == 2
        ? (cie2X, cie2Y, cie2Z)
        : (cie10X, cie10Y, cie10Z);
    var k = 0.0;
    for (var i = 0; i < s.length; i++) {
      k += s[i] * cy[i];
    }
    final wx = Float64List(sayi), wy = Float64List(sayi), wz = Float64List(sayi);
    var bx = 0.0, by = 0.0, bz = 0.0;
    for (var i = 0; i < s.length; i++) {
      final px = s[i] * cx[i] / k, py = s[i] * cy[i] / k, pz = s[i] * cz[i] / k;
      bx += px;
      by += py;
      bz += pz;
      for (final (j, w) in _araDeger(360.0 + 5 * i, baslangic, adim, sayi)) {
        wx[j] += w * px;
        wy[j] += w * py;
        wz[j] += w * pz;
      }
    }
    return RenkAgirliklari._(wx, wy, wz, Xyz(bx, by, bz));
  }

  /// Beyaza bölünmüş (X/Xn, Y/Yn, Z/Zn).
  (double, double, double) oran(List<double> r) {
    var sx = 0.0, sy = 0.0, sz = 0.0;
    for (var i = 0; i < x.length; i++) {
      sx += x[i] * r[i];
      sy += y[i] * r[i];
      sz += z[i] * r[i];
    }
    return (sx / beyaz.x, sy / beyaz.y, sz / beyaz.z);
  }

  Lab lab(List<double> r) {
    final (ox, oy, oz) = oran(r);
    return oranlardanLab(ox, oy, oz);
  }
}

/// Beyaza bölünmüş XYZ → L*a*b*. Beyazdan bağımsızdır; bu yüzden her ışık ve
/// gözlemci için geçerlidir ([Xyz.lab] yalnız D65/2° beyazıyla böler).
Lab oranlardanLab(double x, double y, double z) => Xyz(
      x * RenkSabitleri.beyazX,
      y * RenkSabitleri.beyazY,
      z * RenkSabitleri.beyazZ,
    ).lab;

/// L*a*b* → beyaza bölünmüş XYZ ([oranlardanLab]'ın tersi).
(double, double, double) labdanOranlar(Lab lab) {
  final xyz = lab.xyz;
  return (
    xyz.x / RenkSabitleri.beyazX,
    xyz.y / RenkSabitleri.beyazY,
    xyz.z / RenkSabitleri.beyazZ,
  );
}

/// [nm]'deki değerin ızgara noktalarına ağırlıkları (Lagrange, 4 nokta).
List<(int, double)> _araDeger(double nm, int baslangic, int adim, int sayi) {
  final t = (nm - baslangic) / adim;
  if (t <= 0) return const [(0, 1.0)];
  if (t >= sayi - 1) return [(sayi - 1, 1.0)];
  final taban = t.floor();
  if (t == taban) return [(taban, 1.0)];
  var ilk = taban - 1;
  if (ilk < 0) ilk = 0;
  if (ilk > sayi - 4) ilk = sayi - 4;
  return [
    for (var i = ilk; i < ilk + 4; i++)
      (
        i,
        [
          for (var j = ilk; j < ilk + 4; j++)
            if (j != i) (t - j) / (i - j),
        ].reduce((a, b) => a * b),
      ),
  ];
}
