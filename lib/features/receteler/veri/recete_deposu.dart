import 'package:renk_recetesi/features/receteler/veri/recete.dart';

/// Reçete verisine erişim arayüzü. Bugün Drift (yerel), ileride Supabase.
///
/// Silme yoktur; yalnız arşivleme vardır (KARARLAR B5). Reçete ve kalemleri
/// her zaman tek işlemde (transaction) yazılır: yarım reçete kalmaz.
/// Hatalar `VeriHatasi` alt sınıflarıdır (`core/veri/veri_hatalari.dart`).
abstract interface class ReceteDeposu {
  /// Arşivlenmemiş reçeteler, koda göre sıralı; reçete, baz malzeme ya da
  /// pigment (ör. stok) değiştikçe yeni liste yayar.
  Stream<List<ReceteDetayi>> izle();

  /// Arşivlenmiş reçeteler, koda göre sıralı.
  Stream<List<ReceteDetayi>> arsivIzle();

  /// Kimliğe göre reçete ve kalemleri; yoksa `null`.
  Future<ReceteDetayi?> getir(String id);

  /// Kimliğe göre reçeteyi (arşivli de olabilir) izler: reçete, baz malzeme
  /// ya da kalem pigmentleri (ör. stok) değiştikçe yeni değer yayar; kayıt
  /// yoksa `null` yayar (detay ekranı, TASARIM 9.6).
  Stream<ReceteDetayi?> tekIzle(String id);

  /// Yeni reçeteyi kalemleriyle ekler. Kod çakışırsa `KodZatenVarHatasi`;
  /// aynı pigment iki kez `KalemTekrarHatasi`; bilinmeyen/arşivli pigment ya
  /// da baz malzeme `GecersizVeriHatasi`.
  Future<ReceteDetayi> ekle(ReceteGirdisi girdi);

  /// Reçetenin başlığını değiştirir ve kalemlerini [girdi]'dekilerle
  /// değiştirir (listede olmayan kalem kalkar). Önce kayıt aranır: yoksa
  /// (girdi geçersiz olsa bile) `KayitBulunamadiHatasi`; sonra `ekle` ile
  /// aynı kurallar. Reçetede zaten
  /// olan arşivli pigment ve seçili arşivli baz malzeme kalabilir.
  Future<ReceteDetayi> guncelle(String id, ReceteGirdisi girdi);

  Future<void> arsivle(String id);

  Future<void> arsivdenCikar(String id);
}
