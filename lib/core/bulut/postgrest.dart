import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:renk_recetesi/core/bulut/bulut_hatasi.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/core/veri/zaman.dart';

/// PostgREST tek istekte en çok bu kadar satır döndürür
/// (`supabase/config.toml` `max_rows`, Supabase varsayılanı).
const int sayfaBoyu = 1000;

/// Bir isteğin en uzun süresi; aşılırsa `BaglantiYokHatasi` (bulutHatasi).
const Duration istekZamanAsimi = Duration(seconds: 30);

typedef Satir = Map<String, dynamic>;

/// [islem]'i çalıştırır; her hatayı uygulama hatasına (`VeriHatasi`) çevirir.
///
/// [kod] yazılan kaydın kodudur: RLS'li tablolarda Postgres benzersizlik
/// hatasının ayrıntısında değeri göstermez, `KodZatenVarHatasi` kodu
/// buradan alır.
Future<T> bulutla<T>(
  Future<T> Function() islem, {
  Duration zamanAsimi = istekZamanAsimi,
  String? kod,
}) async {
  try {
    return await islem().timeout(zamanAsimi);
  } catch (hata, iz) {
    var cevrilen = bulutHatasi(hata);
    if (cevrilen is KodZatenVarHatasi && cevrilen.kod.isEmpty && kod != null) {
      cevrilen = KodZatenVarHatasi(kod);
    }
    Error.throwWithStackTrace(cevrilen, iz);
  }
}

/// Bütün satırları [sayfaBoyu]'luk sayfalarla okur (PostgREST 1000 satır
/// sınırı). [sorgu] her sayfa için yeni bir sorgu kurmalı ve kesin bir
/// sıra (benzersiz sütun) vermelidir.
Future<List<Satir>> sayfaliOku(
  PostgrestTransformBuilder<List<Satir>> Function() sorgu,
) async {
  final hepsi = <Satir>[];
  for (var bas = 0;; bas += sayfaBoyu) {
    final sayfa = await sorgu().range(bas, bas + sayfaBoyu - 1);
    hepsi.addAll(sayfa);
    if (sayfa.length < sayfaBoyu) return hepsi;
  }
}

/// `UPDATE … RETURNING` boş döndü: kayıt yok ya da RLS yazmayı süzdü
/// (izleyici; Postgres hata vermez, 0 satır günceller). Kayıt okunabiliyorsa
/// `YetkiYokHatasi` ("Bu işlem için yetkiniz yok."), yoksa
/// `KayitBulunamadiHatasi`.
Future<Never> guncellenemedi(
  SupabaseClient istemci,
  String tablo,
  String id,
) async {
  final satir =
      await istemci.from(tablo).select('id').eq('id', id).maybeSingle();
  throw satir == null ? KayitBulunamadiHatasi() : YetkiYokHatasi();
}

/// Postgres `23505` (benzersizlik) hatası mı?
bool benzersizlikHatasiMi(Object hata) =>
    hata is PostgrestException && hata.code == '23505';

/// `timestamptz` → UTC, milisaniyeye kırpılmış (B-207).
DateTime zamanOku(Object? deger) =>
    milisaniyeyeKirp(DateTime.parse(deger! as String));

DateTime? zamanOkuBos(Object? deger) => deger == null ? null : zamanOku(deger);

/// UTC ISO 8601 (PostgREST'e gönderilir).
String zamanYaz(DateTime zaman) =>
    milisaniyeyeKirp(zaman).toIso8601String();

/// `date` (`YYYY-AA-GG`) → UTC gece yarısı.
DateTime? gunOku(Object? deger) {
  if (deger == null) return null;
  final p = (deger as String).split('-');
  return DateTime.utc(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
}

/// UTC gece yarısı → `YYYY-AA-GG`.
String? gunYaz(DateTime? gun) {
  if (gun == null) return null;
  String iki(int n) => n.toString().padLeft(2, '0');
  return '${gun.year.toString().padLeft(4, '0')}-${iki(gun.month)}-${iki(gun.day)}';
}

double? ondalikOku(Object? deger) => (deger as num?)?.toDouble();

int? tamsayiOku(Object? deger) => (deger as num?)?.toInt();

final RegExp _uuidDeseni = RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
);

/// [id] bir UUID mi? Değilse kayıt zaten olamaz; sunucuya gönderilmez
/// (Postgres `uuid` türü geçersiz metni 22P02 ile reddederdi).
bool uuidMi(String id) => _uuidDeseni.hasMatch(id);
