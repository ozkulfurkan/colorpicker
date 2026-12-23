// K9 bitiş ölçütü: 300 uydurma reçete, cihaz ölçümü ve fotoğrafla liste ve
// arama akıcı. Süreler yerel Supabase içindir; sınırlar bol tutulur.

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:renk_recetesi/core/bulut/yenileme.dart';
import 'package:renk_recetesi/core/foto/fotograf_hazirlama.dart';
import 'package:renk_recetesi/core/foto/numune_bolgesi.dart';
import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/features/aktarim/veri/ice_aktarma.dart';
import 'package:renk_recetesi/features/aktarim/veri/supabase_aktarim_deposu.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf.dart';
import 'package:renk_recetesi/features/fotograflar/veri/supabase_fotograf_deposu.dart';
import 'package:renk_recetesi/features/olcumler/veri/eksikler.dart';
import 'package:renk_recetesi/features/receteler/recete_suzgeci.dart';
import 'package:renk_recetesi/features/receteler/veri/supabase_recete_deposu.dart';

import 'ortak.dart';

SecilenDosya _d(String ad, String metin) =>
    SecilenDosya(ad, Uint8List.fromList(utf8.encode(metin)));

void main() {
  group('300 reçete', skip: supabaseYoksaAtla, () {
    late SupabaseClient yonetici;
    setUpAll(() async => yonetici = await kullaniciIstemcisi('yonetici'));

    test('toplu yükleme, liste ve arama süresi', () async {
      final ek = calismaEki;
      final nm = [for (var n = 400; n <= 700; n += 10) n];
      final receteler = StringBuffer('kod;renk_adi;renk_ailesi;baz_kod;durum');
      final kalemler = StringBuffer('recete_kod;pigment_kod;oran_phr');
      final olcumler = StringBuffer('recete_kod;${nm.join(';')}');
      for (var i = 0; i < 300; i++) {
        final kod = 'U$ek.$i';
        receteler.write('\n$kod;Uydurma $i;mavi;TPR;onayli');
        for (var p = 0; p < 3; p++) {
          kalemler.write('\n$kod;UP$ek.${(i + p) % 20};0,${p + 1}');
        }
        olcumler.write('\n$kod;'
            '${nm.map((n) => '${10 + (n * (i + 3)) % 80},5').join(';')}');
      }
      final y = Yenileyici();
      final sure = Stopwatch()..start();
      final sonuc = await SupabaseAktarimDeposu(yonetici, y).ekle(dosyalariOku([
        _d(
          'pigmentler.csv',
          'kod;ad;renk_ailesi;tip\n'
              '${[for (var i = 0; i < 20; i++) 'UP$ek.$i;P$i;mavi;toz'].join('\n')}',
        ),
        _d('receteler.csv', '$receteler'),
        _d('recete_pigmentleri.csv', '$kalemler'),
        _d('olcumler.csv', '$olcumler'),
      ]));
      final yukleme = sure.elapsedMilliseconds;
      expect(sonuc.recete, 300);
      expect(sonuc.olcum, 300);

      final depo = SupabaseReceteDeposu(yonetici, y);
      final bizim = receteleriSuz(
        await depo.izle().first,
        ReceteSuzgeci(arama: 'U$ek.'),
      );
      expect(bizim, hasLength(300));
      final jpeg = img.encodeJpg(img.Image(width: 400, height: 400));
      final fotograflar = SupabaseFotografDeposu(yonetici, y);
      for (var i = 0; i < 300; i += 10) {
        await Future.wait([
          for (final d in bizim.skip(i).take(10))
            fotograflar.ekle(FotografGirdisi(
              receteId: d.recete.id,
              dosya: HazirFotograf(
                bayt: jpeg,
                genislik: 400,
                yukseklik: 400,
                cekimTarihi: DateTime.utc(2026, 12),
                cekimTarihiExiften: false,
              ),
              bolge: const NumuneBolgesi(x: 0.4, y: 0.4, gen: 0.2, yuk: 0.2),
              duzeltme: const Duzeltmesiz(),
              hamOrtalama: const Srgb(0, 0, 0),
              fotoLab: const Lab(0, 0, 0),
            )),
        ]);
      }

      sure.reset();
      final (liste, lablar) = await (
        depo.izle().first,
        fotograflar.anaFotoLablariniIzle().first,
      ).wait;
      final okuma = sure.elapsedMilliseconds;
      expect(lablar.length, greaterThanOrEqualTo(300));
      final hazir = receteleriSuz(liste, ReceteSuzgeci(arama: 'U$ek.'));
      expect(hazirReceteSayisi(hazir), 300);
      sure.reset();
      for (var i = 0; i < 20; i++) {
        receteleriSuz(liste, ReceteSuzgeci(arama: 'uydurma $i'));
      }
      final arama = sure.elapsedMicroseconds / 20000;
      // ignore: avoid_print
      print('300 reçete: yükleme $yukleme ms, liste okuma $okuma ms '
          '(${liste.length} reçete), arama ${arama.toStringAsFixed(1)} ms');
      expect(okuma, lessThan(5000));
      expect(arama, lessThan(100));
    }, timeout: const Timeout(Duration(minutes: 2)));
  });
}
