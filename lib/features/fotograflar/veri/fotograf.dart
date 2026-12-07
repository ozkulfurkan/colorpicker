import 'dart:convert';

import 'package:renk_recetesi/core/foto/fotograf_hazirlama.dart';
import 'package:renk_recetesi/core/foto/jpeg_boyutu.dart';
import 'package:renk_recetesi/core/foto/numune_bolgesi.dart';
import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/core/veri/zaman.dart';

export 'package:renk_recetesi/core/foto/numune_bolgesi.dart' show NumuneBolgesi;

/// Referans kartındaki bir nokta: konum (0–1) ve örnek dairesinin
/// düzeltilmemiş ortalama rengi (sRGB, 0–1).
final class ReferansNoktasi {
  const ReferansNoktasi({required this.x, required this.y, required this.rgb});

  final double x;
  final double y;
  final Srgb rgb;

  bool get gecerliMi =>
      oranMi(x) && oranMi(y) && oranMi(rgb.r) && oranMi(rgb.g) && oranMi(rgb.b);

  Map<String, Object> toJson() => {
        'x': x,
        'y': y,
        'rgb': [rgb.r, rgb.g, rgb.b],
      };

  static ReferansNoktasi _jsondan(Object? json) {
    if (json is! Map<String, Object?>) throw const FormatException('nokta');
    final rgb = json['rgb'];
    if (rgb is! List<Object?> || rgb.length != 3) {
      throw const FormatException('rgb');
    }
    double sayi(Object? v) =>
        v is num ? v.toDouble() : throw const FormatException('sayı');
    final nokta = ReferansNoktasi(
      x: sayi(json['x']),
      y: sayi(json['y']),
      rgb: Srgb(sayi(rgb[0]), sayi(rgb[1]), sayi(rgb[2])),
    );
    if (!nokta.gecerliMi) throw const FormatException('aralık');
    return nokta;
  }

  @override
  bool operator ==(Object other) =>
      other is ReferansNoktasi &&
      other.x == x &&
      other.y == y &&
      other.rgb == rgb;

  @override
  int get hashCode => Object.hash(x, y, rgb);
}

/// `fotograf.duzeltme_bilgisi` (B13; KARARLAR zemin tek referans): sürüm 1
/// JSON, `yontem` şunlardan biri:
///
/// - [Duzeltmesiz]: `{"v":1,"yontem":"yok"}` (referans atlandı).
/// - [ZeminDuzeltmesi]: `{"v":1,"yontem":"beyaz_zemin"|"gri_zemin",
///   "zemin":{x,y,rgb}}`: dokunulan zemin noktası (arayüzdeki yol).
/// - [ReferansliDuzeltme]: `{"v":1,"yontem":"referans","beyaz":{x,y,rgb},
///   "gri":{x,y,rgb}}`: iki kareli kart (modülde kalır, arayüzde yok).
///
/// `rgb` düzeltilmemiş örnek ortalamasıdır (sRGB, 0–1); hedefler değişirse
/// Foto L\*a\*b\* yeniden hesaplanabilir.
sealed class DuzeltmeBilgisi {
  const DuzeltmeBilgisi();

  static const int surum = 1;

  /// Kayıtlı JSON metnini çözer; biçim ya da aralık bozuksa
  /// [FormatException].
  static DuzeltmeBilgisi coz(String metin) {
    final json = jsonDecode(metin);
    if (json is! Map<String, Object?>) throw const FormatException('nesne');
    if (json['v'] != surum) throw const FormatException('sürüm');
    void alanlar(int n) {
      if (json.length != n) throw const FormatException('alan sayısı');
    }

    final yontem = json['yontem'];
    switch (yontem) {
      case Duzeltmesiz.yontemAdi:
        alanlar(2);
        return const Duzeltmesiz();
      case ReferansliDuzeltme.yontemAdi:
        alanlar(4);
        return ReferansliDuzeltme(
          beyaz: ReferansNoktasi._jsondan(json['beyaz']),
          gri: ReferansNoktasi._jsondan(json['gri']),
        );
      default:
        for (final tur in ZeminTuru.values) {
          if (yontem == ZeminDuzeltmesi.yontemAdiOf(tur)) {
            alanlar(3);
            return ZeminDuzeltmesi(
              tur: tur,
              zemin: ReferansNoktasi._jsondan(json['zemin']),
            );
          }
        }
        throw const FormatException('yöntem');
    }
  }

  /// [coz] gibi, ama bozuk ya da bilinmeyen (ör. ileri sürüm) metinde
  /// hata atmak yerine [DuzeltmeOkunamadi] döner; tek bozuk satır bütün
  /// fotoğraf listesini düşürmesin (B-503).
  static DuzeltmeBilgisi cozVeyaOkunamadi(String metin) {
    try {
      return coz(metin);
    } on Object {
      return DuzeltmeOkunamadi(metin);
    }
  }

  bool get gecerliMi;

  Map<String, Object> toJson();

  /// Saklanacak metin.
  String kodla() => jsonEncode(toJson());
}

final class Duzeltmesiz extends DuzeltmeBilgisi {
  const Duzeltmesiz();

  static const String yontemAdi = 'yok';

  @override
  bool get gecerliMi => true;

  @override
  Map<String, Object> toJson() =>
      {'v': DuzeltmeBilgisi.surum, 'yontem': yontemAdi};

  @override
  bool operator ==(Object other) => other is Duzeltmesiz;

  @override
  int get hashCode => yontemAdi.hashCode;
}

/// Kayıtlı düzeltme bilgisi çözülemedi (bozuk JSON, bilinmeyen sürüm ya da
/// yöntem). Yalnız okuma yolunda oluşur; kaydedilemez ([gecerliMi] false).
/// Kayıtlı Foto L\*a\*b\* yine gösterilir, etiket "okunamadı" olur.
final class DuzeltmeOkunamadi extends DuzeltmeBilgisi {
  const DuzeltmeOkunamadi(this.ham);

  /// Veritabanındaki metin, olduğu gibi.
  final String ham;

  @override
  bool get gecerliMi => false;

  @override
  Map<String, Object> toJson() =>
      throw StateError('Okunamayan düzeltme bilgisi yeniden yazılamaz.');

  @override
  String kodla() => ham;

  @override
  bool operator ==(Object other) =>
      other is DuzeltmeOkunamadi && other.ham == ham;

  @override
  int get hashCode => ham.hashCode;
}

/// Tek referans: zemin türü ve dokunulan zemin noktası.
final class ZeminDuzeltmesi extends DuzeltmeBilgisi {
  const ZeminDuzeltmesi({required this.tur, required this.zemin});

  /// `beyaz_zemin` / `gri_zemin`.
  static String yontemAdiOf(ZeminTuru tur) => switch (tur) {
        ZeminTuru.beyaz => 'beyaz_zemin',
        ZeminTuru.gri => 'gri_zemin',
      };

  final ZeminTuru tur;
  final ReferansNoktasi zemin;

  @override
  bool get gecerliMi => zemin.gecerliMi;

  @override
  Map<String, Object> toJson() => {
        'v': DuzeltmeBilgisi.surum,
        'yontem': yontemAdiOf(tur),
        'zemin': zemin.toJson(),
      };

  @override
  bool operator ==(Object other) =>
      other is ZeminDuzeltmesi && other.tur == tur && other.zemin == zemin;

  @override
  int get hashCode => Object.hash(tur, zemin);
}

/// İki kareli referans kartı (beyaz + gri).
final class ReferansliDuzeltme extends DuzeltmeBilgisi {
  const ReferansliDuzeltme({required this.beyaz, required this.gri});

  static const String yontemAdi = 'referans';

  final ReferansNoktasi beyaz;
  final ReferansNoktasi gri;

  @override
  bool get gecerliMi => beyaz.gecerliMi && gri.gecerliMi;

  @override
  Map<String, Object> toJson() => {
        'v': DuzeltmeBilgisi.surum,
        'yontem': yontemAdi,
        'beyaz': beyaz.toJson(),
        'gri': gri.toJson(),
      };

  @override
  bool operator ==(Object other) =>
      other is ReferansliDuzeltme && other.beyaz == beyaz && other.gri == gri;

  @override
  int get hashCode => Object.hash(beyaz, gri);
}

/// Reçetenin bir fotoğrafı (baytlar yok; `FotografDeposu.baytGetir`).
///
/// [fotoLab] fotoğraftan hesaplanan (düzeltilmiş) değerdir; cihaz ölçümü
/// (`recete.cihaz_*`) ile karıştırılmaz (B2).
final class Fotograf {
  const Fotograf({
    required this.id,
    required this.receteId,
    required this.cekimTarihi,
    required this.bolge,
    required this.duzeltme,
    required this.hamOrtalama,
    required this.fotoLab,
    required this.ana,
    required this.arsivlendi,
    required this.olusturmaZamani,
    required this.guncellemeZamani,
  });

  final String id;
  final String receteId;

  /// UTC.
  final DateTime cekimTarihi;
  final NumuneBolgesi bolge;
  final DuzeltmeBilgisi duzeltme;

  /// Bölgenin düzeltilmemiş ortalama rengi.
  final Srgb hamOrtalama;

  /// Foto L\*a\*b\* (yaklaşık, düzeltilmiş).
  final Lab fotoLab;

  /// Reçetenin ana fotoğrafı mı (`recete.ana_fotograf_id`)?
  final bool ana;
  final bool arsivlendi;
  final DateTime olusturmaZamani;
  final DateTime guncellemeZamani;

  bool get duzeltmesiz => duzeltme is Duzeltmesiz;
}

/// Bir reçetenin ana fotoğrafının karşılaştırma için gereken alanları
/// (K4 Renk bul): Foto L\*a\*b\* ve düzeltme bilgisi. Baytlar ve bölge yok.
/// Bozuk düzeltme bilgisi [DuzeltmeOkunamadi] olarak gelir (B-503).
final class AnaFotoOzeti {
  const AnaFotoOzeti({
    required this.fotografId,
    required this.fotoLab,
    required this.duzeltme,
  });

  final String fotografId;

  /// Foto L\*a\*b\* (yaklaşık); cihaz ölçümü değildir (B2).
  final Lab fotoLab;
  final DuzeltmeBilgisi duzeltme;

  @override
  bool operator ==(Object other) =>
      other is AnaFotoOzeti &&
      other.fotografId == fotografId &&
      other.fotoLab == fotoLab &&
      other.duzeltme == duzeltme;

  @override
  int get hashCode => Object.hash(fotografId, fotoLab, duzeltme);

  @override
  String toString() => 'AnaFotoOzeti($fotografId, $fotoLab, $duzeltme)';
}

/// Yeni fotoğraf girdisi (fotoğraf ekleme sihirbazının sonucu).
final class FotografGirdisi {
  const FotografGirdisi({
    required this.receteId,
    required this.dosya,
    required this.bolge,
    required this.duzeltme,
    required this.hamOrtalama,
    required this.fotoLab,
    this.anaYap = false,
  });

  final String receteId;

  /// Hazırlanmış JPEG (EXIF'siz) ve çekim tarihi.
  final HazirFotograf dosya;
  final NumuneBolgesi bolge;
  final DuzeltmeBilgisi duzeltme;
  final Srgb hamOrtalama;
  final Lab fotoLab;

  /// Reçetenin ana fotoğrafı yapılsın mı? Reçetenin ilk fotoğrafı her
  /// zaman ana olur.
  final bool anaYap;
}

bool _labGecerliMi(Lab lab) =>
    lab.l.isFinite &&
    lab.a.isFinite &&
    lab.b.isFinite &&
    lab.l >= 0 &&
    lab.l <= 100 &&
    lab.a >= -128 &&
    lab.a <= 127 &&
    lab.b >= -128 &&
    lab.b <= 127;

/// Girdiyi denetler (depo katmanında asıl denetim; Drift ve bellek deposu
/// aynı işlevi kullanır). Geçersizse [GecersizVeriHatasi]. Çekim tarihi
/// [simdi]'den bir günden fazla ileri olamaz.
///
/// Döndürülen çekim tarihi UTC ve milisaniyeye kırpılmıştır.
DateTime fotografGirdisiniDenetle(FotografGirdisi g,
    {required DateTime simdi}) {
  final d = g.dosya;
  final cekim = milisaniyeyeKirp(d.cekimTarihi);
  final gecerli = g.bolge.gecerliMi &&
      g.duzeltme.gecerliMi &&
      oranMi(g.hamOrtalama.r) &&
      oranMi(g.hamOrtalama.g) &&
      oranMi(g.hamOrtalama.b) &&
      _labGecerliMi(g.fotoLab) &&
      d.bayt.isNotEmpty &&
      d.bayt.length <= FotografSinirlari.kayitBaytEnCok &&
      d.mime == FotografSinirlari.mime &&
      d.genislik > 0 &&
      d.yukseklik > 0 &&
      d.genislik <= FotografSinirlari.uzunKenarEnCok &&
      d.yukseklik <= FotografSinirlari.uzunKenarEnCok &&
      // Meta verisiz, tek kareli, boyutu bildirilenle aynı JPEG (G-402).
      jpegTemizMi(d.bayt, genislik: d.genislik, yukseklik: d.yukseklik) &&
      cekim.year >= FotografSinirlari.cekimTarihiIlkYil &&
      !cekim.isAfter(simdi.toUtc().add(const Duration(days: 1)));
  if (!gecerli) throw GecersizVeriHatasi(Metinler.fotografVerisiGecersiz);
  return cekim;
}

/// Gösterim sırası (TASARIM 10.1): ana fotoğraf ilk, sonra çekim tarihi
/// yeniden eskiye, eşitse eklenme yeniden eskiye, sonra kimlik.
int fotografSirasi(Fotograf a, Fotograf b) {
  if (a.ana != b.ana) return a.ana ? -1 : 1;
  final c = b.cekimTarihi.compareTo(a.cekimTarihi);
  if (c != 0) return c;
  final o = b.olusturmaZamani.compareTo(a.olusturmaZamani);
  if (o != 0) return o;
  return a.id.compareTo(b.id);
}
