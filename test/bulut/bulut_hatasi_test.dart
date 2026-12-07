import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' show ClientException;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:renk_recetesi/core/bulut/bulut_hatasi.dart';
import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';

/// `supabase/tests/_ortak.psql` → `test_yardim.hata` biçimi:
/// `SQLSTATE|detail|hint`. PostgREST bunları `code`, `details`, `hint`
/// alanlarıyla döndürür.
PostgrestException _pg(String ozet, {String mesaj = ''}) {
  final p = ozet.split('|');
  return PostgrestException(
    message: mesaj,
    code: p[0],
    details: p.length > 1 && p[1].isNotEmpty ? p[1] : null,
    hint: p.length > 2 && p[2].isNotEmpty ? p[2] : null,
  );
}

void main() {
  group('PostgREST (veritabanı sözleşmesi)', () {
    test('RR409 → çakışma', () {
      final h = bulutHatasi(_pg('RR409||'));
      expect(h, isA<CakismaHatasi>());
      expect(h.mesaj, Metinler.cakisma);
    });

    test('RR404 ve PGRST116 → bulunamadı', () {
      expect(bulutHatasi(_pg('RR404||')), isA<KayitBulunamadiHatasi>());
      expect(bulutHatasi(_pg('PGRST116||')), isA<KayitBulunamadiHatasi>());
    });

    test('RR422 detail/hint → iş kuralı hataları', () {
      final pigment = bulutHatasi(_pg('RR422|arsivli_pigment|P1'));
      expect(pigment, isA<ArsivliPigmentHatasi>());
      expect((pigment as ArsivliPigmentHatasi).pigmentKod, 'P1');
      expect(pigment.mesaj, Metinler.arsivliPigmentEklenemez('P1'));

      final baz = bulutHatasi(_pg('RR422|arsivli_baz|BZ1'));
      expect(baz, isA<GecersizVeriHatasi>());
      expect(baz.mesaj, Metinler.arsivliBazMalzemeSecilemez('BZ1'));

      expect(bulutHatasi(_pg('RR422|arsivli_fotograf|')),
          isA<ArsivliFotografHatasi>());
      expect(bulutHatasi(_pg('RR422|ana_arsivlenemez|')),
          isA<AnaFotografArsivlenemezHatasi>());
      final tekrar = bulutHatasi(_pg('RR422|kalem_tekrari|P2'));
      expect(tekrar, isA<KalemTekrarHatasi>());
      expect((tekrar as KalemTekrarHatasi).pigmentKod, 'P2');
      expect(bulutHatasi(_pg('RR422|miktar_tutarsiz|')),
          isA<MiktarTutarsizHatasi>());
      expect(bulutHatasi(_pg('RR422|dosya_yok|')).mesaj,
          Metinler.fotografVerisiGecersiz);
      expect(
          bulutHatasi(_pg('RR422|bilinmeyen|')).mesaj, Metinler.kayitGecersiz);
    });

    test('23505 + kısıt adı → kod zaten var / kalem tekrarı', () {
      final kod = bulutHatasi(PostgrestException(
        message:
            'duplicate key value violates unique constraint "pigment_kod_key"',
        code: '23505',
        details: 'Key (kod)=(P1) already exists.',
      ));
      expect(kod, isA<KodZatenVarHatasi>());
      expect((kod as KodZatenVarHatasi).kod, 'P1');
      expect(kod.mesaj, Metinler.kodZatenVar('P1'));

      for (final kisit in ['baz_malzeme_kod_key', 'recete_kod_key']) {
        expect(
          bulutHatasi(PostgrestException(
            message: 'duplicate key value violates unique constraint "$kisit"',
            code: '23505',
          )),
          isA<KodZatenVarHatasi>(),
          reason: kisit,
        );
      }
      expect(
        bulutHatasi(PostgrestException(
          message: 'duplicate key value violates unique constraint '
              '"recete_kalem_pigment_key"',
          code: '23505',
        )),
        isA<KalemTekrarHatasi>(),
      );
      expect(
        bulutHatasi(PostgrestException(
          message: 'duplicate key value violates unique constraint '
              '"pigment_pkey"',
          code: '23505',
        )).mesaj,
        Metinler.kayitGecersiz,
      );
    });

    test('CHECK, NOT NULL, tür hataları → geçersiz veri', () {
      for (final kod in ['23514', '23502', '22P02', '22023', '23503']) {
        final h = bulutHatasi(_pg('$kod||'));
        expect(h, isA<GecersizVeriHatasi>(), reason: kod);
        expect(h.mesaj, Metinler.kayitGecersiz, reason: kod);
      }
    });

    test('42501, 401, 403 → yetki yok', () {
      for (final kod in ['42501', '401', '403']) {
        final h = bulutHatasi(_pg('$kod||'));
        expect(h, isA<YetkiYokHatasi>(), reason: kod);
        expect(h.mesaj, Metinler.yetkiYok);
      }
    });

    test('JWT süresi doldu → oturum sona erdi', () {
      expect(bulutHatasi(_pg('PGRST301||')), isA<OturumSonaErdiHatasi>());
      expect(bulutHatasi(_pg('PGRST303||')), isA<OturumSonaErdiHatasi>());
    });

    test('bilinmeyen kod ve 5xx → sunucu hatası', () {
      expect(bulutHatasi(_pg('500||')), isA<SunucuHatasi>());
      expect(bulutHatasi(_pg('XX000||')), isA<SunucuHatasi>());
      expect(bulutHatasi(_pg('XX000||')).mesaj, Metinler.sunucuyaUlasilamadi);
    });
  });

  group('ağ ve oturum', () {
    test('ağ hataları → bağlantı yok', () {
      for (final hata in <Object>[
        ClientException('Failed host lookup'),
        TimeoutException('süre'),
        AuthRetryableFetchException(message: 'ağ'),
      ]) {
        final h = bulutHatasi(hata);
        expect(h, isA<BaglantiYokHatasi>(), reason: '$hata');
        expect(h.mesaj, Metinler.baglantiYok);
      }
    });

    test('Auth hatası (yenilenemedi) → oturum sona erdi', () {
      expect(bulutHatasi(AuthSessionMissingException()),
          isA<OturumSonaErdiHatasi>());
      expect(bulutHatasi(const AuthApiException('x', statusCode: '400')),
          isA<OturumSonaErdiHatasi>());
    });

    test('zaten veri hatasıysa aynen döner; bilinmeyen → sunucu', () {
      final h = KayitBulunamadiHatasi();
      expect(bulutHatasi(h), same(h));
      expect(bulutHatasi(StateError('x')), isA<SunucuHatasi>());
    });
  });

  group('Storage', () {
    test('yetki, boyut, tür, bulunamadı, sunucu', () {
      expect(bulutHatasi(const StorageException('x', statusCode: '403')),
          isA<YetkiYokHatasi>());
      expect(
        bulutHatasi(const StorageException(
          'new row violates row-level security policy',
          statusCode: '400',
        )),
        isA<YetkiYokHatasi>(),
      );
      expect(
        bulutHatasi(const StorageException(
          'The object exceeded the maximum allowed size',
          statusCode: '413',
        )).mesaj,
        Metinler.fotografSunucuIcinCokBuyuk,
      );
      expect(
        bulutHatasi(const StorageException(
                'mime type image/png is not '
                'supported',
                statusCode: '415'))
            .mesaj,
        Metinler.dosyaTuruDesteklenmiyor,
      );
      expect(
          bulutHatasi(
              const StorageException('Object not found', statusCode: '404')),
          isA<KayitBulunamadiHatasi>());
      expect(bulutHatasi(const StorageException('x', statusCode: '500')),
          isA<SunucuHatasi>());
    });
  });

  group('Metinler.kaydetmeHatasi (TASARIM 15.4)', () {
    test('bağlantı, sunucu, yetki, diğer', () {
      expect(Metinler.kaydetmeHatasi(BaglantiYokHatasi()),
          Metinler.kaydedilemediBaglantiYok);
      expect(Metinler.kaydetmeHatasi(SunucuHatasi()),
          Metinler.kaydedilemediSunucu);
      expect(Metinler.kaydetmeHatasi(YetkiYokHatasi()), Metinler.yetkiYok);
      expect(Metinler.kaydetmeHatasi(KodZatenVarHatasi('P1')),
          Metinler.kodZatenVar('P1'));
      expect(Metinler.kaydetmeHatasi(StateError('x')),
          Metinler.kaydedilemediSunucu);
    });
  });
}
