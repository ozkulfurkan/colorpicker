import 'dart:async';

import 'package:http/http.dart' show ClientException;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';

/// Supabase (PostgREST, Storage, Auth) ve ağ hatalarını uygulamanın
/// Türkçe veri hatalarına çevirir (docs/BULUT.md 5, "Hata eşleme").
///
/// Sözleşme `supabase/migrations/0001_ilk_sema.sql` ile aynıdır:
/// `RR409` çakışma, `RR404` bulunamadı, `RR422` + `detail` (iş kuralı) +
/// `hint` (kod), `23505` + kısıt adı, `23514`/`23502`/`22P02` geçersiz veri,
/// `42501` yetki yok. Sunucu ayrıntısı kullanıcıya gösterilmez.
VeriHatasi bulutHatasi(Object hata) {
  if (hata is VeriHatasi) return hata;
  if (hata is PostgrestException) return _postgrest(hata);
  if (hata is StorageException) return _depolama(hata);
  if (hata is AuthRetryableFetchException) return BaglantiYokHatasi();
  // Oturum yok / yenilenemedi (ör. refresh token iptal edildi).
  if (hata is AuthException) return OturumSonaErdiHatasi();
  if (hata is ClientException || hata is TimeoutException) {
    return BaglantiYokHatasi();
  }
  return SunucuHatasi();
}

/// Geçersiz veri (CHECK, NOT NULL, tür, yabancı anahtar, uzunluk).
const Set<String> _gecersizKodlar = {
  '23514', // check_violation
  '23502', // not_null_violation
  '22P02', // invalid_text_representation
  '22023', // invalid_parameter_value (RPC: kalem listesi geçersiz)
  '23503', // foreign_key_violation
  '22001', // string_data_right_truncation
  '22003', // numeric_value_out_of_range
  '22007', // invalid_datetime_format
};

/// PostgREST'in JWT hataları: oturum süresi doldu / geçersiz.
const Set<String> _jwtKodlari = {'PGRST301', 'PGRST302', 'PGRST303'};

VeriHatasi _postgrest(PostgrestException e) {
  final kod = e.code ?? '';
  if (kod == 'RR409') return CakismaHatasi();
  // PGRST116: .single() satır bulamadı.
  if (kod == 'RR404' || kod == 'PGRST116') return KayitBulunamadiHatasi();
  if (kod == 'RR422') return _isKurali(_metin(e.details), e.hint ?? '');
  if (kod == '23505') return _benzersizlik(e);
  if (_gecersizKodlar.contains(kod)) {
    return GecersizVeriHatasi(Metinler.kayitGecersiz);
  }
  if (kod == '42501' || kod == '401' || kod == '403') return YetkiYokHatasi();
  if (_jwtKodlari.contains(kod)) return OturumSonaErdiHatasi();
  return SunucuHatasi();
}

String _metin(Object? deger) => deger is String ? deger : '';

/// `RR422`: `detail` hangi kural, `hint` ilgili kod (pigment/baz).
VeriHatasi _isKurali(String detay, String ipucu) => switch (detay) {
      'arsivli_pigment' => ArsivliPigmentHatasi(ipucu),
      'arsivli_baz' =>
        GecersizVeriHatasi(Metinler.arsivliBazMalzemeSecilemez(ipucu)),
      'arsivli_fotograf' => ArsivliFotografHatasi(),
      'ana_arsivlenemez' => AnaFotografArsivlenemezHatasi(),
      'kalem_tekrari' => KalemTekrarHatasi(ipucu),
      'miktar_tutarsiz' => MiktarTutarsizHatasi(),
      'dosya_yok' => GecersizVeriHatasi(Metinler.fotografVerisiGecersiz),
      _ => GecersizVeriHatasi(Metinler.kayitGecersiz),
    };

final RegExp _kisitDeseni = RegExp(r'unique constraint "([^"]+)"');
final RegExp _kodDeseni = RegExp(r'\(kod\)=\((.*)\) already exists');

/// `23505`: kısıt adı hangi tablo/sütun olduğunu söyler.
VeriHatasi _benzersizlik(PostgrestException e) {
  final kisit = _kisitDeseni.firstMatch(e.message)?.group(1) ?? '';
  if (kisit == 'recete_kalem_pigment_key') return KalemTekrarHatasi('');
  if (kisit.endsWith('_kod_key')) {
    final kod = _kodDeseni.firstMatch(_metin(e.details))?.group(1) ?? '';
    return KodZatenVarHatasi(kod);
  }
  return GecersizVeriHatasi(Metinler.kayitGecersiz);
}

VeriHatasi _depolama(StorageException e) {
  final durum = e.statusCode ?? '';
  final mesaj = e.message.toLowerCase();
  if (durum == '401' ||
      durum == '403' ||
      mesaj.contains('row-level security') ||
      mesaj.contains('unauthorized')) {
    return YetkiYokHatasi();
  }
  if (durum == '413' || mesaj.contains('maximum allowed size')) {
    return GecersizVeriHatasi(Metinler.fotografSunucuIcinCokBuyuk);
  }
  if (durum == '415' || mesaj.contains('mime type')) {
    return GecersizVeriHatasi(Metinler.dosyaTuruDesteklenmiyor);
  }
  if (durum == '404' || mesaj.contains('not found')) {
    return KayitBulunamadiHatasi();
  }
  return SunucuHatasi();
}
