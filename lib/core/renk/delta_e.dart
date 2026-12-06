// CIEDE2000 renk farkı (Sharma, Wu, Dalal 2005).
//
// Saf Dart; Flutter içe aktarmaz.

import 'dart:math' as math;

import 'renk_uzayi.dart';

const double _derece = math.pi / 180;
const double _yirmiBesUzeriYedi = 6103515625; // 25^7

/// İki L*a*b* rengi arasındaki ΔE2000. Varsayılan kL = kC = kH = 1.
///
/// Sharma vd. (2005) notlarına uyar: ortalama ton ve Δh′ için açı
/// farkı > 180° düzeltmesi, kromalardan biri 0 ise Δh′ = 0 ve ortalama ton
/// = ton toplamı.
double deltaE2000(
  Lab bir,
  Lab iki, {
  double kL = 1,
  double kC = 1,
  double kH = 1,
}) {
  final l1 = bir.l, a1 = bir.a, b1 = bir.b;
  final l2 = iki.l, a2 = iki.a, b2 = iki.b;

  final c1 = math.sqrt(a1 * a1 + b1 * b1);
  final c2 = math.sqrt(a2 * a2 + b2 * b2);
  final cOrt = (c1 + c2) / 2;
  final cOrt7 = math.pow(cOrt, 7).toDouble();
  final g = 0.5 * (1 - math.sqrt(cOrt7 / (cOrt7 + _yirmiBesUzeriYedi)));

  final a1p = (1 + g) * a1;
  final a2p = (1 + g) * a2;
  final c1p = math.sqrt(a1p * a1p + b1 * b1);
  final c2p = math.sqrt(a2p * a2p + b2 * b2);
  final h1p = _ton(a1p, b1);
  final h2p = _ton(a2p, b2);

  final dLp = l2 - l1;
  final dCp = c2p - c1p;
  final kromaCarpimi = c1p * c2p;

  double dhp;
  if (kromaCarpimi == 0) {
    dhp = 0;
  } else {
    dhp = h2p - h1p;
    if (dhp > 180) {
      dhp -= 360;
    } else if (dhp < -180) {
      dhp += 360;
    }
  }
  final dHp = 2 * math.sqrt(kromaCarpimi) * math.sin(dhp / 2 * _derece);

  final lOrtP = (l1 + l2) / 2;
  final cOrtP = (c1p + c2p) / 2;

  double hOrtP;
  if (kromaCarpimi == 0) {
    hOrtP = h1p + h2p;
  } else if ((h1p - h2p).abs() <= 180) {
    hOrtP = (h1p + h2p) / 2;
  } else if (h1p + h2p < 360) {
    hOrtP = (h1p + h2p + 360) / 2;
  } else {
    hOrtP = (h1p + h2p - 360) / 2;
  }

  final t = 1 -
      0.17 * math.cos((hOrtP - 30) * _derece) +
      0.24 * math.cos(2 * hOrtP * _derece) +
      0.32 * math.cos((3 * hOrtP + 6) * _derece) -
      0.20 * math.cos((4 * hOrtP - 63) * _derece);

  final dTeta = 30 * math.exp(-math.pow((hOrtP - 275) / 25, 2));
  final cOrtP7 = math.pow(cOrtP, 7).toDouble();
  final rC = 2 * math.sqrt(cOrtP7 / (cOrtP7 + _yirmiBesUzeriYedi));
  final lFark = (lOrtP - 50) * (lOrtP - 50);
  final sL = 1 + 0.015 * lFark / math.sqrt(20 + lFark);
  final sC = 1 + 0.045 * cOrtP;
  final sH = 1 + 0.015 * cOrtP * t;
  final rT = -math.sin(2 * dTeta * _derece) * rC;

  final lTerim = dLp / (kL * sL);
  final cTerim = dCp / (kC * sC);
  final hTerim = dHp / (kH * sH);

  return math.sqrt(
    lTerim * lTerim + cTerim * cTerim + hTerim * hTerim + rT * cTerim * hTerim,
  );
}

/// Ton açısı (derece, 0–360). a = b = 0 ise 0.
double _ton(double a, double b) {
  if (a == 0 && b == 0) return 0;
  final h = math.atan2(b, a) / _derece;
  return h < 0 ? h + 360 : h;
}
