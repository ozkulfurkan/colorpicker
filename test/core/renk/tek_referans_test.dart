// Tek referans (zemin) düzeltmesi (KARARLAR: beyaz tonlar gri, diğerleri
// beyaz zemin üzerinde).
import 'package:flutter_test/flutter_test.dart';
import 'package:renk_recetesi/core/renk/renk.dart';

Srgb notr(double l) => Lab(l, 0, 0).srgb;

/// Kanal başına doğrusal kazanç bozulması (beyaz dengesi + pozlama).
Srgb boz(Srgb gercek, List<double> k) {
  final d = gercek.dogrusal;
  return DogrusalRgb(k[0] * d.r, k[1] * d.g, k[2] * d.b).kirpilmis.srgb;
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
  test('zemin hedefleri: beyaz L* 95, gri L* 50, nötr', () {
    expect(ZeminHedefleri.beyaz, const Lab(95, 0, 0));
    expect(ZeminHedefleri.gri, const Lab(50, 0, 0));
    expect(ZeminHedefleri.hedef(ZeminTuru.gri), ZeminHedefleri.gri);
  });

  for (final tur in ZeminTuru.values) {
    test('${tur.name} zemin: ölçülen zemin nötr hedefe gider', () {
      // Renk kayması zemin kroma sınırının (C*ab 12) altında kalır.
      final zemin =
          boz(notr(ZeminHedefleri.hedef(tur).l), const [0.85, 0.8, 0.65]);
      final d =
          gecerli(ReferansDuzeltmesi.tekReferansKur(zemin: zemin, tur: tur));
      final z = d.uygula(zemin).lab;
      expect(z.l, closeTo(ZeminHedefleri.hedef(tur).l, 1e-6));
      expect(z.a, closeTo(0, 1e-6));
      expect(z.b, closeTo(0, 1e-6));
      expect(d.kayma, const DogrusalRgb(0, 0, 0));
    });
  }

  test('kanal başına kazanç bozulmasını numunede geri alır', () {
    // Sarımsı, loş ışık; zemin kroması sınırın (C*ab 12) altında.
    const k = [0.8, 0.72, 0.6];
    final zemin = boz(notr(95), k);
    final d = gecerli(
        ReferansDuzeltmesi.tekReferansKur(zemin: zemin, tur: ZeminTuru.beyaz));
    for (final gercek in [
      Srgb.sekizBit(30, 80, 160),
      Srgb.sekizBit(180, 40, 40),
      Srgb.sekizBit(90, 140, 60),
    ]) {
      final duz = d.uygula(boz(gercek, k));
      expect(deltaE2000(duz.lab, gercek.lab), lessThan(1e-6));
    }
  });

  test('zemin kroması 12\'yi aşarsa ya da gri zemin çok açıksa uyumsuz', () {
    // Çok güçlü sarı ışık (mavi kanal ×0,55): beyaz zemin C*ab ≈ 12,04.
    expect(
        hatali(ReferansDuzeltmesi.tekReferansKur(
            zemin: boz(notr(95), const [0.8, 0.7, 0.55]),
            tur: ZeminTuru.beyaz)),
        ReferansHatasi.zeminUyumsuz);
    expect(ZeminEsikleri.kromaEnCok, 12);
    expect(ZeminEsikleri.griLEnCok, 75);
    expect(
        hatali(ReferansDuzeltmesi.tekReferansKur(
            zemin: notr(76), tur: ZeminTuru.gri)),
        ReferansHatasi.zeminUyumsuz);
    // Aynı açık gri, beyaz zemin olarak geçerli (L* ≥ 60).
    gecerli(ReferansDuzeltmesi.tekReferansKur(
        zemin: notr(76), tur: ZeminTuru.beyaz));
  });

  test('beyaz tonlu numune gri zeminde de düzelir', () {
    const k = [0.6, 0.62, 0.7]; // mavimsi, koyu
    final zemin = boz(notr(50), k);
    final d = gecerli(
        ReferansDuzeltmesi.tekReferansKur(zemin: zemin, tur: ZeminTuru.gri));
    final numune = Srgb.sekizBit(235, 232, 220);
    final duz = d.uygula(boz(numune, k));
    expect(deltaE2000(duz.lab, numune.lab), lessThan(1e-6));
    expect(fotoLab(boz(numune, k), duzeltme: d).l, closeTo(numune.lab.l, 1e-6));
  });

  test('zemin doymuşsa "zemin çok parlak"', () {
    expect(
      hatali(ReferansDuzeltmesi.tekReferansKur(
          zemin: Srgb.sekizBit(250, 240, 240), tur: ZeminTuru.beyaz)),
      ReferansHatasi.zeminCokParlak,
    );
    expect(
      hatali(ReferansDuzeltmesi.tekReferansKur(
        zemin: Srgb.sekizBit(200, 200, 200),
        tur: ZeminTuru.beyaz,
        zeminDoymusOran: 0.06,
      )),
      ReferansHatasi.zeminCokParlak,
    );
    // %5 tam sınır kabul edilir.
    gecerli(ReferansDuzeltmesi.tekReferansKur(
      zemin: Srgb.sekizBit(200, 200, 200),
      tur: ZeminTuru.beyaz,
      zeminDoymusOran: 0.05,
    ));
  });

  test('zemin türüne göre çok koyuysa "zemin çok koyu"', () {
    // L* ≈ 55: beyaz zemin için koyu, gri zemin için geçerli.
    final orta = notr(55);
    expect(
      hatali(
          ReferansDuzeltmesi.tekReferansKur(zemin: orta, tur: ZeminTuru.beyaz)),
      ReferansHatasi.zeminCokKoyu,
    );
    gecerli(ReferansDuzeltmesi.tekReferansKur(zemin: orta, tur: ZeminTuru.gri));
    expect(
      hatali(ReferansDuzeltmesi.tekReferansKur(
          zemin: notr(15), tur: ZeminTuru.gri)),
      ReferansHatasi.zeminCokKoyu,
    );
    // Bir kanal neredeyse sıfır (L* yeterli olsa da) kazanç patlamasın.
    expect(
      hatali(ReferansDuzeltmesi.tekReferansKur(
          zemin: Srgb.sekizBit(240, 240, 2), tur: ZeminTuru.beyaz)),
      ReferansHatasi.zeminCokKoyu,
    );
  });

  test('düzeltilmiş değer kırpılır, B12 aralığında kalır', () {
    final d = gecerli(ReferansDuzeltmesi.tekReferansKur(
        zemin: notr(62), tur: ZeminTuru.beyaz));
    final lab = fotoLab(Srgb.sekizBit(245, 245, 245), duzeltme: d);
    expect(lab.l, lessThanOrEqualTo(100));
    expect(lab.l, greaterThanOrEqualTo(0));
  });
}
