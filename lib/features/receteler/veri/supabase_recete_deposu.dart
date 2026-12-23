import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:renk_recetesi/core/bulut/postgrest.dart';
import 'package:renk_recetesi/core/bulut/yenileme.dart';
import 'package:renk_recetesi/core/veri/kimlik.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/supabase_baz_malzeme_deposu.dart';
import 'package:renk_recetesi/features/formulasyon/veri/hedef.dart';
import 'package:renk_recetesi/features/olcumler/veri/olcum.dart';
import 'package:renk_recetesi/features/olcumler/veri/supabase_olcum_deposu.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';
import 'package:renk_recetesi/features/pigmentler/veri/supabase_pigment_deposu.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';
import 'package:renk_recetesi/features/receteler/veri/recete_deposu.dart';

/// [ReceteDeposu]'nun Supabase uygulaması (docs/BULUT.md 4, 5).
///
/// Okuma tek istekte reçete + baz + kalem + pigment (PostgREST gömülü
/// kaynak), 1000'lik sayfalarla. Reçete ve kalemleri RPC ile tek işlemde
/// yazılır (`recete_ekle`, `recete_guncelle`; kalem eşitleme Drift
/// `_kalemleriYaz` ile aynı). Depo arşiv/tekrar kurallarını önceden
/// denetler (Türkçe, alan bazlı hata); veritabanı aynılarını yeniden
/// uygular. Reçeteyle birlikte yalnız geçerli cihaz ölçümü okunur.
final class SupabaseReceteDeposu implements ReceteDeposu {
  SupabaseReceteDeposu(this._istemci, this._yenileyici);

  final SupabaseClient _istemci;
  final Yenileyici _yenileyici;

  /// Okunan reçete sütunları (`cihaz_*` yok; aktarım deposu da kullanır).
  static const String receteSutunlari =
      'id, kod, renk_adi, renk_ailesi, baz_malzeme_id, numune_kalinligi_mm, '
      'durum, musteri, tarih, notlar, arsivlendi, ana_fotograf_id, '
      'parti_miktari_kg, deneme_no, olusturma_zamani, guncelleme_zamani';

  static const String _secim = '$receteSutunlari, '
      'baz_malzeme(${SupabaseBazMalzemeDeposu.sutunlar}), '
      'recete_kalem(id, pigment_id, oran_phr, sira, giris_miktari, '
      'giris_birimi, pigment(${SupabasePigmentDeposu.sutunlar})), '
      'cihaz_olcum(${SupabaseOlcumDeposu.sutunlar}), '
      'hedef(id, l, a, b, reflektans_baslangic_nm, reflektans_adim_nm, '
      'reflektans, isik, gozlemci, mod, foto_bayt)';

  Future<List<ReceteDetayi>> _oku({bool? arsivli, String? id}) =>
      bulutla(() async {
        final satirlar = await sayfaliOku(() {
          var sorgu = _istemci
              .from('recete')
              .select(_secim)
              .eq('cihaz_olcum.gecerli', true);
          if (arsivli != null) sorgu = sorgu.eq('arsivlendi', arsivli);
          if (id != null) sorgu = sorgu.eq('id', id);
          return sorgu.order('kod');
        });
        return satirlar.map(_detay).toList()
          ..sort((a, b) => a.recete.kod.compareTo(b.recete.kod));
      });

  @override
  Stream<List<ReceteDetayi>> izle() =>
      cekmeAkisi(_yenileyici, () => _oku(arsivli: false));

  @override
  Stream<List<ReceteDetayi>> arsivIzle() =>
      cekmeAkisi(_yenileyici, () => _oku(arsivli: true));

  @override
  Stream<ReceteDetayi?> tekIzle(String id) =>
      cekmeAkisi(_yenileyici, () => getir(id));

  @override
  Future<ReceteDetayi?> getir(String id) async {
    if (!uuidMi(id)) return null;
    final liste = await _oku(id: id);
    return liste.isEmpty ? null : liste.single;
  }

  @override
  Future<ReceteDetayi> ekle(ReceteGirdisi girdi, {String? id}) async {
    final g = girdi.normallestir();
    final kimlik = id ?? yeniKimlik();
    try {
      // Aynı kimlikle yeniden kaydetme: önceki deneme yazılmışsa o döner.
      final mevcut = await getir(kimlik);
      if (mevcut != null) return mevcut;
      bazMalzemeyiDenetle(await _baz(g.bazMalzemeId));
      kalemleriDenetle(g.kalemler, await _pigmentler(g.kalemler));
      await bulutla(() async {
        try {
          await _istemci.rpc<Object?>('recete_ekle', params: {
            'p_recete': {'id': kimlik, ..._degerler(g)},
            'p_kalemler': _kalemler(g),
            'p_olcum': _olcum(g),
            'p_hedef': g.hedef == null ? null : _hedefJson(g.hedef!),
          });
        } catch (hata) {
          // Yanıt gelmeden kopan ilk deneme yazılmış olabilir.
          if (benzersizlikHatasiMi(hata) && await getir(kimlik) != null) {
            return;
          }
          rethrow;
        }
      }, kod: g.kod);
    } finally {
      await _yenileyici.yazmadanSonra();
    }
    return _getirVeyaHata(kimlik);
  }

  @override
  Future<ReceteDetayi> guncelle(
    String id,
    ReceteGirdisi girdi, {
    DateTime? beklenen,
  }) async {
    // Önce kayıt aranır, sonra girdi doğrulanır (B-301).
    final eski = await getir(id);
    if (eski == null) throw KayitBulunamadiHatasi();
    final g = girdi.normallestir();
    try {
      bazMalzemeyiDenetle(
        await _baz(g.bazMalzemeId),
        eskiBazId: eski.recete.bazMalzemeId,
      );
      kalemleriDenetle(
        g.kalemler,
        await _pigmentler(g.kalemler),
        eskiPigmentIdleri: {for (final k in eski.kalemler) k.pigment.id},
      );
      await bulutla(
        () => _istemci.rpc<Object?>('recete_guncelle', params: {
          'p_id': id,
          // RPC her zaman beklenen zamanı denetler; verilmezse az önce
          // okunan değer (son yazan kazanır).
          'p_beklenen': zamanYaz(beklenen ?? eski.recete.guncellemeZamani),
          'p_recete': _degerler(g),
          'p_kalemler': _kalemler(g),
          'p_olcum': _olcum(g),
        }),
        kod: g.kod,
      );
    } finally {
      await _yenileyici.yazmadanSonra();
    }
    return _getirVeyaHata(id);
  }

  @override
  Future<void> onayla(String id) =>
      _alanYaz(id, {'durum': ReceteDurumu.onayli.name});

  @override
  Future<void> arsivle(String id) => _alanYaz(id, {'arsivlendi': true});

  @override
  Future<void> arsivdenCikar(String id) => _alanYaz(id, {'arsivlendi': false});

  Future<void> _alanYaz(String id, Map<String, Object> degerler) async {
    if (!uuidMi(id)) throw KayitBulunamadiHatasi();
    try {
      await bulutla(() async {
        final satirlar = await _istemci
            .from('recete')
            .update(degerler)
            .eq('id', id)
            .select('id');
        if (satirlar.isEmpty) await guncellenemedi(_istemci, 'recete', id);
      });
    } finally {
      await _yenileyici.yazmadanSonra();
    }
  }

  Future<ReceteDetayi> _getirVeyaHata(String id) async {
    final detay = await getir(id);
    if (detay == null) throw KayitBulunamadiHatasi();
    return detay;
  }

  Future<BazMalzeme?> _baz(String id) async {
    if (!uuidMi(id)) return null;
    return bulutla(() async {
      final satir = await _istemci
          .from('baz_malzeme')
          .select(SupabaseBazMalzemeDeposu.sutunlar)
          .eq('id', id)
          .maybeSingle();
      return satir == null ? null : SupabaseBazMalzemeDeposu.satirdan(satir);
    });
  }

  Future<Map<String, Pigment>> _pigmentler(
    List<ReceteKalemGirdisi> kalemler,
  ) async {
    final idler = {
      for (final k in kalemler)
        if (uuidMi(k.pigmentId)) k.pigmentId,
    }.toList();
    if (idler.isEmpty) return const {};
    return bulutla(() async {
      final sonuc = <String, Pigment>{};
      // URL uzunluğu için 100'lük parçalar.
      for (var i = 0; i < idler.length; i += 100) {
        final parca =
            idler.sublist(i, i + 100 < idler.length ? i + 100 : idler.length);
        final satirlar = await _istemci
            .from('pigment')
            .select(SupabasePigmentDeposu.sutunlar)
            .inFilter('id', parca);
        for (final s in satirlar) {
          final p = SupabasePigmentDeposu.satirdan(s);
          sonuc[p.id] = p;
        }
      }
      return sonuc;
    });
  }

  static Map<String, Object?> _degerler(ReceteGirdisi g) => {
        'kod': g.kod,
        'renk_adi': g.renkAdi,
        'renk_ailesi': g.renkAilesi.name,
        'baz_malzeme_id': g.bazMalzemeId,
        'numune_kalinligi_mm': g.numuneKalinligiMm,
        'durum': g.durum.name,
        'musteri': g.musteri,
        'tarih': gunYaz(g.tarih),
        'notlar': g.notlar,
        'parti_miktari_kg': g.partiMiktariKg,
      };

  static List<Map<String, Object?>> _kalemler(ReceteGirdisi g) => [
        for (final k in g.kalemler)
          {
            'pigment_id': k.pigmentId,
            'oran_phr': k.oranPhr,
            'giris_miktari': k.girisMiktari,
            'giris_birimi': k.girisBirimi?.name,
          },
      ];

  static Map<String, Object?>? _olcum(ReceteGirdisi g) =>
      g.olcum == null ? null : olcumJson(g.olcum!);

  static Map<String, Object?> _hedefJson(RenkHedefi h) => {
        'id': h.id,
        'l': h.renk.lab.l,
        'a': h.renk.lab.a,
        'b': h.renk.lab.b,
        'reflektans_baslangic_nm': h.renk.reflektans?.baslangicNm,
        'reflektans_adim_nm': h.renk.reflektans?.adimNm,
        'reflektans': h.renk.reflektans?.degerler,
        ...h.renk.kosullar.json,
      };

  static ReceteDetayi _detay(Satir s) {
    final kalemler = [
      for (final k in (s['recete_kalem'] as List).cast<Satir>())
        ReceteKalemi(
          id: k['id'] as String,
          pigment: SupabasePigmentDeposu.satirdan(k['pigment'] as Satir),
          oranPhr: ondalikOku(k['oran_phr'])!,
          sira: tamsayiOku(k['sira'])!,
          girisMiktari: ondalikOku(k['giris_miktari']),
          girisBirimi: k['giris_birimi'] == null
              ? null
              : MiktarBirimi.values.byName(k['giris_birimi'] as String),
        ),
    ]..sort((a, b) => a.sira.compareTo(b.sira));
    final olcumler = (s['cihaz_olcum'] as List).cast<Satir>();
    return ReceteDetayi(
      recete: receteSatirdan(s),
      bazMalzeme: SupabaseBazMalzemeDeposu.satirdan(s['baz_malzeme'] as Satir),
      kalemler: kalemler,
      gecerliOlcum: olcumler.isEmpty
          ? null
          : SupabaseOlcumDeposu.satirdan(olcumler.first),
      hedef: switch (s['hedef']) {
        final Satir h => RenkHedefi(
            id: h['id'] as String,
            renk: FormulasyonHedefi(
              lab: SupabaseOlcumDeposu.labdan(h),
              reflektans: SupabaseOlcumDeposu.reflektanstan(h),
              kosullar: OlcumKosullari.jsondan(h),
            ),
            fotografVar: h['foto_bayt'] != null,
          ),
        _ => null,
      },
    );
  }

  /// PostgREST `recete` satırını modele çevirir (aktarım deposu da kullanır).
  static Recete receteSatirdan(Satir s) => Recete(
        id: s['id'] as String,
        kod: s['kod'] as String,
        renkAdi: s['renk_adi'] as String,
        renkAilesi: RenkAilesi.values.byName(s['renk_ailesi'] as String),
        bazMalzemeId: s['baz_malzeme_id'] as String,
        numuneKalinligiMm: ondalikOku(s['numune_kalinligi_mm']),
        durum: ReceteDurumu.values.byName(s['durum'] as String),
        musteri: s['musteri'] as String?,
        tarih: gunOku(s['tarih']),
        notlar: s['notlar'] as String?,
        arsivlendi: s['arsivlendi'] as bool,
        anaFotografId: s['ana_fotograf_id'] as String?,
        olusturmaZamani: zamanOku(s['olusturma_zamani']),
        guncellemeZamani: zamanOku(s['guncelleme_zamani']),
        partiMiktariKg: ondalikOku(s['parti_miktari_kg']),
        denemeNo: tamsayiOku(s['deneme_no']),
      );
}
