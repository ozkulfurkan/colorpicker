// K4½ – Deneysel reçete önerisi motoru (KARARLAR "K4½ – Deneysel reçete
// önerisi (yöntem)"). Saf işlevler; veritabanına ve Flutter'a bağlı
// değildir.
//
// Yöntem:
// 1. Adaylar: seçilen baz malzemede, arşivsiz, en az bir kalemi olan, ana
//    fotoğrafı **düzeltilmiş** (zemin ya da referans; `Duzeltmesiz` ve
//    okunamayan hariç) reçeteler (KARARLAR "K4½ güven ve kaynak kuralları").
//    Yalnız Foto L*a*b* kullanılır; `cihaz_*` değerleri karışmaz (B2).
// 2. Hedefe ΔE2000 ile en yakın k aday (varsayılan 4, 2…8); eşitlikte kod,
//    sonra kimlik (Renk bul ile aynı sıra).
// 3. Karışım uzayı **CIE XYZ** (doğrusal ışık; doğrusal RGB ile aynı afin
//    karışım, yalnız 3×3 dönüşüm farkı). Uzaklık ölçüsü: hedef noktasında
//    L*a*b*'e doğrusallaştırılmış XYZ farkı (J·ΔXYZ, J = ∂Lab/∂XYZ). Böylece
//    karışım doğrusal uzayda yapılır ama hata ΔE birimine yakın tartılır;
//    koyu renklerde (siyah TPR) ham XYZ uzaklığının körlüğü olmaz. Doğrudan
//    L*a*b*'de karıştırmak fiziksel değildir, ΔE2000'i en küçültmek ise
//    dışbükey değildir (yerel minimum, belirlenimsizlik riski).
// 4. w ≥ 0, Σw = 1 ağırlıkları [simpleksteEnKucukKareler] ile kesin çözülür.
// 5. Tahmini renk = Σ w·XYZ → L*a*b*; tahmini ΔE2000 hedefe göre.
// 6. Önerilen phr = Σ w·phr (reçetede olmayan pigment 0); 3 ondalığa
//    yuvarlanır (K2 sınırı), yuvarlanınca 0 olan atılır (TASARIM 12.3);
//    sıra: phr azalan, kod, id.
// 7. Güven (KARARLAR "K4½ güven ve kaynak kuralları"): dış değer → Düşük;
//    değilse tahmini ΔE ≤ 2 ve en yakın kaynağın ΔE'si ≤ 5 → İyi; tahmini
//    ΔE < 5 → Orta; diğer → Düşük. Hedef düzeltmesizse en çok Orta.
//    Eşikler ekranda gösterilen 1 ondalıklı değere uygulanır
//    ([gosterilenDeltaE]; backend-2): ekranda "5,0" görünüp "Orta" yazmaz.
//
// Bu bir başlangıç tahminidir (toplamalı karışım varsayımı); kalibrasyon
// verisi (Faz 1) gelince Kubelka-Munk motoru yerini alır.

import 'dart:math' as math;

import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf.dart';
import 'package:renk_recetesi/features/oneri/veri/karisim_cozucu.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';
import 'package:renk_recetesi/features/renk_bul/veri/renk_bul.dart';

/// Motor ayarları ve eşikleri.
abstract final class OneriAyarlari {
  /// Varsayılan komşu sayısı (KARARLAR K4½).
  static const int varsayilanKomsu = 4;
  static const int komsuEnAz = 2;
  static const int komsuEnCok = 8;

  /// Önerinin anlamlı olması için gereken en az aday.
  static const int adayEnAz = 2;

  /// phr ondalık basamağı (K2: en çok 3 ondalık).
  static const int phrOndalik = 3;

  /// Uyum hatası (doğrusallaştırılmış ΔE birimi) bundan büyükse hedef
  /// komşuların kapsadığı alanın dışındadır: dış değer, güven düşük.
  static const double disDegerEsigi = 1.0;

  /// İyi: tahmini ΔE2000 ≤ bu **ve** en yakın kaynağın ΔE2000'i ≤
  /// [iyiKaynakEsigi].
  static const double iyiEsigi = 2.0;
  static const double iyiKaynakEsigi = 5.0;

  /// Orta: tahmini ΔE2000 < bu.
  static const double ortaEsigi = 5.0;
}

/// Güven göstergesi.
enum OneriGuveni { iyi, orta, dusuk }

/// Uyarı türleri.
enum OneriUyariTuru {
  /// Önerideki pigment arşivde (yeni reçeteye eklenemez, B5).
  arsivliPigment,

  /// Önerideki pigment stokta yok.
  stoktaYokPigment,

  /// Hedef düzeltmesiz; kaynak reçetelerin fotoğrafları düzeltilmiş
  /// (güven en çok Orta).
  duzeltmeUyumsuz,
}

final class OneriUyarisi {
  const OneriUyarisi(this.tur, [this.pigment]);

  final OneriUyariTuru tur;

  /// Pigment uyarılarında ilgili pigment.
  final Pigment? pigment;
}

/// Bir kaynak (komşu) reçete ve karışımdaki ağırlığı.
final class OneriKaynagi {
  const OneriKaynagi({
    required this.detay,
    required this.fotoLab,
    required this.deltaE,
    required this.agirlik,
  });

  final ReceteDetayi detay;

  /// Ana fotoğrafın Foto L\*a\*b\*'i.
  final Lab fotoLab;

  /// Hedefe ΔE2000.
  final double deltaE;

  /// 0–1; kaynakların toplamı 1.
  final double agirlik;
}

/// Önerilen bir kalem.
final class OneriKalemi {
  const OneriKalemi({
    required this.pigment,
    required this.oranPhr,
    required this.hamPhr,
  });

  final Pigment pigment;

  /// 3 ondalığa yuvarlanmış phr (gösterilen ve forma aktarılan).
  final double oranPhr;

  /// Yuvarlanmamış Σ w·phr (toplam satırı için, TASARIM 12.3).
  final double hamPhr;
}

/// Motorun sonucu.
sealed class OneriSonucu {
  const OneriSonucu();
}

/// Öneri yapılamadı: seçilen bazda yeterli aday yok.
final class OneriYetersizVeri extends OneriSonucu {
  const OneriYetersizVeri(this.adaySayisi);

  /// Uygun aday reçete sayısı (< [OneriAyarlari.adayEnAz]).
  final int adaySayisi;
}

/// Deneysel reçete önerisi.
final class ReceteOnerisi extends OneriSonucu {
  const ReceteOnerisi({
    required this.hedef,
    required this.bazMalzemeId,
    required this.adaySayisi,
    required this.kaynaklar,
    required this.kalemler,
    required this.tahminiLab,
    required this.tahminiDeltaE,
    required this.uyumHatasi,
    required this.disDeger,
    required this.guven,
    required this.hedefDuzeltmesiz,
    required this.uyarilar,
  });

  final RenkBulHedefi hedef;
  final String bazMalzemeId;

  /// Uygun aday reçete sayısı (komşular bunlardan seçildi).
  final int adaySayisi;

  /// Kullanılan k komşu; ağırlık azalan, kod, kimlik sırasıyla. Ağırlığı
  /// 0 olanlar da listededir (ekranda gösterilmez; bkz. [agirlikliKaynaklar]).
  final List<OneriKaynagi> kaynaklar;

  /// Önerilen kalemler, arşivli pigmentler dahil (phr azalan, kod, kimlik).
  final List<OneriKalemi> kalemler;

  /// Karışımın tahmini Foto L\*a\*b\*'i.
  final Lab tahminiLab;

  /// Hedef ↔ [tahminiLab] ΔE2000.
  final double tahminiDeltaE;

  /// En iyi karışımın hedefe doğrusallaştırılmış uzaklığı (≈ ΔE*ab).
  /// Sıfıra yakınsa hedef komşuların kapsadığı alanın içindedir.
  final double uyumHatasi;

  /// Hedef komşuların kapsadığı alanın dışında.
  final bool disDeger;
  final OneriGuveni guven;

  /// Hedef düzeltmesiz (güven en çok Orta; ekranda not satırı).
  final bool hedefDuzeltmesiz;
  final List<OneriUyarisi> uyarilar;

  /// Ağırlığı 0'dan büyük kaynaklar (ekranda ve notlarda gösterilenler).
  List<OneriKaynagi> get agirlikliKaynaklar => [
        for (final k in kaynaklar)
          if (k.agirlik > 0) k
      ];

  /// [agirlikliKaynaklar]'ın tam sayı yüzdeleri (aynı sırayla), toplamı
  /// 100 ([yuzdeleriDagit]). Ekran ve notlar bunu kullanır; 0 çıkan satır
  /// "< %1" yazılır (ağırlığı 0'dan büyüktür).
  List<int> get kaynakYuzdeleri =>
      yuzdeleriDagit([for (final k in agirlikliKaynaklar) k.agirlik]);

  /// Arşivli olduğu için forma aktarılmayan kalemler (notlara yazılır).
  List<OneriKalemi> get arsivliCikarilan => [
        for (final k in kalemler)
          if (k.pigment.arsivlendi) k
      ];

  /// Toplam pigment: listelenen kalemlerin (arşivliler dahil) yuvarlanmamış
  /// toplamı, 3 ondalığa yuvarlanmış (TASARIM 12.3).
  double get toplamPhr =>
      _yuvarla(kalemler.fold<double>(0, (t, k) => t + k.hamPhr));
}

/// [hedef] için [bazMalzemeId] bazında deneysel reçete önerir.
///
/// [receteler] bütün reçeteler olabilir; baz, arşiv ve fotoğraf süzgeci
/// burada uygulanır. [anaFotolar] reçete kimliği → ana fotoğraf özeti.
/// [k] 2…8 arasına kırpılır.
///
/// Hedef L\*a\*b\* sonlu değilse [ArgumentError] (backend-4).
OneriSonucu receteOner({
  required RenkBulHedefi hedef,
  required String bazMalzemeId,
  required Iterable<ReceteDetayi> receteler,
  required Map<String, AnaFotoOzeti> anaFotolar,
  int k = OneriAyarlari.varsayilanKomsu,
}) {
  final h = hedef.lab;
  if (!h.l.isFinite || !h.a.isFinite || !h.b.isFinite) {
    throw ArgumentError.value(h, 'hedef', 'sonlu olmalı');
  }
  final adaylar = <(double, ReceteDetayi, Lab)>[];
  for (final detay in receteler) {
    if (detay.recete.bazMalzemeId != bazMalzemeId) continue;
    final lab = _uygunLab(detay, anaFotolar);
    if (lab == null) continue;
    adaylar.add((deltaE2000(hedef.lab, lab), detay, lab));
  }
  if (adaylar.length < OneriAyarlari.adayEnAz) {
    return OneriYetersizVeri(adaylar.length);
  }
  adaylar.sort((x, y) {
    final d = x.$1.compareTo(y.$1);
    if (d != 0) return d;
    final c = x.$2.recete.kod.compareTo(y.$2.recete.kod);
    if (c != 0) return c;
    return x.$2.recete.id.compareTo(y.$2.recete.id);
  });
  final komsuSayisi =
      k.clamp(OneriAyarlari.komsuEnAz, OneriAyarlari.komsuEnCok);
  final komsular = adaylar.take(komsuSayisi).toList();

  final cozum = komsuKarisimi(hedef.lab, [for (final (_, _, lab) in komsular) lab]);
  final komsuXyz = [for (final (_, _, lab) in komsular) lab.xyz];
  final w = cozum.agirliklar;

  var tx = 0.0, ty = 0.0, tz = 0.0;
  for (var i = 0; i < komsular.length; i++) {
    tx += w[i] * komsuXyz[i].x;
    ty += w[i] * komsuXyz[i].y;
    tz += w[i] * komsuXyz[i].z;
  }
  final tahminiLab = Xyz(tx, ty, tz).lab;
  final tahminiDeltaE = deltaE2000(hedef.lab, tahminiLab);

  final kaynaklar = [
    for (var i = 0; i < komsular.length; i++)
      OneriKaynagi(
        detay: komsular[i].$2,
        fotoLab: komsular[i].$3,
        deltaE: komsular[i].$1,
        agirlik: w[i],
      ),
  ]..sort((x, y) {
      final a = y.agirlik.compareTo(x.agirlik);
      if (a != 0) return a;
      final c = x.detay.recete.kod.compareTo(y.detay.recete.kod);
      if (c != 0) return c;
      return x.detay.recete.id.compareTo(y.detay.recete.id);
    });

  final kalemler = _karisimKalemleri(kaynaklar);

  final disDeger = cozum.artik > OneriAyarlari.disDegerEsigi;
  final enYakinKaynak = kaynaklar
      .where((k) => k.agirlik > 0)
      .map((k) => k.deltaE)
      .fold<double>(double.infinity, math.min);
  final hedefDuzeltmesiz = hedef.duzeltme == HedefDuzeltmesi.duzeltmesiz;
  final guven = oneriGuveni(
    disDeger: disDeger,
    tahminiDeltaE: tahminiDeltaE,
    enYakinKaynakDeltaE: enYakinKaynak,
    hedefDuzeltmesiz: hedefDuzeltmesiz,
  );

  final uyarilar = <OneriUyarisi>[
    if (hedefDuzeltmesiz) const OneriUyarisi(OneriUyariTuru.duzeltmeUyumsuz),
    for (final kalem in kalemler)
      if (kalem.pigment.arsivlendi)
        OneriUyarisi(OneriUyariTuru.arsivliPigment, kalem.pigment)
      else if (!kalem.pigment.stokta)
        OneriUyarisi(OneriUyariTuru.stoktaYokPigment, kalem.pigment),
  ];

  return ReceteOnerisi(
    hedef: hedef,
    bazMalzemeId: bazMalzemeId,
    adaySayisi: adaylar.length,
    kaynaklar: List.unmodifiable(kaynaklar),
    kalemler: List.unmodifiable(kalemler),
    tahminiLab: tahminiLab,
    tahminiDeltaE: tahminiDeltaE,
    uyumHatasi: cozum.artik,
    disDeger: disDeger,
    guven: guven,
    hedefDuzeltmesiz: hedefDuzeltmesiz,
    uyarilar: List.unmodifiable(uyarilar),
  );
}

/// Komşu renklerin [hedef]e en yakın karışımı. Karışım XYZ'de; uzaklık
/// hedefte L\*a\*b\*'e doğrusallaştırılmış.
KarisimCozumu komsuKarisimi(Lab hedef, List<Lab> komsular) {
  final hedefXyz = hedef.xyz;
  final j = _labJakobyeni(hedefXyz);
  return simpleksteEnKucukKareler(
    [for (final lab in komsular) j(lab.xyz)],
    j(hedefXyz),
  );
}

/// ΔE'nin ekranda gösterilen değeri: 1 ondalığa yuvarlanmış (K4
/// `labSayiYaz` ile aynı: `(x·10).round() / 10`). Sonlu olmayan değer
/// olduğu gibi döner.
double gosterilenDeltaE(double deltaE) =>
    deltaE.isFinite ? (deltaE * 10).round() / 10 : deltaE;

/// Güven kuralı (KARARLAR "K4½ güven ve kaynak kuralları"). Eşikler
/// [gosterilenDeltaE] değerlerine uygulanır (ham 2,04 → "2,0" → İyi; ham
/// 4,96 → "5,0" → Düşük). NaN ΔE Düşük sayılır.
OneriGuveni oneriGuveni({
  required bool disDeger,
  required double tahminiDeltaE,
  required double enYakinKaynakDeltaE,
  required bool hedefDuzeltmesiz,
}) {
  if (disDeger || tahminiDeltaE.isNaN) return OneriGuveni.dusuk;
  final tahmini = gosterilenDeltaE(tahminiDeltaE);
  final enYakin = gosterilenDeltaE(enYakinKaynakDeltaE);
  final guven = tahmini <= OneriAyarlari.iyiEsigi &&
          enYakin <= OneriAyarlari.iyiKaynakEsigi
      ? OneriGuveni.iyi
      : tahmini < OneriAyarlari.ortaEsigi
          ? OneriGuveni.orta
          : OneriGuveni.dusuk;
  return hedefDuzeltmesiz && guven == OneriGuveni.iyi
      ? OneriGuveni.orta
      : guven;
}

/// Ağırlıkları (≥ 0) toplamı tam 100 olan tam sayı yüzdelere dağıtır: en
/// büyük kalan (Hamilton) yöntemi (backend-3). Her biri önce aşağı
/// yuvarlanır; eksik kalan birimler kesir kısmı en büyük olanlara birer
/// birer verilir. Kesirler eşitse (1e-9 içinde) listede önce gelen alır
/// (kaynaklar ağırlık azalan sıradadır). Toplam ağırlık 0 ya da liste boşsa
/// hepsi 0. Ağırlığı 0'dan büyük olup 0 alan satır ekranda "< %1" yazılır;
/// toplam kuralı yalnız bu satırlar için esner (gösterilen sayıların
/// toplamı yine 100'dür).
List<int> yuzdeleriDagit(List<double> agirliklar) {
  final toplam = agirliklar.fold<double>(0, (t, w) => t + w);
  if (agirliklar.isEmpty || !(toplam > 0) || !toplam.isFinite) {
    return List<int>.filled(agirliklar.length, 0);
  }
  final ham = [for (final w in agirliklar) w / toplam * 100];
  final tam = [for (final h in ham) h.floor()];
  var kalan = 100 - tam.fold<int>(0, (t, x) => t + x);
  final sira = List<int>.generate(ham.length, (i) => i)
    ..sort((x, y) {
      final kx = ham[x] - tam[x], ky = ham[y] - tam[y];
      if ((kx - ky).abs() > 1e-9) return ky.compareTo(kx);
      return x.compareTo(y);
    });
  for (var i = 0; kalan > 0 && i < sira.length; i++, kalan--) {
    tam[sira[i]]++;
  }
  return tam;
}

/// Baz malzeme kimliği → o bazdaki uygun aday reçete sayısı (baz seçimi
/// alt sayfası, TASARIM 12.2; [receteOner] ile aynı kural). Adayı olmayan
/// baz haritada yoktur.
Map<String, int> oneriAdaySayilari({
  required Iterable<ReceteDetayi> receteler,
  required Map<String, AnaFotoOzeti> anaFotolar,
}) {
  final sayilar = <String, int>{};
  for (final detay in receteler) {
    if (_uygunLab(detay, anaFotolar) == null) continue;
    final baz = detay.recete.bazMalzemeId;
    sayilar[baz] = (sayilar[baz] ?? 0) + 1;
  }
  return sayilar;
}

/// Önerili formun ön değerleri (TASARIM 12.4). Kod, renk adı ve renk
/// ailesi boş kalır (form "Seçin" gösterir); durum `deneme`. Kalemler
/// öneri sırasıyla, arşivli pigmentler hariç (B5; bkz.
/// [ReceteOnerisi.arsivliCikarilan]); stokta olmayanlar dahil. Notlar
/// metni arayüz katmanında (`Metinler.oneriNotu`) kurulur.
final class OneriFormDegerleri {
  const OneriFormDegerleri({
    required this.bazMalzemeId,
    required this.kalemler,
    required this.arsivliCikarilan,
  });

  final String bazMalzemeId;
  ReceteDurumu get durum => ReceteDurumu.deneme;
  final List<ReceteKalemGirdisi> kalemler;
  final List<OneriKalemi> arsivliCikarilan;
}

OneriFormDegerleri oneriFormDegerleri(ReceteOnerisi oneri) =>
    OneriFormDegerleri(
      bazMalzemeId: oneri.bazMalzemeId,
      kalemler: List.unmodifiable([
        for (final k in oneri.kalemler)
          if (!k.pigment.arsivlendi)
            ReceteKalemGirdisi(pigmentId: k.pigment.id, oranPhr: k.oranPhr),
      ]),
      arsivliCikarilan: List.unmodifiable(oneri.arsivliCikarilan),
    );

/// Aday kuralı: arşivsiz, en az bir kalemi olan, ana fotoğrafı düzeltilmiş
/// ve Foto L*a*b*'i sonlu reçete → Foto L*a*b*; değilse `null`.
Lab? _uygunLab(ReceteDetayi detay, Map<String, AnaFotoOzeti> anaFotolar) {
  if (detay.recete.arsivlendi || detay.kalemler.isEmpty) return null;
  final foto = anaFotolar[detay.recete.id];
  if (foto == null || !_duzeltilmis(foto.duzeltme)) return null;
  final lab = foto.fotoLab;
  if (!lab.l.isFinite || !lab.a.isFinite || !lab.b.isFinite) return null;
  return lab;
}

bool _duzeltilmis(DuzeltmeBilgisi d) =>
    d is! Duzeltmesiz && d is! DuzeltmeOkunamadi;

/// Pigment bazında Σ w·phr; küçükleri atar, yuvarlar, sıralar.
List<OneriKalemi> _karisimKalemleri(List<OneriKaynagi> kaynaklar) {
  final pigmentler = <String, Pigment>{};
  final toplamlar = <String, double>{};
  for (final kaynak in kaynaklar) {
    if (kaynak.agirlik == 0) continue;
    for (final kalem in kaynak.detay.kalemler) {
      final id = kalem.pigment.id;
      pigmentler.putIfAbsent(id, () => kalem.pigment);
      toplamlar[id] = (toplamlar[id] ?? 0) + kaynak.agirlik * kalem.oranPhr;
    }
  }
  final kalemler = [
    for (final MapEntry(key: id, value: phr) in toplamlar.entries)
      if (_yuvarla(phr) > 0)
        OneriKalemi(
            pigment: pigmentler[id]!, oranPhr: _yuvarla(phr), hamPhr: phr),
  ]..sort((x, y) {
      final p = y.oranPhr.compareTo(x.oranPhr);
      if (p != 0) return p;
      final c = x.pigment.kod.compareTo(y.pigment.kod);
      if (c != 0) return c;
      return x.pigment.id.compareTo(y.pigment.id);
    });
  return kalemler;
}

/// Hedef XYZ'de ∂Lab/∂XYZ ile XYZ → yerel "Lab" eşlemesi (doğrusal).
Vektor3 Function(Xyz) _labJakobyeni(Xyz hedef) {
  double turev(double t, double beyaz) {
    final o = t / beyaz;
    final d = o > RenkSabitleri.epsilon
        ? 1 / (3 * math.pow(o, 2 / 3))
        : RenkSabitleri.kappa / 116;
    return d / beyaz;
  }

  final gx = turev(hedef.x, RenkSabitleri.beyazX);
  final gy = turev(hedef.y, RenkSabitleri.beyazY);
  final gz = turev(hedef.z, RenkSabitleri.beyazZ);
  return (x) => (
        116 * gy * x.y,
        500 * (gx * x.x - gy * x.y),
        200 * (gy * x.y - gz * x.z),
      );
}

double _yuvarla(double phr) {
  final carpan = math.pow(10, OneriAyarlari.phrOndalik).toDouble();
  return (phr * carpan).round() / carpan;
}
