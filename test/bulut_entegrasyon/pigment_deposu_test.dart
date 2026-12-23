// SupabasePigmentDeposu ↔ yerel Supabase (ortak.dart).

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:renk_recetesi/core/bulut/yenileme.dart';
import 'package:renk_recetesi/core/veri/kimlik.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';
import 'package:renk_recetesi/features/pigmentler/veri/supabase_pigment_deposu.dart';

import 'ortak.dart';

PigmentGirdisi _girdi(
  String kod, {
  String ad = 'Pigment',
  bool stokta = true,
  double? kgFiyati,
  int? isi,
  String? tedarikci,
}) =>
    PigmentGirdisi(
      kod: kod,
      ad: ad,
      renkAilesi: RenkAilesi.mavi,
      tip: PigmentTipi.masterbatch,
      stokta: stokta,
      kgFiyati: kgFiyati,
      isiDayanimiC: isi,
      tedarikci: tedarikci,
    );

void main() {
  group('SupabasePigmentDeposu', skip: supabaseYoksaAtla, () {
    late SupabaseClient yonetici;
    late SupabasePigmentDeposu depo;

    setUpAll(() async {
      yonetici = await kullaniciIstemcisi('yonetici');
    });

    setUp(() => depo = SupabasePigmentDeposu(yonetici, Yenileyici()));

    test('ekle: bütün alanlar gidiş-dönüş', () async {
      final kod = benzersizKod('P');
      final p = await depo.ekle(_girdi(kod,
          ad: ' Mavi ', kgFiyati: 1234.56, isi: 220, tedarikci: ' Acme '));
      final o = (await depo.getir(p.id))!;
      expect(o.kod, kod);
      expect(o.ad, 'Mavi');
      expect(o.renkAilesi, RenkAilesi.mavi);
      expect(o.tip, PigmentTipi.masterbatch);
      expect(o.kgFiyati, 1234.56);
      expect(o.isiDayanimiC, 220);
      expect(o.tedarikci, 'Acme');
      expect(o.stokta, isTrue);
      expect(o.arsivlendi, isFalse);
    });

    test('aynı kimlik yinelenmez; aynı kod KodZatenVarHatasi', () async {
      final kod = benzersizKod('P');
      final id = yeniKimlik();
      await depo.ekle(_girdi(kod), id: id);
      expect((await depo.ekle(_girdi(kod), id: id)).id, id);
      await expectLater(
        depo.ekle(_girdi(kod.toLowerCase())),
        throwsA(isA<KodZatenVarHatasi>().having((h) => h.kod, 'kod', kod)),
      );
    });

    test('B-211: listeden stok değişince formun eski kaydı reddedilir',
        () async {
      final p = await depo.ekle(_girdi(benzersizKod('P')));
      // Form açıldı (p.guncellemeZamani); bu arada listeden stok değişti.
      await depo.stokDegistir(p.id, stokta: false);
      await expectLater(
        depo.guncelle(p.id, _girdi(p.kod, ad: 'Yeni', stokta: true),
            beklenen: p.guncellemeZamani),
        throwsA(isA<CakismaHatasi>()),
      );
      final guncel = (await depo.getir(p.id))!;
      expect(guncel.stokta, isFalse, reason: 'eski stokta yenisini ezmez');
      expect(guncel.ad, 'Pigment');
      // Güncel hâliyle kaydedilir.
      final sonra = await depo.guncelle(p.id, _girdi(p.kod, ad: 'Yeni'),
          beklenen: guncel.guncellemeZamani);
      expect(sonra.ad, 'Yeni');
    });

    test('başka kaydın kodu alınamaz; arşiv; sıra', () async {
      final a = await depo.ekle(_girdi(benzersizKod('P')));
      final b = await depo.ekle(_girdi(benzersizKod('P')));
      await expectLater(
        depo.guncelle(b.id, _girdi(a.kod)),
        throwsA(isA<KodZatenVarHatasi>().having((h) => h.kod, 'kod', a.kod)),
      );
      await depo.arsivle(a.id);
      final etkin = await depo.listele();
      expect(etkin.map((p) => p.id), isNot(contains(a.id)));
      final kodlar = etkin.map((p) => p.kod).toList();
      expect(kodlar, [...kodlar]..sort());
      await expectLater(depo.stokDegistir(yeniKimlik(), stokta: true),
          throwsA(isA<KayitBulunamadiHatasi>()));
    });

    test('1000 satırdan uzun liste sayfalanır', () async {
      // Doğrudan servis rolüyle 1001 satır (hızlı); depo hepsini okur.
      final ek = benzersizKod('S');
      final satirlar = [
        for (var i = 0; i < 1001; i++)
          {
            'kod': '$ek.$i',
            'ad': 'Toplu',
            'renk_ailesi': 'gri',
            'tip': 'toz',
          },
      ];
      await yonetimIstemcisi.from('pigment').insert(satirlar);
      final hepsi = await depo.listele(arsivlilerDahil: true);
      expect(hepsi.where((p) => p.kod.startsWith('$ek.')), hasLength(1001));
    });
  });
}
