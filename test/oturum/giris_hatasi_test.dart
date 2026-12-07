import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' show ClientException;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:renk_recetesi/features/oturum/veri/oturum.dart';
import 'package:renk_recetesi/features/oturum/veri/supabase_oturum_deposu.dart';

void main() {
  test('Supabase Auth hataları giriş hata türlerine eşlenir (15.1)', () {
    final durumlar = <Object, GirisHatasiTuru>{
      const AuthApiException('Invalid login credentials',
          statusCode: '400',
          code: 'invalid_credentials'): GirisHatasiTuru.yanlisBilgi,
      const AuthApiException('Invalid login credentials', statusCode: '400'):
          GirisHatasiTuru.yanlisBilgi,
      AuthRetryableFetchException(message: 'ağ'): GirisHatasiTuru.baglantiYok,
      ClientException('ağ'): GirisHatasiTuru.baglantiYok,
      TimeoutException('süre'): GirisHatasiTuru.baglantiYok,
      const AuthApiException('banned', statusCode: '400', code: 'user_banned'):
          GirisHatasiTuru.hesapEtkinDegil,
      const AuthApiException('x',
          statusCode: '400',
          code: 'email_not_confirmed'): GirisHatasiTuru.hesapEtkinDegil,
      const AuthApiException('çok',
          statusCode: '429',
          code: 'over_request_rate_limit'): GirisHatasiTuru.cokFazlaDeneme,
      const AuthApiException('çok', statusCode: '429'):
          GirisHatasiTuru.cokFazlaDeneme,
      const AuthApiException('sunucu', statusCode: '500'):
          GirisHatasiTuru.diger,
      StateError('beklenmeyen'): GirisHatasiTuru.diger,
    };
    durumlar.forEach((hata, beklenen) {
      expect(girisHatasiTuru(hata), beklenen, reason: '$hata');
    });
  });
}
