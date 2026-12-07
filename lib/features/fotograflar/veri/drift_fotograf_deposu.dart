import 'dart:developer' as developer;

import 'package:drift/drift.dart';

import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/core/veri/kimlik.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/core/veri/veritabani.dart';
import 'package:renk_recetesi/core/veri/zaman.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf_deposu.dart';

/// [FotografDeposu]'nun yerel (Drift) uygulaması.
///
/// Liste sorguları yalnız `fotograf` tablosunu okur; baytlar
/// `fotograf_dosya`'dan yalnız [baytGetir] ile gelir (B13).
class DriftFotografDeposu implements FotografDeposu {
  /// [saat] testlerde zamanı denetlemek için verilir; varsayılan şu an.
  DriftFotografDeposu(this._db, {DateTime Function()? saat})
      : _saat = saat ?? DateTime.now;

  final Veritabani _db;
  final DateTime Function() _saat;

  /// Şu an, UTC ve milisaniyeye kırpılmış (B-207).
  DateTime _simdi() => milisaniyeyeKirp(_saat());

  $FotografTablosuTable get _f => _db.fotografTablosu;
  $FotografDosyaTablosuTable get _d => _db.fotografDosyaTablosu;
  $ReceteTablosuTable get _r => _db.receteTablosu;

  /// Fotoğraf + reçetenin ana fotoğraf kimliği (reçete satırının geri kalanı
  /// okunmaz).
  JoinedSelectStatement<HasResultSet, dynamic> _sorgu({
    String? receteId,
    String? fotografId,
  }) {
    final sorgu = _db.select(_f).join([
      innerJoin(_r, _r.id.equalsExp(_f.receteId), useColumns: false),
    ])
      ..addColumns([_r.anaFotografId]);
    if (receteId != null) {
      sorgu.where(_f.receteId.equals(receteId) & _f.arsivlendi.equals(false));
    }
    if (fotografId != null) sorgu.where(_f.id.equals(fotografId));
    return sorgu;
  }

  /// Bozuk satır akışı düşürmez (B-503): "okunamadı" olarak gösterilir ve
  /// günlüğe yazılır (içerik yazılmaz, yalnız kimlik).
  DuzeltmeBilgisi _duzeltmeCoz(String id, String metin) {
    final d = DuzeltmeBilgisi.cozVeyaOkunamadi(metin);
    if (d is DuzeltmeOkunamadi) {
      developer.log('Fotoğraf $id: düzeltme bilgisi okunamadı',
          name: 'renk_recetesi.fotograf');
    }
    return d;
  }

  Fotograf _modele(TypedResult satir) {
    final s = satir.readTable(_f);
    return Fotograf(
      id: s.id,
      receteId: s.receteId,
      cekimTarihi: s.cekimTarihi.toUtc(),
      bolge: NumuneBolgesi(
        x: s.bolgeX,
        y: s.bolgeY,
        gen: s.bolgeGen,
        yuk: s.bolgeYuk,
      ),
      duzeltme: _duzeltmeCoz(s.id, s.duzeltmeBilgisi),
      hamOrtalama: Srgb(s.hamR, s.hamG, s.hamB),
      fotoLab: Lab(s.fotoL, s.fotoA, s.fotoB),
      ana: satir.read(_r.anaFotografId) == s.id,
      arsivlendi: s.arsivlendi,
      olusturmaZamani: s.olusturmaZamani.toUtc(),
      guncellemeZamani: s.guncellemeZamani.toUtc(),
    );
  }

  @override
  Stream<List<Fotograf>> receteFotograflariniIzle(String receteId) =>
      _sorgu(receteId: receteId).watch().map(
            (satirlar) => satirlar.map(_modele).toList()..sort(fotografSirasi),
          );

  @override
  Stream<Map<String, Lab>> anaFotoLablariniIzle() {
    final sorgu = _db.selectOnly(_r).join([
      innerJoin(_f, _f.id.equalsExp(_r.anaFotografId), useColumns: false),
    ])
      ..addColumns([_r.id, _f.fotoL, _f.fotoA, _f.fotoB])
      ..where(_f.arsivlendi.equals(false));
    return sorgu.watch().map((satirlar) => {
          for (final s in satirlar)
            s.read(_r.id)!: Lab(
              s.read(_f.fotoL)!,
              s.read(_f.fotoA)!,
              s.read(_f.fotoB)!,
            ),
        });
  }

  @override
  Stream<Map<String, AnaFotoOzeti>> anaFotolariIzle() {
    final sorgu = _db.selectOnly(_r).join([
      innerJoin(_f, _f.id.equalsExp(_r.anaFotografId), useColumns: false),
    ])
      ..addColumns([
        _r.id,
        _f.id,
        _f.fotoL,
        _f.fotoA,
        _f.fotoB,
        _f.duzeltmeBilgisi,
      ])
      ..where(_f.arsivlendi.equals(false));
    return sorgu.watch().map((satirlar) => {
          for (final s in satirlar)
            s.read(_r.id)!: AnaFotoOzeti(
              fotografId: s.read(_f.id)!,
              fotoLab: Lab(
                s.read(_f.fotoL)!,
                s.read(_f.fotoA)!,
                s.read(_f.fotoB)!,
              ),
              duzeltme:
                  _duzeltmeCoz(s.read(_f.id)!, s.read(_f.duzeltmeBilgisi)!),
            ),
        });
  }

  @override
  Stream<Fotograf?> tekIzle(String fotografId) =>
      _sorgu(fotografId: fotografId).watch().map(
            (satirlar) => satirlar.isEmpty ? null : _modele(satirlar.single),
          );

  @override
  Future<Uint8List?> baytGetir(String fotografId) async {
    final satir = await (_db.selectOnly(_d)
          ..addColumns([_d.bayt])
          ..where(_d.fotografId.equals(fotografId)))
        .getSingleOrNull();
    return satir?.read(_d.bayt);
  }

  @override
  Future<Fotograf> ekle(
    FotografGirdisi girdi, {
    String? id,
    void Function(double oran)? ilerleme,
  }) async {
    final simdi = _simdi();
    final cekim = fotografGirdisiniDenetle(girdi, simdi: simdi);
    final kimlik = id ?? yeniKimlik();
    final mevcut = await _sorgu(fotografId: kimlik).getSingleOrNull();
    if (mevcut != null) return _modele(mevcut);
    // Hata atan bildirim (durdurma) yazmadan önce durdurur.
    ilerleme?.call(0);
    await _db.transaction(() async {
      final recete = await (_db.select(_r)
            ..where((t) => t.id.equals(girdi.receteId)))
          .getSingleOrNull();
      if (recete == null) throw KayitBulunamadiHatasi();
      final b = girdi.bolge;
      final h = girdi.hamOrtalama;
      final lab = girdi.fotoLab;
      await _db.into(_f).insert(
            FotografTablosuCompanion.insert(
              id: kimlik,
              receteId: girdi.receteId,
              cekimTarihi: cekim,
              bolgeX: b.x,
              bolgeY: b.y,
              bolgeGen: b.gen,
              bolgeYuk: b.yuk,
              duzeltmeBilgisi: girdi.duzeltme.kodla(),
              hamR: h.r,
              hamG: h.g,
              hamB: h.b,
              fotoL: lab.l,
              fotoA: lab.a,
              fotoB: lab.b,
              olusturmaZamani: simdi,
              guncellemeZamani: simdi,
            ),
          );
      final d = girdi.dosya;
      await _db.into(_d).insert(
            FotografDosyaTablosuCompanion.insert(
              id: yeniKimlik(),
              fotografId: kimlik,
              bayt: d.bayt,
              genislik: d.genislik,
              yukseklik: d.yukseklik,
              mime: d.mime,
              olusturmaZamani: simdi,
              guncellemeZamani: simdi,
            ),
          );
      if (recete.anaFotografId == null || girdi.anaYap) {
        await _anaYaz(girdi.receteId, kimlik, simdi);
      }
    });
    ilerleme?.call(1);
    return _modele(await _sorgu(fotografId: kimlik).getSingle());
  }

  @override
  Future<void> anaYap(String fotografId) {
    return _db.transaction(() async {
      final (foto, anaId) = await _fotografVeAna(fotografId);
      if (anaId == foto.id) return;
      if (foto.arsivlendi) throw ArsivliFotografHatasi();
      await _anaYaz(foto.receteId, foto.id, _simdi());
    });
  }

  @override
  Future<void> arsivle(String fotografId) {
    return _db.transaction(() async {
      final (foto, anaId) = await _fotografVeAna(fotografId);
      if (anaId == foto.id) throw AnaFotografArsivlenemezHatasi();
      await _arsivYaz(fotografId, true);
    });
  }

  @override
  Future<void> arsivdenCikar(String fotografId) {
    return _db.transaction(() async {
      await _fotografVeAna(fotografId);
      await _arsivYaz(fotografId, false);
    });
  }

  Future<void> _arsivYaz(String fotografId, bool arsivli) =>
      (_db.update(_f)..where((t) => t.id.equals(fotografId))).write(
        FotografTablosuCompanion(
          arsivlendi: Value(arsivli),
          guncellemeZamani: Value(_simdi()),
        ),
      );

  /// Fotoğraf satırı ve reçetesinin ana fotoğraf kimliği; fotoğraf yoksa
  /// `KayitBulunamadiHatasi`.
  Future<(FotografSatiri, String?)> _fotografVeAna(String fotografId) async {
    final satir = await _sorgu(fotografId: fotografId).getSingleOrNull();
    if (satir == null) throw KayitBulunamadiHatasi();
    return (satir.readTable(_f), satir.read(_r.anaFotografId));
  }

  Future<void> _anaYaz(String receteId, String fotografId, DateTime simdi) =>
      (_db.update(_r)..where((t) => t.id.equals(receteId))).write(
        ReceteTablosuCompanion(
          anaFotografId: Value(fotografId),
          guncellemeZamani: Value(simdi),
        ),
      );
}
