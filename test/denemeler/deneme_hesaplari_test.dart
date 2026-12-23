// Deneme farkı, aylık oran, kod önerisi ve modele alma kararı. Bütün
// veriler uydurmadır.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/features/denemeler/veri/deneme_hesaplari.dart';
import 'package:renk_recetesi/features/formulasyon/veri/baz_modeli.dart';
import 'package:renk_recetesi/features/formulasyon/veri/hedef.dart';
import 'package:renk_recetesi/features/formulasyon/veri/model_kaydi.dart';
import 'package:renk_recetesi/features/olcumler/veri/olcum.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';

import '../formulasyon/uydurma.dart';

final _d = UydurmaDunya();

ReceteDetayi _deneme(
  String id, {
  required Lab istenen,
  Lab? sonuc,
  int no = 1,
  DateTime? zaman,
  OlcumKosullari sonucKosulu = const OlcumKosullari(),
  String hedefId = 'h1',
}) {
  final z = zaman ?? DateTime(2026, 12, 5);
  return ReceteDetayi(
    recete: Recete(
      id: id,
      kod: 'D$id',
      renkAdi: 'Uydurma',
      renkAilesi: RenkAilesi.diger,
      bazMalzemeId: _d.baz.id,
      numuneKalinligiMm: null,
      durum: ReceteDurumu.deneme,
      musteri: null,
      tarih: null,
      notlar: null,
      arsivlendi: false,
      anaFotografId: null,
      denemeNo: no,
      olusturmaZamani: z,
      guncellemeZamani: z,
    ),
    bazMalzeme: _d.baz,
    kalemler: const [],
    hedef: RenkHedefi(id: hedefId, renk: FormulasyonHedefi(lab: istenen)),
    gecerliOlcum: sonuc == null
        ? null
        : CihazOlcum(
            id: 'o$id',
            receteId: id,
            lab: sonuc,
            kosullar: sonucKosulu,
            gecerli: true,
            olusturmaZamani: z,
            guncellemeZamani: z,
          ),
  );
}

ReceteDetayi _zamanli(ReceteDetayi r, DateTime z, {bool dahil = true}) {
  final o = r.gecerliOlcum!;
  return ReceteDetayi(
    recete: r.recete,
    bazMalzeme: r.bazMalzeme,
    kalemler: r.kalemler,
    gecerliOlcum: CihazOlcum(
      id: o.id,
      receteId: o.receteId,
      lab: o.lab,
      reflektans: o.reflektans,
      kosullar: o.kosullar,
      gecerli: true,
      modeleDahil: dahil,
      olusturmaZamani: z,
      guncellemeZamani: z,
    ),
  );
}

void main() {
  group('fark', () {
    DenemeFarki f(Lab sonuc) => DenemeFarki(const Lab(50, 10, 10), sonuc);

    test('yön sade sözcüklerle', () {
      expect(f(const Lab(48.5, 10, 12)).yon, 'biraz koyu, biraz sarı');
      expect(f(const Lab(54, 3, 10)).yon, 'açık, çok yeşil');
      expect(f(const Lab(50, 13, 9)).yon, 'kırmızı, biraz mavi');
      expect(f(const Lab(50.2, 10, 10)).yon, 'belirgin fark yok');
      // Belirgin sarı istenince: mavi değil, daha az sarı; tutunca "çok" yok.
      final sari = DenemeFarki(const Lab(80, 0, 85), const Lab(80, 0, 78));
      expect(sari.tuttu, isTrue);
      expect(sari.yon, 'biraz daha az sarı');
      expect(DenemeFarki(const Lab(50, -30, 0), const Lab(50, -20, 0)).yon,
          'çok daha az yeşil');
    });

    test('ölçüm yoksa ya da koşul farklıysa hesaplanmaz', () {
      const istenen = Lab(50, 0, 0);
      expect(DenemeFarki.hesapla(_deneme('1', istenen: istenen)), isNull);
      expect(
        DenemeFarki.hesapla(_deneme('1',
            istenen: istenen,
            sonuc: istenen,
            sonucKosulu: const OlcumKosullari(mod: OlcumModu.sce))),
        isNull,
      );
      expect(
        DenemeFarki.hesapla(
                _deneme('1', istenen: istenen, sonuc: istenen))!
            .tuttu,
        isTrue,
      );
    });
  });

  test('aylık ilk deneme oranı: yalnız 1. ve ölçülmüş denemeler', () {
    const h = Lab(50, 0, 0), uzak = Lab(60, 0, 0);
    final liste = [
      _deneme('1', istenen: h, sonuc: h),
      _deneme('2', istenen: h, sonuc: uzak, hedefId: 'h2'),
      _deneme('3', istenen: h, sonuc: h, hedefId: 'h2', no: 2),
      _deneme('4', istenen: h, hedefId: 'h3'),
      _deneme('5',
          istenen: h, sonuc: h, hedefId: 'h4', zaman: DateTime(2027, 1, 2)),
    ];
    expect(ilkDenemeOzeti(liste, _d.baz.id), [
      (yil: 2027, ay: 1, sayi: 1, tutan: 1),
      (yil: 2026, ay: 12, sayi: 2, tutan: 1),
    ]);
    expect(ilkDenemeOzeti(liste, 'baska'), isEmpty);
    expect(hedefinDenemeleri(liste.reversed, 'h2').map((d) => d.recete.id),
        ['2', '3']);
  });

  test('sonraki deneme kodu', () {
    Recete r(String kod, int no) => Recete(
          id: '1',
          kod: kod,
          renkAdi: 'x',
          renkAilesi: RenkAilesi.diger,
          bazMalzemeId: 'b',
          numuneKalinligiMm: null,
          durum: ReceteDurumu.deneme,
          musteri: null,
          tarih: null,
          notlar: null,
          arsivlendi: false,
          anaFotografId: null,
          denemeNo: no,
          olusturmaZamani: DateTime(2026),
          guncellemeZamani: DateTime(2026),
        );
    expect(sonrakiDenemeKodu(r('D001', 1), 2), 'D001-2');
    expect(sonrakiDenemeKodu(r('D001-2', 2), 3), 'D001-3');
    expect(sonrakiDenemeKodu(r('R-1', 1), 2), 'R-1-2');
    expect(sonrakiDenemeKodu(r('A' * 19, 1), 2), '');
  });

  group('yeni ölçümler modele alınsın mı?', () {
    final eskiZaman = DateTime.utc(2026, 1, 1);
    final yeniZaman = DateTime.utc(2026, 2, 1);
    final kosullar = _d.kosullar;
    Future<ModelSecimi> sec(List<ReceteDetayi> l, ModelKaydi? k) => modelSec(
          receteler: l,
          kosullar: kosullar,
          kayit: k,
          kur: (x) => BazModeli.kur(receteler: x, kosullar: kosullar),
        );
    final iyiler = [
      for (final r in _d.receteler(40, tartim: 0.01, olcum: 0.004))
        _zamanli(r, eskiZaman),
    ];
    // Yanlış numune ölçülmüş: bileşim beyaz, ölçüm siyah gibi.
    final kotu = [
      for (var i = 0; i < 6; i++)
        _zamanli(
          _d.recete('kotu$i', {0: 1.0 + i, 2: 0.2 + i * 0.1},
              olculen: _d.bas({1: 0.2, 4: 0.1 * (i + 1)})),
          yeniZaman,
        ),
    ];
    final kayit = ModelKaydi(bilinen: eskiZaman);

    test('ilk kurulumda hepsi alınır ve kayıt oluşur', () async {
      final s = await sec(iyiler, null);
      expect(s.model.numuneler, hasLength(40));
      expect(s.yeniKayit!.bilinen, eskiZaman);
      expect((await sec(iyiler, s.yeniKayit)).yeniKayit, isNull);
    });

    test('iyi ölçüm alınır', () async {
      final yeni = [
        for (final r in UydurmaDunya(tohum: 9).receteler(5))
          _zamanli(
              _d.recete('yeni${r.recete.id}', {
                for (final k in r.kalemler)
                  int.parse(k.pigment.id.substring(1)): k.oranPhr,
              }),
              yeniZaman),
      ];
      final s = await sec([...iyiler, ...yeni], kayit);
      expect(s.bekletilen, isEmpty);
      expect(s.model.numuneler, hasLength(45));
      expect(s.yeniKayit!.bilinen, yeniZaman);
    });

    test('doğrulamayı kötüleştiren ölçüm bekletilir, eski model kalır',
        () async {
      final s = await sec([...iyiler, ...kotu], kayit);
      expect(s.bekletilen, hasLength(6));
      expect(s.model.numuneler, hasLength(40));
      // Karar saklanır: sonraki açılışta aynı model, yeni yazma yok.
      final tekrar = await sec([...iyiler, ...kotu],
          ModelKaydi.jsondan(s.yeniKayit!.json));
      expect(tekrar.bekletilen, hasLength(6));
      expect(tekrar.model.numuneler, hasLength(40));
      expect(tekrar.yeniKayit, isNull);
    });

    test('iyi ve kötü birlikte gelince yalnız kötüler bekletilir', () async {
      final yeni = [
        for (var i = 0; i < 5; i++)
          _zamanli(_d.recete('iyi$i', {0: 1.5 + i * 0.3, 2: 0.3}), yeniZaman),
      ];
      final s = await sec([...iyiler, ...yeni, ...kotu], kayit);
      expect(s.bekletilen.map((r) => r.recete.id).toSet(),
          {for (final r in kotu) r.recete.id});
      expect(s.model.numuneler, hasLength(45));
    });

    test('kötüler modelden çıkarılınca kalan bekletilenler yeniden denenir',
        () async {
      final iyi = _zamanli(_d.recete('iyi', {0: 2, 2: 0.3}), yeniZaman);
      final k = ModelKaydi(bilinen: yeniZaman, bekletilen: {
        iyi.gecerliOlcum!.id,
        for (final r in kotu) r.gecerliOlcum!.id,
      });
      final s = await sec([
        ...iyiler,
        iyi,
        for (final r in kotu) _zamanli(r, yeniZaman, dahil: false),
      ], k);
      expect(s.bekletilen, isEmpty);
      expect(s.model.numuneler, hasLength(41));
      expect(s.yeniKayit!.bekletilen, isEmpty);
    });

    test('gramı sonradan değişen reçete yeniden sınanır', () async {
      final s = await sec([
        ...iyiler,
        for (var i = 0; i < 6; i++)
          _zamanli(
            _d.recete('degisen$i', {0: 1.0 + i, 2: 0.2 + i * 0.1},
                olculen: _d.bas({1: 0.2, 4: 0.1 * (i + 1)}),
                degisme: yeniZaman),
            eskiZaman,
          ),
      ], kayit);
      expect(s.bekletilen, hasLength(6));
      expect(s.model.numuneler, hasLength(40));
    });

    test('çok sayıda uyumsuz ölçüm modeli ele geçiremez', () async {
      final cok = [
        for (var i = 0; i < 55; i++)
          _zamanli(
            _d.recete('cok$i', {0: 1.0 + i * 0.1, 2: 0.2 + i * 0.02},
                olculen: _d.bas({1: 0.2, 4: 0.02 * (i + 1)})),
            yeniZaman,
          ),
      ];
      final s = await sec([...iyiler, ...cok], kayit);
      expect(s.model.eksik, isNull);
      expect(s.model.dogrulama!.ortanca, lessThan(1));
      expect(s.bekletilen.length, greaterThan(45));
    });

    test('kayıt 4096 bayta sığar, kimlikler geri okununca tanınır', () {
      final k = ModelKaydi(bilinen: yeniZaman, bekletilen: {
        for (var i = 0; i < ModelKaydi.bekletilenEnCok; i++)
          '70000000-0000-4000-8000-${'$i'.padLeft(12, '0')}',
      });
      expect(jsonEncode(k.json).length, lessThan(4000));
      expect(
        ModelKaydi.jsondan(k.json)!
            .bekletiliyor('70000000-0000-4000-8000-000000000007'),
        isTrue,
      );
    });

    test('"modele katma" denilen ölçüm hiç sayılmaz', () async {
      final s = await sec([
        ...iyiler,
        for (final r in kotu) _zamanli(r, yeniZaman, dahil: false),
      ], kayit);
      expect(s.bekletilen, isEmpty);
      expect(s.model.numuneler, hasLength(40));
    });

    test('bozuk kayıt yok sayılır', () {
      expect(ModelKaydi.jsondan(null), isNull);
      expect(ModelKaydi.jsondan({'bilinen': 'x'}), isNull);
      expect(
        ModelKaydi.jsondan(
                {'bilinen': '2026-01-01T00:00:00Z', 'disarida': [1, 'a']})!
            .bekletilen,
        {'a'},
      );
    });
  });
}
