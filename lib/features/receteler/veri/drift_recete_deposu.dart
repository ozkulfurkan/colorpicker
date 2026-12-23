import 'package:drift/drift.dart';

import 'package:renk_recetesi/core/veri/kimlik.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/core/veri/veritabani.dart';
import 'package:renk_recetesi/core/veri/zaman.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/drift_baz_malzeme_deposu.dart';
import 'package:renk_recetesi/features/pigmentler/veri/drift_pigment_deposu.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';
import 'package:renk_recetesi/features/receteler/veri/recete_deposu.dart';

/// [ReceteDeposu]'nun yerel (Drift) uygulaması.
///
/// `cihaz_*` sütunlarına hiç yazmaz (B2); güncellemede yalnız formun
/// alanları değişir.
class DriftReceteDeposu implements ReceteDeposu {
  /// [saat] testlerde zamanı denetlemek için verilir; varsayılan şu an.
  DriftReceteDeposu(this._db, {DateTime Function()? saat})
      : _saat = saat ?? DateTime.now;

  final Veritabani _db;
  final DateTime Function() _saat;

  /// Şu an, UTC ve milisaniyeye kırpılmış (B-207).
  DateTime _simdi() => milisaniyeyeKirp(_saat());

  $ReceteTablosuTable get _r => _db.receteTablosu;
  $ReceteKalemTablosuTable get _k => _db.receteKalemTablosu;

  /// Reçete + baz + kalem + pigment birleşimi; satırlar koda, sonra kalem
  /// sırasına göre. [_grupla] reçete başına toplar.
  JoinedSelectStatement<HasResultSet, dynamic> _sorgu({
    bool? arsivli,
    String? id,
  }) {
    final b = _db.bazMalzemeTablosu;
    final p = _db.pigmentTablosu;
    final sorgu = _db.select(_r).join([
      innerJoin(b, b.id.equalsExp(_r.bazMalzemeId)),
      leftOuterJoin(_k, _k.receteId.equalsExp(_r.id)),
      leftOuterJoin(p, p.id.equalsExp(_k.pigmentId)),
    ]);
    if (arsivli != null) sorgu.where(_r.arsivlendi.equals(arsivli));
    if (id != null) sorgu.where(_r.id.equals(id));
    sorgu.orderBy([OrderingTerm.asc(_r.kod), OrderingTerm.asc(_k.sira)]);
    return sorgu;
  }

  List<ReceteDetayi> _grupla(List<TypedResult> satirlar) {
    final sonuc = <ReceteDetayi>[];
    String? sonId;
    for (final satir in satirlar) {
      final r = satir.readTable(_r);
      if (r.id != sonId) {
        sonId = r.id;
        sonuc.add(
          ReceteDetayi(
            recete: _receteModeli(r),
            bazMalzeme: DriftBazMalzemeDeposu.satirdan(
              satir.readTable(_db.bazMalzemeTablosu),
            ),
            kalemler: [],
          ),
        );
      }
      final k = satir.readTableOrNull(_k);
      final p = satir.readTableOrNull(_db.pigmentTablosu);
      if (k != null && p != null) {
        sonuc.last.kalemler.add(
          ReceteKalemi(
            id: k.id,
            pigment: DriftPigmentDeposu.satirdan(p),
            oranPhr: k.oranPhr,
            sira: k.sira,
            girisMiktari: k.girisMiktari,
            girisBirimi: k.girisBirimi,
          ),
        );
      }
    }
    return sonuc;
  }

  @override
  Stream<List<ReceteDetayi>> izle() =>
      _sorgu(arsivli: false).watch().map(_grupla);

  @override
  Stream<List<ReceteDetayi>> arsivIzle() =>
      _sorgu(arsivli: true).watch().map(_grupla);

  @override
  Stream<ReceteDetayi?> tekIzle(String id) =>
      _sorgu(id: id).watch().map(_grupla).map(
            (liste) => liste.isEmpty ? null : liste.single,
          );

  @override
  Future<ReceteDetayi?> getir(String id) async {
    final liste = _grupla(await _sorgu(id: id).get());
    return liste.isEmpty ? null : liste.single;
  }

  @override
  Future<ReceteDetayi> ekle(ReceteGirdisi girdi, {String? id}) async {
    if (girdi.olcum != null) {
      throw UnsupportedError('Yerel veritabanında cihaz ölçümü yok.');
    }
    final g = girdi.normallestir();
    final kimlik = id ?? yeniKimlik();
    final mevcut = await getir(kimlik);
    if (mevcut != null) return mevcut;
    final simdi = _simdi();
    await _benzersiz(g.kod, () {
      return _db.transaction(() async {
        await _kodBosMu(g.kod);
        await _bazDenetle(g.bazMalzemeId);
        kalemleriDenetle(g.kalemler, await _pigmentler(g.kalemler));
        await _db.into(_r).insert(
              ReceteTablosuCompanion.insert(
                id: kimlik,
                kod: g.kod,
                renkAdi: g.renkAdi,
                renkAilesi: g.renkAilesi,
                bazMalzemeId: g.bazMalzemeId,
                numuneKalinligiMm: Value(g.numuneKalinligiMm),
                durum: Value(g.durum),
                musteri: Value(g.musteri),
                tarih: Value(g.tarih),
                notlar: Value(g.notlar),
                partiMiktariKg: Value(g.partiMiktariKg),
                olusturmaZamani: simdi,
                guncellemeZamani: simdi,
              ),
            );
        await _kalemleriYaz(kimlik, g.kalemler, const [], simdi);
      });
    });
    return _getirVeyaHata(kimlik);
  }

  @override
  Future<ReceteDetayi> guncelle(
    String id,
    ReceteGirdisi girdi, {
    DateTime? beklenen,
  }) async {
    // Sözleşme: önce kayıt aranır, sonra girdi doğrulanır (B-301). Silme
    // olmadığı için işlem dışındaki bu arama yeterlidir; işlem içindeki
    // arama eski baz ve kalemleri okumak içindir.
    final kayit =
        await (_db.select(_r)..where((t) => t.id.equals(id))).getSingleOrNull();
    if (kayit == null) throw KayitBulunamadiHatasi();
    beklenenZamaniDenetle(kayit.guncellemeZamani.toUtc(), beklenen);
    if (girdi.olcum != null) {
      throw UnsupportedError('Yerel veritabanında cihaz ölçümü yok.');
    }
    final g = girdi.normallestir();
    final simdi = _simdi();
    await _benzersiz(g.kod, () {
      return _db.transaction(() async {
        final eski = await (_db.select(_r)..where((t) => t.id.equals(id)))
            .getSingleOrNull();
        if (eski == null) throw KayitBulunamadiHatasi();
        await _kodBosMu(g.kod, haricId: id);
        await _bazDenetle(g.bazMalzemeId, eskiBazId: eski.bazMalzemeId);
        final eskiKalemler =
            await (_db.select(_k)..where((t) => t.receteId.equals(id))).get();
        kalemleriDenetle(
          g.kalemler,
          await _pigmentler(g.kalemler),
          eskiPigmentIdleri: {for (final k in eskiKalemler) k.pigmentId},
        );
        await (_db.update(_r)..where((t) => t.id.equals(id))).write(
          ReceteTablosuCompanion(
            kod: Value(g.kod),
            renkAdi: Value(g.renkAdi),
            renkAilesi: Value(g.renkAilesi),
            bazMalzemeId: Value(g.bazMalzemeId),
            numuneKalinligiMm: Value(g.numuneKalinligiMm),
            durum: Value(g.durum),
            musteri: Value(g.musteri),
            tarih: Value(g.tarih),
            notlar: Value(g.notlar),
            partiMiktariKg: Value(g.partiMiktariKg),
            guncellemeZamani: Value(simdi),
          ),
        );
        await _kalemleriYaz(id, g.kalemler, eskiKalemler, simdi);
      });
    });
    return _getirVeyaHata(id);
  }

  /// Kalemleri [yeniler] ile eşitler: listede olmayan eski kalem silinir,
  /// aynı pigmentin kalemi kimliğini ve oluşturma zamanını korur (yalnız
  /// oran ya da sıra değiştiyse güncellenir), yeni pigment eklenir.
  Future<void> _kalemleriYaz(
    String receteId,
    List<ReceteKalemGirdisi> yeniler,
    List<ReceteKalemSatiri> eskiler,
    DateTime simdi,
  ) async {
    final eskiByPigment = {for (final k in eskiler) k.pigmentId: k};
    final kalacak = {for (final k in yeniler) k.pigmentId};
    final silinecek = [
      for (final k in eskiler)
        if (!kalacak.contains(k.pigmentId)) k.id,
    ];
    for (final parca in _parcala(silinecek)) {
      await (_db.delete(_k)..where((t) => t.id.isIn(parca))).go();
    }
    for (final (sira, kalem) in yeniler.indexed) {
      final eski = eskiByPigment[kalem.pigmentId];
      if (eski == null) {
        await _db.into(_k).insert(
              ReceteKalemTablosuCompanion.insert(
                id: yeniKimlik(),
                receteId: receteId,
                pigmentId: kalem.pigmentId,
                oranPhr: kalem.oranPhr,
                sira: sira,
                girisMiktari: Value(kalem.girisMiktari),
                girisBirimi: Value(kalem.girisBirimi),
                olusturmaZamani: simdi,
                guncellemeZamani: simdi,
              ),
            );
      } else if (eski.oranPhr != kalem.oranPhr ||
          eski.sira != sira ||
          eski.girisMiktari != kalem.girisMiktari ||
          eski.girisBirimi != kalem.girisBirimi) {
        await (_db.update(_k)..where((t) => t.id.equals(eski.id))).write(
          ReceteKalemTablosuCompanion(
            oranPhr: Value(kalem.oranPhr),
            sira: Value(sira),
            girisMiktari: Value(kalem.girisMiktari),
            girisBirimi: Value(kalem.girisBirimi),
            guncellemeZamani: Value(simdi),
          ),
        );
      }
    }
  }

  /// Yerel depo yalnız taşıma için vardır; deneme döngüsü buluttadır.
  @override
  Future<void> onayla(String id) => throw UnsupportedError('yalnız bulutta');

  @override
  Future<void> arsivle(String id) =>
      _yaz(id, const ReceteTablosuCompanion(arsivlendi: Value(true)));

  @override
  Future<void> arsivdenCikar(String id) =>
      _yaz(id, const ReceteTablosuCompanion(arsivlendi: Value(false)));

  Future<void> _yaz(String id, ReceteTablosuCompanion degisiklik) async {
    final sayi = await (_db.update(_r)..where((t) => t.id.equals(id)))
        .write(degisiklik.copyWith(guncellemeZamani: Value(_simdi())));
    if (sayi == 0) throw KayitBulunamadiHatasi();
  }

  /// Kod çakışmasını `KodZatenVarHatasi`'na, kalem çakışmasını (eşzamanlı
  /// yazım) `KalemTekrarHatasi`'na çevirir (B-205).
  Future<void> _benzersiz(String kod, Future<void> Function() islem) {
    return benzersizKodIle('recete', kod, () async {
      try {
        await islem();
      } on VeriHatasi {
        rethrow;
      } catch (hata) {
        if (benzersizlikIhlaliMi(hata, sutun: 'recete_kalem.pigment_id')) {
          throw KalemTekrarHatasi('');
        }
        rethrow;
      }
    });
  }

  Future<void> _kodBosMu(String kod, {String? haricId}) async {
    final mevcut = await (_db.select(_r)..where((t) => t.kod.equals(kod)))
        .getSingleOrNull();
    if (mevcut != null && mevcut.id != haricId) {
      throw KodZatenVarHatasi(kod);
    }
  }

  Future<void> _bazDenetle(String bazId, {String? eskiBazId}) async {
    final satir = await (_db.select(_db.bazMalzemeTablosu)
          ..where((t) => t.id.equals(bazId)))
        .getSingleOrNull();
    bazMalzemeyiDenetle(
      satir == null ? null : DriftBazMalzemeDeposu.satirdan(satir),
      eskiBazId: eskiBazId,
    );
  }

  Future<Map<String, Pigment>> _pigmentler(
    List<ReceteKalemGirdisi> kalemler,
  ) async {
    if (kalemler.isEmpty) return const {};
    final idler = {for (final k in kalemler) k.pigmentId}.toList();
    final sonuc = <String, Pigment>{};
    for (final parca in _parcala(idler)) {
      final satirlar = await (_db.select(_db.pigmentTablosu)
            ..where((t) => t.id.isIn(parca)))
          .get();
      for (final s in satirlar) {
        sonuc[s.id] = DriftPigmentDeposu.satirdan(s);
      }
    }
    return sonuc;
  }

  /// `IN (...)` sorgularını SQLite'ın değişken sınırının (varsayılan
  /// 32766) altında tutmak için listeyi parçalara böler.
  static Iterable<List<String>> _parcala(List<String> liste) sync* {
    const boyut = 500;
    for (var i = 0; i < liste.length; i += boyut) {
      yield liste.sublist(
        i,
        i + boyut < liste.length ? i + boyut : liste.length,
      );
    }
  }

  Future<ReceteDetayi> _getirVeyaHata(String id) async {
    final detay = await getir(id);
    if (detay == null) throw KayitBulunamadiHatasi();
    return detay;
  }

  static Recete _receteModeli(ReceteSatiri s) => Recete(
        id: s.id,
        kod: s.kod,
        renkAdi: s.renkAdi,
        renkAilesi: s.renkAilesi,
        bazMalzemeId: s.bazMalzemeId,
        numuneKalinligiMm: s.numuneKalinligiMm,
        durum: s.durum,
        musteri: s.musteri,
        tarih: s.tarih?.toUtc(),
        notlar: s.notlar,
        arsivlendi: s.arsivlendi,
        anaFotografId: s.anaFotografId,
        olusturmaZamani: s.olusturmaZamani.toUtc(),
        guncellemeZamani: s.guncellemeZamani.toUtc(),
        partiMiktariKg: s.partiMiktariKg,
      );
}
