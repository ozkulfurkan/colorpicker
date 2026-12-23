// SupabaseFotografDeposu ↔ yerel Supabase (ortak.dart): Storage yükleme
// (ilerleme), fotograf_ekle RPC, ana fotoğraf kuralları, oturumlu indirme
// ve önbellek.

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:renk_recetesi/core/bulut/yenileme.dart';
import 'package:renk_recetesi/core/foto/fotograf_hazirlama.dart';
import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/core/veri/kimlik.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/supabase_baz_malzeme_deposu.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf.dart';
import 'package:renk_recetesi/features/fotograflar/veri/supabase_fotograf_deposu.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';
import 'package:renk_recetesi/features/receteler/veri/supabase_recete_deposu.dart';

import 'ortak.dart';

final Uint8List _jpeg = img.encodeJpg(
  img.Image(width: 1600, height: 1200)..clear(img.ColorRgb8(30, 60, 200)),
);

FotografGirdisi _girdi(
  String receteId, {
  bool anaYap = false,
  DuzeltmeBilgisi duzeltme = const Duzeltmesiz(),
  Lab lab = const Lab(42.1, 3.2, -28),
}) =>
    FotografGirdisi(
      receteId: receteId,
      dosya: HazirFotograf(
        bayt: _jpeg,
        genislik: 1600,
        yukseklik: 1200,
        cekimTarihi: DateTime.utc(2026, 12, 1, 10),
        cekimTarihiExiften: true,
      ),
      bolge: const NumuneBolgesi(x: 0.4, y: 0.4, gen: 0.2, yuk: 0.25),
      duzeltme: duzeltme,
      hamOrtalama: const Srgb(0.2, 0.3, 0.6),
      fotoLab: lab,
      anaYap: anaYap,
    );

void main() {
  group('SupabaseFotografDeposu', skip: supabaseYoksaAtla, () {
    late SupabaseClient yonetici;
    late SupabaseClient izleyici;
    late SupabaseFotografDeposu depo;
    late SupabaseReceteDeposu receteler;

    setUpAll(() async {
      yonetici = await kullaniciIstemcisi('yonetici');
      izleyici = await kullaniciIstemcisi('izleyici');
    });

    setUp(() {
      final y = Yenileyici();
      depo = SupabaseFotografDeposu(yonetici, y);
      receteler = SupabaseReceteDeposu(yonetici, y);
    });

    Future<String> recete() async {
      final tpr = (await SupabaseBazMalzemeDeposu(yonetici, Yenileyici())
              .listele())
          .firstWhere((b) => b.kod == 'TPR');
      final d = await receteler.ekle(ReceteGirdisi(
        kod: benzersizKod('R'),
        renkAdi: 'Mavi',
        renkAilesi: RenkAilesi.mavi,
        bazMalzemeId: tpr.id,
      ));
      return d.recete.id;
    }

    test('ekle: dosya yüklenir (ilerleme), satır yazılır, ilk fotoğraf ana',
        () async {
      final r = await recete();
      final oranlar = <double>[];
      const zemin = ZeminDuzeltmesi(
        tur: ZeminTuru.beyaz,
        zemin: ReferansNoktasi(x: 0.1, y: 0.2, rgb: Srgb(0.9, 0.91, 0.92)),
      );
      final f = await depo.ekle(_girdi(r, duzeltme: zemin),
          ilerleme: oranlar.add);
      expect(oranlar.first, 0);
      expect(oranlar.last, 1);
      expect(oranlar, orderedEquals([...oranlar]..sort()));
      expect(f.ana, isTrue);
      expect(f.receteId, r);
      expect(f.duzeltme, zemin);
      expect(f.fotoLab, const Lab(42.1, 3.2, -28));
      expect(f.cekimTarihi, DateTime.utc(2026, 12, 1, 10));

      // Dosya Storage'da, yol <recete>/<foto>.jpg; baytlar aynı.
      final indirilen = await yonetici.storage
          .from('fotograflar')
          .download(SupabaseFotografDeposu.dosyaYolu(r, f.id));
      expect(indirilen, _jpeg);
      final ozet = await depo.anaFotolariIzle().first;
      expect(ozet[r]!.fotografId, f.id);
      expect((await depo.anaFotoLablariniIzle().first)[r],
          const Lab(42.1, 3.2, -28));
    });

    test('aynı kimlikle yeniden kaydetme yinelenmez', () async {
      final r = await recete();
      final id = yeniKimlik();
      await depo.ekle(_girdi(r), id: id);
      final ikinci = await depo.ekle(_girdi(r), id: id);
      expect(ikinci.id, id);
      // Satır yazılmadan kopmuş deneme: dosya var, satır yok → tamamlanır.
      final id2 = yeniKimlik();
      await yonetici.storage.from('fotograflar').uploadBinary(
            SupabaseFotografDeposu.dosyaYolu(r, id2),
            _jpeg,
            fileOptions: const FileOptions(contentType: 'image/jpeg'),
          );
      expect((await depo.ekle(_girdi(r), id: id2)).id, id2);
      final liste = await depo.receteFotograflariniIzle(r).first;
      expect(liste.map((f) => f.id), unorderedEquals([id, id2]));
    });

    test('ana yap, ana arşivlenemez, arşivli ana olamaz; sıra', () async {
      final r = await recete();
      final f1 = await depo.ekle(_girdi(r));
      final f2 = await depo.ekle(_girdi(r));
      expect((await depo.receteFotograflariniIzle(r).first).first.id, f1.id);
      await expectLater(
          depo.arsivle(f1.id), throwsA(isA<AnaFotografArsivlenemezHatasi>()));
      await depo.anaYap(f2.id);
      expect((await depo.receteFotograflariniIzle(r).first).first.id, f2.id);
      expect((await receteler.getir(r))!.recete.anaFotografId, f2.id);
      await depo.arsivle(f1.id);
      expect((await depo.receteFotograflariniIzle(r).first).map((f) => f.id),
          [f2.id]);
      expect((await depo.tekIzle(f1.id).first)!.arsivlendi, isTrue);
      await expectLater(
          depo.anaYap(f1.id), throwsA(isA<ArsivliFotografHatasi>()));
      await depo.arsivdenCikar(f1.id);
      // anaYap: true ile eklenen ana olur.
      final f3 = await depo.ekle(_girdi(r, anaYap: true));
      expect(f3.ana, isTrue);
      await expectLater(depo.anaYap(yeniKimlik()),
          throwsA(isA<KayitBulunamadiHatasi>()));
    });

    test('olmayan reçete KayitBulunamadiHatasi; geçersiz girdi', () async {
      await expectLater(depo.ekle(_girdi(yeniKimlik())),
          throwsA(isA<KayitBulunamadiHatasi>()));
      final r = await recete();
      await expectLater(depo.ekle(_girdi(r, lab: const Lab(140, 0, 0))),
          throwsA(isA<GecersizVeriHatasi>()));
    });

    test('baytGetir: oturumlu indirme ve önbellek; izleyici okur, yazamaz',
        () async {
      final r = await recete();
      final f = await depo.ekle(_girdi(r));

      final izleyiciDepo = SupabaseFotografDeposu(izleyici, Yenileyici());
      expect(izleyiciDepo.onbellekSayisi, 0);
      expect(await izleyiciDepo.baytGetir(f.id), _jpeg);
      expect(izleyiciDepo.onbellekSayisi, 1);
      // İkinci okuma önbellekten (sunucuya gitmez): oturum kapansa da gelir.
      await izleyici.auth.signOut();
      expect(await izleyiciDepo.baytGetir(f.id), _jpeg);
      expect(await depo.baytGetir(yeniKimlik()), isNull);

      final izleyici2 = await kullaniciIstemcisi('izleyici');
      final yazamaz = SupabaseFotografDeposu(izleyici2, Yenileyici());
      await expectLater(
          yazamaz.ekle(_girdi(r)), throwsA(isA<YetkiYokHatasi>()));
      // İlk fotoğraf ana; ikinciyi ana yapma RLS'te 0 satır → yetki yok.
      final f2 = await depo.ekle(_girdi(r));
      await expectLater(yazamaz.anaYap(f2.id), throwsA(isA<YetkiYokHatasi>()));
    });
  });
}
