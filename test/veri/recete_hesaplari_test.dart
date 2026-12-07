// Reçete hesapları (B5, B7, "boş reçete" kararı): toplam phr, pigment
// sayısı, "yapılabilir", phr → gram ve gram gösterimi.

import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/features/receteler/veri/miktar_hesaplari.dart';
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

    // Gösterim K6'da `miktarYaz`'a geçti (TASARIM 14.2); kuralları
    // miktar_hesaplari_test.dart'ta. Gram hesabıyla birlikte:
    test('gram, g gösteriminde 2 ondalığa yarım yukarı yuvarlanır', () {
      expect(miktarYaz(gramHesapla(0.5, 201), MiktarBirimi.g), '1,01 g');
      expect(miktarYaz(gramHesapla(2.5, 1000), MiktarBirimi.g), '25 g');
    });

    test('Geçersiz girdi reddedilir, eksi işareti düşmez (B-303)', () {
      expect(() => gramHesapla(1, -100), throwsArgumentError);
      expect(() => gramHesapla(1, double.nan), throwsArgumentError);
      expect(() => gramHesapla(1, double.infinity), throwsArgumentError);
      expect(() => gramHesapla(-1, 100), throwsArgumentError);
      expect(gramHesapla(1, 0), 0);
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
      // Her satır 0,004 g ("0 g"); toplam 0,012 g → "0,01 g".
      expect(miktarYaz(gramHesapla(0.4, 1), MiktarBirimi.g), '0 g');
      expect(
          miktarYaz(toplamGramHesapla(kalemler, 1), MiktarBirimi.g), '0,01 g');
      expect(toplamGramHesapla(kalemler, 1000), closeTo(12, 1e-9));
      expect(toplamGramHesapla(const [], 1000), 0);
    });
  });
}
