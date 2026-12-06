import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/features/fotograflar/veri/fotograf.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf_deposu_provider.dart';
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
