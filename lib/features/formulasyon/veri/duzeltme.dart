part of 'recete_ara.dart';

/// Düzeltme neden hesaplanamadı?
enum DuzeltmeEngeli {
  /// Bazın modeli yetersiz ([BazModeli.eksik]).
  modelYetersiz,

  /// Hedef, ölçüm ya da reçeteler farklı koşulda (ör. SCI yerine SCE).
  kosul,

  /// Denemedeki bir pigmenti model tanımıyor.
  pigment,

  /// Deneme ölçülmemiş ya da şarj miktarı yazılmamış.
  eksikBilgi,
}

/// Hazır şarja eklenecekler.
final class SarjEkleme {
  const SarjEkleme({
    required this.ekBazKg,
    required this.eklenecekler,
    required this.sonuc,
  });

  /// Şarj koyu ya da fazla renkliyse eklenecek ham baz; gerekmiyorsa 0.
  final double ekBazKg;

  /// Yalnız eklenecek gramlar; hepsi sıfırdan büyüktür.
  final List<({Pigment pigment, double gram})> eklenecekler;

  /// Ekledikten sonraki şarjın tamamı.
  final FormulSecenegi sonuc;
}

/// Tutmayan bir denemeden sonraki iki yol.
final class DuzeltmeSonucu {
  const DuzeltmeSonucu({this.engel, this.ekleme, this.yeniSarj});

  final DuzeltmeEngeli? engel;

  /// `null`: bu şarj makul bir eklemeyle kurtarılamıyor.
  final SarjEkleme? ekleme;

  /// Aynı miktarda baz için düzeltilmiş tam reçete.
  final FormulSecenegi? yeniSarj;
}

abstract final class _DuzeltmeAyari {
  /// Ekledikten sonra modelin öngördüğü fark en çok bu olmalı (hedef 2;
  /// arası gerçekteki sapmaya paydır).
  static const double tutma = 1.5;

  /// Şarj en çok bu katına büyütülür.
  static const double buyutmeEnCok = 3;

  /// Tek başına en yararlı şu kadar ek pigmentten ikililer de denenir.
  static const int ekAday = 6;
}

/// [deneme]nin ölçülen rengi ile modelin tahmini arasındaki gerçek sapmayı
/// kullanarak düzeltir. Karışımdan pigment çıkarılamaz: aynı şarjda
/// miktarlar yalnız artar; gerekirse ham baz eklenir.
Future<DuzeltmeSonucu> denemeyiDuzelt({
  required BazModeli model,
  required FormulasyonHedefi hedef,
  required ReceteDetayi deneme,
}) async {
  final km = model.km;
  final olcum = deneme.gecerliOlcum;
  final sarjKg = deneme.recete.partiMiktariKg;
  if (olcum == null || sarjKg == null || !(sarjKg > 0)) {
    return const DuzeltmeSonucu(engel: DuzeltmeEngeli.eksikBilgi);
  }
  if (km == null || model.eksik != null) {
    return const DuzeltmeSonucu(engel: DuzeltmeEngeli.modelYetersiz);
  }
  final arama = _Arama.hazirla(model, km, hedef);
  if (arama == null || olcum.kosullar.mod != km.duzen.mod) {
    return const DuzeltmeSonucu(engel: DuzeltmeEngeli.kosul);
  }
  final sira = {for (final (i, p) in model.pigmentler.indexed) p.id: i};
  final miktarlar = <int, double>{};
  for (final k in deneme.kalemler) {
    if (k.oranPhr <= 0) continue;
    final i = sira[k.pigment.id];
    if (i == null) return const DuzeltmeSonucu(engel: DuzeltmeEngeli.pigment);
    miktarlar.update(i, (t) => t + k.oranPhr, ifAbsent: () => k.oranPhr);
  }
  final p = miktarlar.keys.toList()..sort();
  final phr = [for (final i in p) miktarlar[i]!];
  final olculen = km.duzen.oku(
    reflektans: olcum.reflektans,
    lab: olcum.lab,
    kosullar: olcum.kosullar,
  );
  final tahmin = km.ksTahmin(p, phr);
  final Float64List kanal;
  if (olculen != null) {
    kanal = olculen;
  } else if (km.duzen.spektral) {
    // Sonucun yalnız L*a*b*'i var: tahmin edilen eğri ona çekilir.
    kanal = _egriyiCek(
      km.ksdenKanala(tahmin),
      olcum.lab,
      RenkAgirliklari.al(olcum.kosullar.isik, olcum.kosullar.gozlemci,
          KanalDuzeni.nmBas, KanalDuzeni.nmAdim, KanalDuzeni.nmSayisi),
    );
  } else {
    return const DuzeltmeSonucu(engel: DuzeltmeEngeli.kosul);
  }
  arama._sabitSapma = Float64List.fromList([
    for (var k = 0; k < kanal.length; k++)
      math
          .log(YuzeyDonusumu.ks(km.yuzey.ice(kanal[k])) /
              math.max(tahmin[k], 1e-9))
          .clamp(-3.0, 3.0),
  ]);
  arama._duzeltme = arama._sabitSapma;
  return arama._duzelt(
      p, phr, sarjKg, deltaE2000(arama.hedefLab, arama._lab(kanal)));
}

extension _Duzeltme on _Arama {
  bool _stokta(int i) =>
      model.pigmentler[i].stokta && !model.pigmentler[i].arsivlendi;

  Future<DuzeltmeSonucu> _duzelt(
      List<int> p, List<double> phr, double sarjKg, double fark) async {
    final nefes = Nefes();
    final ekler = [
      for (var i = 0; i < model.pigmentler.length; i++)
        if (!p.contains(i) &&
            _stokta(i) &&
            model.kullanim[i].sayi >= FormulasyonAyarlari.pigmentEnAz)
          i,
    ];

    /// Şarj [t] katına büyürken en iyi ekleme; [ek]: karışıma yeni giren
    /// pigmentler. Eldeki miktarlar alt sınırdır; stokta olmayan artamaz,
    /// hiçbir pigment bugüne kadar kullanılan en çok miktarı aşamaz.
    _Cozum? coz(double t, List<int> ek) {
      final alt = [for (final c in phr) c / t, for (final _ in ek) 0.0];
      final s = [...p, ...ek];
      if (s.isEmpty) return null;
      return _incelt(
        _Cozum(
            s,
            [
              for (var i = 0; i < p.length; i++) alt[i],
              for (final e in ek) model.kullanim[e].enAz,
            ],
            0),
        alt: alt,
        ust: [
          for (final (i, e) in s.indexed)
            _stokta(e) ? math.max(model.kullanim[e].enCok, alt[i]) : alt[i],
        ],
      );
    }

    Future<List<List<int>>> adayEkler(double t) async {
      final tekler = <(double, int)>[];
      for (final e in ekler) {
        final c = coz(t, [e]);
        if (c != null) tekler.add((c.deger, e));
        await nefes.al();
      }
      tekler.sort((x, y) {
        final d = x.$1.compareTo(y.$1);
        return d != 0 ? d : x.$2.compareTo(y.$2);
      });
      final iyi = [
        for (final (_, e) in tekler.take(_DuzeltmeAyari.ekAday)) e,
      ];
      return [
        const [],
        for (final e in iyi) [e],
        for (var i = 0; i < iyi.length; i++)
          for (var j = i + 1; j < iyi.length; j++) [iyi[i], iyi[j]],
      ];
    }

    Future<_Cozum?> enIyi(double t, List<List<int>> adaylar) async {
      final bulunan = <_Cozum>[];
      for (final ek in adaylar) {
        if (coz(t, ek) case final c?) bulunan.add(c);
        await nefes.al();
      }
      // Az sayıda yeni pigment yeğlenir (pigment başına 0,3 ΔE).
      double puan(_Cozum c) =>
          c.deger + _Ayar.pigmentKazanci * c.pigmentler.length;
      bulunan.sort((x, y) {
        final d = puan(x).compareTo(puan(y));
        return d != 0 ? d : x.anahtar.compareTo(y.anahtar);
      });
      return bulunan
              .where((c) => c.deger <= _DuzeltmeAyari.tutma)
              .firstOrNull ??
          bulunan.firstOrNull;
    }

    bool tutar(_Cozum? c) => c != null && c.deger <= _DuzeltmeAyari.tutma;

    var adaylar = await adayEkler(1);
    var t = 1.0;
    var cozum = await enIyi(1, adaylar);
    if (!tutar(cozum)) {
      const enCok = _DuzeltmeAyari.buyutmeEnCok;
      adaylar = await adayEkler(enCok);
      cozum = await enIyi(enCok, adaylar);
      if (tutar(cozum)) {
        // Tutan en küçük büyütme.
        var az = 1.0, cok = enCok;
        for (var tur = 0; tur < 8; tur++) {
          final orta = (az + cok) / 2;
          if (tutar(await enIyi(orta, adaylar))) {
            cok = orta;
          } else {
            az = orta;
          }
        }
        t = 1 + _bazYukariYuvarla((cok - 1) * sarjKg) / sarjKg;
        cozum = await enIyi(t, adaylar);
      }
    }
    final ekleme = tutar(cozum) ? _ekleme(p, phr, cozum!, t, sarjKg) : null;

    // Yeni şarj: miktarlar serbest; bir pigment eklenip bir pigment
    // çıkarılabilir.
    final stoktakiler = [
      for (final (i, e) in p.indexed)
        if (_stokta(e)) (e, phr[i]),
    ];
    final kumeler = <List<(int, double)>>[
      stoktakiler,
      for (final (i, _) in stoktakiler.indexed) [...stoktakiler]..removeAt(i),
      for (final e in ekler) [...stoktakiler, (e, model.kullanim[e].enAz)],
      for (final (i, _) in stoktakiler.indexed)
        for (final e in ekler)
          [...stoktakiler, (e, model.kullanim[e].enAz)]..removeAt(i),
    ];
    final yeniler = <String, _Cozum>{};
    void ekle(_Cozum? c) {
      if (c != null) yeniler[c.anahtar] = c;
    }

    _denemeBilesimi = (p, phr);
    for (final k in kumeler) {
      if (k.isEmpty) continue;
      _duzeltme = _sabitSapma;
      ekle(_incelt(_Cozum(
        [for (final (e, _) in k) e],
        [for (final (e, c) in k) math.min(c, _ust(e))],
        0,
      )));
      await nefes.al();
    }
    // Denemenin bir pigmenti artık kullanılamıyorsa bambaşka birleşimler de
    // gerekebilir.
    if (stoktakiler.length < p.length) {
      for (final c in await _tara([
        for (var i = 0; i < model.pigmentler.length; i++)
          if (_stokta(i) &&
              model.kullanim[i].sayi >= FormulasyonAyarlari.pigmentEnAz)
            i,
      ], nefes)) {
        _duzeltme = _sapma(c.pigmentler, c.phr);
        ekle(_incelt(c));
        await nefes.al();
      }
    }
    final ilkler = _sirala(yeniler.values).take(10).toList();
    yeniler.clear();
    for (final c in ilkler) {
      var son = c;
      for (var tur = 0; tur < 3; tur++) {
        _duzeltme = _sapma(son.pigmentler, son.phr);
        son = _incelt(son) ?? son;
        await nefes.al();
      }
      ekle(son);
    }
    final yeni = _sirala(yeniler.values)
        .map((c) => _secenek(c, sarjKg))
        .nonNulls
        .firstOrNull;
    // Denemenin kendisinden iyi olmayan reçete önerilmez.
    final ise = yeni != null &&
        yeni.tahminiDeltaE <= FormulasyonAyarlari.ortancaEnCok &&
        (yeni.tahminiDeltaE <= FormulasyonAyarlari.hedefDeltaE ||
            yeni.tahminiDeltaE < fark);
    return DuzeltmeSonucu(ekleme: ekleme, yeniSarj: ise ? yeni : null);
  }

  SarjEkleme? _ekleme(
      List<int> p, List<double> phr, _Cozum c, double t, double sarjKg) {
    final ekler = <({Pigment pigment, double gram})>[];
    final toplam = <double>[];
    final yeniKg = sarjKg * t;
    for (final (i, e) in c.pigmentler.indexed) {
      final eldeki = i < p.length ? phr[i] * sarjKg * 10 : 0.0;
      final ek = gramYuvarla(math.max(0, c.phr[i] * yeniKg * 10 - eldeki));
      if (ek > 0) ekler.add((pigment: model.pigmentler[e], gram: ek));
      toplam.add((eldeki + ek) / (yeniKg * 10));
    }
    final sonuc =
        _secenek(_Cozum(c.pigmentler, toplam, 0), yeniKg, yuvarla: false);
    if (sonuc == null) return null;
    ekler.sort((x, y) {
      final d = y.gram.compareTo(x.gram);
      return d != 0 ? d : x.pigment.kod.compareTo(y.pigment.kod);
    });
    return SarjEkleme(
      ekBazKg: _bazYukariYuvarla(yeniKg - sarjKg),
      eklenecekler: ekler,
      sonuc: sonuc,
    );
  }
}

/// Ek baz: 1 kg altında 10 g, 25 kg altında 100 g, üstünde yarım kg
/// basamağıyla yukarı.
double _bazYukariYuvarla(double kg) {
  if (kg < 1e-9) return 0;
  final carpan = kg < 1
      ? 100
      : kg < 25
          ? 10
          : 2;
  return (kg * carpan - 1e-6).ceil() / carpan;
}
