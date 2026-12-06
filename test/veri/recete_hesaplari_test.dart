// Reçete hesapları (B5, B7, "boş reçete" kararı): toplam phr, pigment
// sayısı, "yapılabilir", phr → gram ve gram gösterimi.

import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';
import 'package:renk_recetesi/features/receteler/veri/recete_hesaplari.dart';

import '../yardimcilar/bellek_baz_malzeme_deposu.dart';
import '../yardimcilar/bellek_pigment_deposu.dart';

ReceteKalemi _kalem(
  String kod,
  double phr, {
  bool stokta = true,
  bool arsivlendi = false,
  int sira = 0,
}) =>
    ReceteKalemi(
      id: 'k-$kod',
      pigment: ornekPigment(kod: kod, stokta: stokta, arsivlendi: arsivlendi),
      oranPhr: phr,
      sira: sira,
    );

void main() {
  group('phr yazımı (B-308)', () {
    test('en çok 3 ondalık, gereksiz sıfır yok, virgül', () {
      expect(phrYaz(0.1 + 0.2), '0,3');
      expect(phrYaz(3.75), '3,75');
      expect(phrYaz(2), '2');
      expect(phrYaz(1000), '1000');
      expect(phrYaz(0.0004), '0');
      expect(phrYaz(1.2346), '1,235');
      expect(phrYaz(0), '0');
    });
  });

  group('Toplam phr ve pigment sayısı', () {
    test('Boş reçete: toplam 0, pigment sayısı 0', () {
      expect(toplamPhrHesapla(const []), 0);
      expect(pigmentSayisiHesapla(const []), 0);
    });

    test('Kalemler toplanır ve sayılır', () {
      final kalemler = [_kalem('P1', 2.5), _kalem('P2', 0.25), _kalem('P3', 1)];
      expect(toplamPhrHesapla(kalemler), 3.75);
      expect(pigmentSayisiHesapla(kalemler), 3);
    });
  });

  group('Yapılabilir (B5)', () {
    test('Boş reçete yapılamaz', () {
      expect(yapilabilirMi(const []), isFalse);
    });

    test('Bütün pigmentler stokta ve arşivsiz → yapılabilir', () {
      expect(yapilabilirMi([_kalem('P1', 1), _kalem('P2', 1)]), isTrue);
    });

    test('Bir pigment stokta değil → yapılamaz', () {
      expect(
        yapilabilirMi([_kalem('P1', 1), _kalem('P2', 1, stokta: false)]),
        isFalse,
      );
    });

    test('Arşivli ama stokta pigment → yapılamaz', () {
      expect(yapilabilirMi([_kalem('P1', 1, arsivlendi: true)]), isFalse);
    });
  });

  group('Gram (B7)', () {
    test('gram = phr × baz_g / 100', () {
      expect(gramHesapla(2.5, 1000), 25);
      expect(gramHesapla(0.001, 100), closeTo(0.001, 1e-12));
      expect(gramHesapla(1000, 25000), 250000);
    });

    test('0,01 g\'a yuvarlanır, ondalık virgül, binlik ayırıcı yok (KARARLAR)',
        () {
      expect(gramYaz(25), '25,00 g');
      expect(gramYaz(0.01), '0,01 g');
      expect(gramYaz(1.234), '1,23 g');
      expect(gramYaz(1.235), '1,24 g');
      expect(gramYaz(0.015), '0,02 g');
      expect(gramYaz(999.999), '1000,00 g');
      expect(gramYaz(1234.5), '1234,50 g');
      expect(gramYaz(1234567.891), '1234567,89 g');
    });

    test('0,01 g altı "< 0,01 g" yazılır', () {
      expect(gramYaz(gramHesapla(0.001, 100)), '< 0,01 g');
      expect(gramYaz(0.0099), '< 0,01 g');
      expect(gramYaz(0.005), '< 0,01 g');
    });

    test('Sıfır ve sonsuz', () {
      expect(gramYaz(0), '0,00 g');
      expect(gramYaz(double.nan), '– g');
    });

    test('Yarım kuruş ondalık olarak yukarı yuvarlanır (B-302)', () {
      expect(gramYaz(gramHesapla(0.5, 201)), '1,01 g'); // 1,005 g
      expect(gramYaz(1.005), '1,01 g');
      expect(gramYaz(2.675), '2,68 g');
      expect(gramYaz(1.0049), '1,00 g');
      expect(gramYaz(0.0149), '0,01 g');
      expect(gramYaz(1e7), '10000000,00 g');
    });

    test('Geçersiz girdi reddedilir, eksi işareti düşmez (B-303)', () {
      expect(() => gramHesapla(1, -100), throwsArgumentError);
      expect(() => gramHesapla(1, double.nan), throwsArgumentError);
      expect(() => gramHesapla(1, double.infinity), throwsArgumentError);
      expect(() => gramHesapla(-1, 100), throwsArgumentError);
      expect(gramHesapla(1, 0), 0);
      expect(gramYaz(-0.5), '-0,50 g');
    });
  });

  group('ReceteDetayi hesaplanan alanları', () {
    test('Detay alanları hesap işlevleriyle aynı', () {
      final detay = ReceteDetayi(
        recete: Recete(
          id: 'r1',
          kod: 'R001',
          renkAdi: 'Lacivert',
          renkAilesi: RenkAilesi.mavi,
          bazMalzemeId: 'id-TPR',
          numuneKalinligiMm: null,
          durum: ReceteDurumu.deneme,
          musteri: null,
          tarih: null,
          notlar: null,
          arsivlendi: false,
          anaFotografId: null,
          olusturmaZamani: DateTime.utc(2026, 12, 6),
          guncellemeZamani: DateTime.utc(2026, 12, 6),
        ),
        bazMalzeme: ornekBazMalzeme(kod: 'TPR'),
        kalemler: [_kalem('P1', 1.5), _kalem('P2', 0.5, stokta: false)],
      );
      expect(detay.toplamPhr, 2);
      expect(detay.pigmentSayisi, 2);
      expect(detay.yapilabilir, isFalse);
    });
  });

  group('Baz malzeme miktarı (TASARIM 9.6)', () {
    test('boş metin: miktar yok, hata yok', () {
      expect(bazMiktariCoz(''), (gram: null, hata: null));
      expect(bazMiktariCoz('   '), (gram: null, hata: null));
    });

    test('virgül ve nokta ondalık; binlik ayırıcı yok', () {
      expect(bazMiktariCoz('1000').gram, 1000);
      expect(bazMiktariCoz(' 12,5 ').gram, 12.5);
      expect(bazMiktariCoz('1.000').gram, 1);
      expect(bazMiktariCoz(',5').gram, 0.5);
      expect(bazMiktariCoz('1000000').gram, 1000000);
    });

    test('sayı değil, ≤ 0 ve 1000000 üstü reddedilir', () {
      for (final metin in ['abc', '1,2,3', '1e3', '-', ',', '1 000']) {
        expect(
            bazMiktariCoz(metin), (gram: null, hata: Metinler.miktarGecersiz),
            reason: metin);
      }
      expect(bazMiktariCoz('0').hata, Metinler.miktarSifirdanBuyuk);
      expect(bazMiktariCoz('0,0').hata, Metinler.miktarSifirdanBuyuk);
      expect(bazMiktariCoz('-5').hata, Metinler.miktarSifirdanBuyuk);
      expect(bazMiktariCoz('1000000,01').hata, Metinler.miktarCokBuyuk);
      // B-404: sonsuza taşan rakam dizisi de "çok büyük"tür.
      expect(bazMiktariCoz('9' * 400).hata, Metinler.miktarCokBuyuk);
    });
  });

  group('Eksik pigmentler ve toplam gram', () {
    test('stokta olmayan ve arşivli kalemler sırayla; arşiv önce gelir', () {
      final eksik = eksikPigmentler([
        _kalem('P1', 1),
        _kalem('P2', 1, stokta: false),
        _kalem('P3', 1, arsivlendi: true, stokta: false),
        _kalem('P4', 1, arsivlendi: true),
      ]);
      expect(eksik.map((e) => e.pigment.kod), ['P2', 'P3', 'P4']);
      expect(eksik.map((e) => e.arsivde), [false, true, true]);
      expect(eksikPigmentler(const []), isEmpty);
    });

    test('toplam gram yuvarlanmamış gramların toplamıdır', () {
      final kalemler = [
        _kalem('P1', 0.4),
        _kalem('P2', 0.4),
        _kalem('P3', 0.4)
      ];
      // Her satır 0,004 g ("< 0,01 g"); toplam 0,012 g → "0,01 g".
      expect(gramYaz(gramHesapla(0.4, 1)), Metinler.gramCokAz);
      expect(gramYaz(toplamGramHesapla(kalemler, 1)), '0,01 g');
      expect(toplamGramHesapla(kalemler, 1000), closeTo(12, 1e-9));
      expect(toplamGramHesapla(const [], 1000), 0);
    });
  });
}
