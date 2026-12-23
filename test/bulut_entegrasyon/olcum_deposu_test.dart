// SupabaseOlcumDeposu ve reçeteyle birlikte ölçüm ↔ yerel Supabase.

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:renk_recetesi/core/bulut/yenileme.dart';
import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/core/veri/kimlik.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/supabase_baz_malzeme_deposu.dart';
import 'package:renk_recetesi/features/olcumler/veri/olcum.dart';
import 'package:renk_recetesi/features/olcumler/veri/supabase_olcum_deposu.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';
import 'package:renk_recetesi/features/receteler/veri/supabase_recete_deposu.dart';

import 'ortak.dart';

void main() {
  group('SupabaseOlcumDeposu', skip: supabaseYoksaAtla, () {
    late SupabaseOlcumDeposu depo;
    late SupabaseReceteDeposu receteler;
    late BazMalzeme light;
    late SupabaseClient yonetici;

    setUpAll(() async {
      yonetici = await kullaniciIstemcisi('yonetici');
      final y = Yenileyici();
      depo = SupabaseOlcumDeposu(yonetici, y);
      receteler = SupabaseReceteDeposu(yonetici, y);
      light = (await SupabaseBazMalzemeDeposu(yonetici, y).listele())
          .firstWhere((b) => b.kod == 'TR-LIGHT');
    });

    ReceteGirdisi girdi(String kod, [OlcumGirdisi? olcum]) => ReceteGirdisi(
          kod: kod,
          renkAdi: 'Uydurma',
          renkAilesi: RenkAilesi.mavi,
          bazMalzemeId: light.id,
          olcum: olcum,
        );

    final reflektans = Reflektans(
      baslangicNm: 400,
      adimNm: 10,
      degerler: [for (var i = 0; i < 31; i++) 0.123456789 + i / 50],
    );

    test('reçeteyle birlikte yazılır, eksiksiz geri okunur', () async {
      expect(light.tip, BazMalzemeTipi.tr_light);
      final d = await receteler.ekle(girdi(
        benzersizKod('R'),
        OlcumGirdisi(
          lab: const Lab(50.123, -10.5, 7),
          reflektans: reflektans,
          kosullar: const OlcumKosullari(
            isik: Isik.tl84,
            gozlemci: 2,
            mod: OlcumModu.sce,
            tekrar: 5,
          ),
          aciklikMm: 8,
          cihazAdi: ' Deneme cihazı ',
          kalinlikMm: 2.5,
          yogunluk: 0.65,
          zemin: OlcumZemini.beyaz,
          tarih: DateTime.utc(2026, 3, 9),
        ),
      ));
      final o = d.gecerliOlcum!;
      expect(o.gecerli, isTrue);
      // Sunucu ondalıkları 15 anlamlı basamakla döndürür.
      expect(o.reflektans!.ayniIzgara(reflektans), isTrue);
      for (var i = 0; i < 31; i++) {
        expect(
          o.reflektans!.degerler[i],
          closeTo(reflektans.degerler[i], 1e-12),
        );
      }
      expect(
        deltaE2000(o.lab, reflektans.lab(isik: Isik.tl84, gozlemci: 2)),
        closeTo(0, 1e-9),
      );
      expect(o.cihazinLab, const Lab(50.123, -10.5, 7));
      expect(o.kosullar.mod, OlcumModu.sce);
      expect(o.kosullar.tekrar, 5);
      expect((o.aciklikMm, o.cihazAdi, o.kalinlikMm, o.yogunluk),
          (8, 'Deneme cihazı', 2.5, 0.65));
      expect((o.zemin, o.tarih), (OlcumZemini.beyaz, DateTime.utc(2026, 3, 9)));

      // Ölçümsüz güncelleme ölçüme dokunmaz.
      final g = await receteler.guncelle(d.recete.id, girdi(d.recete.kod));
      expect(g.gecerliOlcum!.guncellemeZamani, o.guncellemeZamani);
    });

    test('ikinci ölçüm, geçerli değişimi, çakışma ve arşiv', () async {
      final d = await receteler.ekle(
        girdi(benzersizKod('R'), const OlcumGirdisi(lab: Lab(40, 0, 0))),
      );
      final id = d.recete.id;
      final ikinci = yeniKimlik();
      await depo.kaydet(id, OlcumGirdisi(id: ikinci, lab: const Lab(60, 0, 0)));
      var liste = await depo.izle(id).first;
      expect([for (final o in liste) (o.lab.l, o.gecerli)],
          [(40.0, true), (60.0, false)]);

      await depo.gecerliYap(ikinci);
      expect((await receteler.getir(id))!.gecerliOlcum!.lab.l, 60);

      liste = await depo.izle(id).first;
      final eski = liste.first;
      await depo.kaydet(id, eski.girdi);
      await expectLater(
        depo.kaydet(id, eski.girdi),
        throwsA(isA<CakismaHatasi>()),
      );

      await depo.arsivle(ikinci);
      liste = await depo.izle(id).first;
      expect(liste.single.lab.l, 40);
      expect(liste.single.gecerli, isTrue);
      await expectLater(
        depo.gecerliYap(ikinci),
        throwsA(isA<KayitBulunamadiHatasi>()),
      );
    });

    test('ölçüm geçersizse reçete de yazılmaz (tek işlem)', () async {
      final kod = benzersizKod('R');
      await expectLater(
        yonetici.rpc<Object?>('recete_ekle', params: {
          'p_recete': {
            'kod': kod,
            'renk_adi': 'x',
            'renk_ailesi': 'mavi',
            'baz_malzeme_id': light.id,
          },
          'p_kalemler': <Object>[],
          'p_olcum': {'l': 101, 'a': 0, 'b': 0},
        }),
        throwsA(isA<PostgrestException>()),
      );
      expect(
          await yonetici.from('recete').select('id').eq('kod', kod), isEmpty);
    });

    test('varsayılan koşullar; izleyici okur, yazamaz', () async {
      const v = OlcumVarsayilani(
        kosullar: OlcumKosullari(gozlemci: 2),
        aciklikMm: 4,
      );
      await depo.varsayilaniYaz(v);
      final izleyici = SupabaseOlcumDeposu(
        await kullaniciIstemcisi('izleyici'),
        Yenileyici(),
      );
      expect((await izleyici.varsayilaniIzle().first).json, v.json);
      await expectLater(
        izleyici.varsayilaniYaz(v),
        throwsA(isA<YetkiYokHatasi>()),
      );
      await depo.varsayilaniYaz(const OlcumVarsayilani());
    });
  });
}
