// Renk bul arama modeli ve yardımcıları (TASARIM 11.2, 11.4, 11.5).

import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/features/renk_bul/sonuc_satiri.dart';
import 'package:renk_recetesi/features/renk_bul/veri/renk_bul.dart';

RenkBulSonucu _sonuc({
  bool yapilabilir = true,
  bool pigmentYok = false,
}) =>
    RenkBulSonucu(
      receteId: 'r',
      kod: 'R001',
      renkAdi: 'Lacivert',
      bazAdi: 'TPR',
      yapilabilir: yapilabilir,
      eksikPigmentSayisi: yapilabilir ? 0 : 1,
      anaFotografId: 'f',
      fotoLab: const Lab(40, 0, -20),
      deltaE: 1.25,
      duzeltmeUyumsuz: false,
      pigmentYok: pigmentYok,
    );

void main() {
  group('ekranDisinda', () {
    test('sRGB içindeki renkler ve sınırlar gösterilebilir', () {
      expect(ekranDisinda(const Lab(42.1, 3.2, -28)), isFalse);
      expect(ekranDisinda(const Lab(100, 0, 0)), isFalse);
      expect(ekranDisinda(const Lab(0, 0, 0)), isFalse);
      expect(ekranDisinda(const Srgb(1, 0, 0).lab), isFalse);
    });

    test('aşırı doygun değerler gösterilemez', () {
      expect(ekranDisinda(const Lab(50, 127, -128)), isTrue);
      expect(ekranDisinda(const Lab(95, -60, 90)), isTrue);
    });
  });

  group('RenkBulAramasi.hedef', () {
    test('elle girilen hedef düzeltilmiş sayılır', () {
      const a = RenkBulAramasi.elle(Lab(1, 2, 3));
      expect(a.kaynak, HedefKaynagi.elle);
      expect(
          a.hedef,
          const RenkBulHedefi(
            lab: Lab(1, 2, 3),
            duzeltme: HedefDuzeltmesi.duzeltmeli,
          ));
    });

    test('fotoğraf: zeminli düzeltmeli, "Referans yok" düzeltmesiz', () {
      expect(
        const RenkBulAramasi.fotograf(Lab(1, 2, 3), zemin: ZeminTuru.gri)
            .hedef
            .duzeltme,
        HedefDuzeltmesi.duzeltmeli,
      );
      expect(
        const RenkBulAramasi.fotograf(Lab(1, 2, 3), zemin: null).hedef.duzeltme,
        HedefDuzeltmesi.duzeltmesiz,
      );
    });
  });

  test('yapılabilirlik sözcüğü: yapılabilir / eksik / pigment yok', () {
    expect(_sonuc().yapilabilirlikSozcugu, Metinler.yapilabilirBaslik);
    expect(_sonuc(yapilabilir: false).yapilabilirlikSozcugu,
        Metinler.pigmentEksik);
    expect(_sonuc(pigmentYok: true).yapilabilirlikSozcugu, Metinler.pigmentYok);
  });

  test('ΔE sayısı yakınlık bandıyla aynı yuvarlanır', () {
    expect(deltaESayisi(0.95), '1,0');
    expect(yakinlikBandi(0.95), YakinlikBandi.yakin);
    expect(deltaESayisi(4.96), '5,0');
    expect(yakinlikBandi(4.96), YakinlikBandi.uzak);
  });

  test('sonuç satırı etiketi', () {
    expect(
      Metinler.sonucSatiriEtiketi(
        sira: 1,
        renkAdi: 'Lacivert',
        kod: 'R001',
        baz: 'TPR',
        deltaE: '1,4',
        yakinlik: 'Yakın',
        yapilabilirlik: Metinler.yapilabilirBaslik,
        duzeltmeFarkli: true,
      ),
      '1. Lacivert, R001, TPR, delta E 1,4, Yakın, şu an yapılabilir, '
      'düzeltme farklı',
    );
  });
}
