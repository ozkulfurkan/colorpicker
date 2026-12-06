// Numune bölgesi ve referans noktası geometrisi (TASARIM 10.4, 10.5; B13).
//
// Saf Dart. Bütün koordinatlar döndürülmüş (EXIF yönü uygulanmış) fotoğrafa
// göre 0–1 arası orandır; sol üst köşe (0, 0).

import 'dart:math' as math;

/// Kutu boyutu seçenekleri: kenar, fotoğrafın kısa kenarının bu oranı
/// (TASARIM 10.4: Küçük %8 · Orta %15 · Büyük %25).
enum KutuBoyutu {
  kucuk(0.08),
  orta(0.15),
  buyuk(0.25);

  const KutuBoyutu(this.kisaKenarOrani);

  final double kisaKenarOrani;
}

/// İki kareli referans kartı örnek dairesinin çapı, kısa kenarın oranı
/// olarak (%3; yöntem modülde kalır, arayüzde yok).
const double referansDaireCapOrani = 0.03;

/// Zemin (tek referans) örnek dairesinin çapı, kısa kenarın oranı olarak
/// (TASARIM 10.5, KARARLAR K3: %6).
const double zeminDaireCapOrani = 0.06;

/// Kayan nokta toleransı (ör. `x + gen` 1'i yuvarlama kadar aşabilir).
const double _tolerans = 1e-9;

/// Numune bölgesi: sol üst köşe ([x], [y]) ve boyut ([gen], [yuk]), 0–1.
final class NumuneBolgesi {
  const NumuneBolgesi({
    required this.x,
    required this.y,
    required this.gen,
    required this.yuk,
  });

  /// Merkezi ([merkezX], [merkezY]) olan, fotoğraf pikselinde KARE kutu.
  /// Kenar, [genislik] × [yukseklik] fotoğrafın kısa kenarının [boyut]
  /// oranıdır. Kutu fotoğrafın dışına taşmaz: merkez gerekirse içeri itilir
  /// (TASARIM 10.4).
  factory NumuneBolgesi.kare({
    required double merkezX,
    required double merkezY,
    required KutuBoyutu boyut,
    required int genislik,
    required int yukseklik,
  }) {
    if (genislik <= 0 || yukseklik <= 0) {
      throw ArgumentError('Fotoğraf boyutu sıfırdan büyük olmalı');
    }
    final kenarPiksel = math.min(genislik, yukseklik) * boyut.kisaKenarOrani;
    final gen = kenarPiksel / genislik;
    final yuk = kenarPiksel / yukseklik;
    double yerlestir(double merkez, double boy) =>
        (merkez - boy / 2).clamp(0.0, 1.0 - boy);
    return NumuneBolgesi(
      x: yerlestir(merkezX, gen),
      y: yerlestir(merkezY, yuk),
      gen: gen,
      yuk: yuk,
    );
  }

  final double x;
  final double y;
  final double gen;
  final double yuk;

  double get merkezX => x + gen / 2;
  double get merkezY => y + yuk / 2;

  /// Değerler sonlu, 0–1 arası, boyut sıfırdan büyük ve kutu fotoğrafın
  /// içinde mi?
  bool get gecerliMi =>
      [x, y, gen, yuk].every((v) => v.isFinite) &&
      x >= 0 &&
      y >= 0 &&
      gen > 0 &&
      yuk > 0 &&
      x + gen <= 1 + _tolerans &&
      y + yuk <= 1 + _tolerans;

  @override
  bool operator ==(Object other) =>
      other is NumuneBolgesi &&
      other.x == x &&
      other.y == y &&
      other.gen == gen &&
      other.yuk == yuk;

  @override
  int get hashCode => Object.hash(x, y, gen, yuk);

  @override
  String toString() => 'NumuneBolgesi($x, $y, $gen, $yuk)';
}

/// 0–1 arası bir oran mı (sonlu)?
bool oranMi(double v) => v.isFinite && v >= 0 && v <= 1;
