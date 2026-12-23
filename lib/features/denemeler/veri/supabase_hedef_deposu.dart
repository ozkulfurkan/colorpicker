import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:renk_recetesi/core/bulut/postgrest.dart';
import 'package:renk_recetesi/core/bulut/yenileme.dart';
import 'package:renk_recetesi/features/denemeler/veri/hedef_deposu.dart';
import 'package:renk_recetesi/features/fotograflar/veri/supabase_fotograf_deposu.dart';

/// [HedefDeposu]'nun Supabase uygulaması (göç 0004). Dosya, reçete
/// fotoğraflarıyla aynı özel kovada `<hedef_id>/<hedef_id>.jpg`.
final class SupabaseHedefDeposu implements HedefDeposu {
  SupabaseHedefDeposu(this._istemci, this._yenileyici, this._dosyalar);

  final SupabaseClient _istemci;
  final Yenileyici _yenileyici;
  final SupabaseFotografDeposu _dosyalar;

  @override
  Future<void> fotografYukle(String hedefId, Uint8List jpeg) async {
    await _dosyalar.dosyaYukle(hedefId, hedefId, jpeg);
    try {
      await bulutla(() async {
        final satirlar = await _istemci
            .from('hedef')
            .update({'foto_bayt': jpeg.length})
            .eq('id', hedefId)
            .select('id');
        if (satirlar.isEmpty) await guncellenemedi(_istemci, 'hedef', hedefId);
      });
    } finally {
      await _yenileyici.yazmadanSonra();
    }
  }

  @override
  Future<Uint8List> fotografGetir(String hedefId) =>
      _dosyalar.dosyaGetir(hedefId, hedefId);
}
