// SupabaseAktarimDeposu ↔ yerel Supabase (ortak.dart): parçalı toplu_ekle,
// arşiv bayraklarının son parçada uygulanması, yeniden yükleme, büyük
// içe aktarma (8 sn sınırı) ve sayfalı yedek.

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:renk_recetesi/core/bulut/yenileme.dart';
import 'package:renk_recetesi/features/aktarim/veri/ice_aktarma.dart';
import 'package:renk_recetesi/features/aktarim/veri/supabase_aktarim_deposu.dart';

import 'ortak.dart';

SecilenDosya _d(String ad, String metin) =>
    SecilenDosya(ad, Uint8List.fromList(utf8.encode(metin)));

const _pigmentBaslik = 'kod;ad;renk_ailesi;tip;tedarikci;kg_fiyati;stokta;'
    'isi_dayanimi_c;notlar;arsivlendi';
const _bazBaslik = 'kod;ad;tip;notlar;arsivlendi';
const _receteBaslik = 'kod;renk_adi;renk_ailesi;baz_kod;durum;musteri;tarih;'
    'numune_kalinligi_mm;notlar;arsivlendi';
const _kalemBaslik = 'recete_kod;pigment_kod;oran_phr';

void main() {
  group('SupabaseAktarimDeposu', skip: supabaseYoksaAtla, () {
    late SupabaseClient yonetici;

    setUpAll(() async {
      yonetici = await kullaniciIstemcisi('yonetici');
    });

    test(
        'parçalı ekleme: arşivli baz/pigmenti kullanan reçete eklenir, '
        'arşiv en sonda; aynı dosya yeniden: hepsi atlanır', () async {
      final depo =
          SupabaseAktarimDeposu(yonetici, Yenileyici(), parcaSatirEnCok: 3);
      final ek = calismaEki;
      final b = 'B-$ek';
      final p1 = 'P1-$ek', p2 = 'P2-$ek';
      final r = [for (var i = 0; i < 4; i++) 'R$i-$ek'];
      final veri = dosyalariOku([
        _d('baz_malzemeler.csv', '$_bazBaslik\n$b;Eski baz;diger;;evet'),
        _d('pigmentler.csv', '$_pigmentBaslik\n'
            '$p1;Mavi;mavi;toz;;;;;;\n'
            '$p2;Eski;sari;toz;;;;;;evet'),
        _d('receteler.csv', '$_receteBaslik\n'
            '${r[0]};A;mavi;$b;deneme;;;;;\n'
            '${r[1]};B;mavi;TPR;onayli;;2026-03-09;;;\n'
            '${r[2]};C;mavi;TPR;deneme;;;;;evet\n'
            '${r[3]};D;mavi;$b;deneme;;;;;'),
        _d('recete_pigmentleri.csv', '$_kalemBaslik\n'
            '${r[0]};$p1;1\n${r[0]};$p2;0,5\n'
            '${r[1]};$p2;2\n${r[2]};$p1;3\n${r[3]};$p1;4'),
      ]);
      final sonuc = await depo.ekle(veri);
      expect(sonuc.baz, 1);
      expect(sonuc.pigment, 2);
      expect(sonuc.recete, 4);
      expect(sonuc.kalem, 5);
      expect(depo.sonParcaSayisi, greaterThan(2));

      final mevcut = await depo.mevcutKayitlar();
      expect(mevcut.bazlar[b]!.arsivli, isTrue);
      expect(mevcut.pigmentler[p2]!.arsivli, isTrue);
      expect(mevcut.pigmentler[p1]!.arsivli, isFalse);
      expect(mevcut.receteler[r[2]]!.arsivli, isTrue);
      expect(mevcut.receteler[r[3]]!.arsivli, isFalse);

      final ikinci = await depo.ekle(veri);
      expect(ikinci.toplam, 0);
    });

    test('ölçümler: yeni ve kayıtlı reçeteye eklenir, geçerli olan seçilir; '
        'yedekten okunur, yeniden yüklenmez', () async {
      final depo = SupabaseAktarimDeposu(yonetici, Yenileyici());
      final ek = calismaEki;
      final nm = [for (var n = 400; n <= 700; n += 10) n];
      final veri = dosyalariOku([
        _d('receteler.csv', '$_receteBaslik\nO$ek;A;mavi;TPR;deneme;;;;;'),
        _d('olcumler.csv', 'recete_kodu;L;a;b;gecerli;${nm.join(';')}\n'
            'O$ek;40;1;2;hayır;${nm.map((_) => '').join(';')}\n'
            'O$ek;;;;evet;${nm.map((n) => '${n / 10}').join(';')}'),
      ]);
      expect((await depo.ekle(veri)).olcum, 2);
      final sonra = dosyalariOku([
        _d('olcumler.csv', 'recete_kod;l;a;b\nO$ek;41;1;2'),
      ]);
      expect((await depo.ekle(sonra)).olcum, 1);
      expect((await depo.ekle(veri)).toplam, 0);

      final yedek = await depo.yedekVerisi();
      final id = yedek.receteler.firstWhere((r) => r.kod == 'O$ek').id;
      final olcumler = yedek.olcumler.where((o) => o.receteId == id).toList();
      expect(olcumler, hasLength(3));
      final gecerli = olcumler.singleWhere((o) => o.gecerli);
      expect(gecerli.reflektans!.degerler.last, closeTo(0.70, 1e-9));
      expect((await depo.sayilariIzle().first).olcum,
          greaterThanOrEqualTo(3));
    });

    test('22 000 satır parçalarla 8 sn sınırına takılmadan eklenir; yedek '
        'sayfalı okunur', () async {
      final depo = SupabaseAktarimDeposu(yonetici, Yenileyici());
      final ek = calismaEki;
      const pigmentSayisi = 1000;
      const receteSayisi = 4200;
      const kalemBasina = 4;
      final pigmentler = StringBuffer(_pigmentBaslik);
      for (var i = 0; i < pigmentSayisi; i++) {
        pigmentler.write('\nX$ek.$i;Pigment $i;gri;toz;;;;;;');
      }
      final receteler = StringBuffer(_receteBaslik);
      final kalemler = StringBuffer(_kalemBaslik);
      for (var i = 0; i < receteSayisi; i++) {
        receteler.write('\nY$ek.$i;Renk $i;gri;TPR;deneme;;;;;');
        for (var k = 0; k < kalemBasina; k++) {
          kalemler.write('\nY$ek.$i;X$ek.${(i + k * 7) % pigmentSayisi};1');
        }
      }
      final veri = dosyalariOku([
        _d('pigmentler.csv', pigmentler.toString()),
        _d('receteler.csv', receteler.toString()),
        _d('recete_pigmentleri.csv', kalemler.toString()),
      ]);
      final sure = Stopwatch()..start();
      final sonuc = await depo.ekle(veri);
      sure.stop();
      expect(sonuc.pigment, pigmentSayisi);
      expect(sonuc.recete, receteSayisi);
      expect(sonuc.kalem, receteSayisi * kalemBasina);
      expect(sonuc.toplam, greaterThanOrEqualTo(22000));
      expect(depo.sonParcaSayisi, greaterThan(10));
      // ignore: avoid_print
      print('22 000+ satır: ${sure.elapsedMilliseconds} ms, '
          '${depo.sonParcaSayisi} parça');

      final yedek = await depo.yedekVerisi();
      final sayilar = await depo.sayilariIzle().first;
      expect(yedek.kalemler.length, greaterThan(1000));
      expect(yedek.receteler.where((x) => x.kod.startsWith('Y$ek.')),
          hasLength(receteSayisi));
      expect(yedek.pigmentler.where((x) => x.kod.startsWith('X$ek.')),
          hasLength(pigmentSayisi));
      expect(sayilar.kalem, greaterThanOrEqualTo(receteSayisi * kalemBasina));
      expect(sayilar.recete, greaterThanOrEqualTo(receteSayisi));
    }, timeout: const Timeout(Duration(minutes: 5)));
  });
}
