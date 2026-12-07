import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme.dart';

/// Baz malzeme verisine erişim arayüzü. Uygulama Supabase deposunu kullanır;
/// Drift deposu yalnız yerelden buluta taşıma için kalır (docs/BULUT.md 5).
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
  ///
  /// [id] formun bir kez ürettiği kimliktir (`yeniKimlik`): bağlantı
  /// koparken "Kaydet"e yeniden basılırsa aynı kimlikle gelir ve bu
  /// kimlikte kayıt zaten varsa yenisi eklenmez, var olan döner (TASARIM
  /// 15.4). Verilmezse depo üretir.
  Future<BazMalzeme> ekle(BazMalzemeGirdisi girdi, {String? id});

  /// Düzenlenebilir alanları değiştirir. Yoksa `KayitBulunamadiHatasi`,
  /// kod çakışırsa `KodZatenVarHatasi`.
  ///
  /// [beklenen] formun açıldığında okuduğu `guncellemeZamani`'dır (B-211):
  /// kayıt o zamandan sonra değiştiyse `CakismaHatasi`. Verilmezse denetim
  /// yapılmaz.
  Future<BazMalzeme> guncelle(
    String id,
    BazMalzemeGirdisi girdi, {
    DateTime? beklenen,
  });

  Future<void> arsivle(String id);

  Future<void> arsivdenCikar(String id);
}
