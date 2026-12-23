import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Seçicilerin (kamera, galeri, dosya) okunup bitmiş geçici kopyasını siler.
///
/// Yalnız uygulamanın kendi geçici klasörlerindeki dosya silinir; başka
/// yerdeki bir yol kullanıcının asıl dosyası olabilir, ona dokunulmaz.
/// Silinemezse sessiz kalınır: Android'de sonraki açılış temizler.
Future<void> geciciKopyayiSil(String yol) async {
  if (yol.isEmpty) return;
  try {
    final dosya = File(yol);
    final gercek = await dosya.resolveSymbolicLinks();
    for (final kok in await _geciciKokler()) {
      if (gercek.startsWith('$kok${Platform.pathSeparator}')) {
        await dosya.delete();
        return;
      }
    }
  } on Exception {
    // Dosya yok ya da silinemiyor.
  }
}

/// Android: açılışta önbelleği boşaltır. Kamera açıkken kapatılan
/// uygulamanın fotoğrafı ve `share_plus`'ın paylaşım sonrası bıraktığı yedek
/// ya da reçete kopyası burada kalabilir.
Future<void> onbellegiBosalt() async {
  if (!Platform.isAndroid) return;
  try {
    await klasoruBosalt(await getTemporaryDirectory());
  } on Exception {
    // Açılışı engellemez.
  }
}

/// [klasor]'ün içindekileri siler, klasörün kendisi kalır.
Future<void> klasoruBosalt(Directory klasor) async {
  if (!await klasor.exists()) return;
  await for (final oge in klasor.list(followLinks: false)) {
    try {
      await oge.delete(recursive: true);
    } on FileSystemException {
      // Kullanımdaki dosya kalır.
    }
  }
}

Future<Set<String>> _geciciKokler() async {
  final klasorler = [Directory.systemTemp];
  if (Platform.isAndroid) klasorler.add(await getTemporaryDirectory());
  return {for (final k in klasorler) await k.resolveSymbolicLinks()};
}
