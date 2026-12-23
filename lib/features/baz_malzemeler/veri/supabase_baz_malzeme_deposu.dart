import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:renk_recetesi/core/bulut/postgrest.dart';
import 'package:renk_recetesi/core/bulut/yenileme.dart';
import 'package:renk_recetesi/core/veri/kimlik.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme_deposu.dart';

/// [BazMalzemeDeposu]'nun Supabase (PostgREST) uygulaması (docs/BULUT.md 5).
///
/// Tablo `baz_malzeme`; kurallar (CHECK, benzersiz kod, RLS) veritabanında
/// da vardır, depo aynı denetimleri önceden yapar (hızlı, Türkçe hata).
/// Akışlar Realtime değil çek/yenile ([cekmeAkisi]); her yazmadan sonra
/// açık listeler yeniden çekilir.
final class SupabaseBazMalzemeDeposu implements BazMalzemeDeposu {
  SupabaseBazMalzemeDeposu(this._istemci, this._yenileyici);

  final SupabaseClient _istemci;
  final Yenileyici _yenileyici;

  static const String tablo = 'baz_malzeme';

  /// Okunan sütunlar.
  static const String sutunlar =
      'id, kod, ad, tip, notlar, arsivlendi, olusturma_zamani, '
      'guncelleme_zamani';

  SupabaseQueryBuilder get _tablo => _istemci.from(tablo);

  Future<List<BazMalzeme>> _hepsi(bool arsivlilerDahil) => bulutla(() async {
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
  Future<List<BazMalzeme>> listele({bool arsivlilerDahil = false}) =>
      _hepsi(arsivlilerDahil);

  @override
  Stream<List<BazMalzeme>> izle({bool arsivlilerDahil = false}) =>
      cekmeAkisi(_yenileyici, () => _hepsi(arsivlilerDahil));

  @override
  Future<BazMalzeme?> getir(String id) => bulutla(() async {
        if (!uuidMi(id)) return null;
        final satir =
            await _tablo.select(sutunlar).eq('id', id).maybeSingle();
        return satir == null ? null : satirdan(satir);
      });

  @override
  Future<BazMalzeme> ekle(BazMalzemeGirdisi girdi, {String? id}) async {
    final g = girdi.normallestir();
    final kimlik = id ?? yeniKimlik();
    final BazMalzeme eklenen;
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
  Future<BazMalzeme> guncelle(
    String id,
    BazMalzemeGirdisi girdi, {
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

  /// Tek satırı günceller; satır yoksa `KayitBulunamadiHatasi`. Gönderilen
  /// `guncelleme_zamani` beklenen değerdir (tetikleyici denetler, RR409).
  Future<BazMalzeme> _guncelle(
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

  static Map<String, Object?> _degerler(BazMalzemeGirdisi g) => {
        'kod': g.kod,
        'ad': g.ad,
        'tip': g.tip.name,
        'notlar': g.notlar,
      };

  /// PostgREST satırını modele çevirir (reçete deposu da kullanır).
  static BazMalzeme satirdan(Satir s) => BazMalzeme(
        id: s['id'] as String,
        kod: s['kod'] as String,
        ad: s['ad'] as String,
        // Yeni sürümün eklediği tip eski sürümde listeyi düşürmesin.
        tip: BazMalzemeTipi.values.asNameMap()[s['tip']] ??
            BazMalzemeTipi.diger,
        notlar: s['notlar'] as String?,
        arsivlendi: s['arsivlendi'] as bool,
        olusturmaZamani: zamanOku(s['olusturma_zamani']),
        guncellemeZamani: zamanOku(s['guncelleme_zamani']),
      );
}
