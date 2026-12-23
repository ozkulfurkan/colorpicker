import 'dart:typed_data';

import 'package:image/image.dart' as img;

import 'package:renk_recetesi/core/foto/fotograf_hazirlama.dart';
import 'package:renk_recetesi/core/foto/fotograf_pikselleri.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_secici.dart';

/// Platform kanalı kullanmayan sahte [FotografSecici].
class SahteFotografSecici implements FotografSecici {
  SahteFotografSecici({
    this.kaynakSecimiVar = true,
    this.kameraVar = true,
    this.dosya,
  });

  @override
  bool kaynakSecimiVar;

  @override
  bool kameraVar;

  /// Seçilecek dosya; `null` → iptal.
  XFile? dosya;

  /// Toplu seçimin sonucu; boş → iptal.
  List<XFile> dosyalar = [];
  bool? sonDosyalardan;

  @override
  Future<List<XFile>> cokluSec({required bool dosyalardan}) async {
    sonDosyalardan = dosyalardan;
    if (hataVer) throw StateError('test: seçici hatası');
    return dosyalar;
  }

  /// `true` ise kamera izni reddedilmiş gibi davranır.
  bool kameraIzniYok = false;

  /// `true` ise galeri (fotoğraflar) izni reddedilmiş gibi davranır.
  bool galeriIzniYok = false;

  /// `true` ise seçici beklenmeyen hata atar.
  bool hataVer = false;

  final List<FotografKaynagi> secimler = [];
  int ayarlarAcildi = 0;

  @override
  Future<XFile?> sec(FotografKaynagi kaynak) async {
    secimler.add(kaynak);
    if (hataVer) throw StateError('test: seçici hatası');
    if (kaynak == FotografKaynagi.kamera && kameraIzniYok) {
      throw const KameraIzniHatasi();
    }
    if (kaynak == FotografKaynagi.galeri && galeriIzniYok) {
      throw const GaleriIzniHatasi();
    }
    return dosya;
  }

  @override
  Future<void> ayarlariAc() async => ayarlarAcildi++;
}

/// Testler için senkron hazırlayıcı (isolate yok).
Future<(HazirFotograf, FotografPikselleri)> senkronHazirlayici(
  Uint8List girdi,
) async {
  final hazir = fotografiHazirla(girdi, simdi: DateTime.utc(2026, 12, 6, 12));
  return (hazir, FotografPikselleri.coz(hazir.bayt));
}

/// [genislik] × [yukseklik] PNG: [zemin] renginde, ortada kenarı kısa
/// kenarın yarısı olan [numune] renginde kare.
Uint8List ornekFotograf({
  int genislik = 480,
  int yukseklik = 400,
  List<int> zemin = const [235, 235, 235],
  List<int> numune = const [40, 60, 160],
}) {
  final g = img.Image(width: genislik, height: yukseklik);
  img.fill(g, color: img.ColorRgb8(zemin[0], zemin[1], zemin[2]));
  final kenar = (genislik < yukseklik ? genislik : yukseklik) ~/ 2;
  final x0 = (genislik - kenar) ~/ 2;
  final y0 = (yukseklik - kenar) ~/ 2;
  img.fillRect(
    g,
    x1: x0,
    y1: y0,
    x2: x0 + kenar - 1,
    y2: y0 + kenar - 1,
    color: img.ColorRgb8(numune[0], numune[1], numune[2]),
  );
  return Uint8List.fromList(img.encodePng(g));
}

/// Örnek fotoğrafı seçilmiş dosya olarak verir.
XFile ornekDosya([Uint8List? bayt]) =>
    XFile.fromData(bayt ?? ornekFotograf(), name: 'numune.png');
