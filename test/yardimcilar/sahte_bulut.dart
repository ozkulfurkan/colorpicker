import 'package:flutter_riverpod/misc.dart' show Override;

import 'package:renk_recetesi/core/bulut/bulut_ayarlari.dart';

/// Testlerde kullanılan sahte bulut ayarları (gerçek proje değil; hiçbir
/// istek gönderilmez).
const BulutAyarlari testBulutAyarlari = BulutAyarlari(
  adres: 'https://ornek-proje.supabase.co',
  anahtar: 'test-anahtari',
);

/// Uygulamayı testte açmak için bulut sağlayıcılarının sahteleri.
List<Override> bulutTestOverrides() => [
      bulutAyarlariProvider.overrideWithValue(testBulutAyarlari),
    ];
