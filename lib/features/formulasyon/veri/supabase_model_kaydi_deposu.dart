import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:renk_recetesi/core/bulut/postgrest.dart';
import 'package:renk_recetesi/core/bulut/yenileme.dart';
import 'package:renk_recetesi/features/formulasyon/veri/model_kaydi.dart';

/// [ModelKaydiDeposu]'nun Supabase uygulaması (`ayar` tablosu, göç 0004).
final class SupabaseModelKaydiDeposu implements ModelKaydiDeposu {
  SupabaseModelKaydiDeposu(this._istemci, this._yenileyici);

  final SupabaseClient _istemci;
  final Yenileyici _yenileyici;

  static String _anahtar(String bazId) => 'model:${bazId.toLowerCase()}';

  @override
  Stream<ModelKaydi?> izle(String bazId) => cekmeAkisi(
        _yenileyici,
        () => bulutla(() async {
          final satir = await _istemci
              .from('ayar')
              .select('deger')
              .eq('anahtar', _anahtar(bazId))
              .maybeSingle();
          return ModelKaydi.jsondan(satir?['deger']);
        }),
      );

  @override
  Future<void> yaz(String bazId, ModelKaydi kayit) async {
    try {
      await bulutla(() => _istemci
          .from('ayar')
          .upsert({'anahtar': _anahtar(bazId), 'deger': kayit.json}));
    } finally {
      await _yenileyici.yazmadanSonra();
    }
  }
}
