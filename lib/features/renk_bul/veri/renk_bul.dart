// Renk bul (K4; KARARLAR "K4 Renk bul kapsamı", B2, B12, B-503).
//
// Hedef L*a*b*'e en yakın reçeteleri bulur: arşivsiz reçetelerin ANA
// fotoğrafının Foto L*a*b* değeri ile ΔE2000 (kL = kC = kH = 1). Saf
// işlevler; veritabanına bağlı değildir. `cihaz_*` değerleri kullanılmaz:
// karşılaştırma yalnız fotoğraftan hesaplanan değerle yapılır.

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';
import 'package:renk_recetesi/features/receteler/veri/recete_hesaplari.dart';

/// Hedef rengin nasıl elde edildiği: fotoğraf zemine göre düzeltildiyse
/// [duzeltmeli], zemin adımı atlandıysa [duzeltmesiz]. Elle girilen
/// L\*a\*b\* hedefi **düzeltilmiş** sayılır (KARARLAR K4 tasarım
/// onayları). Reçetenin ana fotoğrafı ile uyuşmazsa satırda not çıkar.
enum HedefDuzeltmesi { duzeltmeli, duzeltmesiz }

/// Arama girdisi: hedef Foto L\*a\*b\* ve düzeltme yöntemi. Provider
/// ailesinin anahtarıdır (değer eşitliği).
final class RenkBulHedefi {
  const RenkBulHedefi({required this.lab, required this.duzeltme});

  final Lab lab;
  final HedefDuzeltmesi duzeltme;

  @override
  bool operator ==(Object other) =>
      other is RenkBulHedefi && other.lab == lab && other.duzeltme == duzeltme;

  @override
  int get hashCode => Object.hash(lab, duzeltme);
}

/// Bir sonuç satırı: reçete özeti, ana fotoğrafın Foto L\*a\*b\*'i ve ΔE.
final class RenkBulSonucu {
  const RenkBulSonucu({
    required this.receteId,
    required this.kod,
    required this.renkAdi,
    required this.bazAdi,
    required this.yapilabilir,
    required this.eksikPigmentSayisi,
    required this.anaFotografId,
    required this.fotoLab,
    required this.deltaE,
    required this.duzeltmeUyumsuz,
    this.pigmentYok = false,
  });

  final String receteId;
  final String kod;
  final String renkAdi;
  final String bazAdi;

  /// Bütün kalem pigmentleri stokta ve arşivsiz (B5).
  final bool yapilabilir;

  /// Stokta olmayan ya da arşivli kalem pigmenti sayısı.
  final int eksikPigmentSayisi;
  final String anaFotografId;

  /// Ana fotoğrafın Foto L\*a\*b\*'i (yaklaşık; cihaz ölçümü değil).
  final Lab fotoLab;

  /// ΔE2000 (hedef ↔ [fotoLab]).
  final double deltaE;

  /// Hedef düzeltmesiz, reçetenin fotoğrafı düzeltmeli (ya da tersi).
  final bool duzeltmeUyumsuz;

  /// Reçetenin hiç pigment kalemi yok ("Pigment yok", B5 / TASARIM 9.2).
  final bool pigmentYok;

  /// Satırın yapılabilirlik sözcüğü (TASARIM 11.4): "Şu an yapılabilir",
  /// "Pigment eksik" ya da "Pigment yok".
  String get yapilabilirlikSozcugu => pigmentYok
      ? Metinler.pigmentYok
      : yapilabilir
          ? Metinler.yapilabilirBaslik
          : Metinler.pigmentEksik;
}

/// Arama sonucu: en yakın en çok [RenkBulOzeti.enCok] reçete ve sayılar.
final class RenkBulOzeti {
  const RenkBulOzeti({
    required this.sonuclar,
    required this.karsilastirilan,
    required this.fotografsiz,
    required this.okunamayan,
  });

  /// Gösterilen sonuç sayısı üst sınırı (KARARLAR K4).
  static const int enCok = 10;

  /// Artan ΔE, eşitse kod, sonra kimlik sırasıyla; en çok [enCok].
  final List<RenkBulSonucu> sonuclar;

  /// ΔE hesaplanan reçete sayısı (sonuç sayısından büyük olabilir).
  final int karsilastirilan;

  /// Ana fotoğrafı olmadığı için dışarıda kalan arşivsiz reçeteler.
  final int fotografsiz;

  /// Ana fotoğrafının düzeltme bilgisi okunamadığı için dışarıda kalanlar
  /// (B-503).
  final int okunamayan;
}

/// [hedef]'e en yakın reçeteleri hesaplar.
///
/// [receteler] arşivsiz reçeteler olmalıdır; arşivli olan gelirse yine
/// atlanır (sayılmaz). [anaFotolar] reçete kimliği → ana fotoğraf özeti.
/// Ana fotoğrafı yoksa [RenkBulOzeti.fotografsiz], düzeltme bilgisi
/// okunamıyorsa [RenkBulOzeti.okunamayan] sayılır.
RenkBulOzeti enYakinReceteleriBul({
  required RenkBulHedefi hedef,
  required Iterable<ReceteDetayi> receteler,
  required Map<String, AnaFotoOzeti> anaFotolar,
}) {
  final hedefDuzeltmesiz = hedef.duzeltme == HedefDuzeltmesi.duzeltmesiz;
  final adaylar = <(double, ReceteDetayi, AnaFotoOzeti)>[];
  var fotografsiz = 0;
  var okunamayan = 0;
  for (final detay in receteler) {
    if (detay.recete.arsivlendi) continue;
    final foto = anaFotolar[detay.recete.id];
    if (foto == null) {
      fotografsiz++;
      continue;
    }
    if (foto.duzeltme is DuzeltmeOkunamadi) {
      okunamayan++;
      continue;
    }
    adaylar.add((deltaE2000(hedef.lab, foto.fotoLab), detay, foto));
  }
  adaylar.sort((x, y) {
    final d = x.$1.compareTo(y.$1);
    if (d != 0) return d;
    final k = x.$2.recete.kod.compareTo(y.$2.recete.kod);
    if (k != 0) return k;
    return x.$2.recete.id.compareTo(y.$2.recete.id);
  });
  return RenkBulOzeti(
    sonuclar: [
      for (final (deltaE, detay, foto) in adaylar.take(RenkBulOzeti.enCok))
        RenkBulSonucu(
          receteId: detay.recete.id,
          kod: detay.recete.kod,
          renkAdi: detay.recete.renkAdi,
          bazAdi: detay.bazMalzeme.ad,
          yapilabilir: detay.yapilabilir,
          eksikPigmentSayisi: eksikPigmentler(detay.kalemler).length,
          anaFotografId: foto.fotografId,
          fotoLab: foto.fotoLab,
          deltaE: deltaE,
          duzeltmeUyumsuz: (foto.duzeltme is Duzeltmesiz) != hedefDuzeltmesiz,
          pigmentYok: detay.kalemler.isEmpty,
        ),
    ],
    karsilastirilan: adaylar.length,
    fotografsiz: fotografsiz,
    okunamayan: okunamayan,
  );
}

/// Hedefsiz sayılar (Renk bul başlangıç ekranının bilgi satırı, TASARIM
/// 11.1): karşılaştırılabilir, fotoğrafsız ve düzeltmesi okunamayan
/// arşivsiz reçete sayıları; [enYakinReceteleriBul] ile aynı kurallar.
typedef RenkBulSayilari = ({
  int karsilastirilabilir,
  int fotografsiz,
  int okunamayan,
});

RenkBulSayilari renkBulSayilariHesapla({
  required Iterable<ReceteDetayi> receteler,
  required Map<String, AnaFotoOzeti> anaFotolar,
}) {
  var karsilastirilabilir = 0, fotografsiz = 0, okunamayan = 0;
  for (final detay in receteler) {
    if (detay.recete.arsivlendi) continue;
    final foto = anaFotolar[detay.recete.id];
    if (foto == null) {
      fotografsiz++;
    } else if (foto.duzeltme is DuzeltmeOkunamadi) {
      okunamayan++;
    } else {
      karsilastirilabilir++;
    }
  }
  return (
    karsilastirilabilir: karsilastirilabilir,
    fotografsiz: fotografsiz,
    okunamayan: okunamayan,
  );
}

/// Elle L\*a\*b\* girişinin bileşenleri ve B12 aralıkları.
enum LabBileseni {
  l('L*', Lab.lEnAz, Lab.lEnCok),
  a('a*', Lab.abEnAz, Lab.abEnCok),
  b('b*', Lab.abEnAz, Lab.abEnCok);

  const LabBileseni(this.ad, this.enAz, this.enCok);

  final String ad;
  final double enAz;
  final double enCok;
}

/// Bir alanın çözümü: [deger] geçerli sayı, [hata] alanın altındaki mesaj.
typedef LabAlaniSonucu = ({double? deger, String? hata});

/// Elle girişte izin verilen en çok ondalık basamak (TASARIM 11.2).
const int labOndalikEnCok = 2;

// İsteğe bağlı işaret (-, − ya da +), rakamlar, virgül ya da nokta ondalık.
// Binlik ayırıcı ve üslü yazım yok. 3. grup ondalık basamaklardır.
final RegExp _labDeseni = RegExp(r'^[-\u2212+]?(\d*)[.,]?(\d*)$');

/// Elle girilen L\*a\*b\* alanını çözer ve denetler (TASARIM 11.2, B12).
/// Virgül ve nokta ondalık ayırıcıdır ("42,5" = "42.5"); eksi için "-" ya
/// da "−" (U+2212), baştaki "+" yok sayılır; baştaki ve sondaki boşluk
/// kırpılır. Sıra: boş → `labDegerGirin`; sayı değil → `labSayiGecersiz`;
/// aralık dışı (sınırlar dahil geçerli) → `labLAralik` / `labAbAralik`;
/// 2'den çok ondalık → `labOndalik`.
LabAlaniSonucu labAlaniCoz(String metin, LabBileseni bilesen) {
  final kirpilmis = metin.trim();
  if (kirpilmis.isEmpty) {
    return (deger: null, hata: Metinler.labDegerGirin(bilesen.ad));
  }
  final eslesme = _labDeseni.firstMatch(kirpilmis);
  final rakamVar = eslesme != null &&
      (eslesme.group(1)!.isNotEmpty || eslesme.group(2)!.isNotEmpty);
  final sayi = rakamVar
      ? double.tryParse(kirpilmis
          .replaceAll('\u2212', '-')
          .replaceAll('+', '')
          .replaceAll(',', '.'))
      : null;
  if (sayi == null) return (deger: null, hata: Metinler.labSayiGecersiz);
  if (!sayi.isFinite || sayi < bilesen.enAz || sayi > bilesen.enCok) {
    return (
      deger: null,
      hata: bilesen == LabBileseni.l
          ? Metinler.labLAralik
          : Metinler.labAbAralik(bilesen.ad),
    );
  }
  if (eslesme!.group(2)!.length > labOndalikEnCok) {
    return (deger: null, hata: Metinler.labOndalik);
  }
  // "-0" → 0.
  return (deger: sayi == 0 ? 0.0 : sayi, hata: null);
}

/// Üç alanın birlikte çözümü: hepsi geçerliyse [lab], değilse alan
/// hataları.
typedef LabGirisiSonucu = ({
  Lab? lab,
  String? lHata,
  String? aHata,
  String? bHata,
});

/// Elle L\*a\*b\* girişini çözer (bkz. [labAlaniCoz]).
LabGirisiSonucu labGirisiCoz(String l, String a, String b) {
  final cl = labAlaniCoz(l, LabBileseni.l);
  final ca = labAlaniCoz(a, LabBileseni.a);
  final cb = labAlaniCoz(b, LabBileseni.b);
  final (vl, va, vb) = (cl.deger, ca.deger, cb.deger);
  return (
    lab: vl != null && va != null && vb != null ? Lab(vl, va, vb) : null,
    lHata: cl.hata,
    aHata: ca.hata,
    bHata: cb.hata,
  );
}

/// ΔE2000 yakınlık bandı (TASARIM 11). Bant, ekranda gösterilen bir
/// ondalıklı değerden seçilir: 0,0–0,9 [cokYakin], 1,0–1,9 [yakin],
/// 2,0–4,9 [farkEdilir], ≥ 5,0 [uzak].
enum YakinlikBandi { cokYakin, yakin, farkEdilir, uzak }

/// ΔE'yi bir ondalığa yuvarlar (yarım yukarı; gösterimle aynı) ve bandı
/// seçer. Böylece "1,0" gösterilen değer hiçbir zaman "Çok yakın" olmaz.
/// NaN ya da negatif değer [uzak] sayılır (normalde oluşmaz).
YakinlikBandi yakinlikBandi(double deltaE) {
  if (deltaE.isNaN || deltaE < 0) return YakinlikBandi.uzak;
  if (deltaE.isInfinite) return YakinlikBandi.uzak;
  final onda = (deltaE * 10).round();
  if (onda <= 9) return YakinlikBandi.cokYakin;
  if (onda <= 19) return YakinlikBandi.yakin;
  if (onda <= 49) return YakinlikBandi.farkEdilir;
  return YakinlikBandi.uzak;
}

/// Bandın ekrandaki sözcüğü.
String yakinlikSozcugu(YakinlikBandi bant) => switch (bant) {
      YakinlikBandi.cokYakin => Metinler.yakinlikCokYakin,
      YakinlikBandi.yakin => Metinler.yakinlikYakin,
      YakinlikBandi.farkEdilir => Metinler.yakinlikFarkEdilir,
      YakinlikBandi.uzak => Metinler.yakinlikUzak,
    };

/// [lab] ekranda (sRGB, D65) tam gösterilemiyor mu? Gösterim kanal başına
/// 0–255'e yuvarlanıp kırpılır; kırpma gerekiyorsa `true` (TASARIM 11.2,
/// "Bu renk ekranda tam gösterilemiyor.").
bool ekranDisinda(Lab lab) {
  final s = lab.srgb;
  bool disinda(double c) => !c.isFinite || c * 255 < -0.5 || c * 255 > 255.5;
  return disinda(s.r) || disinda(s.g) || disinda(s.b);
}

/// Hedefin kaynağı (TASARIM 11.4: kaynak satırı).
enum HedefKaynagi { fotograf, elle }

/// Bellekteki son arama (TASARIM 11.5): hedef değer, kaynak ve fotoğrafta
/// zemin türü. Diske, veritabanına ya da adrese yazılmaz.
final class RenkBulAramasi {
  const RenkBulAramasi.elle(this.lab)
      : kaynak = HedefKaynagi.elle,
        zemin = null;

  /// Fotoğraftan; [zemin] `null` ise "Referans yok" (düzeltmesiz).
  const RenkBulAramasi.fotograf(this.lab, {required this.zemin})
      : kaynak = HedefKaynagi.fotograf;

  /// Hedef L\*a\*b\* (fotoğraftansa düzeltilmiş Foto L\*a\*b\*; elle
  /// girilense girilen tam değer).
  final Lab lab;
  final HedefKaynagi kaynak;
  final ZeminTuru? zemin;

  /// Düzeltme farkı için: elle girilen hedef düzeltilmiş sayılır (KARARLAR
  /// K4 tasarım onayları).
  RenkBulHedefi get hedef => RenkBulHedefi(
        lab: lab,
        duzeltme: kaynak == HedefKaynagi.fotograf && zemin == null
            ? HedefDuzeltmesi.duzeltmesiz
            : HedefDuzeltmesi.duzeltmeli,
      );
}
