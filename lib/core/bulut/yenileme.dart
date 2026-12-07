import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/core/bulut/bulut_hatasi.dart';

/// Realtime yerine "çek / yenile" (docs/BULUT.md 5): ekranda açık her liste
/// [cekmeAkisi] ile bir kez çekilir ve şu durumlarda yeniden çekilir:
/// - aynı uygulamadan yapılan her yazmadan sonra (depolar [yenile] çağırır),
/// - uygulama öne gelince (`AppLifecycleState.resumed`),
/// - kullanıcı listeyi aşağı çekince.
///
/// Yalnız dinlenen (ekranda açık) akışlar yenilenir; kapanan akış kaydını
/// siler.
final class Yenileyici {
  final Set<_Kayit> _kayitlar = {};

  /// Şu an dinlenen akış sayısı (testler için).
  int get dinleyiciSayisi => _kayitlar.length;

  /// [yukle] her yenilemede çağrılır; dönen işlev kaydı siler.
  void Function() kaydet(Future<void> Function() yukle) {
    final kayit = _Kayit(yukle);
    _kayitlar.add(kayit);
    return () => _kayitlar.remove(kayit);
  }

  /// Açık bütün akışları yeniden çeker ve hepsi bitene kadar bekler.
  ///
  /// Ekranda veri varken yenileme başarısız olursa eski veri kalır ve hata
  /// (uygulama hatası, `VeriHatasi`) buradan atılır: çağıran SnackBar
  /// gösterir (TASARIM 15.4 "Bağlantı kesildi"). Hiç veri yokken başarısız
  /// olan akış hatayı kendisi yayar (tam ekran hata), burada atılmaz.
  Future<void> yenile() async {
    final isler = [for (final k in _kayitlar.toList()) k.yukle()];
    Object? ilkHata;
    StackTrace? ilkIz;
    for (final is_ in isler) {
      try {
        await is_;
      } catch (hata, iz) {
        ilkHata ??= hata;
        ilkIz ??= iz;
      }
    }
    if (ilkHata != null) {
      Error.throwWithStackTrace(bulutHatasi(ilkHata), ilkIz!);
    }
  }

  /// Yazmadan sonra: yenilemeyi bekler ama hatasını yutar (yazma başarılı
  /// oldu; liste bir sonraki yenilemede düzelir).
  Future<void> yazmadanSonra() async {
    try {
      await yenile();
    } catch (_) {}
  }
}

final class _Kayit {
  _Kayit(this.yukle);

  final Future<void> Function() yukle;
}

/// [cek] ile bir kez çekip [yenileyici] her yenilediğinde yeniden çeken
/// akış.
///
/// - İlk çekme (ya da veri gelmeden önceki her çekme) başarısızsa hata
///   akışa yayılır (`bulutHatasi` ile çevrilmiş): ekran tam ekran hata ve
///   "Tekrar dene" gösterir.
/// - Veri geldikten sonraki yenileme başarısızsa akış eski veride kalır;
///   hata [Yenileyici.yenile]'den atılır.
/// - Üst üste binen çekmelerde yalnız en son başlayanın sonucu yayılır
///   (eski yanıt yenisinin üstüne yazılmaz).
Stream<T> cekmeAkisi<T>(Yenileyici yenileyici, Future<T> Function() cek) {
  late final StreamController<T> denetci;
  void Function()? kaydiSil;
  var veriVar = false;
  var sonIstek = 0;

  Future<void> yukle() async {
    final istek = ++sonIstek;
    try {
      final deger = await cek();
      if (denetci.isClosed || istek != sonIstek) return;
      veriVar = true;
      denetci.add(deger);
    } catch (hata, iz) {
      if (denetci.isClosed || istek != sonIstek) return;
      if (veriVar) rethrow;
      denetci.addError(bulutHatasi(hata), iz);
    }
  }

  denetci = StreamController<T>(
    onListen: () {
      kaydiSil = yenileyici.kaydet(yukle);
      unawaited(yukle().catchError((Object _) {}));
    },
    onCancel: () {
      kaydiSil?.call();
      kaydiSil = null;
      return denetci.close();
    },
  );
  return denetci.stream;
}

/// Uygulama boyunca tek yenileyici. Depolar (Supabase) bunu kullanır;
/// uygulama öne gelince ve aşağı çekince ekranlar [Yenileyici.yenile]
/// çağırır.
final yenileyiciProvider = Provider<Yenileyici>((ref) => Yenileyici());
