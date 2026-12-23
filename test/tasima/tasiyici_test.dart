// Yerelden buluta taşıma (K8 G, docs/BULUT.md 7): Drift bellek içi →
// bellek hedefi (toplu_ekle taklidi).

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/core/veri/veritabani.dart';
import 'package:renk_recetesi/features/tasima/veri/drift_tasima_kaynagi.dart';
import 'package:renk_recetesi/features/tasima/veri/tasiyici.dart';

import '../yardimcilar/bellek_tasima_hedefi.dart';
import 'yerel_ornek.dart';

const _tohumlar = ['TPR', 'PVC-MIK', 'PVC-AIR', 'TPU', 'DIGER'];

BellekTasimaHedefi _bulut({int? hataCagrisi}) {
  final h = BellekTasimaHedefi(hataCagrisi: hataCagrisi);
  for (final (i, kod) in _tohumlar.indexed) {
    h.bazEkle('00000000-0000-4000-8000-00000000000$i', kod);
  }
  return h;
}

void main() {
  late Veritabani db;

  setUp(() => db = Veritabani(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('boş yerel veritabanı (yalnız tohum bazlar): bulut sorulmaz, kart yok',
      () async {
    final hedef = _bulut();
    final durum =
        await Tasiyici(DriftTasimaKaynagi(db), hedef).durum();
    expect(durum.tasinacakVar, isFalse);
    expect(durum.yerel.baz, 5);
    expect(hedef.cagriSayisi, 0);
  });

  test(
      'taşıma: kimlik ve zamanlar korunur, bazlar koda göre eşlenir, '
      'fotoğraflar yüklenir, arşiv ve ana fotoğraf uygulanır', () async {
    final o = await yerelOrnekKur(db);
    final hedef = _bulut();
    final tasiyici =
        Tasiyici(DriftTasimaKaynagi(db), hedef, parcaSatirEnCok: 3);

    final once = await tasiyici.durum();
    expect(once.tasinacakVar, isTrue);
    expect(once.eksik.baz, 1); // yalnız özel baz; tohumlar eşlenir
    expect(once.eksik.pigment, 2);
    expect(once.eksik.recete, 3);
    expect(once.eksik.fotograf, 3);

    final ilerlemeler = <double>[];
    final sonuc = await tasiyici.tasi(ilerleme: (i) => ilerlemeler.add(i.oran));
    expect(sonuc.tasinacakVar, isFalse);
    expect(sonuc.atlanan.toplam, 0);
    expect(sonuc.bulutta, sonuc.yerel);
    expect(ilerlemeler.last, 1);
    expect(hedef.bittiSayisi, 1);

    // Reçete kendi kimliğiyle; TPR buluttaki tohuma bağlandı.
    final r1 = hedef.receteler[o.recete1]!;
    expect(r1['baz_malzeme_id'], '00000000-0000-4000-8000-000000000000');
    expect(r1['olusturma_zamani'], '2025-03-04T05:06:07.890Z');
    expect(r1['tarih'], '2025-02-03');
    expect(r1['ana_fotograf_id'], o.foto1);
    expect(hedef.receteler[o.recete2]!['baz_malzeme_id'], o.ozelBazId);
    expect(hedef.receteler[o.recete2]!['parti_miktari_kg'], 25);
    expect(hedef.receteler[o.recete3]!['arsivlendi'], isTrue);
    expect(hedef.bazlar[o.ozelBazId]!['arsivlendi'], isTrue);
    expect(hedef.pigmentler[o.pigment2]!['arsivlendi'], isTrue);
    expect(hedef.pigmentler[o.pigment1]!['arsivlendi'], isFalse);
    expect(hedef.kalemler, hasLength(4));
    expect(hedef.fotograflar[o.foto2]!['arsivlendi'], isTrue);
    expect(hedef.fotograflar[o.foto1]!['duzeltme_bilgisi'],
        containsPair('yontem', 'yok'));
    expect(hedef.dosyalar.keys,
        contains('${o.recete1}/${o.foto1}.jpg'));
    // Tohumlar yeniden eklenmedi.
    expect(hedef.bazlar, hasLength(6));

    // Yeniden çalıştırma: hiçbir şey eklenmez, yüklenmez.
    final cagri = hedef.cagriSayisi;
    final yukleme = hedef.yuklemeSayisi;
    final ikinci = await tasiyici.tasi();
    expect(ikinci.tasinacakVar, isFalse);
    expect(hedef.yuklemeSayisi, yukleme);
    expect(hedef.cagriSayisi, cagri);

    // Yerel veri silinmedi.
    expect(await db.select(db.receteTablosu).get(), hasLength(3));
  });

  test('yarıda kesilen taşıma yeniden çalıştırılınca kalanlardan devam eder',
      () async {
    await yerelOrnekKur(db);
    final hedef = _bulut(hataCagrisi: 3);
    final tasiyici =
        Tasiyici(DriftTasimaKaynagi(db), hedef, parcaSatirEnCok: 3);
    await expectLater(tasiyici.tasi(), throwsA(isA<BaglantiYokHatasi>()));
    expect(hedef.bittiSayisi, 1);
    final ara = await tasiyici.durum();
    expect(ara.tasinacakVar, isTrue);
    expect(ara.eksik.recete, lessThan(3));

    final sonuc = await tasiyici.tasi();
    expect(sonuc.tasinacakVar, isFalse);
    expect(sonuc.bulutta, sonuc.yerel);
  });

  test(
      'bulutta aynı kodlu pigment eşlenir; aynı kodlu başka reçete taşınmaz '
      've listelenir', () async {
    final o = await yerelOrnekKur(db);
    final hedef = _bulut();
    hedef.pigmentler['11111111-1111-4111-8111-111111111111'] = {
      'id': '11111111-1111-4111-8111-111111111111',
      'kod': 'P1',
      'arsivlendi': false,
    };
    hedef.receteler['22222222-2222-4222-8222-222222222222'] = {
      'id': '22222222-2222-4222-8222-222222222222',
      'kod': 'R1',
      'baz_malzeme_id': '00000000-0000-4000-8000-000000000000',
      'arsivlendi': false,
    };
    final sonuc = await Tasiyici(DriftTasimaKaynagi(db), hedef).tasi();
    expect(sonuc.kodCakisanReceteler, ['R1']);
    expect(sonuc.atlanan.recete, 1);
    expect(sonuc.atlanan.fotograf, 2); // R1'in fotoğrafları
    expect(sonuc.tasinacakVar, isFalse);
    expect(hedef.receteler.containsKey(o.recete1), isFalse);
    expect(hedef.pigmentler.containsKey(o.pigment1), isFalse);
    expect(
      hedef.kalemler.values.where((k) => k['recete_id'] == o.recete3).single,
      containsPair('pigment_id', '11111111-1111-4111-8111-111111111111'),
    );
  });

  // B-802: arşiv bayrakları ayrı bir son adımda gitseydi, o adım kesilince
  // arşivli kayıt bulutta etkin kalır ve kart yeniden çıkmazdı.
  test('taşıma nerede kesilirse kesilsin arşivli kayıt etkin görünmez',
      () async {
    final o = await yerelOrnekKur(db);
    // Varsayılan parçalarla: 1 kayıtlar, 2 fotoğraflar.
    final hedef = _bulut(hataCagrisi: 2);
    final tasiyici = Tasiyici(DriftTasimaKaynagi(db), hedef);
    await expectLater(tasiyici.tasi(), throwsA(isA<BaglantiYokHatasi>()));
    expect(hedef.pigmentler[o.pigment2]!['arsivlendi'], isTrue);
    expect(hedef.bazlar[o.ozelBazId]!['arsivlendi'], isTrue);
    expect((await tasiyici.durum()).tasinacakVar, isTrue);
  });
}
