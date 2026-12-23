import 'dart:typed_data';

import 'package:renk_recetesi/features/denemeler/veri/hedef_deposu.dart';

import 'bellek_recete_deposu.dart';

/// Bellekte çalışan sahte [HedefDeposu]; hedefler [BellekReceteDeposu]'nda.
class BellekHedefDeposu implements HedefDeposu {
  BellekHedefDeposu(this._receteler);

  final BellekReceteDeposu _receteler;
  final Map<String, Uint8List> fotograflar = {};

  /// `true` ise yükleme hata atar.
  bool yuklemeHatasi = false;

  @override
  Future<void> fotografYukle(String hedefId, Uint8List jpeg) async {
    if (yuklemeHatasi) throw StateError('test: yükleme hatası');
    fotograflar[hedefId] = jpeg;
    _receteler.hedefFotografiVar(hedefId);
  }

  @override
  Future<Uint8List> fotografGetir(String hedefId) async =>
      fotograflar[hedefId]!;
}
