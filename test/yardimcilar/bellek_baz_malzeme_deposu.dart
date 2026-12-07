import 'dart:async';

import 'package:renk_recetesi/core/veri/kimlik.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/core/veri/zaman.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme_deposu.dart';

/// Testler için örnek baz malzeme.
BazMalzeme ornekBazMalzeme({
  String? id,
  required String kod,
  String ad = 'TPR',
  BazMalzemeTipi tip = BazMalzemeTipi.tpr,
  String? notlar,
  bool arsivlendi = false,
}) {
  final zaman = DateTime.utc(2026, 12, 6, 9);
  return BazMalzeme(
    id: id ?? 'id-$kod',
    kod: kod,
    ad: ad,
    tip: tip,
    notlar: notlar,
    arsivlendi: arsivlendi,
    olusturmaZamani: zaman,
    guncellemeZamani: zaman,
  );
}

/// Bellekte çalışan sahte [BazMalzemeDeposu]. Drift kullanmaz; akışları
/// zamanlayıcısızdır (widget testlerinde bekleyen Timer kalmaz). Zaman
/// alanları ve denetim sırası Drift deposuyla aynıdır (B-209).
///
/// Drift deposundan farklı olarak **tohumsuz** başlar: Drift veritabanı ilk
/// açılışta beş baz malzeme tohumlar, bu depo yalnız [baslangic] ile gelir.
/// Sözleşme testleri bu yüzden kayıt sayısını göreli denetler.
class BellekBazMalzemeDeposu implements BazMalzemeDeposu {
  BellekBazMalzemeDeposu([List<BazMalzeme> baslangic = const []])
      : _kayitlar = {for (final b in baslangic) b.id: b};

  final Map<String, BazMalzeme> _kayitlar;
  final StreamController<void> _degisti = StreamController<void>.broadcast();

  /// Zaman kaynağı (Drift deposundaki `saat` gibi); UTC milisaniyeye
  /// kırpılarak yazılır.
  DateTime Function() saat = DateTime.now;

  DateTime _simdi() => milisaniyeyeKirp(saat());

  /// `true` ise `izle` hata ile biter.
  bool izleHatasi = false;

  /// `true` ise `ekle` / `guncelle` beklenmeyen hata atar.
  bool kayitHatasi = false;

  /// `true` ise `arsivle` hata atar.
  bool arsivleHatasi = false;

  /// Deponun şu anki içeriği (kimliğe göre).
  BazMalzeme? kayit(String id) => _kayitlar[id];

  /// Koda göre kayıt.
  BazMalzeme? kodla(String kod) {
    for (final b in _kayitlar.values) {
      if (b.kod == kod) return b;
    }
    return null;
  }

  List<BazMalzeme> _sirali(bool arsivlilerDahil) => [
        for (final b in _kayitlar.values)
          if (arsivlilerDahil || !b.arsivlendi) b,
      ]..sort((a, b) => a.kod.compareTo(b.kod));

  void _bildir() => _degisti.add(null);

  @override
  Future<List<BazMalzeme>> listele({bool arsivlilerDahil = false}) async =>
      _sirali(arsivlilerDahil);

  @override
  Stream<List<BazMalzeme>> izle({bool arsivlilerDahil = false}) async* {
    if (izleHatasi) throw StateError('test: izle hatası');
    yield _sirali(arsivlilerDahil);
    await for (final _ in _degisti.stream) {
      yield _sirali(arsivlilerDahil);
    }
  }

  @override
  Future<BazMalzeme?> getir(String id) async => _kayitlar[id];

  void _kodBosMu(String kod, {String? haricId}) {
    final mevcut = kodla(kod);
    if (mevcut != null && mevcut.id != haricId) throw KodZatenVarHatasi(kod);
  }

  @override
  Future<BazMalzeme> ekle(BazMalzemeGirdisi girdi, {String? id}) async {
    if (kayitHatasi) throw StateError('test: kayıt hatası');
    final g = girdi.normallestir();
    final kimlik = id ?? yeniKimlik();
    final mevcut = _kayitlar[kimlik];
    if (mevcut != null) return mevcut;
    _kodBosMu(g.kod);
    final simdi = _simdi();
    final b = _yeni(kimlik, g,
        arsivlendi: false, olusturma: simdi, guncelleme: simdi);
    _kayitlar[b.id] = b;
    _bildir();
    return b;
  }

  @override
  Future<BazMalzeme> guncelle(
    String id,
    BazMalzemeGirdisi girdi, {
    DateTime? beklenen,
  }) async {
    if (kayitHatasi) throw StateError('test: kayıt hatası');
    final eski = _kayitlar[id];
    if (eski == null) throw KayitBulunamadiHatasi();
    beklenenZamaniDenetle(eski.guncellemeZamani, beklenen);
    final g = girdi.normallestir();
    _kodBosMu(g.kod, haricId: id);
    final b = _yeni(id, g,
        arsivlendi: eski.arsivlendi,
        olusturma: eski.olusturmaZamani,
        guncelleme: _simdi());
    _kayitlar[id] = b;
    _bildir();
    return b;
  }

  @override
  Future<void> arsivle(String id) async {
    if (arsivleHatasi) throw StateError('test: arşivleme hatası');
    _arsivDurumu(id, arsivlendi: true);
  }

  @override
  Future<void> arsivdenCikar(String id) async {
    _arsivDurumu(id, arsivlendi: false);
  }

  void _arsivDurumu(String id, {required bool arsivlendi}) {
    final b = _kayitlar[id];
    if (b == null) throw KayitBulunamadiHatasi();
    _kayitlar[id] = BazMalzeme(
      id: b.id,
      kod: b.kod,
      ad: b.ad,
      tip: b.tip,
      notlar: b.notlar,
      arsivlendi: arsivlendi,
      olusturmaZamani: b.olusturmaZamani,
      guncellemeZamani: _simdi(),
    );
    _bildir();
  }

  BazMalzeme _yeni(
    String id,
    BazMalzemeGirdisi g, {
    required bool arsivlendi,
    required DateTime olusturma,
    required DateTime guncelleme,
  }) {
    return BazMalzeme(
      id: id,
      kod: g.kod,
      ad: g.ad,
      tip: g.tip,
      notlar: g.notlar,
      arsivlendi: arsivlendi,
      olusturmaZamani: olusturma,
      guncellemeZamani: guncelleme,
    );
  }
}
