import 'package:renk_recetesi/core/foto/fotograf_hazirlama.dart';
import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/core/veri/kimlik.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';

final RegExp _uzanti = RegExp(r'\.[A-Za-z0-9]{2,5}$');
final RegExp _kopyaEki = RegExp(r'\s*\(\d{1,3}\)$');

/// Dosya adıyla aynı kodlu reçete: "MAVI-01.jpg", "mavi-01 (2).jpg" →
/// MAVI-01. Yalnız tam eşleşme sayılır: "MAVI-012" MAVI-01'e bağlanmaz,
/// kalanları kullanıcı listeden seçer.
ReceteDetayi? dosyaAdiylaEslesen(
  String dosyaAdi,
  Map<String, ReceteDetayi> kodaGore,
) {
  final ad = dosyaAdi.split(RegExp(r'[/\\]')).last.replaceFirst(_uzanti, '');
  return kodaGore[kodNormallestir(ad)] ??
      kodaGore[kodNormallestir(ad.replaceFirst(_kopyaEki, ''))];
}

/// Hazırlanmış fotoğrafın ortasından ölçülen renk (düzeltmesiz).
typedef TopluOlcum = ({
  NumuneBolgesi bolge,
  Srgb hamOrtalama,
  Lab fotoLab,
  BolgeUyarisi? uyari,
});

/// Toplu fotoğraf listesinin bir satırı.
class TopluFotografSatiri {
  TopluFotografSatiri(this.ad, {this.hazir, this.olcum, this.hata, this.recete})
      : id = yeniKimlik();

  /// Fotoğrafın kimliği: yeniden denemede aynı kalır, çift kayıt oluşmaz.
  final String id;

  /// Seçilen dosyanın adı.
  final String ad;

  /// `null`: dosya açılamadı ([hata] nedenini söyler) ya da yüklendi
  /// (bellek boşaltıldı).
  HazirFotograf? hazir;
  final TopluOlcum? olcum;

  ReceteDetayi? recete;

  /// Hazırlama ya da yükleme hatası.
  String? hata;
  bool yuklendi = false;

  bool get acilamadi => hazir == null && !yuklendi;
  bool get receteBekliyor => hazir != null && recete == null;
  bool get yuklenebilir => hazir != null && recete != null && !yuklendi;

  FotografGirdisi get girdi => FotografGirdisi(
        receteId: recete!.recete.id,
        dosya: hazir!,
        bolge: olcum!.bolge,
        duzeltme: const Duzeltmesiz(),
        hamOrtalama: olcum!.hamOrtalama,
        fotoLab: olcum!.fotoLab,
      );
}
