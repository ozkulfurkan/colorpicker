import 'package:drift/drift.dart';

import 'package:renk_recetesi/core/renk/renk_uzayi.dart';
import 'package:renk_recetesi/core/veri/kimlik.dart';
import 'package:renk_recetesi/core/veri/veritabani.dart';
import 'package:renk_recetesi/core/veri/zaman.dart';
import 'package:renk_recetesi/features/aktarim/veri/aktarim_deposu.dart';
import 'package:renk_recetesi/features/aktarim/veri/disa_aktarma.dart';
import 'package:renk_recetesi/features/aktarim/veri/ice_aktarma.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/drift_baz_malzeme_deposu.dart';
import 'package:renk_recetesi/features/fotograflar/veri/drift_fotograf_deposu.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf.dart';
import 'package:renk_recetesi/features/pigmentler/veri/drift_pigment_deposu.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';

/// [AktarimDeposu]'nun yerel (Drift) uygulaması.
///
/// Ekleme tek işlemdedir (13.3, karar 4); değerler `dogrula` içinde
/// modellerin `normallestir()`'inden geçtiği için şema v4 CHECK'lerine
/// uyar, uymazsa işlem geri alınır. `cihaz_*` sütunlarına yazmaz (B2).
class DriftAktarimDeposu implements AktarimDeposu {
  DriftAktarimDeposu(this._db, {DateTime Function()? saat})
      : _saat = saat ?? DateTime.now;

  final Veritabani _db;
  final DateTime Function() _saat;

  @override
  Future<MevcutKayitlar> mevcutKayitlar() async {
    final bazlar = await _db.select(_db.bazMalzemeTablosu).get();
    final pigmentler = await _db.select(_db.pigmentTablosu).get();
    final receteler = await _db.select(_db.receteTablosu).get();
    return MevcutKayitlar(
      bazlar: {
        for (final s in bazlar) s.kod: MevcutKayit(s.id, arsivli: s.arsivlendi),
      },
      pigmentler: {
        for (final s in pigmentler)
          s.kod: MevcutKayit(s.id, arsivli: s.arsivlendi),
      },
      receteler: {
        for (final s in receteler)
          s.kod: MevcutKayit(s.id, arsivli: s.arsivlendi),
      },
    );
  }

  @override
  Future<EklemeSonucu> ekle(OkunanVeri veri, {DateTime? simdi}) {
    final an = simdi ?? _saat();
    final zaman = milisaniyeyeKirp(an);
    return _db.transaction(() async {
      final mevcut = await mevcutKayitlar();
      // Parça parça: web'de ekran ekleme sırasında donmaz (UI-7).
      final plan = (await dogrulaParcali(veri, mevcut, simdi: an)).plan;
      if (plan.bos) return const EklemeSonucu();

      final bazId = {
        for (final e in mevcut.bazlar.entries) e.key: e.value.id,
      };
      final pigmentId = {
        for (final e in mevcut.pigmentler.entries) e.key: e.value.id,
      };
      final arsivBaz = <String>[];
      final arsivPigment = <String>[];
      final arsivRecete = <String>[];

      final bazSatirlari = <BazMalzemeTablosuCompanion>[];
      for (final p in plan.bazlar) {
        final id = yeniKimlik();
        bazId[p.girdi.kod] = id;
        if (p.arsiv) arsivBaz.add(id);
        bazSatirlari.add(
          BazMalzemeTablosuCompanion.insert(
            id: id,
            kod: p.girdi.kod,
            ad: p.girdi.ad,
            tip: p.girdi.tip,
            notlar: Value(p.girdi.notlar),
            olusturmaZamani: zaman,
            guncellemeZamani: zaman,
          ),
        );
      }
      final pigmentSatirlari = <PigmentTablosuCompanion>[];
      for (final p in plan.pigmentler) {
        final g = p.girdi;
        final id = yeniKimlik();
        pigmentId[g.kod] = id;
        if (p.arsiv) arsivPigment.add(id);
        pigmentSatirlari.add(
          PigmentTablosuCompanion.insert(
            id: id,
            kod: g.kod,
            ad: g.ad,
            renkAilesi: g.renkAilesi,
            tip: g.tip,
            tedarikci: Value(g.tedarikci),
            kgFiyati: Value(g.kgFiyati),
            stokta: Value(g.stokta),
            isiDayanimiC: Value(g.isiDayanimiC),
            notlar: Value(g.notlar),
            olusturmaZamani: zaman,
            guncellemeZamani: zaman,
          ),
        );
      }
      final receteSatirlari = <ReceteTablosuCompanion>[];
      final kalemSatirlari = <ReceteKalemTablosuCompanion>[];
      for (final p in plan.receteler) {
        final g = p.girdi;
        final id = yeniKimlik();
        if (p.arsiv) arsivRecete.add(id);
        receteSatirlari.add(
          ReceteTablosuCompanion.insert(
            id: id,
            kod: g.kod,
            renkAdi: g.renkAdi,
            renkAilesi: g.renkAilesi,
            bazMalzemeId: _cozul(bazId, p.bazKod),
            numuneKalinligiMm: Value(g.numuneKalinligiMm),
            durum: Value(g.durum),
            musteri: Value(g.musteri),
            tarih: Value(g.tarih),
            notlar: Value(g.notlar),
            partiMiktariKg: Value(g.partiMiktariKg),
            olusturmaZamani: zaman,
            guncellemeZamani: zaman,
          ),
        );
        for (final (sira, k) in p.kalemler.indexed) {
          kalemSatirlari.add(
            ReceteKalemTablosuCompanion.insert(
              id: yeniKimlik(),
              receteId: id,
              pigmentId: _cozul(pigmentId, k.pigmentKod),
              oranPhr: k.oranPhr,
              girisMiktari: Value(k.girisMiktari),
              girisBirimi: Value(k.girisBirimi),
              sira: sira,
              olusturmaZamani: zaman,
              guncellemeZamani: zaman,
            ),
          );
        }
      }

      await _db.batch((b) {
        b
          ..insertAll(_db.bazMalzemeTablosu, bazSatirlari)
          ..insertAll(_db.pigmentTablosu, pigmentSatirlari)
          ..insertAll(_db.receteTablosu, receteSatirlari)
          ..insertAll(_db.receteKalemTablosu, kalemSatirlari);
        // Arşiv bayrağı en son (13.5.7): arşivli pigmenti kullanan reçete de
        // eklenebilsin.
        for (final parca in _parcala(arsivBaz)) {
          b.update(
            _db.bazMalzemeTablosu,
            const BazMalzemeTablosuCompanion(arsivlendi: Value(true)),
            where: (t) => t.id.isIn(parca),
          );
        }
        for (final parca in _parcala(arsivPigment)) {
          b.update(
            _db.pigmentTablosu,
            const PigmentTablosuCompanion(arsivlendi: Value(true)),
            where: (t) => t.id.isIn(parca),
          );
        }
        for (final parca in _parcala(arsivRecete)) {
          b.update(
            _db.receteTablosu,
            const ReceteTablosuCompanion(arsivlendi: Value(true)),
            where: (t) => t.id.isIn(parca),
          );
        }
      });
      return EklemeSonucu(
        pigment: plan.pigmentler.length,
        baz: plan.bazlar.length,
        recete: plan.receteler.length,
        kalem: plan.kalemSayisi,
      );
    });
  }

  /// `dogrula` kodun çözüldüğünü garanti eder; çözülmezse işlem geri alınır.
  static String _cozul(Map<String, String> harita, String kod) {
    final id = harita[kod];
    if (id == null) throw StateError('Kod çözülemedi: $kod');
    return id;
  }

  static Iterable<List<String>> _parcala(List<String> liste) sync* {
    const boyut = 500;
    for (var i = 0; i < liste.length; i += boyut) {
      yield liste.sublist(
        i,
        i + boyut < liste.length ? i + boyut : liste.length,
      );
    }
  }

  @override
  Future<YedekVerisi> yedekVerisi() {
    return _db.transaction(() async {
      final pigmentler = await _db.select(_db.pigmentTablosu).get();
      final bazlar = await _db.select(_db.bazMalzemeTablosu).get();
      final receteler = await _db.select(_db.receteTablosu).get();
      final kalemler = await _db.select(_db.receteKalemTablosu).get();
      final fotolar = await DriftFotografDeposu(_db).anaFotolariIzle().first;
      return YedekVerisi(
        pigmentler: pigmentler.map(DriftPigmentDeposu.satirdan).toList(),
        bazlar: bazlar.map(DriftBazMalzemeDeposu.satirdan).toList(),
        receteler: [
          for (final s in receteler)
            Recete(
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
              partiMiktariKg: s.partiMiktariKg,
              olusturmaZamani: s.olusturmaZamani.toUtc(),
              guncellemeZamani: s.guncellemeZamani.toUtc(),
            ),
        ],
        kalemler: [
          for (final k in kalemler)
            YedekKalemi(
              receteId: k.receteId,
              pigmentId: k.pigmentId,
              oranPhr: k.oranPhr,
              girisMiktari: k.girisMiktari,
              girisBirimi: k.girisBirimi,
              sira: k.sira,
            ),
        ],
        anaFotoLablari: <String, Lab>{
          for (final e in fotolar.entries)
            if (e.value.duzeltme is! DuzeltmeOkunamadi) e.key: e.value.fotoLab,
        },
      );
    });
  }

  @override
  Stream<YedekSayilari> sayilariIzle() {
    return _db
        .customSelect(
          'SELECT (SELECT COUNT(*) FROM pigment) AS p, '
          '(SELECT COUNT(*) FROM baz_malzeme) AS b, '
          '(SELECT COUNT(*) FROM recete) AS r, '
          '(SELECT COUNT(*) FROM recete_kalem) AS k',
          readsFrom: {
            _db.pigmentTablosu,
            _db.bazMalzemeTablosu,
            _db.receteTablosu,
            _db.receteKalemTablosu,
          },
        )
        .watchSingle()
        .map(
          (s) => YedekSayilari(
            pigment: s.read<int>('p'),
            baz: s.read<int>('b'),
            recete: s.read<int>('r'),
            kalem: s.read<int>('k'),
          ),
        );
  }
}
