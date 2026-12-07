import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart';

import 'package:renk_recetesi/core/bulut/postgrest.dart';
import 'package:renk_recetesi/core/veri/veritabani.dart';
import 'package:renk_recetesi/features/aktarim/veri/disa_aktarma.dart';
import 'package:renk_recetesi/features/aktarim/veri/drift_aktarim_deposu.dart';
import 'package:renk_recetesi/features/tasima/veri/tasima_deposu.dart';

/// Eski yerel (Drift) veritabanından okuma (docs/BULUT.md 7). Yalnız okur;
/// veritabanı J adımına kadar silinmez.
final class DriftTasimaKaynagi implements TasimaKaynagi {
  DriftTasimaKaynagi(this._db);

  final Veritabani _db;

  @override
  Future<YerelVeri> oku() async {
    final bazlar = await _db.select(_db.bazMalzemeTablosu).get();
    final pigmentler = await _db.select(_db.pigmentTablosu).get();
    final receteler = await _db.select(_db.receteTablosu).get();
    final kalemler = await _db.select(_db.receteKalemTablosu).get();
    final fotograflar = await _db.select(_db.fotografTablosu).get();
    // Baytlar okunmaz; yalnız boyut (bellek).
    final dosyalar = {
      for (final s in await _db
          .customSelect(
            'SELECT fotograf_id, genislik, yukseklik, mime, '
            'length(bayt) AS boyut FROM fotograf_dosya',
            readsFrom: {_db.fotografDosyaTablosu},
          )
          .get())
        s.read<String>('fotograf_id'): s,
    };

    return YerelVeri(
      bazlar: [
        for (final s in bazlar)
          {
            'id': s.id,
            'kod': s.kod,
            'ad': s.ad,
            'tip': s.tip.name,
            'notlar': s.notlar,
            'arsivlendi': s.arsivlendi,
            'olusturma_zamani': zamanYaz(s.olusturmaZamani),
            'guncelleme_zamani': zamanYaz(s.guncellemeZamani),
          },
      ],
      pigmentler: [
        for (final s in pigmentler)
          {
            'id': s.id,
            'kod': s.kod,
            'ad': s.ad,
            'renk_ailesi': s.renkAilesi.name,
            'tip': s.tip.name,
            'tedarikci': s.tedarikci,
            'kg_fiyati': s.kgFiyati,
            'stokta': s.stokta,
            'isi_dayanimi_c': s.isiDayanimiC,
            'notlar': s.notlar,
            'arsivlendi': s.arsivlendi,
            'olusturma_zamani': zamanYaz(s.olusturmaZamani),
            'guncelleme_zamani': zamanYaz(s.guncellemeZamani),
          },
      ],
      receteler: [
        for (final s in receteler)
          {
            'id': s.id,
            'kod': s.kod,
            'renk_adi': s.renkAdi,
            'renk_ailesi': s.renkAilesi.name,
            'baz_malzeme_id': s.bazMalzemeId,
            'numune_kalinligi_mm': s.numuneKalinligiMm,
            'durum': s.durum.name,
            'musteri': s.musteri,
            'tarih': gunYaz(s.tarih?.toUtc()),
            'notlar': s.notlar,
            'parti_miktari_kg': s.partiMiktariKg,
            'arsivlendi': s.arsivlendi,
            'olusturma_zamani': zamanYaz(s.olusturmaZamani),
            'guncelleme_zamani': zamanYaz(s.guncellemeZamani),
          },
      ],
      kalemler: [
        for (final s in kalemler)
          {
            'id': s.id,
            'recete_id': s.receteId,
            'pigment_id': s.pigmentId,
            'oran_phr': s.oranPhr,
            'sira': s.sira,
            'giris_miktari': s.girisMiktari,
            'giris_birimi': s.girisBirimi?.name,
            'olusturma_zamani': zamanYaz(s.olusturmaZamani),
            'guncelleme_zamani': zamanYaz(s.guncellemeZamani),
          },
      ],
      fotograflar: [
        for (final s in fotograflar)
          {
            'id': s.id,
            'recete_id': s.receteId,
            'cekim_tarihi': zamanYaz(s.cekimTarihi),
            'bolge_x': s.bolgeX,
            'bolge_y': s.bolgeY,
            'bolge_gen': s.bolgeGen,
            'bolge_yuk': s.bolgeYuk,
            'duzeltme_bilgisi': _duzeltme(s.duzeltmeBilgisi),
            'ham_r': s.hamR,
            'ham_g': s.hamG,
            'ham_b': s.hamB,
            'foto_l': s.fotoL,
            'foto_a': s.fotoA,
            'foto_b': s.fotoB,
            'genislik': dosyalar[s.id]?.read<int>('genislik'),
            'yukseklik': dosyalar[s.id]?.read<int>('yukseklik'),
            'boyut_bayt': dosyalar[s.id]?.read<int>('boyut'),
            'mime': dosyalar[s.id]?.read<String>('mime'),
            'arsivlendi': s.arsivlendi,
            'olusturma_zamani': zamanYaz(s.olusturmaZamani),
            'guncelleme_zamani': zamanYaz(s.guncellemeZamani),
          },
      ],
      anaFotograflar: {
        for (final s in receteler)
          if (s.anaFotografId case final ana?) s.id: ana,
      },
    );
  }

  /// Bulut CHECK'ine uyan düzeltme bilgisi (`v` = 1, bilinen yöntem);
  /// uymuyorsa `null` (fotoğraf taşınmaz, sonuçta sayılır).
  static Map<String, Object?>? _duzeltme(String metin) {
    try {
      final json = jsonDecode(metin);
      if (json is Map<String, Object?> &&
          '${json['v']}' == '1' &&
          const {'yok', 'beyaz_zemin', 'gri_zemin', 'referans'}
              .contains(json['yontem'])) {
        return json;
      }
    } catch (_) {}
    return null;
  }

  @override
  Future<Uint8List?> fotografBayti(String fotografId) async {
    final satir = await (_db.select(_db.fotografDosyaTablosu)
          ..where((t) => t.fotografId.equals(fotografId)))
        .getSingleOrNull();
    return satir?.bayt;
  }

  @override
  Future<YedekVerisi> yedekVerisi() => DriftAktarimDeposu(_db).yedekVerisi();
}
