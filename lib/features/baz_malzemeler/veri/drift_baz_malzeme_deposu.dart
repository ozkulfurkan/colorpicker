import 'package:drift/drift.dart';

import 'package:renk_recetesi/core/veri/kimlik.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/core/veri/veritabani.dart';
import 'package:renk_recetesi/core/veri/zaman.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme_deposu.dart';

/// [BazMalzemeDeposu]'nun yerel (Drift) uygulaması.
class DriftBazMalzemeDeposu implements BazMalzemeDeposu {
  /// [saat] testlerde zamanı denetlemek için verilir; varsayılan şu an (UTC).
  DriftBazMalzemeDeposu(this._db, {DateTime Function()? saat})
      : _saat = saat ?? DateTime.now;

  final Veritabani _db;
  final DateTime Function() _saat;

  /// Şu an, UTC ve milisaniyeye kırpılmış (B-207).
  DateTime _simdi() => milisaniyeyeKirp(_saat());

  Selectable<BazMalzeme> _sorgu({required bool arsivlilerDahil}) {
    final sorgu = _db.select(_db.bazMalzemeTablosu);
    if (!arsivlilerDahil) {
      sorgu.where((t) => t.arsivlendi.equals(false));
    }
    sorgu.orderBy([(t) => OrderingTerm.asc(t.kod)]);
    return sorgu.map(satirdan);
  }

  @override
  Future<List<BazMalzeme>> listele({bool arsivlilerDahil = false}) =>
      _sorgu(arsivlilerDahil: arsivlilerDahil).get();

  @override
  Stream<List<BazMalzeme>> izle({bool arsivlilerDahil = false}) =>
      _sorgu(arsivlilerDahil: arsivlilerDahil).watch();

  @override
  Future<BazMalzeme?> getir(String id) async {
    final satir = await (_db.select(_db.bazMalzemeTablosu)
          ..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    return satir == null ? null : satirdan(satir);
  }

  @override
  Future<BazMalzeme> ekle(BazMalzemeGirdisi girdi, {String? id}) async {
    final g = girdi.normallestir();
    final kimlik = id ?? yeniKimlik();
    final mevcut = await getir(kimlik);
    if (mevcut != null) return mevcut;
    final simdi = _simdi();
    await benzersizKodIle('baz_malzeme', g.kod, () {
      return _db.transaction(() async {
        await _kodBosMu(g.kod);
        await _db.into(_db.bazMalzemeTablosu).insert(
              BazMalzemeTablosuCompanion.insert(
                id: kimlik,
                kod: g.kod,
                ad: g.ad,
                tip: g.tip,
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
  Future<BazMalzeme> guncelle(
    String id,
    BazMalzemeGirdisi girdi, {
    DateTime? beklenen,
  }) async {
    // Sözleşme: önce kayıt aranır, sonra girdi doğrulanır ve kod denetlenir
    // (B-210; reçete deposundaki B-301 ile aynı).
    final eski = await getir(id);
    if (eski == null) throw KayitBulunamadiHatasi();
    beklenenZamaniDenetle(eski.guncellemeZamani, beklenen);
    final g = girdi.normallestir();
    await benzersizKodIle('baz_malzeme', g.kod, () {
      return _db.transaction(() async {
        await _kodBosMu(g.kod, haricId: id);
        await _yaz(
          id,
          BazMalzemeTablosuCompanion(
            kod: Value(g.kod),
            ad: Value(g.ad),
            tip: Value(g.tip),
            notlar: Value(g.notlar),
          ),
        );
      });
    });
    return _getirVeyaHata(id);
  }

  @override
  Future<void> arsivle(String id) =>
      _yaz(id, const BazMalzemeTablosuCompanion(arsivlendi: Value(true)));

  @override
  Future<void> arsivdenCikar(String id) =>
      _yaz(id, const BazMalzemeTablosuCompanion(arsivlendi: Value(false)));

  /// Değişikliği yazar ve `guncelleme_zamani`nı yeniler.
  Future<void> _yaz(String id, BazMalzemeTablosuCompanion degisiklik) async {
    final sayi = await (_db.update(_db.bazMalzemeTablosu)
          ..where((t) => t.id.equals(id)))
        .write(degisiklik.copyWith(guncellemeZamani: Value(_simdi())));
    if (sayi == 0) throw KayitBulunamadiHatasi();
  }

  /// [kod] başka bir kayıtta (arşivliler dahil) varsa hata atar.
  Future<void> _kodBosMu(String kod, {String? haricId}) async {
    final mevcut = await (_db.select(_db.bazMalzemeTablosu)
          ..where((t) => t.kod.equals(kod)))
        .getSingleOrNull();
    if (mevcut != null && mevcut.id != haricId) {
      throw KodZatenVarHatasi(kod);
    }
  }

  Future<BazMalzeme> _getirVeyaHata(String id) async {
    final bazMalzeme = await getir(id);
    if (bazMalzeme == null) throw KayitBulunamadiHatasi();
    return bazMalzeme;
  }

  /// Drift satırını modele çevirir (reçete deposu da kullanır).
  static BazMalzeme satirdan(BazMalzemeSatiri s) => BazMalzeme(
        id: s.id,
        kod: s.kod,
        ad: s.ad,
        tip: s.tip,
        notlar: s.notlar,
        arsivlendi: s.arsivlendi,
        olusturmaZamani: s.olusturmaZamani.toUtc(),
        guncellemeZamani: s.guncellemeZamani.toUtc(),
      );
}
