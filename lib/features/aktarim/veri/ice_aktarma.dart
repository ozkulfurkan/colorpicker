import 'dart:typed_data';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/core/veri/girdi_sinirlari.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/features/aktarim/veri/aktarim_bicimi.dart';
import 'package:renk_recetesi/features/aktarim/veri/csv.dart';
import 'package:renk_recetesi/features/aktarim/veri/zip.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme.dart';
import 'package:renk_recetesi/features/olcumler/veri/olcum.dart';
import 'package:renk_recetesi/features/olcumler/veri/reflektans_coz.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';
import 'package:renk_recetesi/features/receteler/veri/miktar_hesaplari.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';

// İçe aktarma (TASARIM 13; KARARLAR K5): dosyaları okuma ve doğrulama saf
// Dart'tır (veritabanına gitmez, isolate'te çalışabilir). Kurallar formla
// ve şema v5 CHECK'leriyle aynı kaynaktan gelir: `GirdiSinirlari`,
// `kodDeseni`, `sabit_listeler.dart` enum'ları ve en sonda modellerin
// `normallestir()`'i.

/// Kullanıcının seçtiği bir dosya (CSV ya da ZIP). [cokBuyuk] ise seçici
/// dosyayı belleğe hiç okumamıştır (ZIP sınırından büyük; [bayt] boş).
final class SecilenDosya {
  const SecilenDosya(this.ad, this.bayt, {this.cokBuyuk = false});

  final String ad;
  final Uint8List bayt;
  final bool cokBuyuk;
}

/// Okunan bir CSV dosyası (ZIP'teki her CSV ayrı). [hata] varsa dosya
/// okunmamıştır (13.4.1).
final class OkunanDosya {
  const OkunanDosya({
    required this.ad,
    this.tur,
    this.satirSayisi = 0,
    this.hata,
    this.tablo,
    this.sutunlar = const {},
    this.cihazSutunlari = const [],
    this.fotoSutunlari = const [],
    this.taninmayanSutunlar = const [],
    this.dalgaBoylari = const [],
  });

  /// Görünen ad: seçicideki ad ya da "yedek.zip › receteler.csv".
  final String ad;
  final DosyaTuru? tur;

  /// Başlık hariç, boş olmayan veri satırı.
  final int satirSayisi;
  final String? hata;
  final CsvTablo? tablo;

  /// Okunan sütun anahtarı → hücre sırası.
  final Map<String, int> sutunlar;
  final List<String> cihazSutunlari;
  final List<String> fotoSutunlari;
  final List<String> taninmayanSutunlar;

  /// Ölçüm dosyasındaki dalga boyu sütunları (nm, hücre sırası), artan.
  final List<(int, int)> dalgaBoylari;

  bool get okundu => hata == null && tablo != null && tur != null;
}

/// Bütün seçilen dosyaların okunmuş hâli.
final class OkunanVeri {
  const OkunanVeri(this.dosyalar);

  final List<OkunanDosya> dosyalar;

  /// [tur] türünde okunan (hatasız) dosya; yoksa `null`.
  OkunanDosya? dosya(DosyaTuru tur) {
    for (final d in dosyalar) {
      if (d.okundu && d.tur == tur) return d;
    }
    return null;
  }

  bool get hicbiriOkunamadi => dosyalar.every((d) => !d.okundu);
}

/// ZIP ayracı: "yedek.zip › receteler.csv".
const String zipAyraci = ' › ';

/// Bir işin parçaları arasında olay döngüsüne söz verir (UI-7): web'de
/// `compute` ana iş parçacığında çalışır; ekran parçalar arasında çizilir.
Future<void> parcalarlaCalistir(Iterable<void> adimlar) async {
  for (final _ in adimlar) {
    await Future<void>.delayed(Duration.zero);
  }
}

/// Bir parçadaki satır sayısı (UI-7).
const int _parcaSatiri = 500;

/// Seçilen dosyaları okur: ZIP'ler açılır, her CSV ayrıştırılır, türü
/// başlıktan tanınır (13.5.1). Aynı türden ikinci dosya okunmaz.
/// Dosya düzeyi hatalar [OkunanDosya.hata] olur; istisna atmaz.
OkunanVeri dosyalariOku(List<SecilenDosya> secilenler) {
  final sonuc = <OkunanDosya>[];
  for (final _ in _dosyalariOkuAdimlari(secilenler, sonuc)) {}
  return OkunanVeri(sonuc);
}

/// [dosyalariOku]'nun parça parça hâli: her dosyadan sonra ara verir.
Future<OkunanVeri> dosyalariOkuParcali(List<SecilenDosya> secilenler) async {
  final sonuc = <OkunanDosya>[];
  await parcalarlaCalistir(_dosyalariOkuAdimlari(secilenler, sonuc));
  return OkunanVeri(sonuc);
}

Iterable<void> _dosyalariOkuAdimlari(
  List<SecilenDosya> secilenler,
  List<OkunanDosya> sonuc,
) sync* {
  final ham = <(String, Uint8List?, String?)>[];
  for (final s in secilenler) {
    final ad = metinTemizle(s.ad);
    if (s.cokBuyuk) {
      final zip = s.ad.toLowerCase().endsWith('.zip');
      ham.add((
        ad,
        null,
        zip ? Metinler.zipCokBuyuk : Metinler.aktarimDosyaCokBuyuk,
      ));
    } else if (zipMi(s.bayt)) {
      try {
        for (final z in zipAc(s.bayt)) {
          // Girdi adı ekranda ve raporda görünür: denetim ve yön
          // karakterleri atılır (G-604).
          ham.add(('$ad$zipAyraci${metinTemizle(z.ad)}', z.bayt, z.hata));
        }
      } on CsvOkumaHatasi catch (h) {
        ham.add((ad, null, h.neden));
      }
      yield null;
    } else {
      ham.add((ad, s.bayt, null));
    }
  }
  final gorulen = <DosyaTuru>{};
  for (final (ad, bayt, hata) in ham) {
    if (hata != null || bayt == null) {
      sonuc.add(OkunanDosya(ad: ad, hata: hata ?? Metinler.csvOkunamadi));
      continue;
    }
    final dosya = _csvDosyasiOku(ad, bayt);
    yield null;
    final tur = dosya.tur;
    if (dosya.okundu && tur != null && !gorulen.add(tur)) {
      sonuc.add(
        OkunanDosya(
          ad: ad,
          tur: tur,
          satirSayisi: dosya.satirSayisi,
          hata: Metinler.ayniTurIkiDosya,
        ),
      );
      continue;
    }
    sonuc.add(dosya);
  }
}

OkunanDosya _csvDosyasiOku(String ad, Uint8List bayt) {
  final CsvTablo tablo;
  try {
    tablo = csvOku(bayt);
  } on CsvOkumaHatasi catch (h) {
    return OkunanDosya(ad: ad, hata: h.neden);
  }
  final anahtarlar = <String, int>{};
  final hamAdlar = <String, String>{};
  for (final (i, hucre) in tablo.baslik.indexed) {
    var a = baslikAnahtari(hucre);
    if (a.isEmpty) continue;
    a = Sutun.esAnlam[a] ?? a;
    if (anahtarlar.containsKey(a)) {
      return OkunanDosya(ad: ad, hata: Metinler.sutunTekrar(a));
    }
    anahtarlar[a] = i;
    hamAdlar[a] = metinTemizle(hucre).trim();
  }
  final tur = turuTani(anahtarlar.keys.toSet());
  final satir = tablo.satirlar.length;
  if (tur == null) {
    return OkunanDosya(
        ad: ad, satirSayisi: satir, hata: Metinler.dosyaTaninmadi);
  }
  for (final z in tur.sutunlar) {
    if (tur.zorunlu.contains(z) && !anahtarlar.containsKey(z)) {
      return OkunanDosya(
        ad: ad,
        tur: tur,
        satirSayisi: satir,
        hata: Metinler.sutunYok(z),
      );
    }
  }
  if (tur.birindenBiri.isNotEmpty &&
      !tur.birindenBiri.any(anahtarlar.containsKey)) {
    return OkunanDosya(
      ad: ad,
      tur: tur,
      satirSayisi: satir,
      hata: Metinler.sutunYok(tur.birindenBiri.first),
    );
  }
  final dalgaBoylari = <(int, int)>[];
  if (tur == DosyaTuru.olcumler) {
    for (final MapEntry(key: a, value: i) in [...anahtarlar.entries]) {
      final nm = dalgaBoyuBasligi(a);
      if (nm == null) continue;
      if (dalgaBoylari.any((d) => d.$1 == nm)) {
        return OkunanDosya(ad: ad, hata: Metinler.sutunTekrar('$nm'));
      }
      dalgaBoylari.add((nm, i));
      anahtarlar.remove(a);
    }
    dalgaBoylari.sort((x, y) => x.$1.compareTo(y.$1));
  }
  final okunan = <String, int>{};
  final cihaz = <String>[], foto = <String>[], taninmayan = <String>[];
  for (final MapEntry(key: a, value: i) in anahtarlar.entries) {
    if (tur.sutunlar.contains(a)) {
      okunan[a] = i;
    } else if (a.startsWith('cihaz_') && tur != DosyaTuru.olcumler) {
      cihaz.add(a);
    } else if (a.startsWith('foto_')) {
      foto.add(a);
    } else if (!Sutun.sessizYokSayilan.contains(a)) {
      taninmayan.add(hamAdlar[a]!);
    }
  }
  return OkunanDosya(
    ad: ad,
    tur: tur,
    satirSayisi: satir,
    tablo: tablo,
    sutunlar: okunan,
    cihazSutunlari: cihaz,
    fotoSutunlari: foto,
    taninmayanSutunlar: taninmayan,
    dalgaBoylari: dalgaBoylari,
  );
}

/// Uygulamadaki bir kaydın kodla eşleşme bilgisi.
final class MevcutKayit {
  const MevcutKayit(this.id, {required this.arsivli});

  final String id;
  final bool arsivli;
}

/// Uygulamadaki kayıtlar, koda göre (arşivliler dahil). Doğrulama yalnız
/// bunu görür; ekleme anında depo yeniden okur (13.3).
final class MevcutKayitlar {
  const MevcutKayitlar({
    this.bazlar = const {},
    this.pigmentler = const {},
    this.receteler = const {},
    this.olcumler = const {},
    this.olcumKosullari = const OlcumKosullari(),
  });

  final Map<String, MevcutKayit> bazlar;
  final Map<String, MevcutKayit> pigmentler;
  final Map<String, MevcutKayit> receteler;

  /// Kayıtlı ölçümlerin [olcumImzasi]'ları (aynısı yeniden eklenmez).
  final Set<String> olcumler;

  /// Boş bırakılan koşul hücrelerinin değeri (Ayarlar).
  final OlcumKosullari olcumKosullari;
}

/// Aynı ölçümü tanıma anahtarı: reçete, kullanılan renk, koşullar ve gün.
String olcumImzasi(
  String receteKod,
  Lab lab,
  OlcumKosullari k,
  DateTime? tarih, {
  bool dalgaBoyu = false,
}) =>
    [
      receteKod,
      for (final v in [lab.l, lab.a, lab.b]) (v * 100).round(),
      k.isik.name,
      k.gozlemci,
      k.mod.name,
      tarihYaz(tarih),
      if (dalgaBoyu) 'nm',
    ].join('|');

enum RaporDurumu { hatali, atlandi }

/// Raporun bir satırı: bir hata ya da atlanan satır (13.4, 13.5.7).
final class RaporSatiri {
  const RaporSatiri({
    required this.tur,
    required this.dosya,
    required this.satir,
    required this.durum,
    required this.neden,
    this.sutun,
  });

  final DosyaTuru tur;
  final String dosya;

  /// Excel satır numarası (başlık 1).
  final int satir;
  final String? sutun;
  final RaporDurumu durum;
  final String neden;

  @override
  String toString() => '$dosya:$satir ${sutun ?? '-'} ${durum.name} $neden';
}

/// Bir türün özet sayıları. Reçete pigmentlerinde [zatenVar] "atlanacak"
/// olarak yazılır (karar 3).
final class TurOzeti {
  const TurOzeti({this.eklenecek = 0, this.zatenVar = 0, this.hatali = 0});

  final int eklenecek;
  final int zatenVar;
  final int hatali;

  bool get bos => eklenecek == 0 && zatenVar == 0 && hatali == 0;
}

/// Eklenecek baz malzeme; [arsiv] ise ekleme sonunda arşivlenir.
final class PlanBaz {
  const PlanBaz(this.girdi, {required this.arsiv});

  final BazMalzemeGirdisi girdi;
  final bool arsiv;
}

final class PlanPigment {
  const PlanPigment(this.girdi, {required this.arsiv});

  final PigmentGirdisi girdi;
  final bool arsiv;
}

/// Eklenecek reçete. [girdi]`.bazMalzemeId` boştur; baz [bazKod] ile
/// ekleme anında çözülür. Kalemler dosya sırasıyla (sıra = indeks).
final class PlanRecete {
  const PlanRecete(
    this.girdi, {
    required this.bazKod,
    required this.arsiv,
    required this.kalemler,
  });

  final ReceteGirdisi girdi;
  final String bazKod;
  final bool arsiv;
  final List<PlanKalem> kalemler;
}

/// Eklenecek bir reçete kalemi. Partili reçetede [girisMiktari] ve
/// [girisBirimi] doludur ve [oranPhr] onlardan yuvarlanmadan hesaplanmıştır
/// (TASARIM 14.1); partisizde ikisi de `null`.
typedef PlanKalem = ({
  String pigmentKod,
  double oranPhr,
  double? girisMiktari,
  MiktarBirimi? girisBirimi,
});

/// Eklenecek cihaz ölçümü; reçete kodla ekleme anında çözülür.
final class PlanOlcum {
  const PlanOlcum(
    this.girdi, {
    required this.receteKod,
    required this.gecerli,
  });

  final OlcumGirdisi girdi;
  final String receteKod;

  /// Reçetenin geçerli ölçümü yapılsın mı (ilk ölçüm zaten olur).
  final bool gecerli;
}

/// Doğrulamadan geçen ve eklenecek kayıtlar.
final class IceAktarmaPlani {
  const IceAktarmaPlani({
    this.bazlar = const [],
    this.pigmentler = const [],
    this.receteler = const [],
    this.olcumler = const [],
  });

  final List<PlanBaz> bazlar;
  final List<PlanPigment> pigmentler;
  final List<PlanRecete> receteler;
  final List<PlanOlcum> olcumler;

  int get kalemSayisi =>
      receteler.fold(0, (toplam, r) => toplam + r.kalemler.length);

  int get kayitSayisi =>
      bazlar.length +
      pigmentler.length +
      receteler.length +
      kalemSayisi +
      olcumler.length;

  bool get bos => kayitSayisi == 0;
}

/// Ön izleme: okunan dosyalar, özet, rapor (hatalı + atlanan) ve plan.
final class OnIzleme {
  const OnIzleme({
    required this.veri,
    required this.ozet,
    required this.rapor,
    required this.plan,
  });

  final OkunanVeri veri;

  /// Yalnız okunan türler, [DosyaTuru] sırasıyla.
  final Map<DosyaTuru, TurOzeti> ozet;

  /// Dosya türü sırası, sonra satır numarası (13.4).
  final List<RaporSatiri> rapor;
  final IceAktarmaPlani plan;

  List<RaporSatiri> get hatalar => [
        for (final r in rapor)
          if (r.durum == RaporDurumu.hatali) r
      ];

  int get hataliSatirSayisi =>
      ozet.values.fold(0, (toplam, o) => toplam + o.hatali);

  int get eklenmeyenSatirSayisi =>
      ozet.values.fold(0, (toplam, o) => toplam + o.hatali + o.zatenVar);

  /// Yalnız reçete pigmentleri dosyası okundu (13.4 uyarı kartı).
  bool get yalnizKalemDosyasi =>
      veri.dosya(DosyaTuru.recetePigmentleri) != null &&
      veri.dosya(DosyaTuru.receteler) == null;

  List<String> get cihazSutunlari => _birlesik((d) => d.cihazSutunlari);
  List<String> get fotoSutunlari => _birlesik((d) => d.fotoSutunlari);
  List<String> get taninmayanSutunlar => _birlesik((d) => d.taninmayanSutunlar);

  List<String> _birlesik(List<String> Function(OkunanDosya) al) {
    final sonuc = <String>[];
    for (final d in veri.dosyalar) {
      if (!d.okundu) continue;
      for (final s in al(d)) {
        if (!sonuc.contains(s)) sonuc.add(s);
      }
    }
    return sonuc;
  }
}

/// Bir dosyadaki kodun durumu (satır no ile).
enum _Durum { eklenecek, zatenVar, hatali }

final class _KodBilgisi {
  _KodBilgisi(this.satir, this.durum);

  final int satir;
  _Durum durum;
}

/// Okunan veriyi [mevcut] kayıtlara göre doğrular (TASARIM 13, karar 2–4,
/// 13.5.7): aynı kod → atlanır; hatalı satır diğerlerini durdurmaz;
/// reçetenin bir kalemi hatalıysa reçete ve bütün kalemleri eklenmez;
/// kalem yalnız aynı içe aktarmada eklenen reçeteye eklenir. [simdi]
/// tarih sınırı içindir. Veritabanına gitmez.
OnIzleme dogrula(
  OkunanVeri veri,
  MevcutKayitlar mevcut, {
  required DateTime simdi,
}) {
  final d = _Dogrulayici(veri, mevcut, simdi);
  for (final _ in d.adimlar()) {}
  return d.sonuc();
}

/// [dogrula]'nın parça parça hâli (UI-7): her [_parcaSatiri] satırda olay
/// döngüsüne söz verir; sonuç [dogrula] ile aynıdır.
Future<OnIzleme> dogrulaParcali(
  OkunanVeri veri,
  MevcutKayitlar mevcut, {
  required DateTime simdi,
}) async {
  final d = _Dogrulayici(veri, mevcut, simdi);
  await parcalarlaCalistir(d.adimlar());
  return d.sonuc();
}

class _Dogrulayici {
  _Dogrulayici(this.veri, this.mevcut, this.simdi);

  final OkunanVeri veri;
  final MevcutKayitlar mevcut;
  final DateTime simdi;

  final List<RaporSatiri> _rapor = [];
  final Map<DosyaTuru, List<_KodBilgisi>> _satirlar = {};
  final Map<String, _KodBilgisi> _bazlar = {};
  final Map<String, _KodBilgisi> _pigmentler = {};
  final Map<String, _KodBilgisi> _receteler = {};
  final Map<String, PlanBaz> _planBaz = {};
  final Map<String, PlanPigment> _planPigment = {};
  final Map<String, (PlanRecete, int)> _planRecete = {};
  final List<_Kalem> _kalemler = [];
  final List<(int satir, PlanOlcum?, bool atlandi)> _olcumler = [];

  /// Reçete kodu → parti (kg; `null` = partisiz). Yalnız parti hücresi
  /// okunabilen (ilk) satır yazılır; yoksa kalemin partisi bilinmez.
  final Map<String, double?> _partiler = {};
  var _satirSayaci = 0;

  /// Her [_parcaSatiri] satırda bir `true` (parça sonu).
  bool get _parcaBitti => ++_satirSayaci % _parcaSatiri == 0;

  late final _pigmentDosyasi = veri.dosya(DosyaTuru.pigmentler);
  late final _bazDosyasi = veri.dosya(DosyaTuru.bazMalzemeler);
  late final _receteDosyasi = veri.dosya(DosyaTuru.receteler);
  late final _kalemDosyasi = veri.dosya(DosyaTuru.recetePigmentleri);
  late final _olcumDosyasi = veri.dosya(DosyaTuru.olcumler);

  /// Doğrulama adımları; her öğe bir parçanın sonudur.
  Iterable<void> adimlar() sync* {
    final pigmentDosyasi = _pigmentDosyasi;
    final bazDosyasi = _bazDosyasi;
    final receteDosyasi = _receteDosyasi;
    final kalemDosyasi = _kalemDosyasi;
    if (pigmentDosyasi != null) yield* _pigmentleriOku(pigmentDosyasi);
    if (bazDosyasi != null) yield* _bazlariOku(bazDosyasi);
    if (receteDosyasi != null) yield* _receteleriOku(receteDosyasi);
    if (kalemDosyasi != null) yield* _kalemleriOku(kalemDosyasi);
    _kalemHatalariniYay(_kalemler, kalemDosyasi?.ad ?? '');
    // Reçetelerin kesin durumu kalem hatalarından sonra bellidir.
    final olcumDosyasi = _olcumDosyasi;
    if (olcumDosyasi != null) yield* _olcumleriOku(olcumDosyasi);
  }

  /// [adimlar] bittikten sonra sonuç.
  OnIzleme sonuc() {
    final ozet = <DosyaTuru, TurOzeti>{};
    final pigmentDosyasi = _pigmentDosyasi;
    final bazDosyasi = _bazDosyasi;
    final receteDosyasi = _receteDosyasi;
    final kalemDosyasi = _kalemDosyasi;
    final kalemler = _kalemler;

    if (pigmentDosyasi != null) {
      ozet[DosyaTuru.pigmentler] = _say(DosyaTuru.pigmentler);
    }
    if (bazDosyasi != null) {
      ozet[DosyaTuru.bazMalzemeler] = _say(DosyaTuru.bazMalzemeler);
    }
    if (receteDosyasi != null) {
      ozet[DosyaTuru.receteler] = _say(DosyaTuru.receteler);
    }
    if (kalemDosyasi != null) {
      ozet[DosyaTuru.recetePigmentleri] = TurOzeti(
        eklenecek: kalemler.where((k) => k.durum == _Durum.eklenecek).length,
        zatenVar: kalemler.where((k) => k.durum == _Durum.zatenVar).length,
        hatali: kalemler.where((k) => k.durum == _Durum.hatali).length,
      );
    }

    if (_olcumDosyasi != null) {
      ozet[DosyaTuru.olcumler] = TurOzeti(
        eklenecek: _olcumler.where((o) => o.$2 != null).length,
        zatenVar: _olcumler.where((o) => o.$3).length,
        hatali: _olcumler.where((o) => o.$2 == null && !o.$3).length,
      );
    }

    // Kalemler reçete koduna göre tek geçişte gruplanır (B-K5-04: O(n)).
    final receteKalemleri = <String, List<PlanKalem>>{};
    for (final k in kalemler) {
      if (k.durum != _Durum.eklenecek) continue;
      receteKalemleri.putIfAbsent(k.receteKod!, () => []).add((
        pigmentKod: k.pigmentKod!,
        oranPhr: k.oran!,
        girisMiktari: k.miktar,
        girisBirimi: k.birim,
      ));
    }
    final receteler = <PlanRecete>[];
    for (final MapEntry(key: kod, value: (plan, _)) in _planRecete.entries) {
      if (_receteler[kod]!.durum != _Durum.eklenecek) continue;
      receteler.add(
        PlanRecete(
          plan.girdi,
          bazKod: plan.bazKod,
          arsiv: plan.arsiv,
          kalemler: receteKalemleri[kod] ?? const [],
        ),
      );
    }

    final sirali = [..._rapor.indexed];
    sirali.sort((a, b) {
      final t = a.$2.tur.index.compareTo(b.$2.tur.index);
      if (t != 0) return t;
      final s = a.$2.satir.compareTo(b.$2.satir);
      if (s != 0) return s;
      return a.$1.compareTo(b.$1);
    });

    return OnIzleme(
      veri: veri,
      ozet: ozet,
      rapor: [for (final (_, r) in sirali) r],
      plan: IceAktarmaPlani(
        bazlar: [
          for (final MapEntry(key: k, value: p) in _planBaz.entries)
            if (_bazlar[k]!.durum == _Durum.eklenecek) p,
        ],
        pigmentler: [
          for (final MapEntry(key: k, value: p) in _planPigment.entries)
            if (_pigmentler[k]!.durum == _Durum.eklenecek) p,
        ],
        receteler: receteler,
        olcumler: [
          for (final (_, plan, _) in _olcumler)
            if (plan != null) plan,
        ],
      ),
    );
  }

  TurOzeti _say(DosyaTuru tur) {
    final b = _satirlar[tur] ?? const <_KodBilgisi>[];
    return TurOzeti(
      eklenecek: b.where((k) => k.durum == _Durum.eklenecek).length,
      zatenVar: b.where((k) => k.durum == _Durum.zatenVar).length,
      hatali: b.where((k) => k.durum == _Durum.hatali).length,
    );
  }

  /// Ortak satır akışı: kod okunur; uygulamada varsa atlanır; dosyada
  /// tekrar ediyorsa hata; [alanlar] satırın diğer alanlarını okur ve
  /// geçerliyse plana ekler (`true`). Her satır özete bir kez girer.
  Iterable<void> _kodluSatirlar(
    OkunanDosya dosya,
    Map<String, MevcutKayit> uygulamada,
    Map<String, _KodBilgisi> harita,
    bool Function(_Satir satir, String kod) alanlar,
  ) sync* {
    final liste = _satirlar.putIfAbsent(dosya.tur!, () => []);
    for (final csv in dosya.tablo!.satirlar) {
      if (_parcaBitti) yield null;
      final satir = _Satir(this, dosya, csv);
      final kod = satir.kod(Sutun.kod);
      if (kod != null && uygulamada.containsKey(kod)) {
        final bilgi = _KodBilgisi(csv.satirNo, _Durum.zatenVar);
        liste.add(bilgi);
        harita.putIfAbsent(kod, () => bilgi);
        satir.atlandi(Sutun.kod, Metinler.csvZatenVar);
        continue;
      }
      final onceki = kod == null ? null : harita[kod];
      if (onceki != null) {
        satir.hata(Sutun.kod, Metinler.csvKodTekrar(onceki.satir));
      }
      // Hatalı satırda `alanlar` yalnız hataları raporlar, plana eklemez.
      final gecerli = alanlar(satir, kod ?? '') && !satir.hatali;
      final bilgi = _KodBilgisi(
        csv.satirNo,
        gecerli ? _Durum.eklenecek : _Durum.hatali,
      );
      liste.add(bilgi);
      if (kod != null && onceki == null) harita[kod] = bilgi;
    }
  }

  Iterable<void> _pigmentleriOku(OkunanDosya dosya) =>
      _kodluSatirlar(dosya, mevcut.pigmentler, _pigmentler, (s, kod) {
        final ad =
            s.metin(Sutun.ad, zorunlu: true, enCok: GirdiSinirlari.adEnCok);
        final aile = s.liste(
          Sutun.renkAilesi,
          RenkAilesi.values,
          Metinler.renkAilesiAdi,
          zorunlu: true,
        );
        final tip = s.liste(
          Sutun.tip,
          PigmentTipi.values,
          Metinler.pigmentTipiAdi,
          zorunlu: true,
        );
        final tedarikci = s.metin(
          Sutun.tedarikci,
          enCok: GirdiSinirlari.tedarikciEnCok,
        );
        final fiyat = s.sayi(
          Sutun.kgFiyati,
          ondalik: GirdiSinirlari.kgFiyatiOndalikEnCok,
          alt: 0,
          ust: GirdiSinirlari.kgFiyatiEnCok,
          ornek: '125,50',
        );
        final stokta = s.evetHayir(Sutun.stokta, varsayilan: true);
        final isi = s.tamSayi(
          Sutun.isiDayanimiC,
          alt: GirdiSinirlari.isiEnAz,
          ust: GirdiSinirlari.isiEnCok,
          ornek: '220',
        );
        final notlar = s.metin(
          Sutun.notlar,
          enCok: GirdiSinirlari.notlarEnCok,
          satirli: true,
        );
        final arsiv = s.evetHayir(Sutun.arsivlendi, varsayilan: false);
        if (s.hatali || kod.isEmpty) return false;
        final girdi = s.normallestir(
          () => PigmentGirdisi(
            kod: kod,
            ad: ad!,
            renkAilesi: aile!,
            tip: tip!,
            tedarikci: tedarikci,
            kgFiyati: fiyat,
            stokta: stokta!,
            isiDayanimiC: isi,
            notlar: notlar,
          ).normallestir(),
        );
        if (girdi == null) return false;
        _planPigment[kod] = PlanPigment(girdi, arsiv: arsiv!);
        return true;
      });

  Iterable<void> _bazlariOku(OkunanDosya dosya) =>
      _kodluSatirlar(dosya, mevcut.bazlar, _bazlar, (s, kod) {
        final ad =
            s.metin(Sutun.ad, zorunlu: true, enCok: GirdiSinirlari.adEnCok);
        final tip = s.liste(
          Sutun.tip,
          BazMalzemeTipi.values,
          Metinler.bazMalzemeTipiAdi,
          zorunlu: true,
        );
        final notlar = s.metin(
          Sutun.notlar,
          enCok: GirdiSinirlari.notlarEnCok,
          satirli: true,
        );
        final arsiv = s.evetHayir(Sutun.arsivlendi, varsayilan: false);
        if (s.hatali || kod.isEmpty) return false;
        final girdi = s.normallestir(
          () => BazMalzemeGirdisi(
            kod: kod,
            ad: ad!,
            tip: tip!,
            notlar: notlar,
          ).normallestir(),
        );
        if (girdi == null) return false;
        _planBaz[kod] = PlanBaz(girdi, arsiv: arsiv!);
        return true;
      });

  Iterable<void> _receteleriOku(OkunanDosya dosya) =>
      _kodluSatirlar(dosya, mevcut.receteler, _receteler, (s, kod) {
        final renkAdi = s.metin(
          Sutun.renkAdi,
          zorunlu: true,
          enCok: GirdiSinirlari.renkAdiEnCok,
        );
        final aile = s.liste(
          Sutun.renkAilesi,
          RenkAilesi.values,
          Metinler.renkAilesiAdi,
          zorunlu: true,
        );
        final bazKod = s.kod(Sutun.bazKod);
        if (bazKod != null) _bazDenetle(s, bazKod);
        final durum = s.liste(
          Sutun.durum,
          ReceteDurumu.values,
          Metinler.receteDurumuAdi,
          zorunlu: false,
          varsayilan: ReceteDurumu.deneme,
        );
        final musteri = s.metin(
          Sutun.musteri,
          enCok: GirdiSinirlari.musteriEnCok,
        );
        final tarih = s.tarih(Sutun.tarih);
        final kalinlik = s.sayi(
          Sutun.numuneKalinligiMm,
          ondalik: GirdiSinirlari.numuneKalinligiOndalikEnCok,
          alt: 0,
          ust: GirdiSinirlari.numuneKalinligiEnCok,
          altHaric: true,
          ornek: '2,5',
        );
        final notlar = s.metin(
          Sutun.notlar,
          enCok: GirdiSinirlari.notlarEnCok,
          satirli: true,
        );
        final arsiv = s.evetHayir(Sutun.arsivlendi, varsayilan: false);
        final partiHucresi = s._hucre(Sutun.partiMiktariKg);
        final parti = s.sayi(
          Sutun.partiMiktariKg,
          ondalik: GirdiSinirlari.miktarOndalikEnCok,
          alt: 0,
          ust: GirdiSinirlari.partiMiktariEnCokKg,
          altHaric: true,
          ornek: '350',
        );
        if (kod.isNotEmpty && (parti != null || partiHucresi.trim().isEmpty)) {
          _partiler.putIfAbsent(kod, () => parti);
        }
        if (s.hatali || kod.isEmpty) return false;
        final girdi = s.normallestir(
          () => ReceteGirdisi(
            kod: kod,
            renkAdi: renkAdi!,
            renkAilesi: aile!,
            bazMalzemeId: '',
            numuneKalinligiMm: kalinlik,
            durum: durum!,
            musteri: musteri,
            tarih: tarih,
            notlar: notlar,
            partiMiktariKg: parti,
          ).normallestir(),
        );
        if (girdi == null) return false;
        _planRecete[kod] = (
          PlanRecete(girdi, bazKod: bazKod!, arsiv: arsiv!, kalemler: const []),
          s.csv.satirNo,
        );
        return true;
      });

  /// Baz: önce uygulamada (arşivliyse hata), sonra bu içe aktarmadaki
  /// baz malzemeler dosyasında.
  void _bazDenetle(_Satir s, String bazKod) {
    final uygulamada = mevcut.bazlar[bazKod];
    if (uygulamada != null) {
      if (uygulamada.arsivli) s.hata(Sutun.bazKod, Metinler.csvArsivde(bazKod));
      return;
    }
    final dosyada = _bazlar[bazKod];
    if (dosyada == null) {
      s.hata(Sutun.bazKod, Metinler.csvBazYok(bazKod));
    } else if (dosyada.durum == _Durum.hatali) {
      s.hata(Sutun.bazKod, Metinler.csvBazHatali(dosyada.satir));
    }
  }

  Iterable<void> _kalemleriOku(OkunanDosya dosya) sync* {
    final kalemler = _kalemler;
    // Reçete kodu → (pigment kodu → ilk satır).
    final gorulen = <String, Map<String, int>>{};
    for (final csv in dosya.tablo!.satirlar) {
      if (_parcaBitti) yield null;
      final s = _Satir(this, dosya, csv);
      final receteKod = s.kod(Sutun.receteKod);
      final kalem = _Kalem(csv.satirNo, receteKod);
      kalemler.add(kalem);
      if (receteKod != null && mevcut.receteler.containsKey(receteKod)) {
        kalem.durum = _Durum.zatenVar;
        s.atlandi(Sutun.receteKod, Metinler.csvReceteZatenVar);
        continue;
      }
      if (receteKod != null) {
        final recete = _receteler[receteKod];
        if (recete == null) {
          s.hata(Sutun.receteKod, Metinler.csvReceteYok(receteKod));
        } else if (recete.durum == _Durum.hatali) {
          kalem.receteHatali = true;
        }
      }
      final pigmentKod = s.kod(Sutun.pigmentKod);
      if (pigmentKod != null) {
        final uygulamada = mevcut.pigmentler[pigmentKod];
        if (uygulamada != null) {
          if (uygulamada.arsivli) {
            s.hata(Sutun.pigmentKod, Metinler.csvArsivde(pigmentKod));
          }
        } else {
          final dosyada = _pigmentler[pigmentKod];
          if (dosyada == null) {
            s.hata(Sutun.pigmentKod, Metinler.csvPigmentYok(pigmentKod));
          } else if (dosyada.durum == _Durum.hatali) {
            s.hata(Sutun.pigmentKod, Metinler.csvPigmentHatali(dosyada.satir));
          }
        }
        if (receteKod != null) {
          final pigmentler = gorulen.putIfAbsent(receteKod, () => {});
          final onceki = pigmentler[pigmentKod];
          if (onceki != null) {
            s.hata(Sutun.pigmentKod, Metinler.csvKalemTekrar(onceki));
          } else {
            pigmentler[pigmentKod] = csv.satirNo;
          }
        }
      }
      final (oran, miktar, birim) = _oranVeMiktar(
        s,
        receteKod == null || !_partiler.containsKey(receteKod)
            ? const _PartiBilinmiyor()
            : _Parti(_partiler[receteKod]),
      );
      kalem
        ..pigmentKod = pigmentKod
        ..oran = oran
        ..miktar = miktar
        ..birim = birim
        ..kendiHatali = s.hatali;
      kalem.durum =
          s.hatali || kalem.receteHatali ? _Durum.hatali : _Durum.eklenecek;
    }
  }

  Iterable<void> _olcumleriOku(OkunanDosya dosya) sync* {
    final nmler = dosya.dalgaBoylari;
    final satirlar = dosya.tablo!.satirlar;
    // Birimi yazılmamış satırlar aynı biçimdedir: tek koyu numuneye bakıp
    // karar verilmez, hepsi koyuysa satırda sorulur.
    var enCok = 0.0;
    var isaret = false;
    for (final csv in satirlar) {
      if (_Satir(this, dosya, csv)._hucre(Sutun.reflektansBirimi) != '') {
        continue;
      }
      for (final (_, i) in nmler) {
        if (i >= csv.hucreler.length) continue;
        final ham = csv.hucreler[i];
        if (ham.contains('%')) isaret = true;
        final v = double.tryParse(
          ham.replaceAll('%', '').trim().replaceAll(',', '.'),
        );
        if (v != null && v > enCok) enCok = v;
      }
    }
    final yuzde = isaret ? true : reflektansYuzdeMi(enCok);
    final gorulen = {...mevcut.olcumler};
    for (final csv in satirlar) {
      if (_parcaBitti) yield null;
      final s = _Satir(this, dosya, csv);
      final kod = s.kod(Sutun.receteKod);
      if (kod != null && !mevcut.receteler.containsKey(kod)) {
        final recete = _receteler[kod];
        if (recete == null) {
          s.hata(Sutun.receteKod, Metinler.csvOlcumReceteYok(kod));
        } else if (recete.durum == _Durum.hatali) {
          s.hata(Sutun.receteKod, Metinler.csvReceteHatali(recete.satir));
        }
      }
      final girdi = _olcumGirdisi(s, nmler, yuzde: yuzde);
      final gecerli = s.evetHayir(Sutun.gecerli, varsayilan: false);
      if (s.hatali || girdi == null || kod == null) {
        _olcumler.add((csv.satirNo, null, false));
        continue;
      }
      final imza = olcumImzasi(
        kod,
        girdi.kullanilanLab!,
        girdi.kosullar,
        girdi.tarih,
        dalgaBoyu: girdi.reflektans != null,
      );
      if (!gorulen.add(imza)) {
        s.atlandi(Sutun.receteKod, Metinler.csvOlcumZatenVar);
        _olcumler.add((csv.satirNo, null, true));
        continue;
      }
      _olcumler.add((
        csv.satirNo,
        PlanOlcum(girdi, receteKod: kod, gecerli: gecerli!),
        false,
      ));
    }
  }

  OlcumGirdisi? _olcumGirdisi(
    _Satir s,
    List<(int, int)> nmler, {
    required bool? yuzde,
  }) {
    final labVar = [Sutun.l, Sutun.a, Sutun.b]
        .any((x) => s._hucre(x).trim().isNotEmpty);
    double? renk(String sutun, double alt, double ust) => s.sayi(
          sutun,
          zorunlu: true,
          ondalik: _olcumOndalik,
          alt: alt,
          ust: ust,
          ornek: '42,5',
          ayiriciSerbest: true,
        );
    Lab? lab;
    if (labVar) {
      final l = renk(Sutun.l, Lab.lEnAz, Lab.lEnCok);
      final a = renk(Sutun.a, Lab.abEnAz, Lab.abEnCok);
      final b = renk(Sutun.b, Lab.abEnAz, Lab.abEnCok);
      if (l != null && a != null && b != null) lab = Lab(l, a, b);
    }
    final varsayilan = mevcut.olcumKosullari;
    var isik = varsayilan.isik;
    final isikMetni = s._hucre(Sutun.isik).trim();
    if (isikMetni.isNotEmpty) {
      final okunan = Isik.addan(isikMetni);
      if (okunan == null) {
        s.hata(
          Sutun.isik,
          Metinler.csvGecersizDeger(
            metinTemizle(isikMetni),
            Isik.values.map((i) => i.ad).join(', '),
          ),
        );
      } else {
        isik = okunan;
      }
    }
    var gozlemci = varsayilan.gozlemci;
    final gozlemciMetni = s._hucre(Sutun.gozlemci).replaceAll('°', '').trim();
    if (gozlemciMetni.isNotEmpty) {
      if (gozlemciMetni == '2' || gozlemciMetni == '10') {
        gozlemci = int.parse(gozlemciMetni);
      } else {
        s.hata(
          Sutun.gozlemci,
          Metinler.csvGecersizDeger(metinTemizle(gozlemciMetni), '2, 10'),
        );
      }
    }
    final reflektans = _reflektans(
      s,
      nmler,
      yuzde: switch (baslikAnahtari(s._hucre(Sutun.reflektansBirimi))) {
        'yuzde' || '%' => true,
        'oran' => false,
        _ => yuzde,
      },
      lab: lab,
      isik: isik,
      gozlemci: gozlemci,
    );
    if (!labVar && reflektans == null && !s.hatali) {
      s.hata(Sutun.l, Metinler.olcumDegeriYok);
    }
    final mod = s.liste(
      Sutun.mod,
      OlcumModu.values,
      (m) => m.name.toUpperCase(),
      zorunlu: false,
      varsayilan: varsayilan.mod,
    );
    final tekrar = s.tamSayi(
      Sutun.tekrar,
      alt: 1,
      ust: OlcumSinirlari.tekrarEnCok,
      ornek: '3',
    );
    double? sayi(String sutun, double alt, double ust, {bool haric = true}) =>
        s.sayi(
          sutun,
          ondalik: _olcumOndalik,
          alt: alt,
          ust: ust,
          altHaric: haric,
          ornek: '2,5',
          ayiriciSerbest: true,
        );
    final aciklik = sayi(Sutun.aciklikMm, 0, OlcumSinirlari.aciklikEnCok);
    final kalinlik =
        sayi(Sutun.kalinlikMm, 0, GirdiSinirlari.numuneKalinligiEnCok);
    final yogunluk = sayi(
      Sutun.yogunluk,
      OlcumSinirlari.yogunlukEnAz,
      OlcumSinirlari.yogunlukEnCok,
      haric: false,
    );
    final cihazAdi =
        s.metin(Sutun.cihazAdi, enCok: GirdiSinirlari.adEnCok);
    final zemin = s.liste(
      Sutun.zemin,
      OlcumZemini.values,
      Metinler.zeminAdi,
      zorunlu: false,
    );
    final tarih = s.tarih(Sutun.tarih);
    if (s.hatali) return null;
    return s.normallestir(
      () => OlcumGirdisi(
        lab: lab,
        reflektans: reflektans,
        kosullar: OlcumKosullari(
          isik: isik,
          gozlemci: gozlemci,
          mod: mod!,
          tekrar: tekrar ?? varsayilan.tekrar,
        ),
        aciklikMm: aciklik,
        cihazAdi: cihazAdi,
        kalinlikMm: kalinlik,
        yogunluk: yogunluk,
        zemin: zemin,
        tarih: tarih,
      ).normallestir(),
    );
  }

  /// Satırın dolu dalga boyu hücreleri eşit aralıklı olmalı: farklı
  /// cihazların ölçümleri aynı dosyada, boş hücrelerle yan yana durabilir.
  Reflektans? _reflektans(
    _Satir s,
    List<(int, int)> nmler, {
    required bool? yuzde,
    required Lab? lab,
    required Isik isik,
    required int gozlemci,
  }) {
    final dolu = <int>[];
    final degerler = <double>[];
    for (final (nm, i) in nmler) {
      final ham = i < s.csv.hucreler.length ? s.csv.hucreler[i].trim() : '';
      if (ham.isEmpty) continue;
      final v = s._al(
        '$nm',
        sayiOku(
          ham.replaceAll('%', '').trim(),
          // Cihaz yazılımları noktalı yazar; değerler binliğe ulaşmadığı
          // için ayırıcı karışmaz.
          virgul: ham.contains(','),
          zorunlu: true,
          ondalikEnCok: 20,
          alt: 0,
          ust: Reflektans.enCokOran * (yuzde ?? true ? 100 : 1),
          ornek: '45,5',
        ),
      );
      if (v == null) return null;
      dolu.add(nm);
      degerler.add(v);
    }
    if (dolu.isEmpty) return null;
    final adim = dolu.length < 2 ? 0 : dolu[1] - dolu[0];
    for (var i = 1; i < dolu.length; i++) {
      if (dolu[i] - dolu[i - 1] != adim) {
        s.hata('${dolu[i - 1] + adim}', Metinler.csvDalgaBoyuEksik);
        return null;
      }
    }
    Reflektans kur(bool yuzde) => Reflektans(
          baslangicNm: dolu.first,
          adimNm: adim,
          degerler: [for (final d in degerler) yuzde ? d / 100 : d],
        );
    if (!kur(yuzde ?? true).gecerli) {
      s.hata(
        '${dolu.first}',
        dolu.length < Reflektans.enAzDeger
            ? Metinler.dalgaBoyuAz(dolu.length)
            : Metinler.dalgaBoyuSinirDisi,
      );
      return null;
    }
    double fark(bool y) =>
        deltaE2000(lab!, kur(y).lab(isik: isik, gozlemci: gozlemci));
    final birim = yuzde ?? (lab == null ? null : fark(true) < fark(false));
    if (birim == null) {
      s.hata(Sutun.reflektansBirimi, Metinler.csvBirimBelirsiz);
      return null;
    }
    // Küçük fark detayda gösterilir; büyüğü karışmış satırdır.
    if (lab != null && fark(birim) > 5) {
      s.hata(Sutun.l, Metinler.csvLabUyusmuyor);
      return null;
    }
    return kur(birim);
  }

  /// Bir kalemin phr'si ve (partili reçetede) miktarı ile birimi
  /// (TASARIM 14.6 okuma kuralları 1–4). Parti bilinmiyorsa (reçete yok ya
  /// da parti hücresi hatalı; satır zaten hatalıdır) yalnız hücreler
  /// biçimce denetlenir.
  (double?, double?, MiktarBirimi?) _oranVeMiktar(_Satir s, _PartiDurumu p) {
    final miktarVar = s._hucre(Sutun.miktar).trim().isNotEmpty;
    final birimVar = s._hucre(Sutun.birim).trim().isNotEmpty;
    final oranVar = s._hucre(Sutun.oranPhr).trim().isNotEmpty;
    final parti = switch (p) {
      _Parti(:final kg) => kg,
      _PartiBilinmiyor() => null,
    };
    final bilinmiyor = p is _PartiBilinmiyor;

    // Formdaki 3 ondalık yalnız kullanıcının yazdığı metin içindir; CSV'de
    // partili ve partisiz en çok 10 ondalık (B1).
    double? oranOku() {
      final oran = s.sayi(
        Sutun.oranPhr,
        zorunlu: true,
        ondalik: GirdiSinirlari.oranPhrOndalikEnCokAktarim,
        alt: 0,
        ust: GirdiSinirlari.oranPhrEnCok,
        altHaric: true,
        ornek: '1,25',
      );
      final hata = oran == null ? null : oranPhrDenetle(oran);
      if (hata != null) {
        s.hata(Sutun.oranPhr, hata);
        return null;
      }
      return oran;
    }

    // Kural 3: partisiz reçetede miktar/birim yazılamaz; oran zorunlu.
    if (!bilinmiyor && parti == null) {
      if (miktarVar || birimVar) {
        s.hata(miktarVar ? Sutun.miktar : Sutun.birim, Metinler.csvPartiYok);
        if (oranVar) oranOku();
        return (null, null, null);
      }
      return (oranOku(), null, null);
    }

    if (miktarVar || birimVar) {
      // Kural 1: miktar + birim; oran_phr yok sayılır.
      final birim = s.birim(Sutun.birim);
      if (!birimVar) s.hata(Sutun.birim, Metinler.csvBirimBos);
      final miktar = s.sayi(
        Sutun.miktar,
        zorunlu: true,
        ondalik: GirdiSinirlari.miktarOndalikEnCok,
        alt: 0,
        ust: _miktarEnCok,
        altHaric: true,
        ornek: '350',
      );
      if (parti == null || miktar == null || birim == null) {
        return (null, null, null);
      }
      if (kalemMiktariDenetle(miktar, birim, parti) != null) {
        s.hata(
          Sutun.miktar,
          Metinler.csvMiktarPartiIcinFazla(kgYaz(partiIcinEnCokKg(parti))),
        );
        return (null, null, null);
      }
      return (phrHesapla(miktar, birim, parti), miktar, birim);
    }
    if (!oranVar) {
      // Kural 4.
      s.hata(Sutun.oranPhr, Metinler.csvOranYaDaMiktar);
      return (null, null, null);
    }
    // Kural 2: miktar phr'den, uygun birimde.
    final oran = oranOku();
    if (oran == null || parti == null) return (null, null, null);
    final m = uygunMiktar(oran * parti / 100);
    return (oran, m.miktar, m.birim);
  }

  /// Karar 3: kalemi hatalı reçete hatalı olur; hatalı reçetenin (kendisi
  /// hatasız) kalemleri de hatalı sayılır.
  void _kalemHatalariniYay(List<_Kalem> kalemler, String kalemDosyasiAdi) {
    for (final k in kalemler) {
      if (!k.kendiHatali || k.receteKod == null) continue;
      final recete = _receteler[k.receteKod];
      if (recete == null || recete.durum != _Durum.eklenecek) continue;
      recete.durum = _Durum.hatali;
      final (_, satirNo) = _planRecete[k.receteKod]!;
      _rapor.add(
        RaporSatiri(
          tur: DosyaTuru.receteler,
          dosya: veri.dosya(DosyaTuru.receteler)!.ad,
          satir: satirNo,
          durum: RaporDurumu.hatali,
          neden: Metinler.csvKalemHatali(k.satirNo),
        ),
      );
    }
    for (final k in kalemler) {
      if (k.kendiHatali || k.durum == _Durum.zatenVar) continue;
      final recete = _receteler[k.receteKod];
      if (recete == null || recete.durum != _Durum.hatali) continue;
      k.durum = _Durum.hatali;
      _rapor.add(
        RaporSatiri(
          tur: DosyaTuru.recetePigmentleri,
          dosya: kalemDosyasiAdi,
          satir: k.satirNo,
          durum: RaporDurumu.hatali,
          neden: Metinler.csvReceteHatali(recete.satir),
        ),
      );
    }
  }
}

/// Kalemin reçetesinin parti bilgisi.
sealed class _PartiDurumu {
  const _PartiDurumu();
}

/// Reçete bu içe aktarmada okundu; [kg] `null` ise partisiz.
final class _Parti extends _PartiDurumu {
  const _Parti(this.kg);

  final double? kg;
}

/// Reçete yok ya da parti hücresi hatalı.
final class _PartiBilinmiyor extends _PartiDurumu {
  const _PartiBilinmiyor();
}

/// Ölçüm değerlerinde kabul edilen en çok ondalık (cihaz çıktıları uzun
/// olabilir).
const int _olcumOndalik = 20;

/// CSV `miktar` için biçimsel üst sınır: en büyük parti × 10, mg cinsinden
/// (asıl sınır partiye göre `csvMiktarPartiIcinFazla`).
const double _miktarEnCok = GirdiSinirlari.partiMiktariEnCokKg *
    GirdiSinirlari.oranPhrEnCok /
    100 *
    1000000;

final class _Kalem {
  _Kalem(this.satirNo, this.receteKod);

  final int satirNo;
  final String? receteKod;
  String? pigmentKod;
  double? oran;
  double? miktar;
  MiktarBirimi? birim;
  bool kendiHatali = false;
  bool receteHatali = false;
  _Durum durum = _Durum.hatali;
}

/// Bir CSV satırını okuyan yardımcı; hataları rapora yazar.
final class _Satir {
  _Satir(this.d, this.dosya, this.csv);

  final _Dogrulayici d;
  final OkunanDosya dosya;
  final CsvSatiri csv;
  bool hatali = false;

  String _hucre(String sutun) {
    final i = dosya.sutunlar[sutun];
    if (i == null || i >= csv.hucreler.length) return '';
    return csv.hucreler[i];
  }

  bool get _virgul => dosya.tablo!.ondalikVirgul;

  void hata(String? sutun, String neden) {
    hatali = true;
    d._rapor.add(
      RaporSatiri(
        tur: dosya.tur!,
        dosya: dosya.ad,
        satir: csv.satirNo,
        sutun: sutun,
        durum: RaporDurumu.hatali,
        neden: neden,
      ),
    );
  }

  void atlandi(String? sutun, String neden) {
    d._rapor.add(
      RaporSatiri(
        tur: dosya.tur!,
        dosya: dosya.ad,
        satir: csv.satirNo,
        sutun: sutun,
        durum: RaporDurumu.atlandi,
        neden: neden,
      ),
    );
  }

  T? _al<T>(String sutun, Okunan<T> o) {
    final h = o.hata;
    if (h != null) hata(sutun, h);
    return o.deger;
  }

  String? kod(String sutun) => _al(sutun, kodOku(_hucre(sutun)));

  String? metin(
    String sutun, {
    bool zorunlu = false,
    required int enCok,
    bool satirli = false,
  }) =>
      _al(
        sutun,
        metinOku(
          _hucre(sutun),
          zorunlu: zorunlu,
          enCok: enCok,
          satirli: satirli,
        ),
      );

  T? liste<T extends Enum>(
    String sutun,
    List<T> degerler,
    String Function(T) ad, {
    required bool zorunlu,
    T? varsayilan,
  }) =>
      _al(
        sutun,
        listeOku(
          _hucre(sutun),
          degerler,
          ad,
          zorunlu: zorunlu,
          varsayilan: varsayilan,
        ),
      );

  double? sayi(
    String sutun, {
    bool zorunlu = false,
    required int ondalik,
    required double alt,
    required double ust,
    required String ornek,
    bool altHaric = false,
    bool ayiriciSerbest = false,
  }) =>
      _al(
        sutun,
        sayiOku(
          _hucre(sutun),
          virgul: ayiriciSerbest ? _hucre(sutun).contains(',') : _virgul,
          zorunlu: zorunlu,
          ondalikEnCok: ondalik,
          alt: alt,
          ust: ust,
          altHaric: altHaric,
          ornek: ornek,
        ),
      );

  MiktarBirimi? birim(String sutun) => _al(sutun, birimOku(_hucre(sutun)));

  int? tamSayi(
    String sutun, {
    required int alt,
    required int ust,
    required String ornek,
  }) =>
      _al(
        sutun,
        tamSayiOku(
          _hucre(sutun),
          virgul: _virgul,
          alt: alt,
          ust: ust,
          ornek: ornek,
        ),
      );

  bool? evetHayir(String sutun, {required bool varsayilan}) =>
      _al(sutun, evetHayirOku(_hucre(sutun), varsayilan: varsayilan));

  DateTime? tarih(String sutun) =>
      _al(sutun, tarihOku(_hucre(sutun), simdi: d.simdi));

  /// Son kapı: modelin `normallestir()`'i (form ve depo ile aynı kural).
  /// Buraya gelen satır normalde geçer; geçmezse hata olarak raporlanır.
  T? normallestir<T>(T Function() islem) {
    try {
      return islem();
    } on GecersizVeriHatasi catch (h) {
      hata(null, h.mesaj);
      return null;
    }
  }
}
