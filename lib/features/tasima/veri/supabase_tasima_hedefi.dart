import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:renk_recetesi/core/bulut/postgrest.dart';
import 'package:renk_recetesi/core/bulut/yenileme.dart';
import 'package:renk_recetesi/features/fotograflar/veri/supabase_fotograf_deposu.dart';
import 'package:renk_recetesi/features/tasima/veri/tasima_deposu.dart';

/// [TasimaHedefi]'nin Supabase uygulaması: kimlikler sayfalı okunur,
/// dosyalar Storage'a, kayıtlar RPC `tasima_ekle` ile (docs/BULUT.md 4, 7).
final class SupabaseTasimaHedefi implements TasimaHedefi {
  SupabaseTasimaHedefi(this._istemci, this._yenileyici)
      : _fotograflar = SupabaseFotografDeposu(_istemci, _yenileyici);

  final SupabaseClient _istemci;
  final Yenileyici _yenileyici;
  final SupabaseFotografDeposu _fotograflar;

  Future<Map<String, String>> _kodlar(String tablo) async {
    final satirlar = await sayfaliOku(
        () => _istemci.from(tablo).select('id, kod').order('id'));
    return {for (final s in satirlar) s['kod'] as String: s['id'] as String};
  }

  @override
  Future<BulutKimlikleri> kimlikler() => bulutla(
        () async {
          final kodlar = await Future.wait([
            _kodlar('baz_malzeme'),
            _kodlar('pigment'),
            _kodlar('recete'),
          ]);
          final fotograflar = await sayfaliOku(
              () => _istemci.from('fotograf').select('id').order('id'));
          return BulutKimlikleri(
            bazKodlari: kodlar[0],
            pigmentKodlari: kodlar[1],
            receteKodlari: kodlar[2],
            fotograflar: {for (final s in fotograflar) s['id'] as String},
          );
        },
        zamanAsimi: const Duration(minutes: 2),
      );

  @override
  Future<void> fotografYukle(
    String receteId,
    String fotografId,
    Uint8List bayt,
  ) =>
      _fotograflar.dosyaYukle(receteId, fotografId, bayt);

  @override
  Future<void> topluEkle(Map<String, Object?> parca) => bulutla(
        () => _istemci.rpc<Object?>('tasima_ekle', params: {'p': parca}),
        zamanAsimi: const Duration(seconds: 60),
      );

  @override
  Future<void> bitti() => _yenileyici.yazmadanSonra();
}
