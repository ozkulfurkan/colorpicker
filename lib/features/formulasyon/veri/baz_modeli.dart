// Bir baz malzemenin renk modeli: reçetelerden öğrenme, dürüst doğrulama
// (her reçete sırayla dışarıda) ve pigment verisinin yeterliliği.
// Yöntem docs/FORMULASYON.md'de anlatılır.

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/features/formulasyon/veri/km_modeli.dart';
import 'package:renk_recetesi/features/olcumler/veri/olcum.dart';
import 'package:renk_recetesi/features/oneri/veri/recete_onerisi.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';

abstract final class FormulasyonAyarlari {
  /// Sınanabilen reçete bundan azsa öneri verilmez.
  static const int numuneEnAz = 12;

  /// Doğrulamada ortanca ΔE bundan büyükse öneri verilmez.
  static const double ortancaEnCok = 5;

  /// Bir pigment en az bu kadar reçetede geçmeden aramaya katılmaz.
  static const int pigmentEnAz = 2;

  /// Bundan az reçetede geçen pigmentin verisi "az" sayılır.
  static const int pigmentYeterli = 3;

  /// Pigmentin, diğerlerinden bağımsız değişen payı bundan azsa etkisi
  /// ayırt edilemez.
  static const double ayirtEsigi = 0.02;

  /// Tek pigmentli ya da beyazla karışık numunenin ağırlığı.
  static const double safAgirlik = 2;

  /// Dalga boyu verisi, ölçümlerin en az bu kadarında varsa kullanılır.
  static const double spektralPayi = 0.7;

  static const double hedefDeltaE = 2;
  static const List<YuzeySabitleri> yuzeyler = [
    (k1: 0, k2: 0),
    (k1: 0.04, k2: 0.4),
    (k1: 0.04, k2: 0.6),
  ];
  static const List<double> lambdalar = [1e-6, 1e-4, 1e-3, 1e-2];
}

/// Uzun hesabı küçük parçalara böler: web'de ayrı iş parçacığı olmadığı
/// için hesap, arada arayüze sıra verir. Sonucu etkilemez.
final class Nefes {
  final Stopwatch _saat = Stopwatch()..start();

  Future<void> al() async {
    if (_saat.elapsedMilliseconds < 8) return;
    await Future<void>.delayed(Duration.zero);
    _saat.reset();
  }
}

/// Modelin öğrendiği reçete ve doğrulama sonucu.
final class ModelNumunesi {
  ModelNumunesi._(this.detay, this.lab, this.km, this._grup);

  int _grup;

  final ReceteDetayi detay;

  /// Ölçülen renk (modelin koşullarında).
  final Lab lab;
  final KmNumune km;

  /// Aynı ya da neredeyse aynı bileşimler ve bir hedefin denemeleri aynı
  /// gruptadır: birlikte dışarıda bırakılır (yoksa ikizi eğitimde kalan
  /// reçete olduğundan iyi görünür) ve doğrulamada bir kez sayılır.
  int get grup => _grup;

  /// Kendisi dışarıdayken tahmin edilen ile ölçülen arasındaki ΔE2000;
  /// sınanamıyorsa (pigmenti başka reçetede yok) `null`.
  double? hata;
}

/// Doğrulama özeti.
final class DogrulamaOzeti {
  const DogrulamaOzeti({
    required this.sayi,
    required this.ortanca,
    required this.yuzde90,
    required this.tutanOran,
  });

  static DogrulamaOzeti? hesapla(Iterable<double> hatalar) {
    final s = [...hatalar]..sort();
    if (s.isEmpty) return null;
    return DogrulamaOzeti(
      sayi: s.length,
      ortanca: _dilim(s, 0.5),
      yuzde90: _dilim(s, 0.9),
      tutanOran: s.where((h) => h <= FormulasyonAyarlari.hedefDeltaE).length /
          s.length,
    );
  }

  /// Birbirinden bağımsız reçete (grup) sayısı.
  final int sayi;
  final double ortanca;

  /// Reçetelerin %90'ında hata en çok bu.
  final double yuzde90;

  /// ΔE ≤ 2 olanların oranı (0–1).
  final double tutanOran;

  /// Model ayarı seçiminde küçültülen değer.
  double get puan => ortanca + 0.5 * yuzde90;
}

double _dilim(List<double> sirali, double oran) {
  final t = (sirali.length - 1) * oran;
  final i = t.floor();
  if (i + 1 >= sirali.length) return sirali.last;
  return sirali[i] + (t - i) * (sirali[i + 1] - sirali[i]);
}

/// Verisi zayıf pigment.
final class ZayifPigment {
  const ZayifPigment(this.pigment, this.receteSayisi, [this.birlikte]);

  final Pigment pigment;
  final int receteSayisi;

  /// Doluysa: bu pigment hep bununla kullanılmış, etkileri ayrılamıyor.
  /// Boşsa verisi az ya da miktarı hiç değişmemiş.
  final Pigment? birlikte;
}

/// Öneri neden verilemiyor?
enum ModelEksigi { azRecete, hataBuyuk }

/// Öğrenilmiş baz modeli.
final class BazModeli {
  BazModeli._({
    required this.kosullar,
    required this.olculen,
    required this.farkliKosul,
    required this.numuneler,
    required this.pigmentler,
    required this.km,
    required this.dogrulama,
    required this.eskiYontem,
    required this.sapmaDuzeltmesi,
    required this.zayifPigmentler,
    required this.kullanim,
    required List<Float64List> sapmalar,
    required List<double> olcekler,
  })  : _sapmalar = sapmalar,
        _olcekler = olcekler;

  /// Renklerin karşılaştırıldığı koşullar.
  final OlcumKosullari kosullar;

  /// Bu bazda ölçümü ve pigmenti olan reçete sayısı.
  final int olculen;

  /// Farklı koşulda ölçüldüğü için kullanılamayanlar.
  final int farkliKosul;
  final List<ModelNumunesi> numuneler;

  /// Modeldeki pigmentler; sıra numarası katsayı sırasıdır.
  final List<Pigment> pigmentler;

  /// Hiç uygun numune yoksa `null`.
  final KmModeli? km;
  final DogrulamaOzeti? dogrulama;

  /// Aynı reçetelerde K4½ yöntemi (en yakın 4 reçetenin karışımı).
  final DogrulamaOzeti? eskiYontem;
  final bool sapmaDuzeltmesi;
  final List<ZayifPigment> zayifPigmentler;

  /// Pigment başına bugüne kadar kullanılan phr aralığı ve reçete sayısı.
  final List<({double enAz, double enCok, int sayi})> kullanim;
  final List<Float64List> _sapmalar;
  final List<double> _olcekler;

  /// Yalnız L\*a\*b\* ile öğrenildi.
  bool get dusukHassasiyet => km != null && !km!.duzen.spektral;

  /// Pigmenti başka reçetede geçmediği için sınanamayanlar.
  int get sinanamayan => numuneler.where((n) => n.hata == null).length;

  ModelEksigi? get eksik {
    final d = dogrulama;
    if (d == null || d.sayi < FormulasyonAyarlari.numuneEnAz) {
      return ModelEksigi.azRecete;
    }
    return d.ortanca > FormulasyonAyarlari.ortancaEnCok
        ? ModelEksigi.hataBuyuk
        : null;
  }

  bool zayif(Pigment p) => zayifPigmentler.any((z) => z.pigment.id == p.id);

  /// Bu renge yakın reçetelerde doğrulama hatası (en yakın 20).
  DogrulamaOzeti? beklenenHata(Lab lab) {
    final yakin = [
      for (final n in numuneler)
        if (n.hata case final h?) (deltaE2000(lab, n.lab), h, n.grup),
    ]..sort((x, y) => x.$1.compareTo(y.$1));
    final gruplar = <int>{};
    return DogrulamaOzeti.hesapla(
        yakin.where((e) => gruplar.add(e.$3)).take(20).map((e) => e.$2));
  }

  /// Bileşimin ölçülmüş en yakın reçeteye benzerliği (0–1).
  double destek(List<int> pigment, List<double> phr) {
    var enCok = 0.0;
    for (final n in numuneler) {
      enCok = math.max(enCok,
          _benzerlik(pigment, phr, n.km.pigmentler, n.km.phr, _olcekler));
    }
    return enCok;
  }

  /// İki bileşimin ne kadarı ortak pigmentlerden oluşuyor (0–1)? Miktarların
  /// değişmesi değil, pigmentin değişmesi düşürür.
  double ortakPigment(
      List<int> p1, List<double> c1, List<int> p2, List<double> c2) {
    var ortak = 0.0, tumu = 0.0;
    void ekle(List<int> p, List<double> c, List<int> oteki) {
      for (final (i, e) in p.indexed) {
        final x = c[i] / _olcekler[e];
        tumu += x;
        if (oteki.contains(e)) ortak += x;
      }
    }

    ekle(p1, c1, p2);
    ekle(p2, c2, p1);
    return tumu == 0 ? 0 : ortak / tumu;
  }

  /// Yakın reçetelerdeki model sapmasından ln(K/S) düzeltmesi; kapalıysa
  /// `null`.
  Float64List? duzeltme(Lab lab, List<int> pigment, List<double> phr) =>
      sapmaDuzeltmesi
          ? _duzeltme(numuneler, _sapmalar, _olcekler, lab, pigment, phr)
          : null;

  static Future<BazModeli> kur({
    required Iterable<ReceteDetayi> receteler,
    required OlcumKosullari kosullar,
  }) async {
    final nefes = Nefes();
    final sirali = [
      for (final r in receteler)
        if ((r.gecerliOlcum?.modeleDahil ?? false) &&
            r.kalemler.any((k) => k.oranPhr > 0))
          r,
    ]..sort((x, y) => x.recete.id.compareTo(y.recete.id));

    // Düzen: dalga boyu verisi yeterince yaygınsa o, değilse L*a*b*.
    final spektral = KanalDuzeni.spektral(kosullar.mod);
    final labDuzeni =
        KanalDuzeni.lab(kosullar.mod, kosullar.isik, kosullar.gozlemci);
    Float64List? oku(ReceteDetayi r, KanalDuzeni d) {
      final o = r.gecerliOlcum!;
      return d.oku(reflektans: o.reflektans, lab: o.lab, kosullar: o.kosullar);
    }

    int say(KanalDuzeni d) => sirali.where((r) => oku(r, d) != null).length;
    final spektralSayi = say(spektral), labSayi = say(labDuzeni);
    final duzen = spektralSayi > 0 &&
            spektralSayi >=
                math.max(
                  labSayi * FormulasyonAyarlari.spektralPayi,
                  math.min(labSayi, FormulasyonAyarlari.numuneEnAz),
                )
        ? spektral
        : labDuzeni;

    // Pigmentler kimlik sırasıyla.
    final uygun = [
      for (final r in sirali)
        if (oku(r, duzen) case final k?) (r, k),
    ];
    final harita = <String, Pigment>{
      for (final (r, _) in uygun)
        for (final k in r.kalemler)
          if (k.oranPhr > 0) k.pigment.id: k.pigment,
    };
    final kimlikler = harita.keys.toList()..sort();
    final sira = {for (final (i, id) in kimlikler.indexed) id: i};
    final pigmentler = [for (final id in kimlikler) harita[id]!];
    final p = pigmentler.length;

    final numuneler = <ModelNumunesi>[];
    for (final (r, kanal) in uygun) {
      final toplam = <int, double>{};
      for (final k in r.kalemler) {
        if (k.oranPhr <= 0) continue;
        toplam.update(sira[k.pigment.id]!, (t) => t + k.oranPhr,
            ifAbsent: () => k.oranPhr);
      }
      final idler = toplam.keys.toList()..sort();
      final renkli = idler
          .where((i) => pigmentler[i].renkAilesi != RenkAilesi.beyaz)
          .length;
      numuneler.add(ModelNumunesi._(
        r,
        duzen.lab(kanal, isik: kosullar.isik, gozlemci: kosullar.gozlemci),
        KmNumune(
          kanallar: kanal,
          pigmentler: idler,
          phr: [for (final i in idler) toplam[i]!],
          agirlik: idler.length == 1 || idler.length == 2 && renkli <= 1
              ? FormulasyonAyarlari.safAgirlik
              : 1,
        ),
        numuneler.length,
      ));
    }
    _grupla(numuneler);

    final kullanim = [
      for (var i = 0; i < p; i++) _kullanim(numuneler, i),
    ];
    final olcekler = [for (final k in kullanim) k.enCok];
    final zayiflar = _zayifPigmentler(numuneler, pigmentler, olcekler);
    BazModeli sonuc({
      KmModeli? km,
      DogrulamaOzeti? dogrulama,
      DogrulamaOzeti? eski,
      bool duzeltme = false,
      List<Float64List> sapmalar = const [],
    }) =>
        BazModeli._(
          kosullar: kosullar,
          olculen: sirali.length,
          farkliKosul: sirali.length - numuneler.length,
          numuneler: numuneler,
          pigmentler: pigmentler,
          km: km,
          dogrulama: dogrulama,
          eskiYontem: eski,
          sapmaDuzeltmesi: duzeltme,
          zayifPigmentler: zayiflar,
          kullanim: kullanim,
          sapmalar: sapmalar,
          olcekler: olcekler,
        );
    if (numuneler.isEmpty) return sonuc();

    // Aynı bileşimdekiler birlikte dışarıda bırakılır.
    final gruplar = <int, List<int>>{};
    for (final (i, n) in numuneler.indexed) {
      (gruplar[n.grup] ??= []).add(i);
    }
    final kumeler = gruplar.values.toList();
    final sinanabilir = List<bool>.filled(numuneler.length, false);
    // Pigmentin geçtiği gruplar: en az bir başka grupta da olmalı.
    final gecen = List.generate(p, (_) => <int>{});
    for (final n in numuneler) {
      for (final g in n.km.pigmentler) {
        gecen[g].add(n.grup);
      }
    }
    for (final (i, n) in numuneler.indexed) {
      sinanabilir[i] = kumeler.length > 1 &&
          n.km.pigmentler.every((g) => gecen[g].length > 1);
    }

    final kmler = [for (final n in numuneler) n.km];
    Lab renk(Float64List kanal) =>
        duzen.lab(kanal, isik: kosullar.isik, gozlemci: kosullar.gozlemci);

    // Yüzey sabitleri ve düzenlileştirme: beş parçalı sınama.
    final parcaSayisi = math.min(5, kumeler.length);
    KmModeli? enIyi;
    var enIyiPuan = double.infinity;
    for (final yuzey in FormulasyonAyarlari.yuzeyler) {
      for (final lambda in FormulasyonAyarlari.lambdalar) {
        final m = KmModeli.ogren(kmler,
            duzen: duzen, pigmentSayisi: p, yuzey: yuzey, lambda: lambda);
        await nefes.al();
        final hatalar = <(int, double)>[];
        for (var f = 0; f < parcaSayisi && parcaSayisi > 1; f++) {
          final disari = [
            for (var g = f; g < kumeler.length; g += parcaSayisi) ...kumeler[g],
          ];
          final x = m.dislayarak(disari);
          for (final i in disari) {
            if (!sinanabilir[i]) continue;
            final lab = renk(m.tahmin(kmler[i].pigmentler, kmler[i].phr, x));
            hatalar.add((numuneler[i].grup, deltaE2000(numuneler[i].lab, lab)));
          }
          await nefes.al();
        }
        final puan = _grupOzeti(hatalar)?.puan ?? 1e9;
        if (enIyi == null || puan < enIyiPuan) {
          enIyi = m;
          enIyiPuan = puan;
        }
      }
    }
    final km = enIyi!;

    // Her reçete sırayla dışarıda.
    final sapmalar =
        List.generate(numuneler.length, (_) => Float64List(duzen.kanalSayisi));
    final ksler = List<Float64List?>.filled(numuneler.length, null);
    final eskiHatalar = <(int, double)>[];
    for (final kume in kumeler) {
      final sinanan = kume.where((i) => sinanabilir[i]);
      if (sinanan.isEmpty) continue;
      final x = km.dislayarak(kume);
      for (final i in sinanan) {
        final ks = km.ksTahmin(kmler[i].pigmentler, kmler[i].phr, x);
        ksler[i] = ks;
        final olculen = km.olculenKs(i);
        for (var k = 0; k < ks.length; k++) {
          sapmalar[i][k] =
              math.log(olculen[k] / math.max(ks[k], 1e-9)).clamp(-2.0, 2.0);
        }
        final eski = _eskiYontemHatasi(numuneler, i, kume, km, x, renk);
        if (eski != null) eskiHatalar.add((numuneler[i].grup, eski));
      }
      await nefes.al();
    }
    final duz = <(int, double)>[], duzeltilmis = <(int, double)>[];
    for (var i = 0; i < numuneler.length; i++) {
      final ks = ksler[i];
      if (ks == null) continue;
      final lab = renk(km.ksdenKanala(ks));
      final grup = numuneler[i].grup;
      duz.add((grup, deltaE2000(numuneler[i].lab, lab)));
      final d = _duzeltme(
          numuneler, sapmalar, olcekler, lab, kmler[i].pigmentler, kmler[i].phr,
          haricGrup: grup);
      duzeltilmis.add(
          (grup, deltaE2000(numuneler[i].lab, renk(km.ksdenKanala(ks, d)))));
      await nefes.al();
    }
    final duzOzet = _grupOzeti(duz);
    final duzeltilmisOzet = _grupOzeti(duzeltilmis);
    final ac = duzOzet != null && duzeltilmisOzet!.puan < duzOzet.puan * 0.98;
    final hatalar = ac ? duzeltilmis : duz;
    var h = 0;
    for (var i = 0; i < numuneler.length; i++) {
      if (ksler[i] != null) numuneler[i].hata = hatalar[h++].$2;
    }
    return sonuc(
      km: km,
      dogrulama: ac ? duzeltilmisOzet : duzOzet,
      eski: _grupOzeti(eskiHatalar),
      duzeltme: ac,
      sapmalar: sapmalar,
    );
  }
}

/// Bileşimi bu orandan az ayrılan reçeteler ikiz sayılır.
const double _ikizOrani = 1.1;

/// Bağlı reçeteleri tek grup yapar: aynı hedefin denemeleri; aynı
/// pigmentlerin ~%10 yakın miktarları.
void _grupla(List<ModelNumunesi> numuneler) {
  final ust = List<int>.generate(numuneler.length, (i) => i);
  int kok(int i) {
    while (ust[i] != i) {
      i = ust[i] = ust[ust[i]];
    }
    return i;
  }

  void birlestir(int i, int j) {
    final a = kok(i), b = kok(j);
    ust[math.max(a, b)] = math.min(a, b);
  }

  bool ikiz(KmNumune x, KmNumune y) {
    for (var k = 0; k < x.phr.length; k++) {
      final oran = x.phr[k] / y.phr[k];
      if (oran > _ikizOrani || oran < 1 / _ikizOrani) return false;
    }
    return true;
  }

  final hedefler = <String, int>{};
  final kumeler = <String, List<int>>{};
  for (final (i, n) in numuneler.indexed) {
    if (n.detay.hedef?.id case final h?) {
      birlestir(i, hedefler.putIfAbsent(h, () => i));
    }
    final ayni = kumeler[n.km.pigmentler.join(',')] ??= [];
    for (final j in ayni) {
      if (ikiz(n.km, numuneler[j].km)) birlestir(i, j);
    }
    ayni.add(i);
  }
  for (final (i, n) in numuneler.indexed) {
    n._grup = kok(i);
  }
}

/// (grup, hata) listesinin özeti: her grup, ortanca hatasıyla bir kez.
DogrulamaOzeti? _grupOzeti(List<(int, double)> hatalar) {
  final gruplar = <int, List<double>>{};
  for (final (g, h) in hatalar) {
    (gruplar[g] ??= []).add(h);
  }
  return DogrulamaOzeti.hesapla(
      [for (final g in gruplar.values) _dilim(g..sort(), 0.5)]);
}

({double enAz, double enCok, int sayi}) _kullanim(
    List<ModelNumunesi> numuneler, int pigment) {
  var enAz = double.infinity, enCok = 0.0;
  var sayi = 0;
  for (final n in numuneler) {
    final j = n.km.pigmentler.indexOf(pigment);
    if (j < 0) continue;
    sayi++;
    enAz = math.min(enAz, n.km.phr[j]);
    enCok = math.max(enCok, n.km.phr[j]);
  }
  return (enAz: enAz, enCok: enCok, sayi: sayi);
}

/// Bileşim benzerliği (0–1): pigmentler kendi en büyük kullanımına bölünür.
double _benzerlik(List<int> p1, List<double> c1, List<int> p2, List<double> c2,
    List<double> olcek) {
  var ortak = 0.0, tumu = 0.0;
  for (var i = 0; i < p1.length; i++) {
    final a = c1[i] / olcek[p1[i]];
    final j = p2.indexOf(p1[i]);
    final b = j < 0 ? 0.0 : c2[j] / olcek[p1[i]];
    ortak += math.min(a, b);
    tumu += math.max(a, b);
  }
  for (var j = 0; j < p2.length; j++) {
    if (!p1.contains(p2[j])) tumu += c2[j] / olcek[p2[j]];
  }
  return tumu == 0 ? 0 : ortak / tumu;
}

Float64List _duzeltme(
  List<ModelNumunesi> numuneler,
  List<Float64List> sapmalar,
  List<double> olcekler,
  Lab lab,
  List<int> pigment,
  List<double> phr, {
  int? haricGrup,
}) {
  final sonuc = Float64List(sapmalar.isEmpty ? 0 : sapmalar.first.length);
  // Az ve uzak komşuda düzeltme sıfıra çekilir.
  var toplam = 0.5;
  for (final (i, n) in numuneler.indexed) {
    if (n.grup == haricGrup) continue;
    final benzer =
        _benzerlik(pigment, phr, n.km.pigmentler, n.km.phr, olcekler);
    if (benzer < 0.05) continue;
    final uzak = deltaE2000(lab, n.lab) / 6;
    final w = benzer * math.exp(-uzak * uzak);
    if (w < 1e-4) continue;
    toplam += w;
    for (var k = 0; k < sonuc.length; k++) {
      sonuc[k] += w * sapmalar[i][k];
    }
  }
  for (var k = 0; k < sonuc.length; k++) {
    sonuc[k] /= toplam;
  }
  return sonuc;
}

/// K4½ yönteminin [i]. rengin yerine önereceği reçete ile gerçek reçetenin
/// arasındaki renk farkı. İkisi de aynı modelle (i dışarıdayken) renge
/// çevrilir; böylece modelin kendi hatası iki tarafta birbirini götürür.
double? _eskiYontemHatasi(
  List<ModelNumunesi> numuneler,
  int i,
  List<int> disari,
  KmModeli km,
  List<Float64List> katsayi,
  Lab Function(Float64List) renk,
) {
  final hedef = numuneler[i].lab;
  final yakin = [
    for (final (j, n) in numuneler.indexed)
      if (!disari.contains(j)) (deltaE2000(hedef, n.lab), j),
  ]..sort((x, y) {
      final d = x.$1.compareTo(y.$1);
      return d != 0 ? d : x.$2.compareTo(y.$2);
    });
  if (yakin.length < OneriAyarlari.adayEnAz) return null;
  final komsular = [
    for (final (_, j) in yakin.take(OneriAyarlari.varsayilanKomsu))
      numuneler[j],
  ];
  final w = komsuKarisimi(hedef, [for (final n in komsular) n.lab]).agirliklar;
  final karisim = <int, double>{};
  for (final (k, n) in komsular.indexed) {
    for (var j = 0; j < n.km.phr.length; j++) {
      karisim.update(n.km.pigmentler[j], (t) => t + w[k] * n.km.phr[j],
          ifAbsent: () => w[k] * n.km.phr[j]);
    }
  }
  final idler = karisim.keys.toList()..sort();
  final gercek = numuneler[i].km;
  return deltaE2000(
    renk(km.tahmin(gercek.pigmentler, gercek.phr, katsayi)),
    renk(km.tahmin(idler, [for (final p in idler) karisim[p]!], katsayi)),
  );
}

/// Verisi az ya da etkisi başka bir pigmentten (veya bazdan) ayrılamayan
/// pigmentler; en çok kullanılan önce.
List<ZayifPigment> _zayifPigmentler(
  List<ModelNumunesi> numuneler,
  List<Pigment> pigmentler,
  List<double> olcekler,
) {
  final p = pigmentler.length, n = p + 1;
  // Son sütun baz (her reçetede 1).
  final g = Float64List(n * n);
  final sayi = List<int>.filled(p, 0);
  for (final u in numuneler) {
    final s = [...u.km.pigmentler, p];
    final d = [
      for (var j = 0; j < u.km.phr.length; j++)
        u.km.phr[j] / olcekler[u.km.pigmentler[j]],
      1.0,
    ];
    for (final i in u.km.pigmentler) {
      sayi[i]++;
    }
    for (var a = 0; a < s.length; a++) {
      for (var b = 0; b < s.length; b++) {
        g[s[a] * n + s[b]] += d[a] * d[b];
      }
    }
  }
  final ters = p == 0 ? null : _tersKose(g, n);
  final sonuc = <ZayifPigment>[];
  for (var i = 0; i < p; i++) {
    if (pigmentler[i].arsivlendi) continue;
    if (sayi[i] < FormulasyonAyarlari.pigmentYeterli) {
      sonuc.add(ZayifPigment(pigmentler[i], sayi[i]));
      continue;
    }
    final bagimsiz = 1 / (ters![i] * g[i * n + i]);
    if (bagimsiz >= FormulasyonAyarlari.ayirtEsigi) continue;
    // En benzer sütun; bazsa miktar hiç değişmemiş demektir.
    var es = -1;
    var enBenzer = -1.0;
    for (var j = 0; j < n; j++) {
      if (j == i) continue;
      final b = g[i * n + j] / math.sqrt(g[i * n + i] * g[j * n + j]);
      if (b > enBenzer) {
        enBenzer = b;
        es = j;
      }
    }
    sonuc.add(ZayifPigment(
        pigmentler[i], sayi[i], es >= 0 && es < p ? pigmentler[es] : null));
  }
  return sonuc
    ..sort((x, y) {
      if (x.pigment.stokta != y.pigment.stokta) {
        return x.pigment.stokta ? -1 : 1;
      }
      final s = y.receteSayisi.compareTo(x.receteSayisi);
      return s != 0 ? s : x.pigment.kod.compareTo(y.pigment.kod);
    });
}

/// Simetrik pozitif matrisin tersinin köşegeni (az düzenlileştirilmiş).
Float64List _tersKose(Float64List g, int n) {
  final a = Float64List.fromList(g);
  for (var i = 0; i < n; i++) {
    a[i * n + i] *= 1 + 1e-9;
    a[i * n + i] += 1e-12;
  }
  // Gauss–Jordan; pivotlar pozitif olduğundan yer değiştirme gerekmez.
  final ters = Float64List(n * n);
  for (var i = 0; i < n; i++) {
    ters[i * n + i] = 1;
  }
  for (var c = 0; c < n; c++) {
    final pivot = math.max(a[c * n + c], 1e-12);
    for (var k = 0; k < n; k++) {
      a[c * n + k] /= pivot;
      ters[c * n + k] /= pivot;
    }
    for (var r = 0; r < n; r++) {
      if (r == c) continue;
      final f = a[r * n + c];
      if (f == 0) continue;
      for (var k = 0; k < n; k++) {
        a[r * n + k] -= f * a[c * n + k];
        ters[r * n + k] -= f * ters[c * n + k];
      }
    }
  }
  return Float64List.fromList([for (var i = 0; i < n; i++) ters[i * n + i]]);
}
