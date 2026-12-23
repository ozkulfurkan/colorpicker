import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/features/olcumler/olcum_bolumu.dart';
import 'package:renk_recetesi/features/olcumler/olcum_formu.dart';
import 'package:renk_recetesi/features/olcumler/veri/olcum.dart';
import 'package:renk_recetesi/features/olcumler/veri/supabase_olcum_deposu.dart';

final _r = Reflektans(
  baslangicNm: 400,
  adimNm: 10,
  degerler: [for (var i = 0; i < 31; i++) 0.1 + i * 0.02],
);

CihazOlcum olcum({
  OlcumKosullari kosullar = const OlcumKosullari(),
  Reflektans? reflektans,
  Lab lab = const Lab(50, 10, 10),
  Lab? cihazin,
}) =>
    CihazOlcum(
      id: 'o',
      receteId: 'r',
      lab: lab,
      cihazinLab: cihazin,
      reflektans: reflektans,
      kosullar: kosullar,
      olusturmaZamani: DateTime.utc(2026),
      guncellemeZamani: DateTime.utc(2026),
    );

void main() {
  group('OlcumGirdisi', () {
    test('Lab ya da reflektans gerekir', () {
      expect(() => const OlcumGirdisi(yogunluk: 1).normallestir(),
          throwsA(isA<GecersizVeriHatasi>()));
      const OlcumGirdisi(lab: Lab(1, 2, 3)).normallestir();
      OlcumGirdisi(reflektans: _r).normallestir();
    });

    test('sınırlar', () {
      for (final g in [
        const OlcumGirdisi(lab: Lab(101, 0, 0)),
        const OlcumGirdisi(lab: Lab(double.nan, 0, 0)),
        const OlcumGirdisi(lab: Lab(50, 0, 0), yogunluk: 0.01),
        const OlcumGirdisi(lab: Lab(50, 0, 0), aciklikMm: 0),
        const OlcumGirdisi(lab: Lab(50, 0, 0), kalinlikMm: 51),
        const OlcumGirdisi(
          lab: Lab(50, 0, 0),
          kosullar: OlcumKosullari(tekrar: 0),
        ),
        OlcumGirdisi(lab: const Lab(50, 0, 0), tarih: DateTime.utc(1999)),
        OlcumGirdisi(
          reflektans:
              Reflektans(baslangicNm: 400, adimNm: 10, degerler: const [1]),
        ),
      ]) {
        expect(g.normallestir, throwsA(isA<GecersizVeriHatasi>()));
      }
    });

    test('reflektans varsa Lab ondan hesaplanır, cihazınki ayrı saklanır', () {
      final g = OlcumGirdisi(lab: const Lab(1, 2, 3), reflektans: _r);
      expect(g.kullanilanLab, _r.lab());
      final j = olcumJson(g);
      expect(j['l'], _r.lab().l);
      expect(j['cihazin_l'], 1);
      expect(j['reflektans'], _r.degerler);
      final yalnizLab = olcumJson(const OlcumGirdisi(lab: Lab(1, 2, 3)));
      expect(yalnizLab['l'], 1);
      expect(yalnizLab['cihazin_l'], isNull);
    });
  });

  group('koşullar', () {
    test('ışık, gözlemci ve SCI/SCE farkı karşılaştırmayı engeller', () {
      const k = OlcumKosullari();
      expect(k.karsilastirilabilir(k.copyWith(tekrar: 1)), isTrue);
      expect(k.karsilastirilabilir(k.copyWith(isik: Isik.a)), isFalse);
      expect(k.karsilastirilabilir(k.copyWith(gozlemci: 2)), isFalse);
      expect(k.karsilastirilabilir(k.copyWith(mod: OlcumModu.sce)), isFalse);
    });

    test('farklı koşul: uyarı; dalga boyu varsa ışık çevrilir', () {
      final ana = olcum();
      expect(olcumKarsilastirmasi(olcum(), ana), 'Geçerli ölçüme göre ΔE 0,0');
      const a = OlcumKosullari(isik: Isik.a);
      expect(olcumKarsilastirmasi(olcum(kosullar: a), ana),
          Metinler.farkliKosulKarsilastirilmadi);
      final cevrilen = olcum(
        kosullar: a,
        reflektans: _r,
        lab: _r.lab(isik: Isik.a),
      );
      expect(cevrilen.labKosulda(const OlcumKosullari()), _r.lab());
      expect(
        olcum(reflektans: _r, kosullar: a.copyWith(mod: OlcumModu.sce))
            .labKosulda(const OlcumKosullari()),
        isNull,
      );
    });

    test('ayar JSON gidiş dönüş ve bozuk ayar', () {
      const v = OlcumVarsayilani(
        kosullar: OlcumKosullari(isik: Isik.tl84, gozlemci: 2, tekrar: 5),
        cihazAdi: 'Deneme cihazı',
        aciklikMm: 8,
        zemin: OlcumZemini.beyaz,
      );
      final d = OlcumVarsayilani.jsondan(v.json);
      expect(d.kosullar, v.kosullar);
      expect(d.json, v.json);
      expect(
        OlcumVarsayilani.jsondan(const {'isik': 'x', 'gozlemci': 7}).kosullar,
        const OlcumKosullari(),
      );
    });
  });

  test('yoğunluk köpüren bazlarda öne çıkar', () {
    expect(
      BazMalzemeTipi.values.where((t) => t.yogunlukOnemli),
      [
        BazMalzemeTipi.tr_light,
        BazMalzemeTipi.pvc_mikrolayt,
        BazMalzemeTipi.pvc_airblow,
      ],
    );
  });

  group('OlcumFormu', () {
    test('boş form geçerlidir; koşullar ölçüm sayılmaz', () {
      final f = OlcumFormu();
      expect(f.bos, isTrue);
      expect(f.dogrula(), isNull);
      f.kosullar = f.kosullar.copyWith(isik: Isik.a);
      expect(f.bos, isTrue);
      expect(f.dogrula(zorunlu: true), f.lOdak);
    });

    test('eksik ve hatalı alan', () {
      final f = OlcumFormu()..l.text = '50';
      expect(f.dogrula(), f.aOdak);
      f
        ..a.text = '−12,345'
        ..b.text = '200';
      expect(f.dogrula(), f.bOdak);
      f.b.text = '20';
      expect(f.dogrula(), isNull);
      expect(f.girdi().lab, const Lab(50, -12.345, 20));
    });

    test('hesaplanan ile cihazınki ΔE 0,5’ten farklıysa uyarır', () {
      final lab = _r.lab();
      final f = OlcumFormu()
        ..dalgaBoyunuAc()
        ..dalgaBoyu.text = _r.degerler.join('\n')
        ..l.text = '${lab.l}'
        ..a.text = '${lab.a}'
        ..b.text = '${lab.b}';
      expect(f.hesapFarkiUyarisi, isNull);
      f.l.text = '${lab.l + 5}';
      expect(f.hesapFarkiUyarisi, greaterThan(0.5));
      expect(f.dogrula(), isNull);
    });

    test('kayıtlı ölçüm değişmeden aynen geri okunur', () {
      final kayit = olcum(
        reflektans: _r,
        lab: _r.lab(),
        cihazin: const Lab(41.234567, -1.5, 0),
        kosullar: const OlcumKosullari(tekrar: 7),
      );
      final f = OlcumFormu(olcum: kayit);
      expect(f.degisti, isFalse);
      final g = f.girdi();
      expect(g.reflektans, _r);
      expect(g.lab, kayit.cihazinLab);
      expect(g.kosullar, kayit.kosullar);
      expect(g.beklenen, kayit.guncellemeZamani);
    });

    test('geç gelen varsayılan yalnız dokunulmamış formu değiştirir', () {
      const v = OlcumVarsayilani(kosullar: OlcumKosullari(gozlemci: 2));
      final f = OlcumFormu()..varsayilanGeldi(v);
      expect(f.kosullar.gozlemci, 2);
      expect(f.degisti, isFalse);
      final dokunulan = OlcumFormu()
        ..l.text = '5'
        ..varsayilanGeldi(v);
      expect(dokunulan.kosullar.gozlemci, 10);
      expect(dokunulan.kosulFarkli, isTrue);
    });
  });

  test('sayacın iyelik eki', () {
    for (final (n, ek) in const [
      (0, "0'ı"), (1, "1'i"), (3, "3'ü"), (6, "6'sı"), (9, "9'u"), //
      (10, "10'u"), (20, "20'si"), (40, "40'ı"), (50, "50'si"),
      (70, "70'i"), (100, "100'ü"), (180, "180'i"), (1000, "1000'i"),
    ]) {
      expect(Metinler.hazirSayaci(2000, n), '2000 reçetenin $ek hazır');
    }
  });
}
