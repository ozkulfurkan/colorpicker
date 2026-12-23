import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:renk_recetesi/core/bulut/postgrest.dart';
import 'package:renk_recetesi/core/bulut/yenileme.dart';
import 'package:renk_recetesi/core/renk/renk_uzayi.dart';
import 'package:renk_recetesi/core/veri/kimlik.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/features/aktarim/veri/aktarim_deposu.dart';
import 'package:renk_recetesi/features/aktarim/veri/disa_aktarma.dart';
import 'package:renk_recetesi/features/aktarim/veri/ice_aktarma.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/supabase_baz_malzeme_deposu.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf.dart';
import 'package:renk_recetesi/features/fotograflar/veri/supabase_fotograf_deposu.dart';
import 'package:renk_recetesi/features/olcumler/veri/olcum.dart';
import 'package:renk_recetesi/features/olcumler/veri/supabase_olcum_deposu.dart';
import 'package:renk_recetesi/features/pigmentler/veri/supabase_pigment_deposu.dart';
import 'package:renk_recetesi/features/receteler/veri/supabase_recete_deposu.dart';

/// [AktarimDeposu]'nun Supabase uygulaması (docs/BULUT.md 4, 10).
///
/// İçe aktarma RPC `toplu_ekle` ile **parçalı** yapılır: Supabase'de
/// `authenticated` rolünün sorgu zaman aşımı 8 sn; 22 000 satır tek
/// çağrıda bunu aşıyor (KARARLAR 2026-12-07). Her parça kendi işlemidir:
/// - kimlikler istemcide üretilir; `toplu_ekle` var olan kimliği atlar,
/// - bir reçete ve kalemleri hep aynı parçadadır,
/// - baz/pigment arşiv bayrakları yalnız SON parçada gönderilir (sonraki
///   parçadaki reçete arşivlenmiş baza / pigmente bağlanamaz); reçete arşivi
///   kendi parçasında,
/// - yarıda kesilirse eklenenler kalır; kullanıcı aynı dosyayı yeniden
///   yüklediğinde eklenenler "Atlandı" sayılır, kalanlar eklenir. Kesilen
///   denemenin bekleyen baz/pigment arşivleri depoda tutulur ve bir sonraki
///   içe aktarmanın son parçasında uygulanır.
///
/// Yedek okuması 1000'lik sayfalarla (PostgREST sınırı).
final class SupabaseAktarimDeposu implements AktarimDeposu {
  SupabaseAktarimDeposu(
    this._istemci,
    this._yenileyici, {
    this.parcaSatirEnCok = 2000,
  });

  final SupabaseClient _istemci;
  final Yenileyici _yenileyici;

  /// Bir `toplu_ekle` çağrısındaki en çok satır (baz + pigment + reçete +
  /// kalem). Tek reçete ve kalemleri bölünmez.
  final int parcaSatirEnCok;

  /// Yarıda kalan içe aktarmanın uygulanamayan arşiv bayrakları.
  final Set<String> _bekleyenBazArsivi = {};
  final Set<String> _bekleyenPigmentArsivi = {};

  /// Son `ekle`'nin çağrı sayısı (testler için).
  int sonParcaSayisi = 0;

  Future<Map<String, MevcutKayit>> _kodlar(String tablo) async {
    final satirlar = await sayfaliOku(() =>
        _istemci.from(tablo).select('id, kod, arsivlendi').order('id'));
    return {
      for (final s in satirlar)
        s['kod'] as String:
            MevcutKayit(s['id'] as String, arsivli: s['arsivlendi'] as bool),
    };
  }

  @override
  Future<MevcutKayitlar> mevcutKayitlar() => bulutla(() async {
        final sonuc = await Future.wait([
          _kodlar('baz_malzeme'),
          _kodlar('pigment'),
          _kodlar('recete'),
        ]);
        final kodu = {
          for (final e in sonuc[2].entries) e.value.id: e.key,
        };
        final olcumler = sayfaliOku(() => _istemci
            .from('cihaz_olcum')
            .select('recete_id, l, a, b, isik, gozlemci, mod, tekrar_sayisi, '
                'olcum_tarihi, reflektans_adim_nm')
            .order('id'));
        final varsayilan =
            await SupabaseOlcumDeposu(_istemci, _yenileyici).varsayilan();
        return MevcutKayitlar(
          bazlar: sonuc[0],
          pigmentler: sonuc[1],
          receteler: sonuc[2],
          olcumler: {
            for (final o in await olcumler)
              olcumImzasi(
                kodu[o['recete_id']] ?? '',
                Lab(
                  ondalikOku(o['l'])!,
                  ondalikOku(o['a'])!,
                  ondalikOku(o['b'])!,
                ),
                OlcumKosullari.jsondan(o),
                gunOku(o['olcum_tarihi']),
                dalgaBoyu: o['reflektans_adim_nm'] != null,
              ),
          },
          olcumKosullari: varsayilan.kosullar,
        );
      });

  @override
  Future<EklemeSonucu> ekle(OkunanVeri veri, {DateTime? simdi}) async {
    final an = simdi ?? DateTime.now();
    final zaman = zamanYaz(an);
    final mevcut = await mevcutKayitlar();
    final plan = (await dogrulaParcali(veri, mevcut, simdi: an)).plan;
    if (plan.bos && _bekleyenBazArsivi.isEmpty &&
        _bekleyenPigmentArsivi.isEmpty) {
      return const EklemeSonucu();
    }

    final bazId = {for (final e in mevcut.bazlar.entries) e.key: e.value.id};
    final pigmentId = {
      for (final e in mevcut.pigmentler.entries) e.key: e.value.id,
    };
    final receteId = {
      for (final e in mevcut.receteler.entries) e.key: e.value.id,
    };
    final arsivBaz = <String>{..._bekleyenBazArsivi};
    final arsivPigment = <String>{..._bekleyenPigmentArsivi};

    final parcalar = <_Parca>[_Parca()];
    _Parca yer(int satir) {
      final son = parcalar.last;
      if (son.satir > 0 && son.satir + satir > parcaSatirEnCok) {
        parcalar.add(_Parca());
      }
      return parcalar.last..satir += satir;
    }

    for (final p in plan.bazlar) {
      final id = yeniKimlik();
      bazId[p.girdi.kod] = id;
      if (p.arsiv) arsivBaz.add(id);
      yer(1).bazlar.add({
        'id': id,
        'kod': p.girdi.kod,
        'ad': p.girdi.ad,
        'tip': p.girdi.tip.name,
        'notlar': p.girdi.notlar,
        'olusturma_zamani': zaman,
        'guncelleme_zamani': zaman,
      });
    }
    for (final p in plan.pigmentler) {
      final g = p.girdi;
      final id = yeniKimlik();
      pigmentId[g.kod] = id;
      if (p.arsiv) arsivPigment.add(id);
      yer(1).pigmentler.add({
        'id': id,
        'kod': g.kod,
        'ad': g.ad,
        'renk_ailesi': g.renkAilesi.name,
        'tip': g.tip.name,
        'tedarikci': g.tedarikci,
        'kg_fiyati': g.kgFiyati,
        'stokta': g.stokta,
        'isi_dayanimi_c': g.isiDayanimiC,
        'notlar': g.notlar,
        'olusturma_zamani': zaman,
        'guncelleme_zamani': zaman,
      });
    }
    for (final p in plan.receteler) {
      final g = p.girdi;
      final id = yeniKimlik();
      receteId[g.kod] = id;
      final parca = yer(1 + p.kalemler.length);
      if (p.arsiv) parca.arsivRecete.add(id);
      parca.receteler.add({
        'id': id,
        'kod': g.kod,
        'renk_adi': g.renkAdi,
        'renk_ailesi': g.renkAilesi.name,
        'baz_malzeme_id': _cozul(bazId, p.bazKod),
        'numune_kalinligi_mm': g.numuneKalinligiMm,
        'durum': g.durum.name,
        'musteri': g.musteri,
        'tarih': gunYaz(g.tarih),
        'notlar': g.notlar,
        'parti_miktari_kg': g.partiMiktariKg,
        'olusturma_zamani': zaman,
        'guncelleme_zamani': zaman,
      });
      for (final (sira, k) in p.kalemler.indexed) {
        parca.kalemler.add({
          'id': yeniKimlik(),
          'recete_id': id,
          'pigment_id': _cozul(pigmentId, k.pigmentKod),
          'oran_phr': k.oranPhr,
          'sira': sira,
          'giris_miktari': k.girisMiktari,
          'giris_birimi': k.girisBirimi?.name,
          'olusturma_zamani': zaman,
          'guncelleme_zamani': zaman,
        });
      }
    }
    parcalar.last
      ..arsivBaz.addAll(arsivBaz)
      ..arsivPigment.addAll(arsivPigment);

    var baz = 0, pigment = 0, recete = 0, kalem = 0, olcum = 0;
    sonParcaSayisi = 0;
    var arsivUygulandi = false;
    try {
      for (final parca in parcalar) {
        final sonuc = await bulutla(
          () => _istemci.rpc<Object?>('toplu_ekle', params: {
            'p': parca.json(),
          }),
          zamanAsimi: const Duration(seconds: 60),
        );
        sonParcaSayisi++;
        if (sonuc is Map) {
          baz += (sonuc['baz'] as num?)?.toInt() ?? 0;
          pigment += (sonuc['pigment'] as num?)?.toInt() ?? 0;
          recete += (sonuc['recete'] as num?)?.toInt() ?? 0;
          kalem += (sonuc['kalem'] as num?)?.toInt() ?? 0;
        }
      }
      _bekleyenBazArsivi.clear();
      _bekleyenPigmentArsivi.clear();
      arsivUygulandi = true;
      // Ölçümler reçetelerden sonra. Yarıda kesilirse aynı dosya yeniden
      // yüklenince eklenenler atlanır ([MevcutKayitlar.olcumler]).
      for (var i = 0; i < plan.olcumler.length; i += olcumParcasi) {
        final sonuc = await bulutla(
          () => _istemci.rpc<Object?>('olcum_toplu_ekle', params: {
            'p': [
              for (final o in plan.olcumler.skip(i).take(olcumParcasi))
                {
                  ...olcumJson(o.girdi),
                  'id': yeniKimlik(),
                  'recete_id': _cozul(receteId, o.receteKod),
                  'gecerli': o.gecerli,
                },
            ],
          }),
          zamanAsimi: const Duration(seconds: 60),
        );
        olcum += (sonuc as num?)?.toInt() ?? 0;
      }
    } catch (_) {
      // Son parçaya ulaşılamadı: arşiv bayrakları sonraki denemede.
      if (!arsivUygulandi) {
        _bekleyenBazArsivi.addAll(arsivBaz);
        _bekleyenPigmentArsivi.addAll(arsivPigment);
      }
      rethrow;
    } finally {
      await _yenileyici.yazmadanSonra();
    }
    return EklemeSonucu(
      baz: baz,
      pigment: pigment,
      recete: recete,
      kalem: kalem,
      olcum: olcum,
    );
  }

  /// Bir `olcum_toplu_ekle` çağrısındaki en çok ölçüm.
  static const int olcumParcasi = 200;

  /// `dogrula` kodun çözüldüğünü garanti eder.
  static String _cozul(Map<String, String> harita, String kod) {
    final id = harita[kod];
    if (id == null) throw StateError('Kod çözülemedi: $kod');
    return id;
  }

  @override
  Future<YedekVerisi> yedekVerisi() => bulutla(
        () async {
          final pigmentler = sayfaliOku(() => _istemci
              .from('pigment')
              .select(SupabasePigmentDeposu.sutunlar)
              .order('id'));
          final bazlar = sayfaliOku(() => _istemci
              .from('baz_malzeme')
              .select(SupabaseBazMalzemeDeposu.sutunlar)
              .order('id'));
          final receteler = sayfaliOku(() => _istemci
              .from('recete')
              .select(SupabaseReceteDeposu.receteSutunlari)
              .order('id'));
          final kalemler = sayfaliOku(() => _istemci
              .from('recete_kalem')
              .select('recete_id, pigment_id, oran_phr, sira, giris_miktari, '
                  'giris_birimi')
              .order('id'));
          final olcumler = sayfaliOku(() => _istemci
              .from('cihaz_olcum')
              .select(SupabaseOlcumDeposu.sutunlar)
              .eq('arsivlendi', false)
              .order('id'));
          final fotolar =
              SupabaseFotografDeposu(_istemci, _yenileyici).anaFotoOzetleri();
          return YedekVerisi(
            pigmentler:
                (await pigmentler).map(SupabasePigmentDeposu.satirdan).toList(),
            bazlar:
                (await bazlar).map(SupabaseBazMalzemeDeposu.satirdan).toList(),
            receteler: (await receteler)
                .map(SupabaseReceteDeposu.receteSatirdan)
                .toList(),
            kalemler: [
              for (final k in await kalemler)
                YedekKalemi(
                  receteId: k['recete_id'] as String,
                  pigmentId: k['pigment_id'] as String,
                  oranPhr: ondalikOku(k['oran_phr'])!,
                  sira: tamsayiOku(k['sira'])!,
                  girisMiktari: ondalikOku(k['giris_miktari']),
                  girisBirimi: k['giris_birimi'] == null
                      ? null
                      : MiktarBirimi.values
                          .byName(k['giris_birimi'] as String),
                ),
            ],
            olcumler:
                (await olcumler).map(SupabaseOlcumDeposu.satirdan).toList(),
            anaFotoLablari: <String, Lab>{
              for (final e in (await fotolar).entries)
                if (e.value.duzeltme is! DuzeltmeOkunamadi)
                  e.key: e.value.fotoLab,
            },
          );
        },
        zamanAsimi: const Duration(minutes: 2),
      );

  @override
  Stream<YedekSayilari> sayilariIzle() => cekmeAkisi(
        _yenileyici,
        () => bulutla(() async {
          final s = await Future.wait([
            _istemci.from('pigment').count(),
            _istemci.from('baz_malzeme').count(),
            _istemci.from('recete').count(),
            _istemci.from('recete_kalem').count(),
            _istemci.from('cihaz_olcum').count().eq('arsivlendi', false),
          ]);
          return YedekSayilari(
            pigment: s[0],
            baz: s[1],
            recete: s[2],
            kalem: s[3],
            olcum: s[4],
          );
        }),
      );
}

/// Bir `toplu_ekle` çağrısının içeriği.
final class _Parca {
  int satir = 0;
  final List<Map<String, Object?>> bazlar = [];
  final List<Map<String, Object?>> pigmentler = [];
  final List<Map<String, Object?>> receteler = [];
  final List<Map<String, Object?>> kalemler = [];
  final List<String> arsivRecete = [];
  final Set<String> arsivBaz = {};
  final Set<String> arsivPigment = {};

  Map<String, Object?> json() => {
        'bazlar': bazlar,
        'pigmentler': pigmentler,
        'receteler': receteler,
        'kalemler': kalemler,
        'arsiv': {
          'baz': arsivBaz.toList(),
          'pigment': arsivPigment.toList(),
          'recete': arsivRecete,
        },
      };
}
