// SupabaseReceteDeposu ↔ yerel Supabase (ortak.dart): RPC recete_ekle /
// recete_guncelle, kalem eşitleme, B-211, arşiv kuralları.

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:renk_recetesi/core/bulut/yenileme.dart';
import 'package:renk_recetesi/core/veri/kimlik.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/supabase_baz_malzeme_deposu.dart';
import 'package:renk_recetesi/features/denemeler/veri/supabase_hedef_deposu.dart';
import 'package:renk_recetesi/features/formulasyon/veri/hedef.dart';
import 'package:renk_recetesi/features/formulasyon/veri/model_kaydi.dart';
import 'package:renk_recetesi/features/formulasyon/veri/supabase_model_kaydi_deposu.dart';
import 'package:renk_recetesi/features/fotograflar/veri/supabase_fotograf_deposu.dart';
import 'package:renk_recetesi/features/olcumler/veri/olcum.dart';
import 'package:renk_recetesi/features/olcumler/veri/supabase_olcum_deposu.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';
import 'package:renk_recetesi/features/pigmentler/veri/supabase_pigment_deposu.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';
import 'package:renk_recetesi/features/receteler/veri/supabase_recete_deposu.dart';

import 'ortak.dart';

void main() {
  group('SupabaseReceteDeposu', skip: supabaseYoksaAtla, () {
    late SupabaseClient yonetici;
    late Yenileyici yenileyici;
    late SupabaseReceteDeposu depo;
    late SupabasePigmentDeposu pigmentler;
    late SupabaseBazMalzemeDeposu bazlar;
    late BazMalzeme tpr;

    setUpAll(() async {
      yonetici = await kullaniciIstemcisi('yonetici');
    });

    setUp(() async {
      yenileyici = Yenileyici();
      depo = SupabaseReceteDeposu(yonetici, yenileyici);
      pigmentler = SupabasePigmentDeposu(yonetici, yenileyici);
      bazlar = SupabaseBazMalzemeDeposu(yonetici, yenileyici);
      tpr = (await bazlar.listele()).firstWhere((b) => b.kod == 'TPR');
    });

    Future<Pigment> pigment() => pigmentler.ekle(PigmentGirdisi(
          kod: benzersizKod('P'),
          ad: 'Pigment',
          renkAilesi: RenkAilesi.kirmizi,
          tip: PigmentTipi.toz,
        ));

    ReceteGirdisi girdi(
      String kod,
      List<ReceteKalemGirdisi> kalemler, {
      double? parti,
      String renkAdi = 'Kırmızı',
    }) =>
        ReceteGirdisi(
          kod: kod,
          renkAdi: renkAdi,
          renkAilesi: RenkAilesi.kirmizi,
          bazMalzemeId: tpr.id,
          numuneKalinligiMm: 2.5,
          durum: ReceteDurumu.onayli,
          musteri: 'Müşteri',
          tarih: DateTime.utc(2026, 3, 9),
          notlar: 'not',
          partiMiktariKg: parti,
          kalemler: kalemler,
        );

    test('hedef: iki deneme sırayla, fotoğraf, modele katma, onay', () async {
      final p = await pigment();
      final egri = Reflektans(
        baslangicNm: 400,
        adimNm: 10,
        degerler: [for (var i = 0; i < 31; i++) 0.2 + i / 100],
      );
      final hedef = RenkHedefi(
        id: yeniKimlik(),
        renk: FormulasyonHedefi(
          lab: egri.lab(),
          reflektans: egri,
          kosullar: const OlcumKosullari(),
        ),
      );
      final kalem = [ReceteKalemGirdisi(pigmentId: p.id, oranPhr: 1)];
      ReceteGirdisi deneme(OlcumGirdisi? olcum) => ReceteGirdisi(
            kod: benzersizKod('D'),
            renkAdi: 'Deneme',
            renkAilesi: RenkAilesi.diger,
            bazMalzemeId: tpr.id,
            kalemler: kalem,
            olcum: olcum,
            hedef: hedef,
          );
      final d1 = await depo.ekle(deneme(null));
      final d2 = await depo.ekle(
          deneme(const OlcumGirdisi(lab: Lab(50, 1, 2))));
      expect([d1.recete.denemeNo, d2.recete.denemeNo], [1, 2]);
      expect(d1.hedef!.id, hedef.id);
      expect(d1.hedef!.renk.reflektans!.degerler,
          everyElement(inInclusiveRange(0.2, 0.5)));
      expect(d1.hedef!.fotografVar, isFalse);

      final dosyalar = SupabaseFotografDeposu(yonetici, yenileyici);
      final hedefler = SupabaseHedefDeposu(yonetici, yenileyici, dosyalar);
      final jpeg = img.encodeJpg(img.Image(width: 32, height: 32));
      await hedefler.fotografYukle(hedef.id, jpeg);
      expect(await hedefler.fotografGetir(hedef.id), jpeg);
      expect((await depo.getir(d1.recete.id))!.hedef!.fotografVar, isTrue);

      expect(d2.gecerliOlcum!.modeleDahil, isTrue);
      await SupabaseOlcumDeposu(yonetici, yenileyici)
          .modeleKat(d2.gecerliOlcum!.id, dahil: false);
      await depo.onayla(d2.recete.id);
      final son = (await depo.getir(d2.recete.id))!;
      expect(son.gecerliOlcum!.modeleDahil, isFalse);
      expect(son.recete.durum, ReceteDurumu.onayli);

      final kayitlar = SupabaseModelKaydiDeposu(yonetici, yenileyici);
      final kayit = ModelKaydi(
        bilinen: DateTime.utc(2026, 12, 23, 10, 0, 0, 1, 2),
        bekletilen: {son.gecerliOlcum!.id},
      );
      await kayitlar.yaz(tpr.id, kayit);
      final okunan = (await kayitlar.izle(tpr.id).first)!;
      expect(okunan.bilinen, kayit.bilinen);
      expect(okunan.bekletiliyor(son.gecerliOlcum!.id), isTrue);
    });

    test('ekle: başlık, kalemler (sıra), partili miktar gidiş-dönüş',
        () async {
      final p1 = await pigment();
      final p2 = await pigment();
      final kod = benzersizKod('R');
      final d = await depo.ekle(girdi(kod, parti: 350, [
        ReceteKalemGirdisi.miktarla(
            pigmentId: p2.id, miktar: 350, birim: MiktarBirimi.g, partiKg: 350),
        ReceteKalemGirdisi.miktarla(
            pigmentId: p1.id,
            miktar: 1.2,
            birim: MiktarBirimi.kg,
            partiKg: 350),
      ]));
      expect(d.recete.kod, kod);
      expect(d.recete.tarih, DateTime.utc(2026, 3, 9));
      expect(d.recete.durum, ReceteDurumu.onayli);
      expect(d.recete.partiMiktariKg, 350);
      expect(d.recete.numuneKalinligiMm, 2.5);
      expect(d.bazMalzeme.kod, 'TPR');
      expect(d.kalemler.map((k) => k.pigment.id), [p2.id, p1.id]);
      expect(d.kalemler.map((k) => k.sira), [0, 1]);
      expect(d.kalemler.first.oranPhr, closeTo(0.1, 1e-12));
      expect(d.kalemler.first.girisBirimi, MiktarBirimi.g);
      expect(d.kalemler.last.girisMiktari, 1.2);
      expect(d.yapilabilir, isTrue);
    });

    test('aynı kimlik yinelenmez; aynı kod KodZatenVarHatasi', () async {
      final p = await pigment();
      final kod = benzersizKod('R');
      final id = yeniKimlik();
      final k = [ReceteKalemGirdisi(pigmentId: p.id, oranPhr: 1)];
      await depo.ekle(girdi(kod, k), id: id);
      expect((await depo.ekle(girdi(kod, k), id: id)).recete.id, id);
      await expectLater(
        depo.ekle(girdi(kod, k)),
        throwsA(isA<KodZatenVarHatasi>().having((h) => h.kod, 'kod', kod)),
      );
      final hepsi = await depo.izle().first;
      expect(hepsi.where((d) => d.recete.kod == kod), hasLength(1));
    });

    test('güncelle: kalemler eşitlenir, kalan kalem kimliğini korur; B-211',
        () async {
      final a = await pigment();
      final b = await pigment();
      final c = await pigment();
      final d = await depo.ekle(girdi(benzersizKod('R'), [
        ReceteKalemGirdisi(pigmentId: a.id, oranPhr: 1),
        ReceteKalemGirdisi(pigmentId: b.id, oranPhr: 2),
      ]));
      final bKimligi = d.kalemler.last.id;
      final yeni = await depo.guncelle(
        d.recete.id,
        girdi(d.recete.kod, renkAdi: 'Bordo', [
          ReceteKalemGirdisi(pigmentId: b.id, oranPhr: 2),
          ReceteKalemGirdisi(pigmentId: c.id, oranPhr: 0.5),
        ]),
        beklenen: d.recete.guncellemeZamani,
      );
      expect(yeni.recete.renkAdi, 'Bordo');
      expect(yeni.kalemler.map((k) => k.pigment.id), [b.id, c.id]);
      expect(yeni.kalemler.first.id, bKimligi);

      // Formun açıldığı andaki zaman eskidi: çakışma, kayıt değişmez.
      await expectLater(
        depo.guncelle(d.recete.id, girdi(d.recete.kod, renkAdi: 'Pembe', []),
            beklenen: d.recete.guncellemeZamani),
        throwsA(isA<CakismaHatasi>()),
      );
      final sonra = (await depo.getir(d.recete.id))!;
      expect(sonra.recete.renkAdi, 'Bordo');
      expect(sonra.kalemler, hasLength(2));
    });

    test('arşivli pigment yeni kalem olamaz, var olan kalır', () async {
      final a = await pigment();
      final b = await pigment();
      final d = await depo.ekle(girdi(benzersizKod('R'),
          [ReceteKalemGirdisi(pigmentId: a.id, oranPhr: 1)]));
      await pigmentler.arsivle(a.id);
      await pigmentler.arsivle(b.id);
      await expectLater(
        depo.ekle(girdi(benzersizKod('R'),
            [ReceteKalemGirdisi(pigmentId: b.id, oranPhr: 1)])),
        throwsA(isA<ArsivliPigmentHatasi>()),
      );
      final guncel = await depo.guncelle(
        d.recete.id,
        girdi(d.recete.kod,
            [ReceteKalemGirdisi(pigmentId: a.id, oranPhr: 3)]),
      );
      expect(guncel.kalemler.single.oranPhr, 3);
      expect(guncel.yapilabilir, isFalse);
    });

    test('aynı pigment iki kez KalemTekrarHatasi; bilinmeyen baz', () async {
      final a = await pigment();
      await expectLater(
        depo.ekle(girdi(benzersizKod('R'), [
          ReceteKalemGirdisi(pigmentId: a.id, oranPhr: 1),
          ReceteKalemGirdisi(pigmentId: a.id, oranPhr: 2),
        ])),
        throwsA(isA<KalemTekrarHatasi>()),
      );
      await expectLater(
        depo.ekle(ReceteGirdisi(
          kod: benzersizKod('R'),
          renkAdi: 'X',
          renkAilesi: RenkAilesi.gri,
          bazMalzemeId: yeniKimlik(),
        )),
        throwsA(isA<GecersizVeriHatasi>()),
      );
    });

    test('izle/arsivIzle/tekIzle; pigment stoku değişince yeniden çekilir',
        () async {
      final a = await pigment();
      final d = await depo.ekle(girdi(benzersizKod('R'),
          [ReceteKalemGirdisi(pigmentId: a.id, oranPhr: 1)]));
      final tek = <ReceteDetayi?>[];
      final abonelik = depo.tekIzle(d.recete.id).listen(tek.add);
      addTearDown(abonelik.cancel);
      while (tek.isEmpty) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      expect(tek.last!.yapilabilir, isTrue);
      await pigmentler.stokDegistir(a.id, stokta: false);
      await Future<void>.delayed(Duration.zero);
      expect(tek.last!.yapilabilir, isFalse);

      await depo.arsivle(d.recete.id);
      expect((await depo.izle().first).map((x) => x.recete.id),
          isNot(contains(d.recete.id)));
      expect((await depo.arsivIzle().first).map((x) => x.recete.id),
          contains(d.recete.id));
      await depo.arsivdenCikar(d.recete.id);
      expect((await depo.getir(d.recete.id))!.recete.arsivlendi, isFalse);
      expect(await depo.tekIzle(yeniKimlik()).first, isNull);
    });
  });
}
