import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:renk_recetesi/core/bulut/postgrest.dart';
import 'package:renk_recetesi/core/bulut/supabase_istemcisi.dart';
import 'package:renk_recetesi/features/gecmis/veri/gecmis.dart';

/// Değişiklik geçmişi (yalnız okunur; veritabanı kendisi yazar).
abstract interface class GecmisDeposu {
  /// Reçetenin ve kalemlerinin değişiklikleri, yeni → eski.
  Future<List<GecmisKaydi>> receteGecmisi(String receteId);
}

final class SupabaseGecmisDeposu implements GecmisDeposu {
  const SupabaseGecmisDeposu(this._istemci);

  final SupabaseClient _istemci;

  @override
  Future<List<GecmisKaydi>> receteGecmisi(String receteId) async {
    if (!uuidMi(receteId)) return const [];
    return bulutla(() async {
      final satirlar = await sayfaliOku(
        () => _istemci
            .from('gecmis')
            .select('id, zaman, islem_no, kullanici_eposta, tablo, islem, '
                'eski, yeni')
            .eq('recete_id', receteId)
            .order('id', ascending: false),
      );
      return [
        for (final s in satirlar)
          GecmisKaydi(
            id: tamsayiOku(s['id'])!,
            zaman: zamanOku(s['zaman']),
            islemNo: tamsayiOku(s['islem_no'])!,
            kim: s['kullanici_eposta'] as String?,
            tablo: s['tablo'] as String,
            islem: GecmisIslemi.values.byName(s['islem'] as String),
            eski: (s['eski'] as Satir?) ?? const {},
            yeni: (s['yeni'] as Satir?) ?? const {},
          ),
      ];
    });
  }
}

final gecmisDeposuProvider = Provider<GecmisDeposu>((ref) {
  ref.watch(oturumKullanicisiProvider);
  return SupabaseGecmisDeposu(ref.watch(supabaseIstemcisiProvider));
});

/// Reçetenin geçmişi; ekran her açılışta yeniden okur.
final receteGecmisiProvider =
    FutureProvider.autoDispose.family<List<GecmisOlayi>, String>(
  (ref, id) async => gecmisOlaylari(
    await ref.watch(gecmisDeposuProvider).receteGecmisi(id),
  ),
);
