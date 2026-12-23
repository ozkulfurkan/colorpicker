// Negatif olmayan en küçük kareler (Lawson–Hanson), normal denklemlerle.

import 'dart:math' as math;
import 'dart:typed_data';

/// ½·xᵀGx − hᵀx'i x ≥ 0 için en küçük yapar; [g] n×n simetrik (satır
/// sıralı), köşegeni pozitif (düzenlileştirilmiş) olmalıdır.
///
/// [baslangic] verilirse aramaya oradan başlanır (bir satır çıkarılmış
/// problemde çözüm birkaç adımda bulunur). Belirlenimcidir.
Float64List negatifsizCoz(Float64List g, Float64List h,
    {Float64List? baslangic}) {
  final n = h.length;
  final x = Float64List(n);
  final etkin = List<bool>.filled(n, false);
  if (baslangic != null) {
    for (var i = 0; i < n; i++) {
      if (baslangic[i] > 0) {
        x[i] = baslangic[i];
        etkin[i] = true;
      }
    }
  }
  var hOlcek = 0.0;
  for (final v in h) {
    hOlcek = math.max(hOlcek, v.abs());
  }
  final tolerans = 1e-12 * (hOlcek == 0 ? 1 : hOlcek);
  final calisma = Float64List(n * n);

  void ic() {
    // Etkin kümede çöz; sınırı aşan değişken sınırda bırakılır.
    for (var tur = 0; tur <= n; tur++) {
      final kume = [
        for (var i = 0; i < n; i++)
          if (etkin[i]) i,
      ];
      if (kume.isEmpty) return;
      final z = _cholesky(g, h, n, kume, calisma);
      var alfa = 1.0;
      var negatif = false;
      for (var k = 0; k < kume.length; k++) {
        if (z[k] > 0) continue;
        negatif = true;
        final i = kume[k];
        final pay = x[i] - z[k];
        alfa = math.min(alfa, pay > 0 ? x[i] / pay : 0);
      }
      if (!negatif) {
        x.fillRange(0, n, 0);
        for (var k = 0; k < kume.length; k++) {
          x[kume[k]] = z[k];
        }
        return;
      }
      for (var k = 0; k < kume.length; k++) {
        final i = kume[k];
        x[i] += alfa * (z[k] - x[i]);
        if (z[k] <= 0 && x[i] <= 1e-15) {
          x[i] = 0;
          etkin[i] = false;
        }
      }
    }
  }

  ic();
  int? sonEklenen;
  for (var tur = 0; tur < 3 * n; tur++) {
    var enIyi = -1;
    var enBuyuk = 0.0;
    for (var i = 0; i < n; i++) {
      if (etkin[i]) continue;
      var t = h[i];
      for (var j = 0; j < n; j++) {
        if (x[j] != 0) t -= g[i * n + j] * x[j];
      }
      // Ölçekten bağımsız kazanç.
      final kazanc = t / math.sqrt(g[i * n + i]);
      if (t > tolerans && kazanc > enBuyuk) {
        enBuyuk = kazanc;
        enIyi = i;
      }
    }
    if (enIyi < 0) break;
    etkin[enIyi] = true;
    ic();
    // Yuvarlama yüzünden aynı değişken girip çıkıyorsa dur.
    if (!etkin[enIyi] && enIyi == sonEklenen) break;
    sonEklenen = enIyi;
  }
  return x;
}

Float64List _cholesky(
  Float64List g,
  Float64List h,
  int n,
  List<int> kume,
  Float64List l,
) {
  final m = kume.length;
  for (var i = 0; i < m; i++) {
    final gi = kume[i] * n;
    for (var j = 0; j <= i; j++) {
      var t = g[gi + kume[j]];
      for (var k = 0; k < j; k++) {
        t -= l[i * m + k] * l[j * m + k];
      }
      if (i == j) {
        l[i * m + i] = math.sqrt(math.max(t, 1e-14 * g[gi + kume[i]]));
      } else {
        l[i * m + j] = t / l[j * m + j];
      }
    }
  }
  final z = Float64List(m);
  for (var i = 0; i < m; i++) {
    var t = h[kume[i]];
    for (var k = 0; k < i; k++) {
      t -= l[i * m + k] * z[k];
    }
    z[i] = t / l[i * m + i];
  }
  for (var i = m - 1; i >= 0; i--) {
    var t = z[i];
    for (var k = i + 1; k < m; k++) {
      t -= l[k * m + i] * z[k];
    }
    z[i] = t / l[i * m + i];
  }
  return z;
}
