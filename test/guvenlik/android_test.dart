// Android ayarlarının güvenlik kuralları (docs/ANDROID.md 2).

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final bildirim =
      File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
  final gradle = File('android/app/build.gradle.kts').readAsStringSync();

  test('yedek ve şifresiz bağlantı kapalı', () {
    expect(bildirim, contains('android:allowBackup="false"'));
    expect(bildirim, contains('android:usesCleartextTraffic="false"'));
    expect(bildirim,
        contains('android:dataExtractionRules="@xml/veri_aktarim_kurallari"'));
    final kurallar =
        File('android/app/src/main/res/xml/veri_aktarim_kurallari.xml')
            .readAsStringSync();
    for (final alan in ['root', 'file', 'database', 'sharedpref', 'external']) {
      expect('<exclude domain="$alan" />'.allMatches(kurallar), hasLength(2),
          reason: alan);
    }
  });

  test('yalnız internet izni istenir', () {
    expect(
      RegExp(r'uses-permission android:name="([^"]+)"')
          .allMatches(bildirim)
          .map((m) => m[1]),
      ['android.permission.INTERNET'],
    );
  });

  test('paket adı iOS ile aynı', () {
    const ad = 'com.ozkultermoplastik.renkRecetesi';
    expect(gradle, contains('applicationId = "$ad"'));
    expect(File('ios/Runner.xcodeproj/project.pbxproj').readAsStringSync(),
        contains('PRODUCT_BUNDLE_IDENTIFIER = $ad;'));
  });

  test('imza anahtarı ve parola depoda değil', () {
    expect(gradle, contains('System.getenv("ANDROID_IMZA_PAROLASI")'));
    expect(gradle, isNot(contains('getByName("debug")')));
    final yok = Process.runSync('git', ['ls-files', '*.jks', '*.keystore',
        '*key.properties', '*.p12']);
    expect((yok.stdout as String).trim(), isEmpty);
  });
}
