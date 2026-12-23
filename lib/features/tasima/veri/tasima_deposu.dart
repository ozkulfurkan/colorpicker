import 'dart:typed_data';

import 'package:renk_recetesi/features/aktarim/veri/disa_aktarma.dart';

/// Bulut tablosunun bir satırı (sütun adları Postgres'tekiyle aynı).
typedef BulutSatiri = Map<String, Object?>;

/// Cihazdaki eski (Drift) veritabanının bütün kayıtları, bulut sütun
/// adlarıyla (docs/BULUT.md 7). Fotoğraf baytları burada yoktur; tek tek
/// [TasimaKaynagi.fotografBayti] ile okunur (bellek).
final class YerelVeri {
  const YerelVeri({
    this.bazlar = const [],
    this.pigmentler = const [],
    this.receteler = const [],
    this.kalemler = const [],
    this.fotograflar = const [],
    this.anaFotograflar = const {},
  });

  /// `id, kod, ad, tip, notlar, arsivlendi, olusturma_zamani, …`.
  final List<BulutSatiri> bazlar;
  final List<BulutSatiri> pigmentler;

  /// `ana_fotograf_id` ve `cihaz_*` yoktur (ana ayrı; cihaza istemci yazamaz).
  final List<BulutSatiri> receteler;
  final List<BulutSatiri> kalemler;

  /// `fotograf` satırı + dosya bilgisi (`genislik`, `yukseklik`,
  /// `boyut_bayt`, `mime`). `duzeltme_bilgisi` çözülmüş JSON'dur; yerelde
  /// okunamıyorsa `null` (taşınmaz).
  final List<BulutSatiri> fotograflar;

  /// Reçete kimliği → ana fotoğraf kimliği.
  final Map<String, String> anaFotograflar;

  bool get bos =>
      bazlar.isEmpty &&
      pigmentler.isEmpty &&
      receteler.isEmpty &&
      fotograflar.isEmpty;
}

/// Taşımanın kaynağı: cihazdaki eski veritabanı (yalnız okunur; J adımına
/// kadar silinmez).
abstract interface class TasimaKaynagi {
  Future<YerelVeri> oku();

  /// Fotoğrafın JPEG baytları; yoksa `null`.
  Future<Uint8List?> fotografBayti(String fotografId);

  /// Taşımadan önce indirilecek ZIP yedeğinin verisi (TASARIM 13.7).
  Future<YedekVerisi> yedekVerisi();
}

/// Buluttaki kayıtların kimlikleri (taşımada "zaten var" denetimi).
final class BulutKimlikleri {
  const BulutKimlikleri({
    this.bazKodlari = const {},
    this.pigmentKodlari = const {},
    this.receteKodlari = const {},
    this.fotograflar = const {},
  });

  /// Kod → kimlik.
  final Map<String, String> bazKodlari;
  final Map<String, String> pigmentKodlari;
  final Map<String, String> receteKodlari;
  final Set<String> fotograflar;
}

/// Taşımanın hedefi: bulut (Supabase). Testlerde bellek hedefi verilir.
abstract interface class TasimaHedefi {
  Future<BulutKimlikleri> kimlikler();

  /// Dosyayı `<recete_id>/<fotograf_id>.jpg` olarak yükler; zaten varsa
  /// başarılı sayılır. Reçete bulutta olmalıdır.
  Future<void> fotografYukle(String receteId, String fotografId, Uint8List bayt);

  /// RPC `tasima_ekle` (tek işlem; var olan kimlik atlanır; arşivli pigment ya
  /// da bazı kullanan reçete de eklenir).
  Future<void> topluEkle(Map<String, Object?> parca);

  /// Taşıma bitince (başarılı ya da değil) açık listeler yeniden çekilir.
  Future<void> bitti();
}
