import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';

/// Reçete listesinin arama metni ve üç süzgeci (docs/TASARIM.md 9.3).
/// Hepsi birlikte (VE) uygulanır. Kaydedilmez.
class ReceteSuzgeci {
  const ReceteSuzgeci({
    this.arama = '',
    this.bazMalzemeId,
    this.renkAilesi,
    this.yapilabilir = false,
  });

  /// Kullanıcının yazdığı metin (olduğu gibi).
  final String arama;
  final String? bazMalzemeId;
  final RenkAilesi? renkAilesi;
  final bool yapilabilir;

  bool get aramaVar => arama.trim().isNotEmpty;

  /// Üç çipten en az biri seçili mi?
  bool get filtreVar =>
      bazMalzemeId != null || renkAilesi != null || yapilabilir;

  bool get bosMu => !aramaVar && !filtreVar;

  ReceteSuzgeci copyWith({
    String? arama,
    String? Function()? bazMalzemeId,
    RenkAilesi? Function()? renkAilesi,
    bool? yapilabilir,
  }) =>
      ReceteSuzgeci(
        arama: arama ?? this.arama,
        bazMalzemeId: bazMalzemeId == null ? this.bazMalzemeId : bazMalzemeId(),
        renkAilesi: renkAilesi == null ? this.renkAilesi : renkAilesi(),
        yapilabilir: yapilabilir ?? this.yapilabilir,
      );
}

/// Türkçe harf büyüklüğüne duyarsız karşılaştırma için küçük harfe çevirir
/// (`İ` → `i`, `I` → `ı`). Başka harf dönüşümü yapılmaz.
String turkceKucukHarf(String metin) =>
    metin.replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase();

/// Aramada karşılaştırma anahtarı: Türkçe küçük harf, ardından `ı` → `i`
/// (B-402). Kullanıcı "kirmizi" yazsa da "Kırmızı" bulunur; ASCII büyük
/// harfle saklanan kodlar (`SIYAH-01`, B-201) "siyah" ile de eşleşir.
String aramaAnahtari(String metin) =>
    turkceKucukHarf(metin).replaceAll('ı', 'i');

/// [receteler] içinden [suzgec]'e uyanları, sırayı koruyarak döndürür.
/// Arama kod, renk adı ve müşteri içinde yapılır. Kod, aranan metnin
/// `kodNormallestir` hâliyle de karşılaştırılır ("şeker" → `SEKER`).
List<ReceteDetayi> receteleriSuz(
  List<ReceteDetayi> receteler,
  ReceteSuzgeci suzgec,
) {
  final arama = suzgec.arama.trim();
  final aranan = aramaAnahtari(arama);
  final arananKod = kodNormallestir(arama);
  bool aramayaUyar(Recete r) =>
      aranan.isEmpty ||
      r.kod.contains(arananKod) ||
      [r.kod, r.renkAdi, r.musteri ?? '']
          .any((alan) => aramaAnahtari(alan).contains(aranan));
  return [
    for (final d in receteler)
      if (aramayaUyar(d.recete) &&
          (suzgec.bazMalzemeId == null ||
              d.recete.bazMalzemeId == suzgec.bazMalzemeId) &&
          (suzgec.renkAilesi == null ||
              d.recete.renkAilesi == suzgec.renkAilesi) &&
          (!suzgec.yapilabilir || d.yapilabilir))
        d,
  ];
}

/// Etkin reçetelerde kullanılan baz malzemeler, koda göre (arşivli baz da,
/// kullanılıyorsa). Filtre alt sayfasının seçenekleri.
List<BazMalzeme> kullanilanBazlar(List<ReceteDetayi> receteler) {
  final bazlar = <String, BazMalzeme>{
    for (final d in receteler) d.bazMalzeme.id: d.bazMalzeme,
  };
  return bazlar.values.toList()..sort((a, b) => a.kod.compareTo(b.kod));
}

/// Etkin reçetelerde kullanılan renk aileleri, B8 sırasıyla.
List<RenkAilesi> kullanilanRenkAileleri(List<ReceteDetayi> receteler) {
  final aileler = {for (final d in receteler) d.recete.renkAilesi};
  return [
    for (final aile in RenkAilesi.values)
      if (aileler.contains(aile)) aile,
  ];
}
