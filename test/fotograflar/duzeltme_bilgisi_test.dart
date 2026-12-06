// `fotograf.duzeltme_bilgisi` JSON sürüm 1 (B13, TASARIM 10.5).

import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf.dart';

void main() {
  const referansli = ReferansliDuzeltme(
    beyaz: ReferansNoktasi(x: 0.1, y: 0.2, rgb: Srgb(0.9, 0.9, 0.8)),
    gri: ReferansNoktasi(x: 0.3, y: 0.2, rgb: Srgb(0.4, 0.4, 0.35)),
  );

  test('düzeltmesiz: {"v":1,"yontem":"yok"}', () {
    expect(const Duzeltmesiz().kodla(), '{"v":1,"yontem":"yok"}');
    expect(DuzeltmeBilgisi.coz('{"v":1,"yontem":"yok"}'), const Duzeltmesiz());
  });

  test('referanslı: beyaz ve gri x, y, rgb ile gidip gelir', () {
    final metin = referansli.kodla();
    expect(
      metin,
      '{"v":1,"yontem":"referans",'
      '"beyaz":{"x":0.1,"y":0.2,"rgb":[0.9,0.9,0.8]},'
      '"gri":{"x":0.3,"y":0.2,"rgb":[0.4,0.4,0.35]}}',
    );
    expect(DuzeltmeBilgisi.coz(metin), referansli);
    // Tam sayı olarak yazılmış değerler de okunur.
    expect(
      DuzeltmeBilgisi.coz('{"v":1,"yontem":"referans",'
          '"beyaz":{"x":0,"y":1,"rgb":[1,1,1]},'
          '"gri":{"x":1,"y":0,"rgb":[0,0,0]}}'),
      isA<ReferansliDuzeltme>(),
    );
  });

  test('zemin: beyaz_zemin / gri_zemin, dokunulan nokta ile gidip gelir', () {
    const beyaz = ZeminDuzeltmesi(
      tur: ZeminTuru.beyaz,
      zemin: ReferansNoktasi(x: 0.05, y: 0.9, rgb: Srgb(0.8, 0.82, 0.75)),
    );
    expect(
      beyaz.kodla(),
      '{"v":1,"yontem":"beyaz_zemin",'
      '"zemin":{"x":0.05,"y":0.9,"rgb":[0.8,0.82,0.75]}}',
    );
    expect(DuzeltmeBilgisi.coz(beyaz.kodla()), beyaz);
    const gri = ZeminDuzeltmesi(
      tur: ZeminTuru.gri,
      zemin: ReferansNoktasi(x: 0.5, y: 0.1, rgb: Srgb(0.4, 0.4, 0.4)),
    );
    expect(gri.toJson()['yontem'], 'gri_zemin');
    expect(DuzeltmeBilgisi.coz(gri.kodla()), gri);
    expect(gri == beyaz, isFalse);
  });

  group('bozuk biçim FormatException', () {
    for (final (neden, metin) in [
      ('JSON değil', 'yok'),
      ('dizi', '[1]'),
      ('sürüm yok', '{"yontem":"yok"}'),
      ('sürüm 2', '{"v":2,"yontem":"yok"}'),
      ('bilinmeyen yöntem', '{"v":1,"yontem":"beyaz_gri"}'),
      ('zemin noktası yok', '{"v":1,"yontem":"gri_zemin"}'),
      (
        'zeminde fazla alan',
        '{"v":1,"yontem":"beyaz_zemin",'
            '"zemin":{"x":0.1,"y":0.1,"rgb":[1,1,1]},"gri":{}}'
      ),
      (
        'zemin rengi aralık dışı',
        '{"v":1,"yontem":"beyaz_zemin",'
            '"zemin":{"x":0.1,"y":0.1,"rgb":[1.5,1,1]}}'
      ),
      ('fazla alan', '{"v":1,"yontem":"yok","beyaz":{}}'),
      (
        'yalnız beyaz',
        '{"v":1,"yontem":"referans",'
            '"beyaz":{"x":0.1,"y":0.1,"rgb":[1,1,1]}}'
      ),
      (
        'rgb 2 öğe',
        '{"v":1,"yontem":"referans",'
            '"beyaz":{"x":0.1,"y":0.1,"rgb":[1,1]},'
            '"gri":{"x":0.1,"y":0.1,"rgb":[0,0,0]}}'
      ),
      (
        'aralık dışı',
        '{"v":1,"yontem":"referans",'
            '"beyaz":{"x":2,"y":0.1,"rgb":[1,1,1]},'
            '"gri":{"x":0.1,"y":0.1,"rgb":[0,0,0]}}'
      ),
      (
        'metin sayı',
        '{"v":1,"yontem":"referans",'
            '"beyaz":{"x":"0.1","y":0.1,"rgb":[1,1,1]},'
            '"gri":{"x":0.1,"y":0.1,"rgb":[0,0,0]}}'
      ),
    ]) {
      test(neden, () {
        expect(() => DuzeltmeBilgisi.coz(metin), throwsFormatException);
      });
      test('$neden: cozVeyaOkunamadi hata atmaz (B-503)', () {
        final d = DuzeltmeBilgisi.cozVeyaOkunamadi(metin);
        expect(d, DuzeltmeOkunamadi(metin));
        expect(d.gecerliMi, isFalse);
        expect(d.kodla(), metin);
      });
    }
  });

  test('gösterim sırası: ana ilk, sonra çekim yeniden eskiye', () {
    Fotograf f(String id, {bool ana = false, int yil = 2026, int dk = 0}) =>
        Fotograf(
          id: id,
          receteId: 'r',
          cekimTarihi: DateTime.utc(yil),
          bolge: const NumuneBolgesi(x: 0, y: 0, gen: 1, yuk: 1),
          duzeltme: const Duzeltmesiz(),
          hamOrtalama: const Srgb(0, 0, 0),
          fotoLab: const Lab(0, 0, 0),
          ana: ana,
          arsivlendi: false,
          olusturmaZamani: DateTime.utc(2026, 1, 1, 0, dk),
          guncellemeZamani: DateTime.utc(2026),
        );
    final liste = [
      f('a', yil: 2024),
      f('b', yil: 2026),
      f('c', ana: true, yil: 2020),
      f('d', yil: 2026, dk: 5),
    ]..sort(fotografSirasi);
    expect(liste.map((x) => x.id), ['c', 'd', 'b', 'a']);
  });
}
