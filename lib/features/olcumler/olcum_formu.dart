import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/core/veri/girdi_sinirlari.dart';
import 'package:renk_recetesi/features/olcumler/veri/olcum.dart';
import 'package:renk_recetesi/features/olcumler/veri/reflektans_coz.dart';
import 'package:renk_recetesi/features/pigmentler/sayi_bicimi.dart';
import 'package:renk_recetesi/features/renk_bul/veri/renk_bul.dart';

/// Ölçüm alanlarının durumu ve doğrulaması. Reçete formundaki bölüm ile
/// ölçüm ekranı aynı denetçiyi kullanır.
///
/// Hiçbir değer yazılmamışsa ([bos]) ölçüm yoktur; yalnız koşulların dolu
/// gelmesi ölçüm sayılmaz.
class OlcumFormu extends ChangeNotifier {
  OlcumFormu({
    CihazOlcum? olcum,
    OlcumVarsayilani? varsayilan,
    double? kalinlikMm,
  }) : _olcum = olcum {
    if (varsayilan != null) _varsayilan = varsayilan;
    if (olcum == null) {
      _varsayilaniKoy(varsayilan ?? const OlcumVarsayilani());
      final bugun = DateTime.now();
      _tarih = DateTime.utc(bugun.year, bugun.month, bugun.day);
      kalinlik.text = _yaz(kalinlikMm);
    } else {
      final g = olcum.girdi;
      final lab = g.lab;
      if (lab != null) {
        l.text = _yaz(lab.l);
        a.text = _yaz(lab.a);
        b.text = _yaz(lab.b);
      }
      final r = g.reflektans;
      if (r != null) {
        _dalgaBoyuAcik = true;
        dalgaBoyu.text = r.degerler.map(_yaz).join('\n');
        baslangicNm.text = '${r.baslangicNm}';
        adimNm.text = '${r.adimNm}';
        _oncekiMetin = dalgaBoyu.text;
        _yuzde = false; // kayıtta her zaman oran
      }
      _kosullar = g.kosullar;
      tekrar.text = '${g.kosullar.tekrar}';
      cihazAdi.text = g.cihazAdi ?? '';
      aciklik.text = _yaz(g.aciklikMm);
      kalinlik.text = _yaz(g.kalinlikMm);
      yogunluk.text = _yaz(g.yogunluk);
      _zemin = g.zemin;
      _tarih = g.tarih;
    }
    _ilkImza = _imza();
    for (final c in _denetciler) {
      c.addListener(notifyListeners);
    }
    dalgaBoyu.addListener(_dalgaBoyuDegisti);
  }

  final CihazOlcum? _olcum;

  final l = TextEditingController();
  final a = TextEditingController();
  final b = TextEditingController();
  final dalgaBoyu = TextEditingController();
  final baslangicNm = TextEditingController();
  final adimNm = TextEditingController();
  final yogunluk = TextEditingController();
  final kalinlik = TextEditingController();
  final aciklik = TextEditingController();
  final cihazAdi = TextEditingController();
  final tekrar = TextEditingController();

  final lOdak = FocusNode(debugLabel: 'olcumL');
  final aOdak = FocusNode(debugLabel: 'olcumA');
  final bOdak = FocusNode(debugLabel: 'olcumB');
  final dalgaBoyuOdak = FocusNode(debugLabel: 'dalgaBoyu');
  final yogunlukOdak = FocusNode(debugLabel: 'yogunluk');
  final tekrarOdak = FocusNode(debugLabel: 'tekrar');
  final aciklikOdak = FocusNode(debugLabel: 'aciklik');
  final kalinlikOdak = FocusNode(debugLabel: 'kalinlik');

  List<TextEditingController> get _denetciler => [
        l, a, b, dalgaBoyu, baslangicNm, adimNm, //
        yogunluk, kalinlik, aciklik, cihazAdi, tekrar,
      ];

  OlcumKosullari _kosullar = const OlcumKosullari();
  OlcumVarsayilani _varsayilan = const OlcumVarsayilani();
  OlcumZemini? _zemin;
  DateTime? _tarih;
  bool _dalgaBoyuAcik = false;
  bool _ayrintiAcik = false;

  String _oncekiMetin = '';
  int? _oncekiSayi;

  /// Değerler yüzde mi oran mı (kullanıcının seçimi ya da kayıt).
  bool? _yuzde;
  bool _zorunlu = false;
  late String _ilkImza;

  /// Kaydet'e basıldı: boş/hatalı ölçüm alanlarının hataları gösterilir.
  bool denendi = false;

  bool get yeni => _olcum == null;
  OlcumKosullari get kosullar => _kosullar;
  OlcumZemini? get zemin => _zemin;
  DateTime? get tarih => _tarih;
  bool get dalgaBoyuAcik => _dalgaBoyuAcik;
  bool get ayrintiAcik => _ayrintiAcik;

  set kosullar(OlcumKosullari k) => _degistir(() => _kosullar = k);
  set zemin(OlcumZemini? z) => _degistir(() => _zemin = z);
  set tarih(DateTime? t) => _degistir(() => _tarih = t);
  set ayrintiAcik(bool v) => _degistir(() => _ayrintiAcik = v);

  void _degistir(void Function() islem) {
    islem();
    notifyListeners();
  }

  void _varsayilaniKoy(OlcumVarsayilani v) {
    _varsayilan = v;
    _kosullar = v.kosullar;
    _zemin = v.zemin;
    tekrar.text = '${v.kosullar.tekrar}';
    cihazAdi.text = v.cihazAdi ?? '';
    aciklik.text = _yaz(v.aciklikMm);
  }

  /// Ayarlardaki varsayılan geç geldi: kullanıcı dokunmadıysa alanlar
  /// yenilenir.
  void varsayilanGeldi(OlcumVarsayilani v) {
    final dokunulmadi = !degisti;
    _varsayilan = v;
    if (yeni && dokunulmadi) {
      _varsayilaniKoy(v);
      _ilkImza = _imza();
    }
    notifyListeners();
  }

  bool get kosulFarkli => !_kosullar.karsilastirilabilir(_varsayilan.kosullar);

  void dalgaBoyunuAc() => _degistir(() => _dalgaBoyuAcik = true);

  void dalgaBoyunuKaldir() => _degistir(() {
        _dalgaBoyuAcik = false;
        dalgaBoyu.clear();
        baslangicNm.clear();
        adimNm.clear();
      });

  void _dalgaBoyuDegisti() {
    if (dalgaBoyu.text == _oncekiMetin) return; // yalnız imleç oynadı
    final onceki = _oncekiSayi ?? reflektansCoz(_oncekiMetin).degerSayisi;
    final yeni = reflektansCoz(dalgaBoyu.text);
    _oncekiMetin = dalgaBoyu.text;
    _oncekiSayi = yeni.degerSayisi;
    // Bir değer düzeltildiyse aralık ve birim korunur; başka bir veri
    // yapıştırıldıysa yeniden anlaşılır.
    if (yeni.degerSayisi == onceki && !yeni.aralikMetinden) return;
    _yuzde = null;
    baslangicNm.clear();
    adimNm.clear();
  }

  /// Değerlerin birimi sorulsun mu?
  bool get birimSorulsun =>
      cozum?.hata == ReflektansHatasi.birimBelirsiz ||
      _yuzde != null && !_dalgaBoyuBos && degisti;
  bool? get yuzde => _yuzde;
  set yuzde(bool? v) => _degistir(() => _yuzde = v);

  static String _yaz(double? v) {
    if (v == null) return '';
    // Tam değer korunur (düzenlemede yuvarlama olmaz).
    final m = v == v.roundToDouble() ? '${v.toInt()}' : '$v';
    return m.replaceAll('.', ',');
  }

  String _imza() => [
        for (final c in _denetciler) c.text.trim(),
        _kosullar.isik.name,
        '${_kosullar.gozlemci}',
        _kosullar.mod.name,
        '${_zemin?.name}',
        '$_tarih',
      ].join('\u0001');

  /// Alanlar açılıştakinden farklı mı?
  bool get degisti => _imza() != _ilkImza;

  bool get _labBos => [l, a, b].every((c) => c.text.trim().isEmpty);
  bool get labBos => _labBos;
  bool get _dalgaBoyuBos => dalgaBoyu.text.trim().isEmpty;

  /// Ölçüm değeri yazılmamış.
  bool get bos => _labBos && _dalgaBoyuBos && yogunluk.text.trim().isEmpty;

  ReflektansCozumu? _cozum;
  Object? _cozumAnahtari;

  /// Yapıştırılan metnin çözümü; kutu boşsa `null`.
  ReflektansCozumu? get cozum {
    if (_dalgaBoyuBos) return null;
    final anahtar = (
      (dalgaBoyu.text, baslangicNm.text, adimNm.text, _yuzde),
      (_lab, _kosullar.isik, _kosullar.gozlemci),
    );
    if (anahtar != _cozumAnahtari) {
      _cozumAnahtari = anahtar;
      _cozum = reflektansCoz(
        dalgaBoyu.text,
        baslangicNm: int.tryParse(baslangicNm.text.trim()),
        adimNm: int.tryParse(adimNm.text.trim()),
        yuzde: _yuzde,
        cihazLab: _lab,
        isik: _kosullar.isik,
        gozlemci: _kosullar.gozlemci,
      );
    }
    return _cozum;
  }

  /// İlk dalga boyu ve adım alanları gösterilsin mi?
  bool get aralikSorulsun =>
      cozum != null &&
      (cozum!.hata == ReflektansHatasi.aralikBilinmiyor ||
          !cozum!.aralikMetinden && degisti && baslangicNm.text.isNotEmpty);

  String? labHatasi(LabBileseni bilesen) {
    if (_labBos) {
      if (!denendi || !_dalgaBoyuBos || bilesen != LabBileseni.l) return null;
      if (yogunluk.text.trim().isNotEmpty) return Metinler.yalnizYogunluk;
      return _zorunlu ? Metinler.olcumDegeriYok : null;
    }
    final metin = switch (bilesen) {
      LabBileseni.l => l,
      LabBileseni.a => a,
      LabBileseni.b => b,
    }
        .text;
    if (metin.trim().isEmpty) {
      return denendi ? Metinler.labDegerGirin(bilesen.ad) : null;
    }
    final v = _labSayisi(metin);
    if (v == null) return Metinler.labSayiGecersiz;
    if (v >= bilesen.enAz && v <= bilesen.enCok) return null;
    return bilesen == LabBileseni.l
        ? Metinler.labLAralik
        : Metinler.labAbAralik(bilesen.ad);
  }

  static double? _labSayisi(String metin) {
    final v = double.tryParse(_noktali(metin));
    return v != null && v.isFinite ? v : null;
  }

  static String _noktali(String s) =>
      s.trim().replaceAll('\u2212', '-').replaceAll(',', '.');

  Lab? get _lab {
    if (_labBos) return null;
    final (vl, va, vb) = (
      _labSayisi(l.text),
      _labSayisi(a.text),
      _labSayisi(b.text),
    );
    if (vl == null || va == null || vb == null) return null;
    final lab = Lab(vl, va, vb);
    return lab.aralikta ? lab : null;
  }

  String? get dalgaBoyuHatasi {
    final c = cozum;
    return switch (c?.hata) {
      null => null,
      ReflektansHatasi.bos => Metinler.dalgaBoyuSayiYok,
      ReflektansHatasi.sayiDegil =>
        Metinler.dalgaBoyuSayiDegil(c!.ayrinti ?? ''),
      ReflektansHatasi.virgulBelirsiz => Metinler.dalgaBoyuVirgulBelirsiz,
      ReflektansHatasi.azDeger => Metinler.dalgaBoyuAz(c!.degerSayisi),
      ReflektansHatasi.aralikBilinmiyor =>
        Metinler.dalgaBoyuAralikSor(c!.degerSayisi),
      ReflektansHatasi.birimBelirsiz => Metinler.dalgaBoyuBirimSor,
      ReflektansHatasi.sinirDisi => Metinler.dalgaBoyuSinirDisi,
    };
  }

  /// Dalga boyundan hesaplanan renk.
  Lab? get hesaplanan => cozum?.reflektans
      ?.lab(isik: _kosullar.isik, gozlemci: _kosullar.gozlemci);

  /// Cihazın L*a*b*'i ile hesaplanan arasındaki fark, 0,5'ten büyükse.
  double? get hesapFarkiUyarisi {
    final (l, h) = (_lab, hesaplanan);
    if (l == null || h == null) return null;
    final de = deltaE2000(l, h);
    return de > OlcumSinirlari.hesapFarkiEnCok ? de : null;
  }

  String? get yogunlukHatasi =>
      _sayiHatasi(yogunluk, yogunlukDenetle, Metinler.yogunlukGecersiz);
  String? get aciklikHatasi =>
      _sayiHatasi(aciklik, aciklikDenetle, Metinler.aciklikGecersiz);
  String? get kalinlikHatasi =>
      _sayiHatasi(kalinlik, numuneKalinligiDenetle, Metinler.kalinlikGecersiz);
  String? get tekrarHatasi {
    final n = int.tryParse(tekrar.text.trim());
    return n == null || n < 1 || n > OlcumSinirlari.tekrarEnCok
        ? Metinler.tekrarGecersiz
        : null;
  }

  static String? _sayiHatasi(
    TextEditingController c,
    String? Function(double?) denetle,
    String gecersiz,
  ) {
    if (c.text.trim().isEmpty) return null;
    final v = fiyatCoz(c.text);
    return v == null ? gecersiz : denetle(v);
  }

  /// Ayrıntı bölümündeki ilk hata (kapalıysa açılması gerekir).
  bool get _ayrintiHatasi =>
      aciklikHatasi != null || kalinlikHatasi != null || tekrarHatasi != null;

  FocusNode? get ayrintiHatasininOdagi => tekrarHatasi != null
      ? tekrarOdak
      : aciklikHatasi != null
          ? aciklikOdak
          : kalinlikHatasi != null
              ? kalinlikOdak
              : null;

  /// Alanlar kaydedilebilir mi? Değilse hatalar görünür olur ve odaklanacak
  /// alan döner. Boş ölçüm geçerlidir ([zorunlu] değilse).
  FocusNode? dogrula({bool zorunlu = false}) {
    denendi = true;
    _zorunlu = zorunlu;
    if (_ayrintiHatasi && !(bos && !zorunlu)) _ayrintiAcik = true;
    notifyListeners();
    if (bos && !zorunlu) return null;
    for (final (bilesen, odak) in [
      (LabBileseni.l, lOdak),
      (LabBileseni.a, aOdak),
      (LabBileseni.b, bOdak),
    ]) {
      if (labHatasi(bilesen) != null) return odak;
    }
    if (_labBos && _dalgaBoyuBos) return lOdak;
    if (dalgaBoyuHatasi != null) return dalgaBoyuOdak;
    if (yogunlukHatasi != null) return yogunlukOdak;
    return ayrintiHatasininOdagi;
  }

  /// Doğrulanmış alanlardan girdi ([dogrula] `null` döndükten sonra).
  OlcumGirdisi girdi({String? yeniId, double? kalinlikMm}) => OlcumGirdisi(
        id: _olcum?.id ?? yeniId,
        lab: _lab,
        reflektans: cozum?.reflektans,
        kosullar: _kosullar.copyWith(tekrar: int.parse(tekrar.text.trim())),
        aciklikMm: fiyatCoz(aciklik.text),
        cihazAdi: cihazAdi.text,
        kalinlikMm: fiyatCoz(kalinlik.text) ?? kalinlikMm,
        yogunluk: fiyatCoz(yogunluk.text),
        zemin: _zemin,
        tarih: _tarih,
        beklenen: _olcum?.guncellemeZamani,
      );

  @override
  void dispose() {
    for (final c in _denetciler) {
      c.dispose();
    }
    for (final o in [
      lOdak, aOdak, bOdak, dalgaBoyuOdak, yogunlukOdak, //
      tekrarOdak, aciklikOdak, kalinlikOdak,
    ]) {
      o.dispose();
    }
    super.dispose();
  }
}

/// Hatalı alana odaklanır ve görünür yapar. Koşullar bölümü yeni açıldıysa
/// alan bir sonraki karede çizilir.
void olcumAlaninaOdaklan(FocusNode odak) {
  void git() {
    odak.requestFocus();
    final alan = odak.context;
    if (alan != null) Scrollable.ensureVisible(alan, alignment: 0.1);
  }

  if (odak.context != null) git();
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (odak.context != null) git();
  });
}
