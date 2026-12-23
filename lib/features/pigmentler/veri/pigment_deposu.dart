import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';

/// Pigment verisine erişim arayüzü. Uygulama Supabase deposunu kullanır;
/// Drift deposu yalnız yerelden buluta taşıma için kalır (docs/BULUT.md 5).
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
  ///
  /// [id] formun bir kez ürettiği kimliktir: aynı kimlikle yeniden
  /// kaydetmede (bağlantı koparken çift basma) kayıt varsa yenisi
  /// eklenmez, var olan döner (TASARIM 15.4). Verilmezse depo üretir.
  Future<Pigment> ekle(PigmentGirdisi girdi, {String? id});

  /// Pigmentin düzenlenebilir alanlarını değiştirir. Yoksa
  /// `KayitBulunamadiHatasi`, kod çakışırsa `KodZatenVarHatasi`.
  ///
  /// [beklenen] formun açıldığında okuduğu `guncellemeZamani` (B-211):
  /// kayıt o zamandan sonra değiştiyse (ör. listeden stok değişti)
  /// `CakismaHatasi`; formun eski `stokta` değeri yenisini ezmez.
  /// Verilmezse denetim yok (tek alanlı işlemler: son yazan kazanır).
  Future<Pigment> guncelle(
    String id,
    PigmentGirdisi girdi, {
    DateTime? beklenen,
  });

  Future<void> arsivle(String id);

  Future<void> arsivdenCikar(String id);

  /// Stok anahtarı.
  Future<void> stokDegistir(String id, {required bool stokta});
}
