import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';

/// Pigment verisine erişim arayüzü. Bugün Drift (yerel), ileride Supabase.
///
/// Silme yoktur; yalnız arşivleme vardır (KARARLAR B5).
/// Hatalar `VeriHatasi` alt sınıflarıdır (`core/veri/veri_hatalari.dart`).
abstract interface class PigmentDeposu {
  /// Koda göre sıralı liste. Varsayılan olarak arşivliler gizlidir.
  Future<List<Pigment>> listele({bool arsivlilerDahil = false});

  /// [listele] ile aynı; veri değiştikçe yeni liste yayar.
  Stream<List<Pigment>> izle({bool arsivlilerDahil = false});

  /// Kimliğe göre pigment; yoksa `null`.
  Future<Pigment?> getir(String id);

  /// Yeni pigment ekler. Kod çakışırsa `KodZatenVarHatasi`.
  Future<Pigment> ekle(PigmentGirdisi girdi);

  /// Pigmentin düzenlenebilir alanlarını değiştirir. Yoksa
  /// `KayitBulunamadiHatasi`, kod çakışırsa `KodZatenVarHatasi`.
  Future<Pigment> guncelle(String id, PigmentGirdisi girdi);

  Future<void> arsivle(String id);

  Future<void> arsivdenCikar(String id);

  /// Stok anahtarı.
  Future<void> stokDegistir(String id, {required bool stokta});
}
