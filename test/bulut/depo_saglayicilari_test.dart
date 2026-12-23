import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:renk_recetesi/core/bulut/supabase_istemcisi.dart';
import 'package:renk_recetesi/features/aktarim/veri/aktarim_deposu_provider.dart';
import 'package:renk_recetesi/features/aktarim/veri/supabase_aktarim_deposu.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme_deposu_provider.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/supabase_baz_malzeme_deposu.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf_deposu_provider.dart';
import 'package:renk_recetesi/features/fotograflar/veri/supabase_fotograf_deposu.dart';
import 'package:renk_recetesi/features/oturum/oturum_saglayicilari.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment_deposu_provider.dart';
import 'package:renk_recetesi/features/pigmentler/veri/supabase_pigment_deposu.dart';
import 'package:renk_recetesi/features/receteler/recete_saglayicilari.dart';
import 'package:renk_recetesi/features/receteler/veri/recete_deposu_provider.dart';
import 'package:renk_recetesi/features/receteler/veri/supabase_recete_deposu.dart';

import '../yardimcilar/sahte_bulut.dart';

// Sağlayıcılar Supabase depolarını verir; çıkışta depo (ve içindeki
// bellek/önbellek) yeniden kurulur (docs/BULUT.md 5). İstek gönderilmez.

void main() {
  ProviderContainer kapsayici() {
    final istemci = SupabaseClient(
      'http://127.0.0.1:9',
      'test-anahtari',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    final k = ProviderContainer(overrides: [
      ...bulutTestOverrides(),
      supabaseIstemcisiProvider.overrideWithValue(istemci),
    ]);
    addTearDown(k.dispose);
    return k;
  }

  test('depo sağlayıcıları Supabase uygulamasını verir', () {
    final k = kapsayici();
    expect(k.read(bazMalzemeDeposuProvider), isA<SupabaseBazMalzemeDeposu>());
    expect(k.read(pigmentDeposuProvider), isA<SupabasePigmentDeposu>());
    expect(k.read(receteDeposuProvider), isA<SupabaseReceteDeposu>());
    expect(k.read(fotografDeposuProvider), isA<SupabaseFotografDeposu>());
    expect(k.read(aktarimDeposuProvider), isA<SupabaseAktarimDeposu>());
  });

  test('çıkışta depolar yeniden kurulur (bellekteki veri atılır)', () async {
    final k = kapsayici();
    final dinleyici = k.listen(bazMalzemeDeposuProvider, (_, __) {});
    addTearDown(dinleyici.close);
    final ilk = dinleyici.read();
    expect(identical(k.read(bazMalzemeDeposuProvider), ilk), isTrue);
    // Kullanıcı verisini bellekte tutan sağlayıcılar da sıfırlanır.
    final suzgec = k.listen(receteSuzgeciProvider, (_, __) {});
    addTearDown(suzgec.close);
    k.read(receteSuzgeciProvider.notifier).aramaYaz('mavi');
    expect(suzgec.read().arama, 'mavi');

    await k.read(oturumProvider.notifier).cikisYap();
    expect(identical(k.read(bazMalzemeDeposuProvider), ilk), isFalse);
    expect(suzgec.read().arama, '');
  });
}
