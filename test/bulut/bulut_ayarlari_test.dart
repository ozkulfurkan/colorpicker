import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/app.dart';
import 'package:renk_recetesi/core/bulut/bulut_ayarlari.dart';
import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/veri/yeniden_deneme.dart';
import 'package:renk_recetesi/features/oturum/yapilandirma_eksik_ekrani.dart';

BulutAyarlari _a(String adres, [String anahtar = 'anahtar']) =>
    BulutAyarlari(adres: adres, anahtar: anahtar);

void main() {
  group('BulutAyarlari', () {
    test('derlemede değer verilmeyince eksik', () {
      // Testler --dart-define olmadan çalışır.
      expect(BulutAyarlari.ortamdan.tamam, isFalse);
      expect(BulutAyarlari.bos.tamam, isFalse);
    });

    test('https proje adresi ve anahtar geçerli; kaynak türetilir', () {
      final a = _a('https://abc.supabase.co');
      expect(a.tamam, isTrue);
      expect(a.kaynak, 'https://abc.supabase.co');
      expect(
          _a(' https://abc.supabase.co/ ').kaynak, 'https://abc.supabase.co');
    });

    test('yerel geliştirme sunucusu http olabilir', () {
      expect(_a('http://127.0.0.1:54321').kaynak, 'http://127.0.0.1:54321');
      expect(_a('http://localhost:54321').tamam, isTrue);
    });

    test('geçersiz adresler reddedilir', () {
      for (final adres in [
        '',
        'abc.supabase.co',
        'http://abc.supabase.co',
        'ftp://abc.supabase.co',
        'https://abc.supabase.co/rest/v1',
        'https://abc.supabase.co?x=1',
        'https://kim:parola@abc.supabase.co',
        'https://abc.supabase.co#a',
      ]) {
        expect(_a(adres).tamam, isFalse, reason: adres);
      }
    });

    test('anahtar boş ya da boşluklu olamaz', () {
      expect(_a('https://abc.supabase.co', '').tamam, isFalse);
      expect(_a('https://abc.supabase.co', '   ').tamam, isFalse);
      expect(_a('https://abc.supabase.co', 'a b').tamam, isFalse);
    });
  });

  testWidgets('Ayar yoksa yalnız "Yapılandırma eksik" ekranı açılır',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        retry: yenidenDenemeYok,
        overrides: [
          bulutAyarlariProvider.overrideWithValue(BulutAyarlari.bos),
        ],
        child: const RenkRecetesiUygulamasi(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(YapilandirmaEksikEkrani), findsOneWidget);
    expect(find.text(Metinler.yapilandirmaEksikBaslik), findsOneWidget);
    expect(find.text(Metinler.yapilandirmaEksikAciklama), findsOneWidget);
    expect(find.text(Metinler.receteler), findsNothing);
  });
}
