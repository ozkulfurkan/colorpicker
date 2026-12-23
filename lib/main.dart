import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/app.dart';
import 'package:renk_recetesi/core/bulut/bulut_ayarlari.dart';
import 'package:renk_recetesi/core/bulut/bulut_baslatma.dart';
import 'package:renk_recetesi/core/dosya/gecici_kopya.dart';
import 'package:renk_recetesi/core/veri/yeniden_deneme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await onbellegiBosalt();
  var ayarlar = BulutAyarlari.ortamdan;
  if (ayarlar.tamam) {
    try {
      await bulutuBaslat(ayarlar);
    } catch (_) {
      // Ayrıntı yazılmaz (adres/anahtar günlüğe girmesin); kullanıcı
      // "Yapılandırma eksik" görür.
      ayarlar = BulutAyarlari.bos;
    }
  }
  runApp(
    ProviderScope(
      retry: yenidenDenemeYok,
      overrides: [bulutAyarlariProvider.overrideWithValue(ayarlar)],
      child: const RenkRecetesiUygulamasi(),
    ),
  );
}
