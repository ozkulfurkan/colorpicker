import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:renk_recetesi/core/bulut/postgrest.dart';
import 'package:renk_recetesi/core/bulut/yenileme.dart';
import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/core/veri/kimlik.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/features/olcumler/veri/olcum.dart';
import 'package:renk_recetesi/features/olcumler/veri/olcum_deposu.dart';

/// [OlcumDeposu]'nun Supabase uygulaması (göç 0003, docs/BULUT.md 12).
final class SupabaseOlcumDeposu implements OlcumDeposu {
  SupabaseOlcumDeposu(this._istemci, this._yenileyici);

  final SupabaseClient _istemci;
  final Yenileyici _yenileyici;

  static const String sutunlar =
      'id, recete_id, l, a, b, cihazin_l, cihazin_a, cihazin_b, '
      'reflektans_baslangic_nm, reflektans_adim_nm, reflektans, isik, '
      'gozlemci, mod, tekrar_sayisi, aciklik_mm, cihaz_adi, kalinlik_mm, '
      'yogunluk, zemin, olcum_tarihi, gecerli, modele_dahil, olusturma_zamani, '
      'guncelleme_zamani';

  @override
  Stream<List<CihazOlcum>> izle(String receteId) => cekmeAkisi(
        _yenileyici,
        () => bulutla(() async {
          if (!uuidMi(receteId)) return const [];
          final satirlar = await sayfaliOku(() => _istemci
              .from('cihaz_olcum')
              .select(sutunlar)
              .eq('recete_id', receteId)
              .eq('arsivlendi', false)
              .order('id'));
          return satirlar.map(satirdan).toList()..sort(olcumSirasi);
        }),
      );

  @override
  Future<void> kaydet(
    String receteId,
    OlcumGirdisi girdi, {
    bool gecerli = false,
  }) async {
    if (!uuidMi(receteId)) throw KayitBulunamadiHatasi();
    final g = girdi.normallestir();
    // Kimlik istemcide üretilir: yanıt gelmeden kopan deneme yinelenirse
    // ikinci ölçüm oluşmaz.
    await _yaz('olcum_kaydet', {
      'p_recete_id': receteId,
      'p_olcum': {...olcumJson(g), 'id': g.id ?? yeniKimlik()},
      'p_gecerli': gecerli,
    });
  }

  @override
  Future<void> gecerliYap(String id) => _yaz('olcum_gecerli_yap', {'p_id': id});

  @override
  Future<void> arsivle(String id) => _yaz('olcum_arsivle', {'p_id': id});

  @override
  Future<void> modeleKat(String id, {required bool dahil}) async {
    try {
      await bulutla(() async {
        final satirlar = await _istemci
            .from('cihaz_olcum')
            .update({'modele_dahil': dahil})
            .eq('id', id)
            .select('id');
        if (satirlar.isEmpty) await guncellenemedi(_istemci, 'cihaz_olcum', id);
      });
    } finally {
      await _yenileyici.yazmadanSonra();
    }
  }

  Future<void> _yaz(String ad, Map<String, Object?> girdi) async {
    try {
      await bulutla(() => _istemci.rpc<Object?>(ad, params: girdi));
    } finally {
      await _yenileyici.yazmadanSonra();
    }
  }

  @override
  Stream<OlcumVarsayilani> varsayilaniIzle() =>
      cekmeAkisi(_yenileyici, varsayilan);

  Future<OlcumVarsayilani> varsayilan() => bulutla(() async {
        final satir = await _istemci
            .from('ayar')
            .select('deger')
            .eq('anahtar', 'olcum_kosullari')
            .maybeSingle();
        return satir == null
            ? const OlcumVarsayilani()
            : OlcumVarsayilani.jsondan(satir['deger'] as Satir);
      });

  @override
  Future<void> varsayilaniYaz(OlcumVarsayilani v) async {
    try {
      await bulutla(
        () => _istemci
            .from('ayar')
            .upsert({'anahtar': 'olcum_kosullari', 'deger': v.json}),
      );
    } finally {
      await _yenileyici.yazmadanSonra();
    }
  }

  /// `l`, `a`, `b` sütunları (hedefte de aynı adlarla).
  static Lab labdan(Satir s) => Lab(
        ondalikOku(s['l'])!,
        ondalikOku(s['a'])!,
        ondalikOku(s['b'])!,
      );

  static Reflektans? reflektanstan(Satir s) => switch (s['reflektans']) {
        final List<Object?> degerler => Reflektans(
            baslangicNm: tamsayiOku(s['reflektans_baslangic_nm'])!,
            adimNm: tamsayiOku(s['reflektans_adim_nm'])!,
            degerler: [for (final d in degerler) ondalikOku(d)!],
          ),
        _ => null,
      };

  /// PostgREST satırını modele çevirir (reçete deposu da kullanır).
  static CihazOlcum satirdan(Satir s) {
    final cihazinL = ondalikOku(s['cihazin_l']);
    return CihazOlcum(
      id: s['id'] as String,
      receteId: s['recete_id'] as String,
      lab: labdan(s),
      cihazinLab: cihazinL == null
          ? null
          : Lab(
              cihazinL,
              ondalikOku(s['cihazin_a'])!,
              ondalikOku(s['cihazin_b'])!,
            ),
      reflektans: reflektanstan(s),
      kosullar: OlcumKosullari.jsondan(s),
      aciklikMm: ondalikOku(s['aciklik_mm']),
      cihazAdi: s['cihaz_adi'] as String?,
      kalinlikMm: ondalikOku(s['kalinlik_mm']),
      yogunluk: ondalikOku(s['yogunluk']),
      zemin: OlcumZemini.values.asNameMap()[s['zemin']],
      tarih: gunOku(s['olcum_tarihi']),
      gecerli: s['gecerli'] as bool,
      modeleDahil: s['modele_dahil'] as bool? ?? true,
      olusturmaZamani: zamanOku(s['olusturma_zamani']),
      guncellemeZamani: zamanOku(s['guncelleme_zamani']),
    );
  }
}

/// RPC'lerin beklediği ölçüm sütunları. [g] normalleştirilmiş olmalı.
Map<String, Object?> olcumJson(OlcumGirdisi g) {
  final kullanilan = g.kullanilanLab!;
  final cihazin = g.reflektans == null ? null : g.lab;
  final beklenen = g.beklenen;
  return {
    if (g.id != null) 'id': g.id,
    if (beklenen != null) 'guncelleme_zamani': zamanYaz(beklenen),
    'l': kullanilan.l,
    'a': kullanilan.a,
    'b': kullanilan.b,
    'cihazin_l': cihazin?.l,
    'cihazin_a': cihazin?.a,
    'cihazin_b': cihazin?.b,
    'reflektans_baslangic_nm': g.reflektans?.baslangicNm,
    'reflektans_adim_nm': g.reflektans?.adimNm,
    'reflektans': g.reflektans?.degerler,
    ...g.kosullar.json,
    'aciklik_mm': g.aciklikMm,
    'cihaz_adi': g.cihazAdi,
    'kalinlik_mm': g.kalinlikMm,
    'yogunluk': g.yogunluk,
    'zemin': g.zemin?.name,
    'olcum_tarihi': gunYaz(g.tarih),
  };
}
