// Hedef renge pigment ve gram arama (docs/FORMULASYON.md "Reçete arama").
//
// Hedefin K/S'si bilinince karışım denklemi phr'lere göre doğrusaldır:
//   Σ c_p·(K_p − q·S_p) = q − K_baz
// Bütün 1, 2, 3 pigmentli birleşimler (ve en iyilerden büyütülen 4 ve 5
// pigmentliler) bu hızlı denklemle sıralanır; en iyiler gerçek renk
// hesabıyla inceltilir.

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/features/formulasyon/veri/baz_modeli.dart';
import 'package:renk_recetesi/features/formulasyon/veri/hedef.dart';
import 'package:renk_recetesi/features/formulasyon/veri/km_modeli.dart';
import 'package:renk_recetesi/features/formulasyon/veri/nnls.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';

part 'duzeltme.dart';

/// Reçetedeki bir pigment.
final class FormulKalemi {
  const FormulKalemi({
    required this.pigment,
    required this.gram,
    required this.phr,
    required this.aralik,
    required this.azVeri,
  });

  final Pigment pigment;

  /// Şarj için tartılacak miktar (yuvarlanmış).
  final double gram;

  /// Yuvarlanmış gramın karşılığı.
  final double phr;

  /// Bu bazda bugüne kadar kullanılan phr aralığı.
  final ({double enAz, double enCok}) aralik;

  /// Verisi az ya da etkisi başka pigmentten ayrılamıyor.
  final bool azVeri;

  bool get aralikDisi => phr < aralik.enAz * 0.95 || phr > aralik.enCok * 1.05;
}

/// Önerilen reçete.
final class FormulSecenegi {
  const FormulSecenegi({
    required this.kalemler,
    required this.istenenLab,
    required this.tahminiLab,
    required this.tahminiDeltaE,
    required this.beklenen,
    required this.isiklar,
    required this.maliyet,
    required this.dayanaklar,
    required this.destek,
  });

  /// Gramı çok olandan aza.
  final List<FormulKalemi> kalemler;

  /// Ölçülmüş en yakın reçeteye benzerlik (0–1).
  final double destek;

  /// Hedef, [tahminiLab] ile aynı ışıkta.
  final Lab istenenLab;
  final Lab tahminiLab;

  /// Yuvarlanmış gramlarla modelin hedefe uzaklığı.
  final double tahminiDeltaE;

  /// Gerçekte beklenen fark: doğrulama hatası ve [tahminiDeltaE] birlikte.
  final ({double ortanca, double yuzde90}) beklenen;

  /// Başka ışıklar altında hedefle fark (dalga boyu verisi varsa).
  final List<({Isik isik, double deltaE})> isiklar;

  /// 1 kg karışımdaki pigment tutarı (TL); fiyatı eksik pigment varsa
  /// `null`.
  final double? maliyet;

  /// Hedefe yakın, ortak pigmentli reçeteler ve hedefe ΔE'leri.
  final List<({ReceteDetayi detay, double deltaE})> dayanaklar;

  double get toplamGram => kalemler.fold(0, (t, k) => t + k.gram);
}

/// Terazide tartılabilir basamak: 1 g altında 0,01; 100 g altında 0,1;
/// üstünde 1 g.
double gramYuvarla(double gram) {
  final carpan = gram < 1
      ? 100
      : gram < 100
          ? 10
          : 1;
  return (gram * carpan).round() / carpan;
}

/// Hedefe en yakın ölçülmüş reçeteler (veri yetersizken de gösterilir).
List<({ReceteDetayi detay, double deltaE})> enYakinOlculenler(
  Iterable<ReceteDetayi> receteler,
  FormulasyonHedefi hedef, {
  int sayi = 3,
}) {
  final liste = [
    for (final r in receteler)
      if (r.gecerliOlcum?.labKosulda(hedef.kosullar) case final lab?)
        (detay: r, deltaE: deltaE2000(hedef.lab, lab)),
  ]..sort((x, y) {
      final d = x.deltaE.compareTo(y.deltaE);
      return d != 0 ? d : x.detay.recete.id.compareTo(y.detay.recete.id);
    });
  return liste.take(sayi).toList();
}

abstract final class _Ayar {
  static const int secenekEnCok = 3;
  static const int pigmentEnCok = 5;

  /// Yeni pigment ΔE'yi en az bu kadar azaltmalı.
  static const double pigmentKazanci = 0.3;

  /// Bu kadar yakın seçenekler eşit sayılır; ucuzu öne geçer.
  static const double esitlik = 0.1;

  /// Ölçülmüş reçetelere benzemeyen bileşimde model daha çok yanılır: hem
  /// sıralamada hem yazılan beklentide doğrulama hatası
  /// 1 + sayı·(1 − benzerlik)² ile büyütülür. Sayılar, uydurma dünyalarda
  /// önerinin "basılmış" rengiyle karşılaştırılarak seçildi. Küçük tutulursa
  /// açık renklerde beyazsız, birkaç gramlık reçeteler öne geçer.
  static const double uzaklikEgri = 3;
  static const double tabanLab = 1.3;
  static const double uzaklikLab = 8;

  /// En iyiden bu kadar kötü seçenek gösterilmez.
  static const double secenekFarki = 2;

  /// Kullanılan en büyük phr'nin bu katından fazlası denenmez.
  static const double phrTasmasi = 1.5;

  /// Dalga boyu eğrisinin uyumu (başka ışıkta da tutsun diye) küçük
  /// ağırlıkla katılır: %1 yansıma farkı ≈ 0,3 ΔE.
  static const double egriAgirligi = 0.3;

  /// Kullanılan phr aralığının dışındaki her pigmentin sıralamadaki cezası
  /// (ΔE): denenmemiş miktarda model daha az güvenilirdir.
  static const double aralikCezasi = 0.3;
  static const int incelt = 14;

  /// Hızlı taramada benzerliği hesaplanan birleşim (boy başına).
  static const int benzerlikBakilan = 400;
  static const int buyut = 40;

  /// Aramanın bileşiminden de başladığı en yakın ölçülmüş reçete.
  static const int yakinReceteden = 10;
}

/// [model]e göre [hedef] için en çok üç reçete; [sarjKg] baz malzeme
/// miktarıdır. Model yetersizse ([BazModeli.eksik]), hedef modelin
/// koşullarına çevrilemiyorsa ya da bulunan bileşimler ölçülmüş reçetelere
/// çok uzaksa boş döner.
Future<List<FormulSecenegi>> receteAra({
  required BazModeli model,
  required FormulasyonHedefi hedef,
  required double sarjKg,
  bool Function(Pigment)? stokta,
}) async {
  final km = model.km;
  if (km == null || model.eksik != null || !(sarjKg > 0)) return const [];
  final arama = _Arama.hazirla(model, km, hedef);
  if (arama == null) return const [];
  final uygun = stokta ?? (p) => p.stokta && !p.arsivlendi;
  final adaylar = [
    for (var i = 0; i < model.pigmentler.length; i++)
      if (uygun(model.pigmentler[i]) &&
          model.kullanim[i].sayi >= FormulasyonAyarlari.pigmentEnAz)
        i,
  ];
  if (adaylar.isEmpty) return const [];
  return arama.ara(adaylar, sarjKg);
}

class _Cozum {
  _Cozum(this.pigmentler, this.phr, this.deger);

  final List<int> pigmentler;
  final List<double> phr;
  double deger;

  String get anahtar => ([...pigmentler]..sort()).join(',');
}

class _Arama {
  _Arama._(this.model, this.km, this.hedef, this.hedefKanal, this.egriVar)
      : isik = hedef.kosullar.isik,
        gozlemci = hedef.kosullar.gozlemci;

  static _Arama? hazirla(
      BazModeli model, KmModeli km, FormulasyonHedefi hedef) {
    if (hedef.kosullar.mod != km.duzen.mod) return null;
    final kanal = km.duzen.oku(
      reflektans: hedef.reflektans,
      lab: hedef.lab,
      kosullar: hedef.kosullar,
    );
    if (kanal != null) {
      return _Arama._(model, km, hedef, kanal, km.duzen.spektral);
    }
    if (!km.duzen.spektral) return null;
    return _Arama._(model, km, hedef, _egriTahmini(model, hedef), false);
  }

  final BazModeli model;
  final KmModeli km;
  final FormulasyonHedefi hedef;
  final Float64List hedefKanal;

  /// Hedefin dalga boyu eğrisi ölçülmüş mü?
  final bool egriVar;
  final Isik isik;
  final int gozlemci;

  late final RenkAgirliklari? _agirlik = km.duzen.spektral
      ? RenkAgirliklari.al(isik, gozlemci, KanalDuzeni.nmBas,
          KanalDuzeni.nmAdim, KanalDuzeni.nmSayisi)
      : null;
  late final Lab hedefLab =
      egriVar || !km.duzen.spektral ? _lab(hedefKanal) : hedef.lab;

  /// Hedef, reçetelerin karşılaştırıldığı koşulda: komşular, sapma
  /// düzeltmesi ve beklenen hata bununla bulunur.
  late final Lab modelLab = km.duzen.lab(hedefKanal,
      isik: model.kosullar.isik, gozlemci: model.kosullar.gozlemci);

  /// ΔE2000'in hedef çevresindeki ölçüsü: ΔE² ≈ |U·ΔLab|².
  late final List<double> _u = _yerelOlcu(hedefLab);

  /// Bu aramada kullanılan ln(K/S) düzeltmesi.
  Float64List? _duzeltme;

  /// Denemede ölçülen gerçek sapma (duzeltme.dart); varsa hep bu kullanılır.
  Float64List? _sabitSapma;

  /// Verilirse denemenin sapması, bileşim ona benzediği ölçüde kullanılır:
  /// başka pigmentlerle basılan renk aynı sapmayı göstermez.
  (List<int>, List<double>)? _denemeBilesimi;

  double? _denemeyeBenzerlik(List<int> p, List<double> phr) {
    final d = _denemeBilesimi;
    return d == null ? null : model.ortakPigment(p, phr, d.$1, d.$2);
  }

  Float64List? _sapma(List<int> p, List<double> phr) {
    final sabit = _sabitSapma;
    if (sabit == null) return model.duzeltme(modelLab, p, phr);
    final w = _denemeyeBenzerlik(p, phr);
    if (w == null) return sabit;
    final genel = model.duzeltme(modelLab, p, phr);
    return Float64List.fromList([
      for (var k = 0; k < sabit.length; k++)
        w * sabit[k] + (1 - w) * (genel?[k] ?? 0),
    ]);
  }

  Lab _lab(List<double> r) => km.duzen.lab(r, isik: isik, gozlemci: gozlemci);

  (double, double, double) _oran(List<double> r) =>
      _agirlik?.oran(r) ?? (r[0], r[1], r[2]);

  double _k(int kanal, int p) => km.katsayilar[kanal][1 + p];
  double _s(int kanal, int p) => km.katsayilar[kanal][1 + km.pigmentSayisi + p];

  int get _satir => 3 + (egriVar ? hedefKanal.length : 0);

  /// Kanal değişiminin (dR) artık vektörüne katkısı.
  void _projekte(List<double> dR, List<double> oran, Float64List cikti) {
    double ox, oy, oz;
    final a = _agirlik;
    if (a == null) {
      (ox, oy, oz) = (dR[0], dR[1], dR[2]);
    } else {
      (ox, oy, oz) = a.oran(dR);
    }
    final fx = _labTurevi(oran[0]) * ox;
    final fy = _labTurevi(oran[1]) * oy;
    final fz = _labTurevi(oran[2]) * oz;
    _uUygula(116 * fy, 500 * (fx - fy), 200 * (fy - fz), cikti);
    if (egriVar) {
      final w = 100 * _Ayar.egriAgirligi / math.sqrt(dR.length);
      for (var k = 0; k < dR.length; k++) {
        cikti[3 + k] = w * dR[k];
      }
    }
  }

  void _uUygula(double l, double a, double b, Float64List cikti) {
    cikti[0] = _u[0] * l + _u[1] * a + _u[2] * b;
    cikti[1] = _u[3] * a + _u[4] * b;
    cikti[2] = _u[5] * b;
  }

  Future<List<FormulSecenegi>> ara(List<int> adaylar, double sarjKg) async {
    final nefes = Nefes();
    final havuz = <String, _Cozum>{};
    final adayListesi = [...await _tara(adaylar, nefes), ..._yakindan(adaylar)];
    for (final c in adayListesi) {
      final i = _incelt(c);
      if (i == null) continue;
      final eski = havuz[i.anahtar];
      if (eski == null || _cozumPuani(i) < _cozumPuani(eski)) {
        havuz[i.anahtar] = i;
      }
      await nefes.al();
    }
    if (havuz.isEmpty) return const [];

    // Yakın reçetelerin sapmasıyla düzeltme: sapma, bulunan bileşime
    // bağlı olduğundan en iyi çözümlerde yeniden hesaplanır.
    if (model.sapmaDuzeltmesi) {
      final ilk = _sirala(havuz.values).take(10).toList();
      havuz.clear();
      for (final c in ilk) {
        var son = c;
        for (var tur = 0; tur < 3; tur++) {
          _duzeltme = _sapma(son.pigmentler, son.phr);
          son = _incelt(son) ?? son;
          await nefes.al();
        }
        havuz[son.anahtar] = son;
      }
      _duzeltme = null;
    }

    // Gereksiz pigmenti at: çıkarınca puan kötüleşmiyorsa yeri yok. Yalnız
    // ΔE'ye bakılmaz; yoksa açık renkte beyaz da atılır ve geriye modelin
    // hiç görmediği birkaç gramlık bir reçete kalır.
    final sade = <String, _Cozum>{};
    for (final c in _sirala(havuz.values).take(10)) {
      var son = c;
      while (son.pigmentler.length > 1) {
        _Cozum? kucuk;
        var kucukPuan = double.infinity;
        for (var j = 0; j < son.pigmentler.length; j++) {
          _duzeltme = _sapma(son.pigmentler, son.phr);
          final d = _incelt(_Cozum(
            [...son.pigmentler]..removeAt(j),
            [...son.phr]..removeAt(j),
            0,
          ));
          if (d == null) continue;
          final p = _cozumPuani(d);
          if (kucuk == null || p < kucukPuan) (kucuk, kucukPuan) = (d, p);
        }
        await nefes.al();
        if (kucuk == null || kucukPuan >= _cozumPuani(son)) break;
        son = kucuk;
      }
      sade[son.anahtar] = son;
    }

    final secenekler = <FormulSecenegi>[];
    final anahtarlar = <String>{};
    for (final c in _sirala(sade.values)) {
      final s = _secenek(c, sarjKg);
      if (s == null) continue;
      final kimlik = ([for (final k in s.kalemler) k.pigment.id]..sort());
      if (anahtarlar.add(kimlik.join(','))) secenekler.add(s);
    }
    secenekler.sort(_karsilastir);
    if (secenekler.isEmpty) return const [];
    final esik = secenekler.first.tahminiDeltaE + _Ayar.secenekFarki;
    return secenekler
        .where((s) => s.tahminiDeltaE <= esik)
        .take(_Ayar.secenekEnCok)
        .toList();
  }

  double _puan(double deltaE, int pigment, int aralikDisi, double destek) =>
      deltaE +
      _Ayar.pigmentKazanci * pigment +
      _Ayar.aralikCezasi * aralikDisi +
      model.dogrulama!.ortanca * (_uzaklikCarpani(destek) - 1);

  /// Doğrulama hatası, ölçülmüş reçetelere benzerliğe göre kaç katına çıkar?
  double _uzaklikCarpani(double destek) {
    final uzaklik = 1 - destek;
    return km.duzen.spektral
        ? 1 + _Ayar.uzaklikEgri * uzaklik * uzaklik
        : _Ayar.tabanLab + _Ayar.uzaklikLab * uzaklik * uzaklik;
  }

  double _cozumPuani(_Cozum c) => _puan(
        c.deger,
        c.pigmentler.length,
        [
          for (var i = 0; i < c.phr.length; i++)
            if (_aralikTasmasi(c.pigmentler[i], c.phr[i]).abs() > 0.05) i,
        ].length,
        model.destek(c.pigmentler, c.phr),
      );

  int _karsilastir(FormulSecenegi x, FormulSecenegi y) {
    // Basamaklama: eşitlik geçişli olsun (sıralama belirlenimci kalsın).
    int basamak(FormulSecenegi s) => (_puan(s.tahminiDeltaE, s.kalemler.length,
                s.kalemler.where((k) => k.aralikDisi).length, s.destek) /
            _Ayar.esitlik)
        .round();
    final b = basamak(x).compareTo(basamak(y));
    if (b != 0) return b;
    final m =
        (x.maliyet ?? double.infinity).compareTo(y.maliyet ?? double.infinity);
    if (m != 0) return m;
    final d = x.tahminiDeltaE.compareTo(y.tahminiDeltaE);
    if (d != 0) return d;
    String a(FormulSecenegi s) => s.kalemler.map((k) => k.pigment.id).join(',');
    return a(x).compareTo(a(y));
  }

  List<_Cozum> _sirala(Iterable<_Cozum> c) => [...c]..sort((x, y) {
      final d = _cozumPuani(x).compareTo(_cozumPuani(y));
      return d != 0 ? d : x.anahtar.compareTo(y.anahtar);
    });

  /// Rengi hedefe en yakın ölçülmüş reçetelerin bileşimleri de başlangıçtır:
  /// hızlı denklem küçük miktarları kayırır, bunları kaçırabilir.
  List<_Cozum> _yakindan(List<int> adaylar) {
    final yakin = [
      for (final n in model.numuneler)
        if (n.km.pigmentler.every(adaylar.contains))
          (deltaE2000(modelLab, n.lab), n),
    ]..sort((x, y) {
        final d = x.$1.compareTo(y.$1);
        return d != 0
            ? d
            : x.$2.detay.recete.id.compareTo(y.$2.detay.recete.id);
      });
    return [
      for (final (d, n) in yakin.take(_Ayar.yakinReceteden))
        _Cozum(n.km.pigmentler, n.km.phr, d),
    ];
  }

  /// Doğrusallaştırılmış denklemle birleşimleri sıralar.
  Future<List<_Cozum>> _tara(List<int> adaylar, Nefes nefes) async {
    final n = adaylar.length, m = _satir, kanal = hedefKanal.length;
    final (ox, oy, oz) = _oran(hedefKanal);
    final oran = [ox, oy, oz];
    final a = <Float64List>[];
    final t = Float64List(m);
    final q = Float64List(kanal), egim = Float64List(kanal);
    final gecici = Float64List(kanal);
    for (var k = 0; k < kanal; k++) {
      q[k] = YuzeyDonusumu.ks(km.yuzey.ice(hedefKanal[k]));
      egim[k] = km.yuzey.disa(q[k]).$2;
      gecici[k] = egim[k] * (q[k] - km.katsayilar[k][0]);
    }
    _projekte(gecici, oran, t);
    for (final p in adaylar) {
      for (var k = 0; k < kanal; k++) {
        gecici[k] = egim[k] * (_k(k, p) - q[k] * _s(k, p));
      }
      final v = Float64List(m);
      _projekte(gecici, oran, v);
      a.add(v);
    }
    double carp(Float64List x, Float64List y) {
      var s = 0.0;
      for (var i = 0; i < m; i++) {
        s += x[i] * y[i];
      }
      return s;
    }

    final g = Float64List(n * n), h = Float64List(n);
    for (var i = 0; i < n; i++) {
      h[i] = carp(a[i], t);
      for (var j = 0; j < n; j++) {
        g[i * n + j] = carp(a[i], a[j]);
      }
      g[i * n + i] = g[i * n + i] * (1 + 1e-9) + 1e-12;
    }
    final tt = carp(t, t);
    final ust = [
      for (final p in adaylar) model.kullanim[p].enCok * _Ayar.phrTasmasi,
    ];

    // Alışılmış miktar: kullanılan aralığın (geometrik) ortası.
    final alisilmis = [
      for (final p in adaylar)
        math.sqrt(model.kullanim[p].enAz * model.kullanim[p].enCok),
    ];

    _Cozum? coz(List<int> s) {
      final b = s.length;
      final gs = Float64List(b * b), hs = Float64List(b);
      for (var i = 0; i < b; i++) {
        hs[i] = h[s[i]];
        for (var j = 0; j < b; j++) {
          gs[i * b + j] = g[s[i] * n + s[j]];
        }
      }
      // Bütün miktarlar birlikte azalırken renk az değişir (örtücü beyazla
      // bazın rengi benzer). Denklem o zaman beyazı sıfırlayabilir;
      // alışılmış miktara hafif çekme, birleşimin elenmesini önler.
      const w = _Ayar.aralikCezasi * _Ayar.aralikCezasi;
      final cekmeG = Float64List.fromList(gs), cekmeH = Float64List.fromList(hs);
      for (var i = 0; i < b; i++) {
        final t = alisilmis[s[i]];
        cekmeG[i * b + i] += w / (t * t);
        cekmeH[i] += w / t;
      }
      final x = negatifsizCoz(cekmeG, cekmeH);
      for (var i = 0; i < b; i++) {
        // Sıfır kalan pigment: daha küçük birleşim zaten denendi. Tek
        // pigment ise en az kullanımından denenir (ulaşılamayan renkte de
        // en yakın sonuç bulunsun).
        if (x[i] <= 0) {
          if (b > 1) return null;
          x[i] = model.kullanim[adaylar[s[i]]].enAz;
        }
        x[i] = math.min(x[i], ust[s[i]]);
      }
      var deger = tt;
      for (var i = 0; i < b; i++) {
        deger -= 2 * hs[i] * x[i];
        for (var j = 0; j < b; j++) {
          deger += gs[i * b + j] * x[i] * x[j];
        }
      }
      return _Cozum(s, x, deger);
    }

    int sirala(_Cozum x, _Cozum y) {
      final d = x.deger.compareTo(y.deger);
      return d != 0 ? d : x.anahtar.compareTo(y.anahtar);
    }

    final sonuc = <_Cozum>[];
    var onceki = <_Cozum>[];
    for (var boy = 1; boy <= math.min(_Ayar.pigmentEnCok, n); boy++) {
      final bulunan = <_Cozum>[];
      // Üçe kadar hepsi; pigment çoksa ve sonrasında en iyileri büyüt.
      final hepsi = boy <= 2 || boy == 3 && n <= 40;
      if (hepsi) {
        final s = List<int>.generate(boy, (i) => i);
        while (true) {
          final c = coz([...s]);
          if (c != null) bulunan.add(c);
          await nefes.al();
          var i = boy - 1;
          while (i >= 0 && s[i] == n - boy + i) {
            i--;
          }
          if (i < 0) break;
          s[i]++;
          for (var j = i + 1; j < boy; j++) {
            s[j] = s[j - 1] + 1;
          }
        }
      } else {
        final gorulen = <String>{};
        for (final o in onceki.take(_Ayar.buyut)) {
          for (var p = 0; p < n; p++) {
            if (o.pigmentler.contains(p)) continue;
            final s = [...o.pigmentler, p]..sort();
            if (!gorulen.add(s.join(','))) continue;
            final c = coz(s);
            if (c != null) bulunan.add(c);
          }
          await nefes.al();
        }
      }
      bulunan.sort(sirala);
      onceki = bulunan;
      // Renge en iyi uyanlar, ölçülmüş reçetelere benzerlikle birlikte
      // sıralanır; yoksa benzemeyenler listeyi doldurup güvenilir bileşimi
      // dışarıda bırakır.
      final benzerler = <(double, _Cozum)>[];
      for (final c in bulunan.take(_Ayar.benzerlikBakilan)) {
        final p = [for (final i in c.pigmentler) adaylar[i]];
        benzerler.add((
          _puan(math.sqrt(math.max(0, c.deger)), 0, 0, model.destek(p, c.phr)),
          _Cozum(p, c.phr, c.deger),
        ));
        await nefes.al();
      }
      benzerler.sort((x, y) {
        final d = x.$1.compareTo(y.$1);
        return d != 0 ? d : sirala(x.$2, y.$2);
      });
      sonuc.addAll(benzerler.take(_Ayar.incelt).map((e) => e.$2));
    }
    return sonuc;
  }

  /// Tahmini kanal değerleri ve phr'lere göre türevleri.
  (Float64List, List<Float64List>) _turevli(List<int> p, List<double> c) {
    final n = hedefKanal.length;
    final r = Float64List(n);
    final d = [for (final _ in p) Float64List(n)];
    for (var k = 0; k < n; k++) {
      final x = km.katsayilar[k];
      var pay = x[0], payda = 1.0;
      for (var j = 0; j < p.length; j++) {
        pay += c[j] * _k(k, p[j]);
        payda += c[j] * _s(k, p[j]);
      }
      final f = _duzeltme == null ? 1.0 : math.exp(_duzeltme![k]);
      final q = pay / payda;
      final (deger, egim) = km.yuzey.disa(q * f);
      r[k] = deger;
      for (var j = 0; j < p.length; j++) {
        d[j][k] = egim * f * (_k(k, p[j]) - q * _s(k, p[j])) / payda;
      }
    }
    return (r, d);
  }

  /// Kullanılan aralığın dışına taşma, ln(phr) olarak (içindeyse 0).
  double _aralikTasmasi(int p, double c) {
    final k = model.kullanim[p];
    return c < k.enAz
        ? math.log(c / k.enAz)
        : c > k.enCok
            ? math.log(c / k.enCok)
            : 0;
  }

  double _deltaE(List<int> p, List<double> c) =>
      deltaE2000(hedefLab, _lab(_turevli(p, c).$1));

  double _ust(int p) => model.kullanim[p].enCok * _Ayar.phrTasmasi;

  /// Gerçek renk hesabıyla Levenberg–Marquardt; bir pigment sıfırlanırsa
  /// `null` (küçük birleşim ayrıca denenir). [alt] ve [ust]: phr sınırları.
  _Cozum? _incelt(_Cozum ilk, {List<double>? alt, List<double>? ust}) {
    final p = ilk.pigmentler, b = p.length, m = _satir;
    ust ??= [for (final i in p) _ust(i)];
    alt ??= List.filled(b, 0);
    (double, Float64List, Float64List, List<Float64List>) hesap(
        List<double> c) {
      final (r, d) = _turevli(p, c);
      final e = Float64List(m);
      final lab = _lab(r);
      _uUygula(lab.l - hedefLab.l, lab.a - hedefLab.a, lab.b - hedefLab.b, e);
      if (egriVar) {
        final w = 100 * _Ayar.egriAgirligi / math.sqrt(r.length);
        for (var k = 0; k < r.length; k++) {
          e[3 + k] = w * (r[k] - hedefKanal[k]);
        }
      }
      var t = 0.0;
      for (final v in e) {
        t += v * v;
      }
      for (var i = 0; i < b; i++) {
        final tasma = _Ayar.aralikCezasi * _aralikTasmasi(p[i], c[i]);
        t += tasma * tasma;
      }
      return (t, r, e, d);
    }

    var c = [...ilk.phr];
    var (deger, r, e, d) = hesap(c);
    var lm = 1e-3;
    for (var tur = 0; tur < 15; tur++) {
      final (ox, oy, oz) = _oran(r);
      final oran = [ox, oy, oz];
      // Değişkenler ln(phr) ölçeğinde: birimler ve pozitiflik korunur.
      final j = [
        for (var i = 0; i < b; i++)
          () {
            final v = Float64List(m);
            _projekte(d[i], oran, v);
            for (var s = 0; s < m; s++) {
              v[s] *= c[i];
            }
            return v;
          }(),
      ];
      final g = Float64List(b * b), h = Float64List(b);
      for (var x = 0; x < b; x++) {
        for (var s = 0; s < m; s++) {
          h[x] -= j[x][s] * e[s];
        }
        for (var y = 0; y < b; y++) {
          for (var s = 0; s < m; s++) {
            g[x * b + y] += j[x][s] * j[y][s];
          }
        }
        final tasma = _aralikTasmasi(p[x], c[x]);
        if (tasma != 0) {
          const w = _Ayar.aralikCezasi * _Ayar.aralikCezasi;
          g[x * b + x] += w;
          h[x] -= w * tasma;
        }
      }
      // Sınırda duran ve dışarı itilen pigment bu adımda sabit kalır.
      for (var x = 0; x < b; x++) {
        if (h[x] < 0 && c[x] <= alt[x] || h[x] > 0 && c[x] >= ust[x]) {
          for (var y = 0; y < b; y++) {
            g[x * b + y] = g[y * b + x] = 0;
          }
          g[x * b + x] = 1;
          h[x] = 0;
        }
      }
      var ilerledi = false;
      for (var deneme = 0; deneme < 6; deneme++) {
        final adim = _coz(g, h, b, lm);
        final yeni = [
          for (var i = 0; i < b; i++)
            (c[i] * math.exp(adim[i].clamp(-1.0, 1.0))).clamp(alt[i], ust[i]),
        ];
        final s = hesap(yeni);
        if (s.$1 < deger) {
          final kazanc = deger - s.$1;
          c = yeni;
          (deger, r, e, d) = s;
          lm = math.max(lm / 5, 1e-9);
          ilerledi = kazanc > 1e-8;
          break;
        }
        lm *= 5;
      }
      if (!ilerledi) break;
    }
    // En büyük kullanımının binde biri: pigment sıfırlanmış.
    for (var i = 0; i < b; i++) {
      if (c[i] >= model.kullanim[p[i]].enCok * 1e-3) continue;
      if (b > 1) return null;
      c[i] = model.kullanim[p[i]].enCok * 1e-3;
    }
    return _Cozum(p, c, _deltaE(p, c));
  }

  FormulSecenegi? _secenek(_Cozum c, double sarjKg, {bool yuvarla = true}) {
    final sarjGram = sarjKg * 1000;
    final p = <int>[], phr = <double>[], gram = <double>[];
    for (var i = 0; i < c.phr.length; i++) {
      final ham = c.phr[i] * sarjGram / 100;
      final g = yuvarla ? gramYuvarla(ham) : ham;
      if (g <= 0) continue;
      p.add(c.pigmentler[i]);
      gram.add(g);
      phr.add(g * 100 / sarjGram);
    }
    if (p.isEmpty) return null;
    _duzeltme = _sapma(p, phr);
    final kanal = _turevli(p, phr).$1;
    final de = _deltaE(p, phr);
    _duzeltme = _sabitSapma;
    final lab = _lab(kanal);

    final toplamPhr = phr.fold<double>(0, (t, v) => t + v);
    double? maliyet = 0;
    for (var i = 0; i < p.length; i++) {
      final f = model.pigmentler[p[i]].kgFiyati;
      maliyet = f == null || maliyet == null
          ? null
          : maliyet + f * phr[i] / (100 + toplamPhr);
    }
    final dayanaklar = [
      for (final n in model.numuneler)
        if (n.km.pigmentler.any(p.contains))
          (detay: n.detay, deltaE: deltaE2000(modelLab, n.lab)),
    ]..sort((x, y) {
        final d = x.deltaE.compareTo(y.deltaE);
        return d != 0 ? d : x.detay.recete.id.compareTo(y.detay.recete.id);
      });
    final hata = model.beklenenHata(modelLab)!;
    final benzer = _denemeyeBenzerlik(p, phr);
    final destek = model.destek(p, phr);
    final carpan = _uzaklikCarpani(destek);
    // Modelin bilmediği bölge: yanıltmaktansa öneri verilmez. Denemeden
    // düzeltirken o bölgede bir ölçüm vardır.
    if ((_sabitSapma == null || (benzer ?? 1) < 0.5) &&
        hata.ortanca * carpan > FormulasyonAyarlari.ortancaEnCok) {
      return null;
    }
    double birlikte(double h) => math.sqrt(h * h * carpan * carpan + de * de);
    final sira = List<int>.generate(p.length, (i) => i)
      ..sort((x, y) {
        final d = gram[y].compareTo(gram[x]);
        return d != 0
            ? d
            : model.pigmentler[p[x]].kod.compareTo(model.pigmentler[p[y]].kod);
      });
    return FormulSecenegi(
      kalemler: [
        for (final i in sira)
          FormulKalemi(
            pigment: model.pigmentler[p[i]],
            gram: gram[i],
            phr: phr[i],
            aralik: (
              enAz: model.kullanim[p[i]].enAz,
              enCok: model.kullanim[p[i]].enCok,
            ),
            azVeri: model.zayif(model.pigmentler[p[i]]),
          ),
      ],
      destek: destek,
      istenenLab: hedefLab,
      tahminiLab: lab,
      tahminiDeltaE: de,
      beklenen: (
        ortanca: birlikte(hata.ortanca),
        yuzde90: birlikte(hata.yuzde90),
      ),
      isiklar: [
        if (egriVar)
          for (final i in const [Isik.a, Isik.tl84])
            (
              isik: i,
              deltaE: deltaE2000(
                km.duzen.lab(hedefKanal, isik: i, gozlemci: gozlemci),
                km.duzen.lab(kanal, isik: i, gozlemci: gozlemci),
              ),
            ),
      ],
      maliyet: maliyet,
      dayanaklar: dayanaklar.take(3).toList(),
    );
  }
}

double _labTurevi(double t) => t > RenkSabitleri.epsilon
    ? 1 / (3 * math.pow(t, 2 / 3))
    : RenkSabitleri.kappa / 116;

/// ΔE2000² ≈ ΔLabᵀ·M·ΔLab; M'nin üst üçgen çarpanı [u00,u01,u02,u11,u12,u22].
List<double> _yerelOlcu(Lab t) {
  const h = 0.5;
  double kare(double l, double a, double b) {
    // İki yönün ortalaması: simetrik ve tek noktadaki kırılmaya dayanıklı.
    final x = deltaE2000(t, Lab(t.l + l * h, t.a + a * h, t.b + b * h));
    final y = deltaE2000(t, Lab(t.l - l * h, t.a - a * h, t.b - b * h));
    return (x * x + y * y) / (2 * h * h);
  }

  final ll = kare(1, 0, 0), aa = kare(0, 1, 0), bb = kare(0, 0, 1);
  final la = (kare(1, 1, 0) - ll - aa) / 2;
  final lb = (kare(1, 0, 1) - ll - bb) / 2;
  final ab = (kare(0, 1, 1) - aa - bb) / 2;
  final u00 = math.sqrt(math.max(ll, 0.01));
  final u01 = la / u00, u02 = lb / u00;
  final u11 = math.sqrt(math.max(aa - u01 * u01, 0.01));
  final u12 = (ab - u01 * u02) / u11;
  final u22 = math.sqrt(math.max(bb - u02 * u02 - u12 * u12, 0.01));
  return [u00, u01, u02, u11, u12, u22];
}

/// (G + λ·köşegen)·x = h; küçük boyutlu, simetrik.
Float64List _coz(Float64List g, Float64List h, int n, double lambda) {
  final a = Float64List.fromList(g);
  final x = Float64List.fromList(h);
  for (var i = 0; i < n; i++) {
    a[i * n + i] = a[i * n + i] * (1 + lambda) + 1e-12;
  }
  for (var c = 0; c < n; c++) {
    final pivot = math.max(a[c * n + c], 1e-14);
    for (var r = c + 1; r < n; r++) {
      final f = a[r * n + c] / pivot;
      for (var k = c; k < n; k++) {
        a[r * n + k] -= f * a[c * n + k];
      }
      x[r] -= f * x[c];
    }
  }
  for (var c = n - 1; c >= 0; c--) {
    for (var k = c + 1; k < n; k++) {
      x[c] -= a[c * n + k] * x[k];
    }
    x[c] /= math.max(a[c * n + c], 1e-14);
  }
  return x;
}

/// Hedefin yalnız L\*a\*b\*'i varken makul bir dalga boyu eğrisi: en yakın
/// reçetenin eğrisi, rengi tam hedefe gelene kadar düzgünce kaydırılır.
Float64List _egriTahmini(BazModeli model, FormulasyonHedefi hedef) {
  final k = hedef.kosullar;
  final n = KanalDuzeni.nmSayisi;
  final a = RenkAgirliklari.al(
      k.isik, k.gozlemci, KanalDuzeni.nmBas, KanalDuzeni.nmAdim, n);
  ModelNumunesi? yakin;
  var enAz = double.infinity;
  for (final u in model.numuneler) {
    final d = deltaE2000(hedef.lab, a.lab(u.km.kanallar));
    if (d < enAz) {
      enAz = d;
      yakin = u;
    }
  }
  return _egriyiCek(yakin!.km.kanallar, hedef.lab, a);
}

/// [baslangic] eğrisini, rengi [lab] olana kadar en az değişiklikle kaydırır.
Float64List _egriyiCek(List<double> baslangic, Lab lab, RenkAgirliklari a) {
  final n = baslangic.length;
  final r = Float64List.fromList(baslangic);
  final (hx, hy, hz) = labdanOranlar(lab);
  for (var tur = 0; tur < 8; tur++) {
    final (x, y, z) = a.oran(r);
    // En küçük değişiklik: r += Wᵀ·(W·D·Wᵀ)⁻¹·fark, D = r(1−r)+küçük.
    final w = [
      [for (var i = 0; i < n; i++) a.x[i] / a.beyaz.x],
      [for (var i = 0; i < n; i++) a.y[i] / a.beyaz.y],
      [for (var i = 0; i < n; i++) a.z[i] / a.beyaz.z],
    ];
    final d = [for (final v in r) math.max(v * (1 - v), 0.002)];
    final g = Float64List(9);
    for (var i = 0; i < 3; i++) {
      for (var j = 0; j < 3; j++) {
        for (var s = 0; s < n; s++) {
          g[i * 3 + j] += w[i][s] * d[s] * w[j][s];
        }
      }
    }
    final c = _coz(g, Float64List.fromList([hx - x, hy - y, hz - z]), 3, 0);
    for (var s = 0; s < n; s++) {
      final fark = c[0] * w[0][s] + c[1] * w[1][s] + c[2] * w[2][s];
      r[s] = (r[s] + d[s] * fark).clamp(0.001, 0.999);
    }
  }
  return r;
}
