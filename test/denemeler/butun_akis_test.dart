// Bütün akış üç platformun boyutunda. Web'de de çalışır:
// `flutter test --platform chrome test/denemeler/butun_akis_test.dart`.
// Telefonda: `integration_test/butun_akis_test.dart`.

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../yardimcilar/butun_akis.dart';

void main() {
  for (final (ad, boyut, platform) in [
    ('küçük Android', const Size(360, 640), TargetPlatform.android),
    ('küçük iPhone', const Size(375, 667), TargetPlatform.iOS),
    ('web', const Size(1280, 800), TargetPlatform.windows),
  ]) {
    testWidgets('bütün akış: $ad', (t) async {
      debugDefaultTargetPlatformOverride = platform;
      t.view.physicalSize = boyut;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      try {
        await butunAkis(t);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });
  }
}
