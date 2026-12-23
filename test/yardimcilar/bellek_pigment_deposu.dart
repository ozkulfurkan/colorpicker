import 'dart:async';

import 'package:renk_recetesi/core/veri/kimlik.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/core/veri/zaman.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment_deposu.dart';

/// Testler için örnek pigment.
Pigment ornekPigment({
  String? id,
  required String kod,
  String ad = 'Ultramarin Mavi',
  RenkAilesi renkAilesi = RenkAilesi.mavi,
  PigmentTipi tip = PigmentTipi.toz,
  String? tedarikci,
  double? kgFiyati,
  bool stokta = true,
  int? isiDayanimiC,
  String? notlar,
  bool arsivlendi = false,
}) {
  final zaman = DateTime.utc(2026, 12, 6, 9);
  return Pigment(
    id: id ?? 'id-$kod',
    kod: kod,
    ad: ad,
    renkAilesi: renkAilesi,
    tip: tip,
    tedarikci: tedarikci,
    kgFiyati: kgFiyati,
    stokta: stokta,
    isiDayanimiC: isiDayanimiC,
    notlar: notlar,
    arsivlendi: arsivlendi,
    olusturmaZamani: zaman,
    guncellemeZamani: zaman,
  );
}

/// Bellekte çalışan sahte [PigmentDeposu]. Drift kullanmaz; akışları
/// zamanlayıcısızdır (widget testlerinde bekleyen Timer kalmaz).
///
/// Hata ve bekleme senaryoları için alanlar açıktır. Zaman alanları ve
/// denetim sırası Drift deposuyla aynıdır (B-209; `depo_sozlesme_test`).
class BellekPigmentDeposu implements PigmentDeposu {
  BellekPigmentDeposu([List<Pigment> baslangic = const []])
      : _pigmentler = {for (final p in baslangic) p.id: p};

  final Map<String, Pigment> _pigmentler;
  final StreamController<void> _degisti = StreamController<void>.broadcast();

  /// Zaman kaynağı (Drift deposundaki `saat` gibi); UTC milisaniyeye
  /// kırpılarak yazılır.
  DateTime Function() saat = DateTime.now;

  DateTime _simdi() => milisaniyeyeKirp(saat());

  /// `true` ise `izle` hata ile biter.
  bool izleHatasi = false;

  /// `true` ise `stokDegistir` hata atar.
  bool stokHatasi = false;

  /// `true` ise `ekle` / `guncelle` beklenmeyen hata atar.
  bool kayitHatasi = false;

  /// Verilirse `stokDegistir` bu tamamlanana kadar bekler.
  Completer<void>? stokBekletici;

  /// `stokDegistir` çağrı sayısı.
  int stokCagrisi = 0;

  /// Deponun şu anki içeriği (kimliğe göre).
  Pigment? kayit(String id) => _pigmentler[id];

  /// Koda göre kayıt.
  Pigment? kodla(String kod) {
    for (final p in _pigmentler.values) {
      if (p.kod == kod) return p;
    }
    return null;
  }

  List<Pigment> _sirali(bool arsivlilerDahil) => [
        for (final p in _pigmentler.values)
          if (arsivlilerDahil || !p.arsivlendi) p,
      ]..sort((a, b) => a.kod.compareTo(b.kod));

  void _bildir() => _degisti.add(null);

  @override
  Future<List<Pigment>> listele({bool arsivlilerDahil = false}) async =>
      _sirali(arsivlilerDahil);

  @override
  Stream<List<Pigment>> izle({bool arsivlilerDahil = false}) async* {
    if (izleHatasi) throw StateError('test: izle hatası');
    yield _sirali(arsivlilerDahil);
    await for (final _ in _degisti.stream) {
      yield _sirali(arsivlilerDahil);
    }
  }

  @override
  Future<Pigment?> getir(String id) async => _pigmentler[id];

  void _kodBosMu(String kod, {String? haricId}) {
    final mevcut = kodla(kod);
    if (mevcut != null && mevcut.id != haricId) throw KodZatenVarHatasi(kod);
  }

  @override
  Future<Pigment> ekle(PigmentGirdisi girdi, {String? id}) async {
    if (kayitHatasi) throw StateError('test: kayıt hatası');
    final g = girdi.normallestir();
    final kimlik = id ?? yeniKimlik();
    final mevcut = _pigmentler[kimlik];
    if (mevcut != null) return mevcut;
    _kodBosMu(g.kod);
    final simdi = _simdi();
    final p = _yeni(kimlik, g,
        arsivlendi: false, olusturma: simdi, guncelleme: simdi);
    _pigmentler[p.id] = p;
    _bildir();
    return p;
  }

  @override
  Future<Pigment> guncelle(
    String id,
    PigmentGirdisi girdi, {
    DateTime? beklenen,
  }) async {
    if (kayitHatasi) throw StateError('test: kayıt hatası');
    final eski = _pigmentler[id];
    if (eski == null) throw KayitBulunamadiHatasi();
    beklenenZamaniDenetle(eski.guncellemeZamani, beklenen);
    final g = girdi.normallestir();
    _kodBosMu(g.kod, haricId: id);
    final p = _yeni(id, g,
        arsivlendi: eski.arsivlendi,
        olusturma: eski.olusturmaZamani,
        guncelleme: _simdi());
    _pigmentler[id] = p;
    _bildir();
    return p;
  }

  @override
  Future<void> arsivle(String id) async {
    _degistir(id, arsivlendi: true);
  }

  @override
  Future<void> arsivdenCikar(String id) async {
    _degistir(id, arsivlendi: false);
  }

  @override
  Future<void> stokDegistir(String id, {required bool stokta}) async {
    stokCagrisi++;
    final bekletici = stokBekletici;
    if (bekletici != null) await bekletici.future;
    if (stokHatasi) throw StateError('test: stok hatası');
    _degistir(id, stokta: stokta);
  }

  void _degistir(String id, {bool? stokta, bool? arsivlendi}) {
    final p = _pigmentler[id];
    if (p == null) throw KayitBulunamadiHatasi();
    _pigmentler[id] = Pigment(
      id: p.id,
      kod: p.kod,
      ad: p.ad,
      renkAilesi: p.renkAilesi,
      tip: p.tip,
      tedarikci: p.tedarikci,
      kgFiyati: p.kgFiyati,
      stokta: stokta ?? p.stokta,
      isiDayanimiC: p.isiDayanimiC,
      notlar: p.notlar,
      arsivlendi: arsivlendi ?? p.arsivlendi,
      olusturmaZamani: p.olusturmaZamani,
      guncellemeZamani: _simdi(),
    );
    _bildir();
  }

  Pigment _yeni(
    String id,
    PigmentGirdisi g, {
    required bool arsivlendi,
    required DateTime olusturma,
    required DateTime guncelleme,
  }) {
    return Pigment(
      id: id,
      kod: g.kod,
      ad: g.ad,
      renkAilesi: g.renkAilesi,
      tip: g.tip,
      tedarikci: g.tedarikci,
      kgFiyati: g.kgFiyati,
      stokta: g.stokta,
      isiDayanimiC: g.isiDayanimiC,
      notlar: g.notlar,
      arsivlendi: arsivlendi,
      olusturmaZamani: olusturma,
      guncellemeZamani: guncelleme,
    );
  }
}
