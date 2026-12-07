import 'package:drift/drift.dart';

import 'package:renk_recetesi/core/veri/kimlik.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/core/veri/veritabani.dart';
import 'package:renk_recetesi/core/veri/zaman.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment_deposu.dart';

/// [PigmentDeposu]'nun yerel (Drift) uygulaması.
class DriftPigmentDeposu implements PigmentDeposu {
  /// [saat] testlerde zamanı denetlemek için verilir; varsayılan şu an (UTC).
  DriftPigmentDeposu(this._db, {DateTime Function()? saat})
      : _saat = saat ?? DateTime.now;

  final Veritabani _db;
  final DateTime Function() _saat;

  /// Şu an, UTC ve milisaniyeye kırpılmış (B-207).
  DateTime _simdi() => milisaniyeyeKirp(_saat());

  Selectable<Pigment> _sorgu({required bool arsivlilerDahil}) {
    final sorgu = _db.select(_db.pigmentTablosu);
    if (!arsivlilerDahil) {
      sorgu.where((t) => t.arsivlendi.equals(false));
    }
    sorgu.orderBy([(t) => OrderingTerm.asc(t.kod)]);
    return sorgu.map(satirdan);
  }

  @override
  Future<List<Pigment>> listele({bool arsivlilerDahil = false}) =>
      _sorgu(arsivlilerDahil: arsivlilerDahil).get();

  @override
  Stream<List<Pigment>> izle({bool arsivlilerDahil = false}) =>
      _sorgu(arsivlilerDahil: arsivlilerDahil).watch();

  @override
  Future<Pigment?> getir(String id) async {
    final satir = await (_db.select(_db.pigmentTablosu)
          ..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    return satir == null ? null : satirdan(satir);
  }

  @override
  Future<Pigment> ekle(PigmentGirdisi girdi, {String? id}) async {
    final g = girdi.normallestir();
    final kimlik = id ?? yeniKimlik();
    final mevcut = await getir(kimlik);
    if (mevcut != null) return mevcut;
    final simdi = _simdi();
    await benzersizKodIle('pigment', g.kod, () {
      return _db.transaction(() async {
        await _kodBosMu(g.kod);
        await _db.into(_db.pigmentTablosu).insert(
              PigmentTablosuCompanion.insert(
                id: kimlik,
                kod: g.kod,
                ad: g.ad,
                renkAilesi: g.renkAilesi,
                tip: g.tip,
                tedarikci: Value(g.tedarikci),
                kgFiyati: Value(g.kgFiyati),
                stokta: Value(g.stokta),
                isiDayanimiC: Value(g.isiDayanimiC),
                notlar: Value(g.notlar),
                olusturmaZamani: simdi,
                guncellemeZamani: simdi,
              ),
            );
      });
    });
    return _getirVeyaHata(kimlik);
  }

  @override
  Future<Pigment> guncelle(
    String id,
    PigmentGirdisi girdi, {
    DateTime? beklenen,
  }) async {
    // Sözleşme: önce kayıt aranır, sonra girdi doğrulanır ve kod denetlenir
    // (B-210; reçete deposundaki B-301 ile aynı). Silme olmadığı için işlem
    // dışındaki arama yeterlidir.
    final eski = await getir(id);
    if (eski == null) throw KayitBulunamadiHatasi();
    beklenenZamaniDenetle(eski.guncellemeZamani, beklenen);
    final g = girdi.normallestir();
    await benzersizKodIle('pigment', g.kod, () {
      return _db.transaction(() async {
        await _kodBosMu(g.kod, haricId: id);
        await _yaz(
          id,
          PigmentTablosuCompanion(
            kod: Value(g.kod),
            ad: Value(g.ad),
            renkAilesi: Value(g.renkAilesi),
            tip: Value(g.tip),
            tedarikci: Value(g.tedarikci),
            kgFiyati: Value(g.kgFiyati),
            stokta: Value(g.stokta),
            isiDayanimiC: Value(g.isiDayanimiC),
            notlar: Value(g.notlar),
          ),
        );
      });
    });
    return _getirVeyaHata(id);
  }

  @override
  Future<void> arsivle(String id) =>
      _yaz(id, const PigmentTablosuCompanion(arsivlendi: Value(true)));

  @override
  Future<void> arsivdenCikar(String id) =>
      _yaz(id, const PigmentTablosuCompanion(arsivlendi: Value(false)));

  @override
  Future<void> stokDegistir(String id, {required bool stokta}) =>
      _yaz(id, PigmentTablosuCompanion(stokta: Value(stokta)));

  /// Değişikliği yazar ve `guncelleme_zamani`nı yeniler.
  Future<void> _yaz(String id, PigmentTablosuCompanion degisiklik) async {
    final sayi = await (_db.update(_db.pigmentTablosu)
          ..where((t) => t.id.equals(id)))
        .write(degisiklik.copyWith(guncellemeZamani: Value(_simdi())));
    if (sayi == 0) throw KayitBulunamadiHatasi();
  }

  /// [kod] başka bir kayıtta (arşivliler dahil) varsa hata atar.
  Future<void> _kodBosMu(String kod, {String? haricId}) async {
    final mevcut = await (_db.select(_db.pigmentTablosu)
          ..where((t) => t.kod.equals(kod)))
        .getSingleOrNull();
    if (mevcut != null && mevcut.id != haricId) {
      throw KodZatenVarHatasi(kod);
    }
  }

  Future<Pigment> _getirVeyaHata(String id) async {
    final pigment = await getir(id);
    if (pigment == null) throw KayitBulunamadiHatasi();
    return pigment;
  }

  /// Drift satırını modele çevirir (reçete deposu da kullanır).
  static Pigment satirdan(PigmentSatiri s) => Pigment(
        id: s.id,
        kod: s.kod,
        ad: s.ad,
        renkAilesi: s.renkAilesi,
        tip: s.tip,
        tedarikci: s.tedarikci,
        kgFiyati: s.kgFiyati,
        stokta: s.stokta,
        isiDayanimiC: s.isiDayanimiC,
        notlar: s.notlar,
        arsivlendi: s.arsivlendi,
        olusturmaZamani: s.olusturmaZamani.toUtc(),
        guncellemeZamani: s.guncellemeZamani.toUtc(),
      );
}
