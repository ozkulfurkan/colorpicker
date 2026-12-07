import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:renk_recetesi/core/bulut/postgrest.dart';
import 'package:renk_recetesi/core/bulut/yenileme.dart';
import 'package:renk_recetesi/core/veri/kimlik.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment_deposu.dart';

/// [PigmentDeposu]'nun Supabase (PostgREST) uygulaması (docs/BULUT.md 5).
///
/// Tablo `pigment`; kurallar (CHECK, benzersiz kod, RLS) veritabanında
/// da vardır, depo aynı denetimleri önceden yapar (hızlı, Türkçe hata).
/// Akışlar Realtime değil çek/yenile ([cekmeAkisi]); her yazmadan sonra
/// açık listeler yeniden çekilir.
final class SupabasePigmentDeposu implements PigmentDeposu {
  SupabasePigmentDeposu(this._istemci, this._yenileyici);

  final SupabaseClient _istemci;
  final Yenileyici _yenileyici;

  static const String tablo = 'pigment';

  /// Okunan sütunlar.
  static const String sutunlar =
      'id, kod, ad, renk_ailesi, tip, tedarikci, kg_fiyati, stokta, '
      'isi_dayanimi_c, notlar, arsivlendi, olusturma_zamani, guncelleme_zamani';

  SupabaseQueryBuilder get _tablo => _istemci.from(tablo);

  Future<List<Pigment>> _hepsi(bool arsivlilerDahil) => bulutla(() async {
        final satirlar = await sayfaliOku(() {
          final sorgu = _tablo.select(sutunlar);
          return (arsivlilerDahil ? sorgu : sorgu.eq('arsivlendi', false))
              .order('kod');
        });
        // Sıra istemcide (Postgres harmanlaması noktalamayı farklı
        // sıralayabilir; yerel depolarla aynı sıra: kod karşılaştırması).
        return satirlar.map(satirdan).toList()
          ..sort((a, b) => a.kod.compareTo(b.kod));
      });

  @override
  Future<List<Pigment>> listele({bool arsivlilerDahil = false}) =>
      _hepsi(arsivlilerDahil);

  @override
  Stream<List<Pigment>> izle({bool arsivlilerDahil = false}) =>
      cekmeAkisi(_yenileyici, () => _hepsi(arsivlilerDahil));

  @override
  Future<Pigment?> getir(String id) => bulutla(() async {
        if (!uuidMi(id)) return null;
        final satir =
            await _tablo.select(sutunlar).eq('id', id).maybeSingle();
        return satir == null ? null : satirdan(satir);
      });

  @override
  Future<Pigment> ekle(PigmentGirdisi girdi, {String? id}) async {
    final g = girdi.normallestir();
    final kimlik = id ?? yeniKimlik();
    final Pigment eklenen;
    try {
      eklenen = await bulutla(() async {
        try {
          final satir = await _tablo
              .insert({'id': kimlik, ..._degerler(g)})
              .select(sutunlar)
              .single();
          return satirdan(satir);
        } catch (hata) {
          // Aynı kimlikle yeniden kaydetme (yanıt gelmeden kopan ilk
          // deneme başarılı olmuş): var olan kayıt döner, yinelenmez.
          if (benzersizlikHatasiMi(hata)) {
            final mevcut = await getir(kimlik);
            if (mevcut != null) return mevcut;
          }
          rethrow;
        }
      }, kod: g.kod);
    } finally {
      await _yenileyici.yazmadanSonra();
    }
    return eklenen;
  }

  @override
  Future<Pigment> guncelle(
    String id,
    PigmentGirdisi girdi, {
    DateTime? beklenen,
  }) async {
    // Sözleşme (B-210): önce kayıt aranır, sonra girdi doğrulanır.
    if (await getir(id) == null) throw KayitBulunamadiHatasi();
    final g = girdi.normallestir();
    return _guncelle(
      id,
      {
        ..._degerler(g),
        if (beklenen != null) 'guncelleme_zamani': zamanYaz(beklenen),
      },
      kod: g.kod,
    );
  }

  @override
  Future<void> arsivle(String id) =>
      _guncelle(id, const {'arsivlendi': true});

  @override
  Future<void> arsivdenCikar(String id) =>
      _guncelle(id, const {'arsivlendi': false});

  @override
  Future<void> stokDegistir(String id, {required bool stokta}) =>
      _guncelle(id, {'stokta': stokta});

  /// Tek satırı günceller; satır yoksa `KayitBulunamadiHatasi`. Gönderilen
  /// `guncelleme_zamani` beklenen değerdir (tetikleyici denetler, RR409).
  Future<Pigment> _guncelle(
    String id,
    Map<String, Object?> degerler, {
    String? kod,
  }) async {
    if (!uuidMi(id)) throw KayitBulunamadiHatasi();
    try {
      return await bulutla(() async {
        final satirlar =
            await _tablo.update(degerler).eq('id', id).select(sutunlar);
        if (satirlar.isEmpty) await guncellenemedi(_istemci, tablo, id);
        return satirdan(satirlar.single);
      }, kod: kod);
    } finally {
      await _yenileyici.yazmadanSonra();
    }
  }

  static Map<String, Object?> _degerler(PigmentGirdisi g) => {
        'kod': g.kod,
        'ad': g.ad,
        'renk_ailesi': g.renkAilesi.name,
        'tip': g.tip.name,
        'tedarikci': g.tedarikci,
        'kg_fiyati': g.kgFiyati,
        'stokta': g.stokta,
        'isi_dayanimi_c': g.isiDayanimiC,
        'notlar': g.notlar,
      };

  /// PostgREST satırını modele çevirir (reçete deposu da kullanır).
  static Pigment satirdan(Satir s) => Pigment(
        id: s['id'] as String,
        kod: s['kod'] as String,
        ad: s['ad'] as String,
        renkAilesi: RenkAilesi.values.byName(s['renk_ailesi'] as String),
        tip: PigmentTipi.values.byName(s['tip'] as String),
        tedarikci: s['tedarikci'] as String?,
        kgFiyati: ondalikOku(s['kg_fiyati']),
        stokta: s['stokta'] as bool,
        isiDayanimiC: tamsayiOku(s['isi_dayanimi_c']),
        notlar: s['notlar'] as String?,
        arsivlendi: s['arsivlendi'] as bool,
        olusturmaZamani: zamanOku(s['olusturma_zamani']),
        guncellemeZamani: zamanOku(s['guncelleme_zamani']),
      );
}
