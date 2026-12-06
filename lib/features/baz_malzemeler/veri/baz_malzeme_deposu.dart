import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme.dart';

/// Baz malzeme verisine erişim arayüzü. Bugün Drift (yerel), ileride Supabase.
///
/// Silme yoktur; yalnız arşivleme vardır (KARARLAR B5).
/// Hatalar `VeriHatasi` alt sınıflarıdır (`core/veri/veri_hatalari.dart`).
abstract interface class BazMalzemeDeposu {
  /// Koda göre sıralı liste. Varsayılan olarak arşivliler gizlidir.
  Future<List<BazMalzeme>> listele({bool arsivlilerDahil = false});

  /// [listele] ile aynı; veri değiştikçe yeni liste yayar.
  Stream<List<BazMalzeme>> izle({bool arsivlilerDahil = false});

  /// Kimliğe göre baz malzeme; yoksa `null`.
  Future<BazMalzeme?> getir(String id);

  /// Yeni baz malzeme ekler. Kod çakışırsa `KodZatenVarHatasi`.
  Future<BazMalzeme> ekle(BazMalzemeGirdisi girdi);

  /// Düzenlenebilir alanları değiştirir. Yoksa `KayitBulunamadiHatasi`,
  /// kod çakışırsa `KodZatenVarHatasi`.
  Future<BazMalzeme> guncelle(String id, BazMalzemeGirdisi girdi);

  Future<void> arsivle(String id);

  Future<void> arsivdenCikar(String id);
}
