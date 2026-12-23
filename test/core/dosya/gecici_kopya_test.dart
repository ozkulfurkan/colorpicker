import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/dosya/gecici_kopya_io.dart';

void main() {
  test('geçici klasördeki kopya silinir', () async {
    final k = await Directory.systemTemp.createTemp('kopya');
    addTearDown(() => k.delete(recursive: true));
    final f = await File('${k.path}/a.jpg').writeAsString('x');
    await geciciKopyayiSil(f.path);
    expect(f.existsSync(), isFalse);
  });

  test('başka yerdeki asıl dosyaya dokunulmaz', () async {
    final k = await Directory('build').createTemp('asil');
    addTearDown(() => k.delete(recursive: true));
    final f = await File('${k.path}/a.jpg').writeAsString('x');
    await geciciKopyayiSil(f.path);
    expect(f.existsSync(), isTrue);
    // Geçici klasördeki bağ üzerinden de silinmez.
    final t = await Directory.systemTemp.createTemp('bag');
    addTearDown(() => t.delete(recursive: true));
    await Link('${t.path}/b').create(k.absolute.path);
    await geciciKopyayiSil('${t.path}/b/a.jpg');
    expect(f.existsSync(), isTrue);
  });

  test('olmayan ya da boş yol hata vermez', () async {
    await geciciKopyayiSil('');
    await geciciKopyayiSil('${Directory.systemTemp.path}/yok/yok.jpg');
  });

  test('klasör boşaltılır, kendisi kalır', () async {
    final k = await Directory.systemTemp.createTemp('onbellek');
    addTearDown(() => k.delete(recursive: true));
    await File('${k.path}/share_plus/yedek.zip').create(recursive: true);
    await File('${k.path}/a.jpg').writeAsString('x');
    await klasoruBosalt(k, yalniz: (ad) => ad.startsWith('share'));
    expect(k.listSync(), hasLength(1));
    await klasoruBosalt(k);
    expect(k.listSync(), isEmpty);
  });
}
