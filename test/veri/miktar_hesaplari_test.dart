// Miktarla reçete girişi (K6, TASARIM 14.1, 14.2): birim dönüşümü,
// yuvarlama ve gösterim kuralları.
import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/features/receteler/veri/miktar_hesaplari.dart';

void main() {
  group('Birim dönüşümü ve phr', () {
    test('miktarKg ve kgdanBirime', () {
      expect(miktarKg(350, MiktarBirimi.g), 0.35);
      expect(miktarKg(800, MiktarBirimi.mg), 0.0008);
      expect(miktarKg(1.2, MiktarBirimi.kg), 1.2);
      expect(kgdanBirime(0.35, MiktarBirimi.g), closeTo(350, 1e-9));
      expect(kgdanBirime(0.0008, MiktarBirimi.mg), closeTo(800, 1e-9));
    });

    test('phr = miktar_kg ÷ parti × 100 (Furkan örneği, 350 kg)', () {
      expect(phrHesapla(1.2, MiktarBirimi.kg, 350),
          closeTo(0.342857142857, 1e-12));
      expect(phrHesapla(350, MiktarBirimi.g, 350), closeTo(0.1, 1e-15));
      expect(phrHesapla(800, MiktarBirimi.mg, 350), closeTo(0.000228571, 1e-9));
      expect(phrHesapla(3.5, MiktarBirimi.kg, 350), 1);
    });

    test('miktarHesapla phrHesapla ile gidiş-dönüş', () {
      for (final b in MiktarBirimi.values) {
        final phr = phrHesapla(123.456, b, 350);
        expect(miktarHesapla(phr, 350, b), closeTo(123.456, 1e-9));
        expect(phrTutarliMi(phr, phrHesapla(123.456, b, 350)), isTrue);
      }
    });

    test('phrTutarliMi göreli 1e-9', () {
      expect(phrTutarliMi(1, 1 + 1e-10), isTrue);
      expect(phrTutarliMi(1, 1 + 1e-8), isFalse);
      expect(phrTutarliMi(1e-6, 1e-6 * (1 + 1e-10)), isTrue);
      expect(phrTutarliMi(double.nan, 1), isFalse);
    });
  });

  group('Uygun birim (14.1)', () {
    test('< 1 g → mg, < 1000 g → g, değilse kg', () {
      expect(uygunBirim(0.999), MiktarBirimi.mg);
      expect(uygunBirim(1), MiktarBirimi.g);
      expect(uygunBirim(999.99), MiktarBirimi.g);
      expect(uygunBirim(1000), MiktarBirimi.kg);
    });

    test('uygunMiktar kg değerini çevirir', () {
      final m = uygunMiktar(0.0008);
      expect(m.birim, MiktarBirimi.mg);
      expect(m.miktar, closeTo(800, 1e-9));
      expect(uygunMiktar(1.2).birim, MiktarBirimi.kg);
    });

    test('Birim yuvarlamadan sonra seçilir (B4, UI-6)', () {
      // 9999,996 g → "10 kg".
      final on = uygunMiktar(9.999996);
      expect(on.birim, MiktarBirimi.kg);
      expect(miktarYaz(on.miktar, on.birim), '10 kg');
      // 999,996 g → g'de "1000" olurdu → kg, "1 kg".
      final bin = uygunMiktar(0.999996);
      expect(bin.birim, MiktarBirimi.kg);
      expect(miktarYaz(bin.miktar, bin.birim), '1 kg');
      // 999,96 mg → mg'de "1000" olurdu → g, "1 g".
      final mg = uygunMiktar(0.00099996);
      expect(mg.birim, MiktarBirimi.g);
      expect(miktarYaz(mg.miktar, mg.birim), '1 g');
      // 999,94 mg → "999,9 mg" kalır.
      expect(uygunMiktar(0.00099994).birim, MiktarBirimi.mg);
      // 750 g @ 350 kg → 500 kg: 1071,43 g değil "1,071 kg".
      final phr = phrHesapla(750, MiktarBirimi.g, 350);
      final olcekli = uygunMiktar(phr * 500 / 100);
      expect(miktarYaz(olcekli.miktar, olcekli.birim), '1,071 kg');
      // 800 mg @ 350 → 500: 1142,9 mg değil "1,14 g".
      final phr2 = phrHesapla(800, MiktarBirimi.mg, 350);
      final g = uygunMiktar(phr2 * 500 / 100);
      expect(miktarYaz(g.miktar, g.birim), '1,14 g');
    });
  });

  group('Denetim', () {
    test('partiDenetle', () {
      expect(partiDenetle(350), isNull);
      expect(partiDenetle(10000), isNull);
      expect(partiDenetle(350.125), isNull);
      expect(partiDenetle(0), MiktarHatasi.sifirdanBuyukOlmali);
      expect(partiDenetle(10000.001), MiktarHatasi.cokBuyuk);
      expect(partiDenetle(1.2345), MiktarHatasi.ondalik);
      expect(partiDenetle(double.infinity), MiktarHatasi.gecersiz);
    });

    test('kalemMiktariDenetle: miktar_kg ≤ parti × 10', () {
      expect(kalemMiktariDenetle(3500, MiktarBirimi.kg, 350), isNull);
      expect(
        kalemMiktariDenetle(3500.001, MiktarBirimi.kg, 350),
        MiktarHatasi.partiIcinFazla,
      );
      expect(
        kalemMiktariDenetle(0, MiktarBirimi.g, 350),
        MiktarHatasi.sifirdanBuyukOlmali,
      );
      expect(partiIcinEnCokKg(350), 3500);
    });

    test('Uyarılar: phr > 20 çok fazla, < 0,0001 çok az', () {
      expect(miktarUyarisi(20), isNull);
      expect(miktarUyarisi(20.0001), MiktarUyarisi.cokFazla);
      expect(miktarUyarisi(0.0001), isNull);
      expect(miktarUyarisi(0.00009), MiktarUyarisi.cokAz);
      expect(miktarUyarisi(0), isNull);
    });
  });

  group('Gösterim (14.2)', () {
    test('ondalikYaz: yarımı yukarı, gereksiz sıfırsız, virgül', () {
      expect(ondalikYaz(12.5, 2), '12,5');
      expect(ondalikYaz(350, 2), '350');
      expect(ondalikYaz(1.005, 2), '1,01');
      expect(ondalikYaz(349.994, 2), '349,99');
      expect(ondalikYaz(0.00004, 4), '0');
      expect(ondalikYaz(0.00005, 4), '0,0001');
      expect(ondalikYaz(9.9995, 3), '10');
      expect(ondalikYaz(-1.5, 1), '-1,5');
      expect(ondalikYaz(1e-9, 3), '0');
    });

    test('miktarYaz: mg 1, g 2, kg 3 ondalık; < 0,1 mg', () {
      expect(miktarYaz(812.54, MiktarBirimi.mg), '812,5 mg');
      expect(miktarYaz(8, MiktarBirimi.mg), '8 mg');
      expect(miktarYaz(0.05, MiktarBirimi.mg), '< 0,1 mg');
      expect(miktarYaz(0.05, MiktarBirimi.mg), Metinler.mgAz);
      expect(miktarYaz(12.5, MiktarBirimi.g), '12,5 g');
      expect(miktarYaz(349.994, MiktarBirimi.g), '349,99 g');
      expect(miktarYaz(1.2, MiktarBirimi.kg), '1,2 kg');
      expect(miktarYaz(2.4504, MiktarBirimi.kg), '2,45 kg');
    });

    test('miktarEtiketi ekran okuyucu için birim adıyla', () {
      expect(miktarEtiketi(350, MiktarBirimi.g), '350 gram');
      expect(miktarEtiketi(1.2, MiktarBirimi.kg), '1,2 kilogram');
      expect(miktarEtiketi(0.01, MiktarBirimi.mg), '0,1 miligramdan az');
    });

    test('hesaplananPhrYaz: en çok 4 ondalık; < 0,0001 phr', () {
      expect(hesaplananPhrYaz(phrHesapla(1.2, MiktarBirimi.kg, 350)),
          '0,3429 phr');
      expect(hesaplananPhrYaz(0.1), '0,1 phr');
      expect(hesaplananPhrYaz(phrHesapla(800, MiktarBirimi.mg, 350)),
          '0,0002 phr');
      expect(hesaplananPhrYaz(0.00005), '< 0,0001 phr');
      expect(hesaplananPhrEtiketi(0.00005), "0,0001 phr'den az");
    });

    test('yazilanMiktarYaz ve kgYaz en kısa, en çok 3 ondalık', () {
      expect(yazilanMiktarYaz(350), '350');
      expect(yazilanMiktarYaz(1.2), '1,2');
      expect(kgYaz(351.5514), '351,551');
      expect(kgYaz(350), '350');
    });

    test('phrAlanMetni: 3 ondalık; çok küçükte 4 anlamlı basamak', () {
      expect(phrAlanMetni(1.25), '1,25');
      expect(phrAlanMetni(phrHesapla(1.2, MiktarBirimi.kg, 350)), '0,343');
      expect(phrAlanMetni(phrHesapla(800, MiktarBirimi.mg, 350)), '0,0002286');
      expect(phrAlanMetni(2.286e-7), '0,0000002286');
    });

    test('ondalikUygunMu kayan nokta artığına dayanıklı', () {
      expect(ondalikUygunMu(350.123, 3), isTrue);
      expect(ondalikUygunMu(0.001, 3), isTrue);
      expect(ondalikUygunMu(0.0015, 3), isFalse);
    });
  });
}
