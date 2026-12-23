// Geçmiş deposu ↔ yerel Supabase (ortak.dart): 1000 satırı aşan geçmiş
// sayfalı okunur; sıra yeni → eski, eksik ve yinelenen kayıt yok.

import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/features/gecmis/veri/gecmis.dart';
import 'package:renk_recetesi/features/gecmis/veri/gecmis_deposu.dart';

import 'ortak.dart';

void main() {
  group('SupabaseGecmisDeposu', skip: supabaseYoksaAtla, () {
    test('1000 satırı aşan geçmiş eksiksiz ve yeni → eski', () async {
      final yonetici = await kullaniciIstemcisi('yonetici');
      final baz = await yonetici
          .from('baz_malzeme')
          .select('id')
          .eq('kod', 'TPR')
          .single();
      final recete = await yonetici
          .from('recete')
          .insert({
            'kod': benzersizKod('GR'),
            'renk_adi': 'Geçmiş',
            'renk_ailesi': 'mavi',
            'baz_malzeme_id': baz['id'],
          })
          .select('id')
          .single();
      final receteId = recete['id'] as String;
      final pigmentler = await yonetici
          .from('pigment')
          .insert([
            for (var i = 0; i < 100; i++)
              {
                'kod': benzersizKod('G'),
                'ad': 'Geçmiş pigmenti',
                'renk_ailesi': 'mavi',
                'tip': 'toz',
              },
          ])
          .select('id');
      await yonetici.from('recete_kalem').insert([
        for (final (i, p) in pigmentler.indexed)
          {
            'recete_id': receteId,
            'pigment_id': p['id'],
            'oran_phr': 1,
            'sira': i,
          },
      ]);
      for (var n = 2; n <= 11; n++) {
        await yonetici
            .from('recete_kalem')
            .update({'oran_phr': n}).eq('recete_id', receteId);
      }

      final kayitlar =
          await SupabaseGecmisDeposu(yonetici).receteGecmisi(receteId);
      expect(kayitlar, hasLength(1 + 100 + 10 * 100));
      final idler = [for (final k in kayitlar) k.id];
      expect(idler.toSet(), hasLength(idler.length));
      expect(idler, [...idler]..sort((a, b) => b.compareTo(a)));
      expect(kayitlar.first.eski['oran_phr'], 10);
      expect(kayitlar.first.yeni['oran_phr'], 11);

      final olaylar = gecmisOlaylari(kayitlar);
      expect(olaylar, hasLength(12));
      expect(olaylar.first.satirlar, hasLength(100));
      expect(olaylar.last.satirlar, ['Reçete eklendi']);
    });
  });
}
