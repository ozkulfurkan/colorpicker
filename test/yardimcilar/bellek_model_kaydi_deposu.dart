import 'dart:async';

import 'package:renk_recetesi/features/formulasyon/veri/model_kaydi.dart';

/// Bellekte çalışan sahte [ModelKaydiDeposu].
class BellekModelKaydiDeposu implements ModelKaydiDeposu {
  final Map<String, ModelKaydi> kayitlar = {};
  final _degisti = StreamController<void>.broadcast();

  @override
  Stream<ModelKaydi?> izle(String bazId) async* {
    yield kayitlar[bazId];
    yield* _degisti.stream.map((_) => kayitlar[bazId]);
  }

  @override
  Future<void> yaz(String bazId, ModelKaydi kayit) async {
    kayitlar[bazId] = kayit;
    _degisti.add(null);
  }
}
