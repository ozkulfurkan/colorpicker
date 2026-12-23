// Gerçek telefonda (Android öykünücüsü, iOS simülatörü) çalışan denetimler:
// `flutter test integration_test`. Bulut kullanılmaz, veriler uydurmadır.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';

import 'package:renk_recetesi/core/bulut/guvenli_oturum_saklama.dart';
import 'package:renk_recetesi/core/dosya/gecici_kopya_io.dart';

import '../test/yardimcilar/butun_akis.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('bütün akış: hedef → deneme → düzeltme → onay', butunAkis);

  testWidgets('oturum güvenli depoya yazılır, okunur, silinir', (t) async {
    const depo = GuvenliOturumSaklama();
    await depo.persistSession('uydurma-oturum');
    expect(await depo.accessToken(), 'uydurma-oturum');
    if (Platform.isAndroid) {
      // Düz metin hiçbir ayar dosyasında bulunmaz.
      final veri = (await getApplicationSupportDirectory()).parent;
      await for (final f in veri.list(recursive: true, followLinks: false)) {
        if (f is! File || f.path.contains('flutter_assets')) continue;
        final icerik = String.fromCharCodes(await f.readAsBytes());
        expect(icerik.contains('uydurma-oturum'), isFalse, reason: f.path);
      }
    }
    await depo.removePersistedSession();
    expect(await depo.hasAccessToken(), isFalse);
  });

  testWidgets('seçilen fotoğrafın geçici kopyası silinir', (t) async {
    final klasor = Platform.isAndroid
        ? await getTemporaryDirectory()
        : Directory.systemTemp;
    final f = await File('${klasor.path}/deneme/a.jpg')
        .create(recursive: true);
    await geciciKopyayiSil(f.path);
    expect(f.existsSync(), isFalse);
    if (Platform.isAndroid) {
      await onbellegiBosalt();
      expect(klasor.listSync(), isEmpty);
    }
  });
}
