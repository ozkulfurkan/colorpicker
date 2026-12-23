import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart' show Rect;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import 'package:renk_recetesi/core/dosya/gecici_kopya.dart';
import 'package:renk_recetesi/features/aktarim/gecici/gecici_dosya.dart';
import 'package:renk_recetesi/features/aktarim/veri/aktarim_deposu_provider.dart';
import 'package:renk_recetesi/features/aktarim/veri/csv.dart';
import 'package:renk_recetesi/features/aktarim/veri/disa_aktarma.dart';
import 'package:renk_recetesi/features/aktarim/veri/ice_aktarma.dart';

/// CSV / ZIP seçici (TASARIM 13.2). Ekranlar paketi doğrudan görmez;
/// testler sahte seçici verir.
abstract interface class DosyaSecici {
  /// Çoklu seçim; iptal edilirse `null` (ya da boş liste).
  Future<List<SecilenDosya>?> sec();
}

/// `file_selector` ile seçici: iOS'ta Dosyalar (iCloud Drive dahil), web'de
/// tarayıcı seçicisi (`.csv,.zip,text/csv`).
class PlatformDosyaSecici implements DosyaSecici {
  const PlatformDosyaSecici();

  static const XTypeGroup _tur = XTypeGroup(
    label: 'CSV / ZIP',
    extensions: ['csv', 'zip'],
    mimeTypes: ['text/csv'],
    uniformTypeIdentifiers: [
      'public.comma-separated-values-text',
      'public.plain-text',
      'public.zip-archive',
    ],
  );

  @override
  Future<List<SecilenDosya>?> sec() async {
    final dosyalar = await openFiles(acceptedTypeGroups: const [_tur]);
    if (dosyalar.isEmpty) return null;
    try {
      return [
        for (final d in dosyalar)
          // ZIP sınırından büyük dosya Dart belleğine okunmaz (siber sınır).
          if (await d.length() > AktarimSinirlari.zipBaytEnCok)
            SecilenDosya(d.name, Uint8List(0), cokBuyuk: true)
          else
            SecilenDosya(d.name, await d.readAsBytes()),
      ];
    } finally {
      for (final d in dosyalar) {
        await geciciKopyayiSil(d.path);
      }
    }
  }
}

final dosyaSeciciProvider = Provider<DosyaSecici>(
  (ref) => const PlatformDosyaSecici(),
);

/// Paylaşımın sonucu (TASARIM 13.7).
enum PaylasimSonucu {
  /// iOS: kullanıcı kaydetti ya da paylaştı.
  paylasildi,

  /// iOS: paylaşım sayfası kapatıldı.
  iptal,

  /// Web: tarayıcı indirmesi başladı.
  indirildi,
}

/// Ortak paylaşım yolu `dosyaPaylas(ad, bayt)`: şablon, yedek ve hata
/// raporu aynı yolu kullanır (13.7).
abstract interface class DosyaPaylasici {
  /// [konum] iPad paylaşım balonunun kaynağıdır (butonun dikdörtgeni).
  Future<PaylasimSonucu> paylas(
    String ad,
    Uint8List bayt, {
    required String mime,
    Rect? konum,
  });
}

/// iOS: sistem paylaşım sayfası (`share_plus`). Web: `Blob` +
/// `<a download>` indirmesi (`XFile.saveTo`); paylaşım sayfası yok.
class PlatformDosyaPaylasici implements DosyaPaylasici {
  const PlatformDosyaPaylasici();

  @override
  Future<PaylasimSonucu> paylas(
    String ad,
    Uint8List bayt, {
    required String mime,
    Rect? konum,
  }) async {
    if (kIsWeb) {
      await XFile.fromData(bayt, name: ad, mimeType: mime).saveTo(ad);
      return PaylasimSonucu.indirildi;
    }
    // share_plus `fromData` dosyasını tmp'de bırakır; kendi geçici
    // dosyamızı yazıp paylaşım bitince sileriz (G-605).
    final sonuc = await geciciDosyaIle(
      ad,
      bayt,
      (yol) => SharePlus.instance.share(
        ShareParams(
          files: [XFile(yol, name: ad, mimeType: mime)],
          sharePositionOrigin: konum,
        ),
      ),
    );
    return sonuc.status == ShareResultStatus.dismissed
        ? PaylasimSonucu.iptal
        : PaylasimSonucu.paylasildi;
  }
}

final dosyaPaylasiciProvider = Provider<DosyaPaylasici>(
  (ref) => const PlatformDosyaPaylasici(),
);

/// Dosyaları okuyup doğrular (ağır iş). iOS'ta `compute` ile ayrı
/// isolate'te; web'de `compute` aynı iş parçacığında çalışacağından iş
/// parça parça yapılır ve ekran arada çizilir (TASARIM 13.3, UI-7).
/// Testlerde [onIzlemeHazirla] doğrudan verilir.
typedef OnIzlemeHazirlayici = Future<OnIzleme> Function(
  List<SecilenDosya> dosyalar,
  MevcutKayitlar mevcut,
  DateTime simdi,
);

/// Aynı iş parçacığında, parça parça ön izleme (web ve testler).
Future<OnIzleme> onIzlemeHazirla(
  List<SecilenDosya> dosyalar,
  MevcutKayitlar mevcut,
  DateTime simdi,
) async =>
    dogrulaParcali(await dosyalariOkuParcali(dosyalar), mevcut, simdi: simdi);

OnIzleme _isolateOnIzleme((List<SecilenDosya>, MevcutKayitlar, DateTime) g) =>
    dogrula(dosyalariOku(g.$1), g.$2, simdi: g.$3);

final onIzlemeHazirlayiciProvider = Provider<OnIzlemeHazirlayici>(
  (ref) => kIsWeb
      ? onIzlemeHazirla
      : (dosyalar, mevcut, simdi) =>
          compute(_isolateOnIzleme, (dosyalar, mevcut, simdi)),
);

/// Yedek ZIP'ini hazırlar (13.7: isolate'te). Testlerde senkron.
typedef YedekHazirlayici = Future<Uint8List> Function(
  YedekVerisi veri,
  DateTime simdi,
);

Uint8List _isolateYedek((YedekVerisi, DateTime) g) => yedekZipUret(g.$1, g.$2);

final yedekHazirlayiciProvider = Provider<YedekHazirlayici>(
  (ref) => (veri, simdi) => compute(_isolateYedek, (veri, simdi)),
);

/// "Yedekte olacaklar" sayıları (13.7), canlı.
final yedekSayilariProvider = StreamProvider.autoDispose<YedekSayilari>(
  (ref) => ref.watch(aktarimDeposuProvider).sayilariIzle(),
);

/// Saat (testlerde sabit tarih).
final aktarimSaatiProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

const String csvMime = 'text/csv';
const String zipMime = 'application/zip';
