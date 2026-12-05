import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/theme/uygulama_temasi.dart';

void main() {
  final tema = UygulamaTemasi.acik;

  test('Vurgu rengi #1F5FAD', () {
    expect(tema.colorScheme.primary, const Color(0xFF1F5FAD));
    expect(tema.colorScheme.onPrimary, const Color(0xFFFFFFFF));
    expect(tema.colorScheme.brightness, Brightness.light);
  });

  test('Sayfa zemini beyaz', () {
    expect(tema.colorScheme.surface, const Color(0xFFFFFFFF));
    expect(tema.scaffoldBackgroundColor, const Color(0xFFFFFFFF));
  });

  test('Gövde yazısı en az 16 px', () {
    expect(tema.textTheme.bodyLarge!.fontSize, greaterThanOrEqualTo(16));
    expect(tema.textTheme.bodyMedium!.fontSize, greaterThanOrEqualTo(16));
  });

  test('AppBar başlığı ortalanmaz ve gölgesizdir', () {
    expect(tema.appBarTheme.centerTitle, isFalse);
    expect(tema.appBarTheme.elevation, 0);
  });
}
