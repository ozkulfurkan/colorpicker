import 'package:flutter_test/flutter_test.dart';
import 'package:renk_recetesi/core/renk/renk.dart';

/// Hedef L* değerinde nötr renk.
Srgb notr(double l) => Lab(l, 0, 0).srgb;

/// Kanal başına doğrusal "kamera" bozulması: ölçülen = k × gerçek + o.
Srgb boz(Srgb gercek, List<double> k, List<double> o) {
  final d = gercek.dogrusal;
  return DogrusalRgb(
    k[0] * d.r + o[0],
    k[1] * d.g + o[1],
    k[2] * d.b + o[2],
  ).srgb;
}

ReferansDuzeltmesi gecerli(ReferansSonucu s) {
  expect(s, isA<ReferansGecerli>());
  return (s as ReferansGecerli).duzeltme;
}

ReferansHatasi hatali(ReferansSonucu s) {
  expect(s, isA<ReferansHatali>());
  return (s as ReferansHatali).hata;
}

void main() {
  test('hedefler: beyaz L* 95, gri L* 50, nötr', () {
    expect(ReferansHedefleri.beyaz, const Lab(95, 0, 0));
    expect(ReferansHedefleri.gri, const Lab(50, 0, 0));
  });

  test('ölçülen beyaz ve gri hedeflere eşlenir', () {
    final beyaz = Srgb.sekizBit(220, 210, 190);
    final gri = Srgb.sekizBit(110, 100, 85);
    final d = gecerli(ReferansDuzeltmesi.kur(beyaz: beyaz, gri: gri));
    final b = d.uygula(beyaz).lab;
    final g = d.uygula(gri).lab;
    expect(b.l, closeTo(95, 1e-6));
    expect(b.a, closeTo(0, 1e-6));
    expect(b.b, closeTo(0, 1e-6));
    expect(g.l, closeTo(50, 1e-6));
    expect(g.a, closeTo(0, 1e-6));
    expect(g.b, closeTo(0, 1e-6));
  });

  test('kanal başına kazanç + kayma bozulmasını geri alır', () {
    const k = [0.8, 0.7, 0.55]; // sarımsı, loş ışık
    const o = [0.02, 0.015, 0.01]; // hafif parlama
    final beyaz = boz(notr(95), k, o);
    final gri = boz(notr(50), k, o);
    final d = gecerli(ReferansDuzeltmesi.kur(beyaz: beyaz, gri: gri));
    for (final gercek in [
      Srgb.sekizBit(30, 80, 160),
      Srgb.sekizBit(180, 40, 40),
      Srgb.sekizBit(90, 140, 60),
    ]) {
      final duzeltilmis = d.uygula(boz(gercek, k, o));
      expect(deltaE2000(duzeltilmis.lab, gercek.lab), lessThan(1e-6));
    }
  });

  test('bozulma yoksa düzeltme birim olur', () {
    final d = gecerli(ReferansDuzeltmesi.kur(beyaz: notr(95), gri: notr(50)));
    expect(d.kazanc.r, closeTo(1, 1e-9));
    expect(d.kayma.b, closeTo(0, 1e-9));
    final renk = Srgb.sekizBit(12, 200, 99);
    expect(d.uygula(renk).sekizBit, (12, 200, 99));
  });

  test('sonuç 0–1 arasına kırpılır', () {
    final d = gecerli(ReferansDuzeltmesi.kur(
        beyaz: Srgb.sekizBit(160, 160, 160), gri: Srgb.sekizBit(80, 80, 80)));
    final parlak = d.uygula(Srgb.sekizBit(255, 255, 255));
    expect(parlak.sekizBit, (255, 255, 255));
    final koyu = d.uygula(Srgb.sekizBit(0, 0, 0));
    expect(koyu.r, greaterThanOrEqualTo(0));
  });

  group('"Referans kartı yok" yolu', () {
    test('birim dönüşüm', () {
      const d = ReferansDuzeltmesi.yok;
      expect(d.birimMi, isTrue);
      final renk = Srgb.sekizBit(33, 66, 99);
      expect(d.uygula(renk).r, closeTo(renk.r, 1e-12));
      expect(d.uygula(renk).sekizBit, (33, 66, 99));
    });

    test('fotoLab varsayılanı düzeltmesiz', () {
      final renk = Srgb.sekizBit(33, 66, 99);
      final lab = fotoLab(renk);
      expect(lab.l, closeTo(renk.lab.l, 1e-9));
      expect(lab.a, closeTo(renk.lab.a, 1e-9));
      expect(lab.b, closeTo(renk.lab.b, 1e-9));
    });
  });

  group('doğrulama', () {
    test('beyaz kanalı ≥ 250 → beyazCokParlak', () {
      expect(
        hatali(ReferansDuzeltmesi.kur(
            beyaz: Srgb.sekizBit(250, 240, 240),
            gri: Srgb.sekizBit(120, 120, 120))),
        ReferansHatasi.beyazCokParlak,
      );
    });

    test('beyaz örneğinde doymuş oran > %5 → beyazCokParlak', () {
      expect(
        hatali(ReferansDuzeltmesi.kur(
            beyaz: Srgb.sekizBit(235, 235, 235),
            gri: Srgb.sekizBit(120, 120, 120),
            beyazDoymusOran: 0.06)),
        ReferansHatasi.beyazCokParlak,
      );
    });

    test('beyaz L* < 60 → referansUyumsuz', () {
      final beyaz = Srgb.sekizBit(140, 140, 140); // L* ≈ 58
      expect(beyaz.lab.l, lessThan(60));
      expect(
        hatali(ReferansDuzeltmesi.kur(
            beyaz: beyaz, gri: Srgb.sekizBit(60, 60, 60))),
        ReferansHatasi.referansUyumsuz,
      );
    });

    test('gri beyazdan koyu değil → referansUyumsuz', () {
      expect(
        hatali(ReferansDuzeltmesi.kur(
            beyaz: Srgb.sekizBit(200, 200, 200),
            gri: Srgb.sekizBit(210, 210, 210))),
        ReferansHatasi.referansUyumsuz,
      );
      expect(
        hatali(ReferansDuzeltmesi.kur(
            beyaz: Srgb.sekizBit(200, 200, 200),
            gri: Srgb.sekizBit(200, 200, 200))),
        ReferansHatasi.referansUyumsuz,
      );
    });

    test('bir kanalda fark çok küçük → referansUyumsuz', () {
      // Mavi kanal beyazda ve gride neredeyse aynı (renkli bir yere dokunulmuş).
      expect(
        hatali(ReferansDuzeltmesi.kur(
            beyaz: Srgb.sekizBit(230, 230, 60),
            gri: Srgb.sekizBit(110, 110, 58))),
        ReferansHatasi.referansUyumsuz,
      );
    });

    test('çok parlak, uyumsuzdan önce denetlenir', () {
      expect(
        hatali(ReferansDuzeltmesi.kur(
            beyaz: Srgb.sekizBit(255, 255, 255),
            gri: Srgb.sekizBit(255, 255, 255))),
        ReferansHatasi.beyazCokParlak,
      );
    });
  });

  test('fotoLab B12 aralığında ve düzeltilmiş', () {
    final d = gecerli(ReferansDuzeltmesi.kur(
        beyaz: Srgb.sekizBit(200, 200, 200),
        gri: Srgb.sekizBit(100, 100, 100)));
    final lab = fotoLab(Srgb.sekizBit(200, 200, 200), duzeltme: d);
    expect(lab.l, closeTo(95, 1e-6));
    expect(lab.aralikta, isTrue);
    for (var v = 0; v <= 255; v += 51) {
      expect(fotoLab(Srgb.sekizBit(v, 0, 255), duzeltme: d).aralikta, isTrue);
    }
  });
}
