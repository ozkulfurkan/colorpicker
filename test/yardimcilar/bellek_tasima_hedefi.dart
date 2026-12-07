import 'dart:typed_data';

import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/features/aktarim/veri/disa_aktarma.dart';
import 'package:renk_recetesi/features/tasima/veri/tasima_deposu.dart';

/// `toplu_ekle`'yi bellekte taklit eden hedef (supabase/migrations
/// 0001_ilk_sema.sql): var olan kimlik atlanır, aynı kod başka kimlikle
/// varsa hata, fotoğraf satırı dosyası yüklenmeden eklenmez, dosya reçete
/// yoksa yüklenmez; ana ve arşiv en sonda. [hataCagrisi] verilirse o
/// sıradaki (1'den) `toplu_ekle` bir kez bağlantı hatası verir.
class BellekTasimaHedefi implements TasimaHedefi {
  BellekTasimaHedefi({this.hataCagrisi});

  final Map<String, Map<String, Object?>> bazlar = {};
  final Map<String, Map<String, Object?>> pigmentler = {};
  final Map<String, Map<String, Object?>> receteler = {};
  final Map<String, Map<String, Object?>> kalemler = {};
  final Map<String, Map<String, Object?>> fotograflar = {};
  final Map<String, Uint8List> dosyalar = {};

  int? hataCagrisi;
  int cagriSayisi = 0;
  int bittiSayisi = 0;
  int yuklemeSayisi = 0;

  /// Bulutta önceden olan bir baz (ör. tohum) ekler.
  void bazEkle(String id, String kod) =>
      bazlar[id] = {'id': id, 'kod': kod, 'arsivlendi': false};

  @override
  Future<BulutKimlikleri> kimlikler() async => BulutKimlikleri(
        bazKodlari: {for (final b in bazlar.values) b['kod'] as String: b['id'] as String},
        pigmentKodlari: {
          for (final b in pigmentler.values) b['kod'] as String: b['id'] as String,
        },
        receteKodlari: {
          for (final b in receteler.values) b['kod'] as String: b['id'] as String,
        },
        fotograflar: fotograflar.keys.toSet(),
      );

  @override
  Future<void> fotografYukle(
      String receteId, String fotografId, Uint8List bayt) async {
    if (!receteler.containsKey(receteId)) throw StateError('reçete yok');
    yuklemeSayisi++;
    dosyalar.putIfAbsent('$receteId/$fotografId.jpg', () => bayt);
  }

  List<Map<String, Object?>> _liste(Map<String, Object?> p, String ad) =>
      [for (final s in (p[ad] as List?) ?? const []) s as Map<String, Object?>];

  @override
  Future<void> topluEkle(Map<String, Object?> p) async {
    cagriSayisi++;
    if (cagriSayisi == hataCagrisi) {
      hataCagrisi = null;
      throw BaglantiYokHatasi();
    }
    // İşlem: önce kopyada dene, hata yoksa uygula.
    final yb = {...bazlar}, yp = {...pigmentler}, yr = {...receteler};
    final yk = {...kalemler}, yf = {...fotograflar};
    void ekle(Map<String, Map<String, Object?>> tablo, String ad,
        {bool kodlu = true}) {
      for (final s in _liste(p, ad)) {
        final id = s['id'] as String;
        if (tablo.containsKey(id)) continue;
        if (kodlu && tablo.values.any((t) => t['kod'] == s['kod'])) {
          throw StateError('23505 ${s['kod']}');
        }
        tablo[id] = {...s, 'arsivlendi': false};
      }
    }

    ekle(yb, 'bazlar');
    ekle(yp, 'pigmentler');
    ekle(yr, 'receteler');
    for (final r in _liste(p, 'receteler')) {
      if (!yb.containsKey(r['baz_malzeme_id'])) throw StateError('23503 baz');
    }
    ekle(yk, 'kalemler', kodlu: false);
    for (final k in _liste(p, 'kalemler')) {
      if (!yr.containsKey(k['recete_id']) || !yp.containsKey(k['pigment_id'])) {
        throw StateError('23503 kalem');
      }
    }
    ekle(yf, 'fotograflar', kodlu: false);
    for (final f in _liste(p, 'fotograflar')) {
      if (!dosyalar.containsKey('${f['recete_id']}/${f['id']}.jpg')) {
        throw StateError('RR422 dosya_yok');
      }
    }
    for (final a in _liste(p, 'ana_fotograflar')) {
      yr[a['recete_id'] as String] = {
        ...yr[a['recete_id']]!,
        'ana_fotograf_id': a['fotograf_id'],
      };
    }
    final arsiv = (p['arsiv'] as Map?) ?? const {};
    for (final (ad, tablo) in [
      ('baz', yb),
      ('pigment', yp),
      ('recete', yr),
      ('fotograf', yf),
    ]) {
      for (final id in (arsiv[ad] as List?) ?? const []) {
        final s = tablo[id];
        if (s != null) tablo[id as String] = {...s, 'arsivlendi': true};
      }
    }
    bazlar..clear()..addAll(yb);
    pigmentler..clear()..addAll(yp);
    receteler..clear()..addAll(yr);
    kalemler..clear()..addAll(yk);
    fotograflar..clear()..addAll(yf);
  }

  @override
  Future<void> bitti() async => bittiSayisi++;
}

/// Sabit yerel veri (widget testleri).
class SahteTasimaKaynagi implements TasimaKaynagi {
  SahteTasimaKaynagi([this.veri = const YerelVeri()]);

  YerelVeri veri;

  @override
  Future<YerelVeri> oku() async => veri;

  @override
  Future<Uint8List?> fotografBayti(String fotografId) async =>
      Uint8List.fromList([0xff, 0xd8, 0xff]);

  @override
  Future<YedekVerisi> yedekVerisi() async => const YedekVerisi();
}
