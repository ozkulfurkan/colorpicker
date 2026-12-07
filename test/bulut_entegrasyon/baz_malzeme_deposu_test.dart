// SupabaseBazMalzemeDeposu ↔ yerel Supabase (ortak.dart).

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:renk_recetesi/core/bulut/yenileme.dart';
import 'package:renk_recetesi/core/veri/kimlik.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/supabase_baz_malzeme_deposu.dart';

import 'ortak.dart';

BazMalzemeGirdisi _girdi(String kod, {String ad = 'Baz', String? notlar}) =>
    BazMalzemeGirdisi(
      kod: kod,
      ad: ad,
      tip: BazMalzemeTipi.diger,
      notlar: notlar,
    );

void main() {
  group('SupabaseBazMalzemeDeposu', skip: supabaseYoksaAtla, () {
    late SupabaseClient yonetici;
    late SupabaseClient izleyici;
    late Yenileyici yenileyici;
    late SupabaseBazMalzemeDeposu depo;

    setUpAll(() async {
      yonetici = await kullaniciIstemcisi('yonetici');
      izleyici = await kullaniciIstemcisi('izleyici');
    });

    setUp(() {
      yenileyici = Yenileyici();
      depo = SupabaseBazMalzemeDeposu(yonetici, yenileyici);
    });

    test('tohumlar görünür; ekle normalleştirir; getir aynı kaydı verir',
        () async {
      final kodlar = (await depo.listele()).map((b) => b.kod);
      expect(kodlar, containsAll(['TPR', 'PVC-MIK', 'PVC-AIR', 'TPU']));

      final kod = benzersizKod('B');
      final b = await depo.ekle(
        _girdi(' ${kod.toLowerCase()} ', ad: '  EVA ', notlar: '  '),
      );
      expect(b.kod, kod);
      expect(b.ad, 'EVA');
      expect(b.notlar, isNull);
      expect(uuidV4Deseni.hasMatch(b.id), isTrue);
      expect(b.olusturmaZamani.isUtc, isTrue);
      expect(b.guncellemeZamani, b.olusturmaZamani);
      final okunan = (await depo.getir(b.id))!;
      expect(okunan.kod, kod);
      expect(okunan.guncellemeZamani, b.guncellemeZamani);
    });

    test('aynı kod KodZatenVarHatasi; aynı kimlik yinelenmez', () async {
      final kod = benzersizKod('B');
      final id = yeniKimlik();
      final ilk = await depo.ekle(_girdi(kod), id: id);
      expect(ilk.id, id);
      final yeniden = await depo.ekle(_girdi(kod), id: id);
      expect(yeniden.id, id);
      await expectLater(
        depo.ekle(_girdi(kod)),
        throwsA(isA<KodZatenVarHatasi>()
            .having((h) => h.kod, 'kod', kod)),
      );
      final hepsi = await depo.listele(arsivlilerDahil: true);
      expect(hepsi.where((b) => b.kod == kod), hasLength(1));
    });

    test('güncelle + B-211 çakışma; arşivle/çıkar', () async {
      final b = await depo.ekle(_girdi(benzersizKod('B'), ad: 'Bir'));
      final iki = await depo.guncelle(b.id, _girdi(b.kod, ad: 'İki'),
          beklenen: b.guncellemeZamani);
      expect(iki.ad, 'İki');
      expect(iki.guncellemeZamani.isAfter(b.guncellemeZamani), isTrue);
      expect(iki.olusturmaZamani, b.olusturmaZamani);

      // Eski zamanla: başkası değiştirmiş sayılır.
      await expectLater(
        depo.guncelle(b.id, _girdi(b.kod, ad: 'Üç'),
            beklenen: b.guncellemeZamani),
        throwsA(isA<CakismaHatasi>()),
      );
      expect((await depo.getir(b.id))!.ad, 'İki');

      await depo.arsivle(b.id);
      expect((await depo.getir(b.id))!.arsivlendi, isTrue);
      expect((await depo.listele()).map((x) => x.id), isNot(contains(b.id)));
      expect((await depo.listele(arsivlilerDahil: true)).map((x) => x.id),
          contains(b.id));
      await depo.arsivdenCikar(b.id);
      expect((await depo.getir(b.id))!.arsivlendi, isFalse);
    });

    test('olmayan kimlik: getir null, güncelle/arşivle bulunamadı', () async {
      final yok = yeniKimlik();
      expect(await depo.getir(yok), isNull);
      expect(await depo.getir('uuid-degil'), isNull);
      await expectLater(
        depo.guncelle(yok, _girdi('X')),
        throwsA(isA<KayitBulunamadiHatasi>()),
      );
      await expectLater(
          depo.arsivle(yok), throwsA(isA<KayitBulunamadiHatasi>()));
    });

    test('izle: ilk liste, yazmadan sonra yeniden çekilir', () async {
      final gelenler = <List<BazMalzeme>>[];
      final abonelik = depo.izle(arsivlilerDahil: true).listen(gelenler.add);
      addTearDown(abonelik.cancel);
      while (gelenler.isEmpty) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      final kod = benzersizKod('B');
      await depo.ekle(_girdi(kod));
      await Future<void>.delayed(Duration.zero);
      expect(gelenler.last.map((b) => b.kod), contains(kod));
      final kodlar = gelenler.last.map((b) => b.kod).toList();
      expect(kodlar, [...kodlar]..sort());
    });

    test('izleyici okur ama yazamaz', () async {
      final izleyiciDepo = SupabaseBazMalzemeDeposu(izleyici, Yenileyici());
      final b = await depo.ekle(_girdi(benzersizKod('B')));
      expect((await izleyiciDepo.getir(b.id))!.kod, b.kod);
      await expectLater(
        izleyiciDepo.ekle(_girdi(benzersizKod('B'))),
        throwsA(isA<YetkiYokHatasi>()),
      );
      // RLS güncellemeyi görünmez kılar (0 satır): satır değişmez, hata
      // "bulunamadı" değil "yetkiniz yok".
      await expectLater(
        izleyiciDepo.arsivle(b.id),
        throwsA(isA<YetkiYokHatasi>()),
      );
      await expectLater(
        izleyiciDepo.guncelle(b.id, _girdi(b.kod)),
        throwsA(isA<YetkiYokHatasi>()),
      );
      expect((await depo.getir(b.id))!.arsivlendi, isFalse);
    });
  });
}
