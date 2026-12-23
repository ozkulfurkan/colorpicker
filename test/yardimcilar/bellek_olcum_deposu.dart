import 'dart:async';

import 'package:renk_recetesi/features/olcumler/veri/olcum.dart';
import 'package:renk_recetesi/features/olcumler/veri/olcum_deposu.dart';

import 'bellek_recete_deposu.dart';

/// Bellekte çalışan sahte [OlcumDeposu]; ölçümler [BellekReceteDeposu]'nda
/// durur (reçetenin geçerli ölçümü oradan okunur).
class BellekOlcumDeposu implements OlcumDeposu {
  BellekOlcumDeposu(
    this._receteler, {
    this.varsayilan = const OlcumVarsayilani(),
  });

  final BellekReceteDeposu _receteler;
  OlcumVarsayilani varsayilan;
  final _degisti = StreamController<void>.broadcast();

  /// `true` ise yazma işlemleri beklenmeyen hata atar.
  bool yazmaHatasi = false;

  void _yaz(void Function() islem) {
    if (yazmaHatasi) throw StateError('test: ölçüm yazma hatası');
    islem();
  }

  @override
  Stream<List<CihazOlcum>> izle(String receteId) =>
      _receteler.olcumleriIzle(receteId);

  @override
  Future<void> kaydet(
    String receteId,
    OlcumGirdisi girdi, {
    bool gecerli = false,
  }) async =>
      _yaz(() => _receteler.olcumYaz(receteId, girdi, gecerli: gecerli));

  @override
  Future<void> gecerliYap(String id) async =>
      _yaz(() => _receteler.olcumGecerliYap(id));

  @override
  Future<void> arsivle(String id) async =>
      _yaz(() => _receteler.olcumArsivle(id));

  @override
  Future<void> modeleKat(String id, {required bool dahil}) async =>
      _yaz(() => _receteler.olcumModeleKat(id, dahil));

  @override
  Stream<OlcumVarsayilani> varsayilaniIzle() async* {
    yield varsayilan;
    yield* _degisti.stream.map((_) => varsayilan);
  }

  @override
  Future<void> varsayilaniYaz(OlcumVarsayilani v) async => _yaz(() {
        varsayilan = v;
        _degisti.add(null);
      });
}
