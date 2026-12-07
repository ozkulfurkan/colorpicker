// K2 kapanış düzeltmelerinin birim testleri: G-301 (metinTemizle), G-303
// (reçete tarihi aralığı), B-401 (kesin toplam ve karışım), B-402 (arama
// anahtarı), B-404 (sonsuza taşan miktar).

import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/veri/girdi_sinirlari.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';
import 'package:renk_recetesi/features/receteler/recete_suzgeci.dart';
import 'package:renk_recetesi/features/receteler/veri/miktar_hesaplari.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';
import 'package:renk_recetesi/features/receteler/veri/recete_hesaplari.dart';

Pigment _pigment(String id) => Pigment(
      id: id,
      kod: id.toUpperCase(),
      ad: id,
      renkAilesi: RenkAilesi.mavi,
      tip: PigmentTipi.toz,
      tedarikci: null,
      kgFiyati: null,
      stokta: true,
      isiDayanimiC: null,
      notlar: null,
      arsivlendi: false,
      olusturmaZamani: DateTime.utc(2026),
      guncellemeZamani: DateTime.utc(2026),
    );

List<ReceteKalemi> _kalemler(List<double> phrler) => [
      for (final (i, phr) in phrler.indexed)
        ReceteKalemi(
            id: 'k$i', pigment: _pigment('p$i'), oranPhr: phr, sira: i),
    ];

ReceteGirdisi _girdi({String renkAdi = 'Mavi', DateTime? tarih}) =>
    ReceteGirdisi(
      kod: 'R1',
      renkAdi: renkAdi,
      renkAilesi: RenkAilesi.mavi,
      bazMalzemeId: 'b1',
      tarih: tarih,
    );

void main() {
  group('G-301: metinTemizle', () {
    test('görünmez, yön ve denetim karakterlerini siler', () {
      expect(metinTemizle('Lac\u202Evert\u0007'), 'Lacvert');
      expect(metinTemizle('a\u200Bb\u200Cc\u200Dd\u2060e\uFEFFf'), 'abcdef');
      expect(metinTemizle('\u2066x\u2069\u200E\u200F\u061C'), 'x');
      expect(metinTemizle('a\u0085b\u007Fc'), 'abc');
      expect(metinTemizle('a\nb\tc\r'), 'abc');
    });

    test('notlarda satır sonu ve sekme kalır, \\r silinir', () {
      expect(
        metinTemizle('a\r\nb\tc\u200B', satirSonuKalsin: true),
        'a\nb\tc',
      );
    });

    test('Türkçe harfler ve olağan noktalama değişmez', () {
      const metin = 'Işık Ayakkabı – Çağ Şöğü (İzmir) %5, "ö"';
      expect(metinTemizle(metin), metin);
    });

    test('pigment ve baz malzeme adında da uygulanır', () {
      expect(
        () => PigmentGirdisi(
          kod: 'P1',
          ad: '\u200B\u202E',
          renkAilesi: RenkAilesi.mavi,
          tip: PigmentTipi.toz,
        ).normallestir(),
        throwsA(isA<GecersizVeriHatasi>()),
      );
      final p = PigmentGirdisi(
        kod: 'P1',
        ad: 'Ultra\u200Bmarin',
        renkAilesi: RenkAilesi.mavi,
        tip: PigmentTipi.toz,
        tedarikci: '\u2060',
        notlar: 'satır 1\nsatır 2\u202E',
      ).normallestir();
      expect(p.ad, 'Ultramarin');
      expect(p.tedarikci, isNull);
      expect(p.notlar, 'satır 1\nsatır 2');

      final b = BazMalzemeGirdisi(
        kod: 'TPR',
        ad: 'T\u0000PR',
        tip: BazMalzemeTipi.tpr,
        notlar: '\uFEFF',
      ).normallestir();
      expect(b.ad, 'TPR');
      expect(b.notlar, isNull);
    });

    test('reçetede yalnız görünmez karakterli renk adı reddedilir', () {
      expect(
        () => _girdi(renkAdi: ' \u200B ').normallestir(),
        throwsA(isA<GecersizVeriHatasi>()),
      );
    });
  });

  group('G-303: reçete tarihi aralığı', () {
    final simdi = DateTime(2026, 12, 6);
    test('2000 ile bu yıl + 5 arası geçerli; dışı hata', () {
      expect(receteTarihiDenetle(null, simdi: simdi), isNull);
      expect(receteTarihiDenetle(DateTime.utc(2000), simdi: simdi), isNull);
      expect(
        receteTarihiDenetle(DateTime.utc(2031, 12, 31), simdi: simdi),
        isNull,
      );
      expect(
        receteTarihiDenetle(DateTime.utc(1999, 12, 31), simdi: simdi),
        Metinler.tarihSinirDisi(2000, 2031),
      );
      expect(
        receteTarihiDenetle(DateTime.utc(2032), simdi: simdi),
        Metinler.tarihSinirDisi(2000, 2031),
      );
    });

    test('normallestir aralık dışı tarihte GecersizVeriHatasi atar', () {
      expect(
        () => _girdi(tarih: DateTime.utc(1990)).normallestir(),
        throwsA(isA<GecersizVeriHatasi>()),
      );
      expect(
        _girdi(tarih: DateTime.utc(2026, 12, 6, 15)).normallestir().tarih,
        DateTime.utc(2026, 12, 6),
      );
    });
  });

  group('B-401: kesin toplam gram ve toplam karışım', () {
    test('yarım kuruş yukarı yuvarlanır', () {
      expect(
        ondalikYaz(toplamGramHesapla(_kalemler([16.753, 73.872]), 193.44), 2),
        '175,31',
      );
      final bes = _kalemler([455.245, 3.808, 71.983, 1.056, 94.428]);
      expect(ondalikYaz(toplamKarisimHesapla(bes, 1512.5), 2), '10988,62');
    });

    test('boş reçete: toplam 0, karışım = baz', () {
      expect(toplamGramHesapla(const [], 250), 0);
      expect(toplamKarisimHesapla(const [], 250), 250);
    });

    test('3 ondalıktan uzun eski oranda yaklaşık yola düşer', () {
      final t = toplamGramHesapla(_kalemler([1.23456]), 100);
      expect(t, closeTo(1.23456, 1e-12));
    });

    test('geçersiz bazda ArgumentError (B-303 korunur)', () {
      expect(
        () => toplamGramHesapla(_kalemler([1]), double.nan),
        throwsArgumentError,
      );
    });
  });

  group('B-402: arama anahtarı', () {
    test('ı ve i aynı sayılır, büyük/küçük harf duyarsız', () {
      expect(aramaAnahtari('KIRMIZI'), 'kirmizi');
      expect(aramaAnahtari('Kırmızı'), 'kirmizi');
      expect(aramaAnahtari('İzmir'), 'izmir');
    });
  });

  group('B-404: sonsuza taşan miktar (K6: parti / baz kg)', () {
    test('çok uzun rakam dizisi "en çok 10000 kg" mesajı alır', () {
      expect(partiMetniCoz('9' * 400).hata, Metinler.partiCokBuyuk);
      expect(partiMetniCoz('-${'9' * 400}').hata, Metinler.miktarSifirdanBuyuk);
    });
  });
}
