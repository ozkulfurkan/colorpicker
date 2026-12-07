// K4½ deneysel reçete önerisinin sayısal çekirdeği: simpleks üzerinde
// en küçük kareler (KARARLAR "K4½ – Deneysel reçete önerisi (yöntem)").
//
// Saf Dart; Flutter içe aktarmaz.
//
// Problem: 3 boyutlu noktalar c_1 … c_n (n ≤ 8) ve hedef t için
//   en küçük ‖Σ w_i·c_i − t‖²,  w_i ≥ 0,  Σ w_i = 1.
//
// Yöntem (kesin, yinelemesiz, belirlenimci): Carathéodory gereği en iyi
// karışım en çok 4 afin bağımsız noktayla yazılabilir; en iyi noktanın
// destek kümesi S üzerinde çözüm, S'nin afin örtüsüne izdüşümdür. Bu
// yüzden 1–4 elemanlı bütün alt kümeler sözlük sırasıyla denenir; her
// birinde toplamı 1 olan ağırlıklar kapalı biçimde (en çok 3×3 normal
// denklem) çözülür, negatif ağırlık çıkan ya da tekil (afin bağımlı) alt
// küme atlanır. En küçük artık seçilir; eşitlikte (1e-9 içinde) daha az
// noktalı ve sözlükte önce gelen alt küme kalır. n = 8 için 162 alt küme.

import 'dart:math' as math;

/// 3 boyutlu vektör (çözücünün iç türü).
typedef Vektor3 = (double, double, double);

/// Çözüm: [agirliklar] girdi sırasıyla (toplamı 1, hepsi ≥ 0) ve [artik]
/// = ‖Σ w_i·c_i − t‖.
typedef KarisimCozumu = ({List<double> agirliklar, double artik});

/// Destek kümesinin en çok eleman sayısı (3 boyutta Carathéodory sınırı).
const int _destekEnCok = 4;

/// Eşit artıklı çözümler arasında seçim toleransı.
const double _artikToleransi = 1e-9;

/// Negatif sayılmayan en küçük ağırlık (yuvarlama gürültüsü).
const double _agirlikToleransi = 1e-9;

/// Tekillik eşiği: pivot / en büyük köşegen.
const double _tekillikEsigi = 1e-12;

/// En çok nokta sayısı (alt küme taraması n = 8 için 162; G-504).
const int noktaEnCok = 8;

/// [noktalar] karışımının [hedef]e en yakın olduğu simpleks ağırlıkları.
/// [noktalar] boş olamaz, en çok [noktaEnCok] olur; bütün bileşenler
/// sonlu olmalıdır. Aksi hâlde [ArgumentError] (backend-4, G-504).
KarisimCozumu simpleksteEnKucukKareler(List<Vektor3> noktalar, Vektor3 hedef) {
  if (noktalar.isEmpty) {
    throw ArgumentError.value(noktalar, 'noktalar', 'boş olamaz');
  }
  if (noktalar.length > noktaEnCok) {
    throw ArgumentError.value(
      noktalar.length,
      'noktalar',
      'en çok $noktaEnCok nokta',
    );
  }
  bool sonlu(Vektor3 v) => v.$1.isFinite && v.$2.isFinite && v.$3.isFinite;
  if (!sonlu(hedef)) {
    throw ArgumentError.value(hedef, 'hedef', 'sonlu olmalı');
  }
  if (!noktalar.every(sonlu)) {
    throw ArgumentError.value(noktalar, 'noktalar', 'sonlu olmalı');
  }
  final n = noktalar.length;
  // Hedefe göre ötelenmiş noktalar: artık = Σ w_i·d_i.
  final d = [
    for (final c in noktalar)
      (c.$1 - hedef.$1, c.$2 - hedef.$2, c.$3 - hedef.$3)
  ];

  List<double>? enIyi;
  var enIyiArtik = double.infinity;

  final ust = math.min(_destekEnCok, n);
  for (var m = 1; m <= ust; m++) {
    for (final altKume in _kombinasyonlar(n, m)) {
      final w = _afinCoz([for (final i in altKume) d[i]]);
      if (w == null) continue;
      final tam = List<double>.filled(n, 0);
      for (var j = 0; j < m; j++) {
        tam[altKume[j]] = w[j];
      }
      final artik = _uzunluk(_karisim(d, tam));
      if (artik < enIyiArtik - _artikToleransi) {
        enIyiArtik = artik;
        enIyi = tam;
      }
    }
  }
  // Tek noktalı alt kümeler her zaman uygundur; enIyi boş kalamaz.
  return (agirliklar: List.unmodifiable(enIyi!), artik: enIyiArtik);
}

/// Toplamı 1 olan ağırlıklarla ‖Σ w_j·d_j‖'yi en küçük yapar. Ağırlıklardan
/// biri negatifse ya da noktalar afin bağımlıysa `null`.
List<double>? _afinCoz(List<Vektor3> d) {
  final m = d.length;
  if (m == 1) return [1];
  // w = e_0 + Σ λ_j (e_j − e_0); D_j = d_j − d_0; G λ = −Dᵀ d_0.
  final taban = d[0];
  final farklar = [
    for (var j = 1; j < m; j++)
      (d[j].$1 - taban.$1, d[j].$2 - taban.$2, d[j].$3 - taban.$3)
  ];
  final boyut = m - 1;
  final g = List.generate(
    boyut,
    (i) => List<double>.generate(boyut, (j) => _ic(farklar[i], farklar[j])),
  );
  final sag = [for (final f in farklar) -_ic(f, taban)];
  final lambda = _gaussCoz(g, sag);
  if (lambda == null) return null;
  final w = <double>[1 - lambda.fold<double>(0, (a, b) => a + b), ...lambda];
  if (w.any((x) => x < -_agirlikToleransi)) return null;
  // Gürültüyü kırp, toplamı yeniden 1 yap.
  final kirpilmis = [for (final x in w) x < 0 ? 0.0 : x];
  final toplam = kirpilmis.fold<double>(0, (a, b) => a + b);
  return [for (final x in kirpilmis) x / toplam];
}

/// Kısmi pivotlu Gauss eleme; tekilse `null`.
List<double>? _gaussCoz(List<List<double>> a, List<double> b) {
  final n = b.length;
  var olcek = 0.0;
  for (var i = 0; i < n; i++) {
    olcek = math.max(olcek, a[i][i].abs());
  }
  if (olcek == 0) return null;
  final m = [
    for (var i = 0; i < n; i++) [...a[i], b[i]]
  ];
  for (var s = 0; s < n; s++) {
    var p = s;
    for (var i = s + 1; i < n; i++) {
      if (m[i][s].abs() > m[p][s].abs()) p = i;
    }
    if (m[p][s].abs() <= _tekillikEsigi * olcek) return null;
    if (p != s) {
      final gecici = m[p];
      m[p] = m[s];
      m[s] = gecici;
    }
    for (var i = s + 1; i < n; i++) {
      final k = m[i][s] / m[s][s];
      for (var j = s; j <= n; j++) {
        m[i][j] -= k * m[s][j];
      }
    }
  }
  final x = List<double>.filled(n, 0);
  for (var i = n - 1; i >= 0; i--) {
    var t = m[i][n];
    for (var j = i + 1; j < n; j++) {
      t -= m[i][j] * x[j];
    }
    x[i] = t / m[i][i];
  }
  return x;
}

/// 0 … n−1 arasından m elemanlı kombinasyonlar, sözlük sırasıyla.
Iterable<List<int>> _kombinasyonlar(int n, int m) sync* {
  final secim = List<int>.generate(m, (i) => i);
  while (true) {
    yield List.unmodifiable(secim);
    var i = m - 1;
    while (i >= 0 && secim[i] == n - m + i) {
      i--;
    }
    if (i < 0) return;
    secim[i]++;
    for (var j = i + 1; j < m; j++) {
      secim[j] = secim[j - 1] + 1;
    }
  }
}

Vektor3 _karisim(List<Vektor3> d, List<double> w) {
  var x = 0.0, y = 0.0, z = 0.0;
  for (var i = 0; i < d.length; i++) {
    x += w[i] * d[i].$1;
    y += w[i] * d[i].$2;
    z += w[i] * d[i].$3;
  }
  return (x, y, z);
}

double _ic(Vektor3 a, Vektor3 b) => a.$1 * b.$1 + a.$2 * b.$2 + a.$3 * b.$3;

double _uzunluk(Vektor3 a) => math.sqrt(_ic(a, a));
