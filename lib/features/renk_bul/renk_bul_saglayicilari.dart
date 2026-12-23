import 'dart:typed_data';

import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/core/bulut/supabase_istemcisi.dart';
import 'package:renk_recetesi/core/foto/fotograf_pikselleri.dart';

import 'package:renk_recetesi/features/fotograflar/veri/fotograf.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf_deposu_provider.dart';
import 'package:renk_recetesi/features/oneri/oneri_saglayicilari.dart';
import 'package:renk_recetesi/features/receteler/recete_saglayicilari.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';
import 'package:renk_recetesi/features/renk_bul/veri/renk_bul.dart';

/// Reçete kimliği → ana fotoğraf özeti (Foto L\*a\*b\* + düzeltme).
final anaFotolarProvider =
    StreamProvider.autoDispose<Map<String, AnaFotoOzeti>>(
  (ref) => ref.watch(fotografDeposuProvider).anaFotolariIzle(),
);

/// [RenkBulHedefi]'ne en yakın reçeteler (KARARLAR K4). Reçete, pigment
/// stoku, baz malzeme ya da ana fotoğraf değiştikçe yeniden hesaplanır;
/// hesap bellektedir, sonuç kaydedilmez.
///
/// İki kaynaktan biri hata verirse hata, biri henüz yükleniyorsa
/// yükleniyor durumu döner.
final renkBulProvider =
    Provider.autoDispose.family<AsyncValue<RenkBulOzeti>, RenkBulHedefi>(
  (ref, hedef) => _birlestir(
    ref,
    (receteler, fotolar) => enYakinReceteleriBul(
      hedef: hedef,
      receteler: receteler,
      anaFotolar: fotolar,
    ),
  ),
);

/// Hedefsiz sayılar (başlangıç ekranının bilgi satırı); canlı.
final renkBulSayilariProvider =
    Provider.autoDispose<AsyncValue<RenkBulSayilari>>(
  (ref) => _birlestir(
    ref,
    (receteler, fotolar) =>
        renkBulSayilariHesapla(receteler: receteler, anaFotolar: fotolar),
  ),
);

AsyncValue<T> _birlestir<T>(
  Ref ref,
  T Function(List<ReceteDetayi>, Map<String, AnaFotoOzeti>) hesapla,
) {
  final receteler = ref.watch(etkinRecetelerProvider);
  final fotolar = ref.watch(anaFotolarProvider);
  for (final kaynak in <AsyncValue<Object>>[receteler, fotolar]) {
    if (kaynak case AsyncError(:final error, :final stackTrace)) {
      return AsyncError(error, stackTrace);
    }
  }
  if (!receteler.hasValue || !fotolar.hasValue) return const AsyncLoading();
  return AsyncData(hesapla(receteler.requireValue, fotolar.requireValue));
}

/// Son arama (TASARIM 11.5): yalnız bellekte, uygulama açık kaldıkça
/// tutulur (otomatik silinmez). "Yeni arama" ile silinir, yeni aramayla
/// üzerine yazılır; uygulama kapanınca / sayfa yenilenince kaybolur.
///
/// Öneri girdileri (seçim ve önerili form) bu aramaya bağlıdır: arama
/// değişince ya da silinince onlar da silinir (backend-1, G-501).
final sonAramaProvider =
    NotifierProvider<SonAramaDenetcisi, RenkBulAramasi?>(SonAramaDenetcisi.new);

class SonAramaDenetcisi extends Notifier<RenkBulAramasi?> {
  @override
  RenkBulAramasi? build() {
    ref.watch(oturumKullanicisiProvider); // çıkışta sıfırlanır
    return null;
  }

  void koy(RenkBulAramasi arama) {
    _oneriyiTemizle();
    state = arama;
  }

  void temizle() {
    _oneriyiTemizle();
    state = null;
  }

  void _oneriyiTemizle() {
    ref.read(oneriSecimiProvider.notifier).temizle();
    ref.read(oneriFormuProvider.notifier).temizle();
  }
}

/// "Fotoğraftan" akışında seçilmiş ve hazırlanmış fotoğraf. Yalnız
/// bellekte, sihirbaz açıkken taşınır; arama bitince silinir (hiçbir şey
/// kaydedilmez, TASARIM 11.3).
final class RenkBulFotografi {
  const RenkBulFotografi({required this.bayt, required this.pikseller});

  final Uint8List bayt;
  final FotografPikselleri pikseller;
}

final renkBulFotografiProvider =
    NotifierProvider<RenkBulFotografiDenetcisi, RenkBulFotografi?>(
  RenkBulFotografiDenetcisi.new,
);

class RenkBulFotografiDenetcisi extends Notifier<RenkBulFotografi?> {
  @override
  RenkBulFotografi? build() {
    ref.watch(oturumKullanicisiProvider);
    // Çıkışta (yeniden kurulurken) görüntü önbellekten de atılır (G-502).
    ref.onDispose(() {
      try {
        _onbellektenAt();
      } catch (_) {}
    });
    return null;
  }

  void koy(RenkBulFotografi fotograf) {
    if (!identical(state?.bayt, fotograf.bayt)) _onbellektenAt();
    state = fotograf;
  }

  /// Fotoğrafı bellekten siler; sihirbazın gösterdiği görüntü de
  /// görüntü önbelleğinden atılır (G-502). `Image.memory` ile aynı
  /// anahtar: `MemoryImage(bayt)`.
  void temizle() {
    _onbellektenAt();
    state = null;
  }

  void _onbellektenAt() {
    final bayt = state?.bayt;
    if (bayt != null) MemoryImage(bayt).evict();
  }
}
