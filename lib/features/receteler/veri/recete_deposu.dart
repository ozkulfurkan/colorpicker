import 'package:renk_recetesi/features/receteler/veri/recete.dart';

/// Reçete verisine erişim arayüzü. Uygulama Supabase deposunu kullanır
/// (RPC `recete_ekle` / `recete_guncelle`); Drift deposu yalnız yerelden
/// buluta taşıma için kalır (docs/BULUT.md 4, 5).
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
  ///
  /// [id] formun bir kez ürettiği kimliktir: aynı kimlikle yeniden
  /// kaydetmede kayıt varsa yenisi eklenmez, var olan döner (TASARIM 15.4).
  Future<ReceteDetayi> ekle(ReceteGirdisi girdi, {String? id});

  /// Reçetenin başlığını değiştirir ve kalemlerini [girdi]'dekilerle
  /// değiştirir (listede olmayan kalem kalkar). Önce kayıt aranır: yoksa
  /// (girdi geçersiz olsa bile) `KayitBulunamadiHatasi`; sonra `ekle` ile
  /// aynı kurallar. Reçetede zaten
  /// olan arşivli pigment ve seçili arşivli baz malzeme kalabilir.
  ///
  /// [beklenen] formun açıldığında okuduğu `guncellemeZamani` (B-211):
  /// kayıt o zamandan sonra değiştiyse `CakismaHatasi`. Verilmezse denetim
  /// yapılmaz.
  Future<ReceteDetayi> guncelle(
    String id,
    ReceteGirdisi girdi, {
    DateTime? beklenen,
  });

  Future<void> arsivle(String id);

  /// Denemeyi onaylı reçete yapar.
  Future<void> onayla(String id);

  Future<void> arsivdenCikar(String id);
}
