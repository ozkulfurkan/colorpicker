import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/bulut/yenileme.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';

// Realtime yerine çek/yenile (docs/BULUT.md 5).

void main() {
  test('ilk dinlemede çeker, yenile ile yeniden çeker', () async {
    final y = Yenileyici();
    var sayac = 0;
    final gelenler = <int>[];
    final abonelik =
        cekmeAkisi(y, () async => ++sayac).listen(gelenler.add);
    await pumpEventQueue();
    expect(gelenler, [1]);
    expect(y.dinleyiciSayisi, 1);

    await y.yenile();
    await pumpEventQueue();
    expect(gelenler, [1, 2]);

    await abonelik.cancel();
    expect(y.dinleyiciSayisi, 0);
    await y.yenile();
    expect(sayac, 2, reason: 'kapanan akış yenilenmez');
  });

  test('veri yokken hata akışa uygulama hatası olarak yayılır', () async {
    final y = Yenileyici();
    final hatalar = <Object>[];
    final abonelik = cekmeAkisi<int>(
      y,
      () async => throw TimeoutException('test'),
    ).listen((_) {}, onError: hatalar.add);
    addTearDown(abonelik.cancel);
    await pumpEventQueue();
    expect(hatalar.single, isA<BaglantiYokHatasi>());
    // Veri yokken yenileme hatası yenile()'den atılmaz (ekran zaten hata
    // gösteriyor).
    await y.yenile();
    await pumpEventQueue();
    expect(hatalar, hasLength(2));
  });

  test('veri varken yenileme hatası: eski veri kalır, yenile() atar',
      () async {
    final y = Yenileyici();
    var basarisiz = false;
    final gelenler = <int>[];
    final hatalar = <Object>[];
    final abonelik = cekmeAkisi(y, () async {
      if (basarisiz) throw TimeoutException('test');
      return 7;
    }).listen(gelenler.add, onError: hatalar.add);
    addTearDown(abonelik.cancel);
    await pumpEventQueue();
    basarisiz = true;
    await expectLater(y.yenile(), throwsA(isA<BaglantiYokHatasi>()));
    expect(gelenler, [7]);
    expect(hatalar, isEmpty);
    // Yazmadan sonraki yenileme hatası yutulur.
    await y.yazmadanSonra();
  });

  test('üst üste binen çekmelerde eski yanıt yenisini ezmez', () async {
    final y = Yenileyici();
    final bekleyenler = <Completer<int>>[];
    final gelenler = <int>[];
    final abonelik = cekmeAkisi(y, () {
      final c = Completer<int>();
      bekleyenler.add(c);
      return c.future;
    }).listen(gelenler.add);
    addTearDown(abonelik.cancel);
    await pumpEventQueue();
    final yenileme = y.yenile();
    await pumpEventQueue();
    expect(bekleyenler, hasLength(2));
    bekleyenler[1].complete(2);
    bekleyenler[0].complete(1);
    await yenileme;
    await pumpEventQueue();
    expect(gelenler, [2]);
  });
}
