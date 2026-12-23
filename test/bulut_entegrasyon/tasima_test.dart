// Yerelden buluta taşıma ↔ yerel Supabase (ortak.dart): Drift bellek içi
// eski veritabanı → SupabaseTasimaHedefi (Storage + toplu_ekle). Kimlik ve
// zamanlar korunur, tohum bazlar koda göre eşlenir, arşiv/ana uygulanır,
// yeniden çalıştırma bir şey eklemez.

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:renk_recetesi/core/bulut/yenileme.dart';
import 'package:renk_recetesi/core/veri/veritabani.dart';
import 'package:renk_recetesi/features/tasima/veri/drift_tasima_kaynagi.dart';
import 'package:renk_recetesi/features/tasima/veri/supabase_tasima_hedefi.dart';
import 'package:renk_recetesi/features/tasima/veri/tasiyici.dart';

import '../tasima/yerel_ornek.dart';
import 'ortak.dart';

void main() {
  group('Yerelden buluta taşıma', skip: supabaseYoksaAtla, () {
    late SupabaseClient yonetici;

    setUpAll(() async {
      yonetici = await kullaniciIstemcisi('yonetici');
    });

    test('Drift → Supabase: taşınır, yeniden çalıştırma atlar', () async {
      final db = Veritabani(NativeDatabase.memory());
      addTearDown(db.close);
      final o = await yerelOrnekKur(db, ek: '-$calismaEki');
      final tasiyici = Tasiyici(
        DriftTasimaKaynagi(db),
        SupabaseTasimaHedefi(yonetici, Yenileyici()),
        parcaSatirEnCok: 3,
      );

      final once = await tasiyici.durum();
      expect(once.eksik.recete, 3);
      expect(once.eksik.fotograf, 3);
      expect(once.eksik.baz, 1);

      final sonuc = await tasiyici.tasi();
      expect(sonuc.tasinacakVar, isFalse);
      expect(sonuc.atlanan.toplam, 0);
      expect(sonuc.bulutta, sonuc.yerel);

      final db2 = yonetimIstemcisi;
      final r1 = await db2
          .from('recete')
          .select('id, baz_malzeme_id, ana_fotograf_id, olusturma_zamani, '
              'tarih, arsivlendi, baz_malzeme!inner(kod)')
          .eq('id', o.recete1)
          .single();
      expect((r1['baz_malzeme'] as Map)['kod'], 'TPR');
      expect(r1['baz_malzeme_id'], isNot(o.tprId));
      expect(r1['ana_fotograf_id'], o.foto1);
      expect(DateTime.parse(r1['olusturma_zamani'] as String),
          DateTime.utc(2025, 3, 4, 5, 6, 7, 890));
      expect(r1['tarih'], '2025-02-03');

      final r3 = await db2
          .from('recete')
          .select('arsivlendi')
          .eq('id', o.recete3)
          .single();
      expect(r3['arsivlendi'], isTrue);
      final baz = await db2
          .from('baz_malzeme')
          .select('arsivlendi')
          .eq('id', o.ozelBazId)
          .single();
      expect(baz['arsivlendi'], isTrue);
      final p2 = await db2
          .from('pigment')
          .select('arsivlendi')
          .eq('id', o.pigment2)
          .single();
      expect(p2['arsivlendi'], isTrue);
      final kalemler = await db2
          .from('recete_kalem')
          .select('id')
          .inFilter('recete_id', [o.recete1, o.recete2, o.recete3]);
      expect(kalemler, hasLength(4));
      final f2 = await db2
          .from('fotograf')
          .select('arsivlendi')
          .eq('id', o.foto2)
          .single();
      expect(f2['arsivlendi'], isTrue);
      final dosya = await yonetici.storage
          .from('fotograflar')
          .download('${o.recete2}/${o.foto3}.jpg');
      expect(dosya, isNotEmpty);

      final ikinci = await tasiyici.tasi();
      expect(ikinci.tasinacakVar, isFalse);
      expect(ikinci.bulutta, sonuc.bulutta);
    });

    // B-801
    test('bulutta arşivli aynı kodlu pigment taşımayı durdurmaz', () async {
      final db = Veritabani(NativeDatabase.memory());
      addTearDown(db.close);
      final ek = '-A$calismaEki';
      final o = await yerelOrnekKur(db, ek: ek);
      await yonetici.from('pigment').insert({
        'kod': 'P1$ek',
        'ad': 'Buluttaki',
        'renk_ailesi': 'mavi',
        'tip': 'toz',
        'arsivlendi': true,
      });
      final sonuc = await Tasiyici(
        DriftTasimaKaynagi(db),
        SupabaseTasimaHedefi(yonetici, Yenileyici()),
      ).tasi();
      expect(sonuc.tasinacakVar, isFalse);
      final kalemler = await yonetimIstemcisi
          .from('recete_kalem')
          .select('id')
          .eq('recete_id', o.recete3);
      expect(kalemler, hasLength(1));
    });
  });
}
