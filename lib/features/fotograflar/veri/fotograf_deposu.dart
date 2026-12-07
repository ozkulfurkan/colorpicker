import 'dart:typed_data';

import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf.dart';

/// Reçete fotoğraflarına erişim arayüzü. Uygulama Supabase deposunu
/// kullanır (baytlar Storage'da, `fotograflar/<recete_id>/<id>.jpg`; B13);
/// Drift deposu yalnız yerelden buluta taşıma için kalır.
///
/// Silme yoktur; yalnız arşivleme vardır (B5). `recete.ana_fotograf_id`'yi
/// YALNIZ bu depo yazar ve şu kuralları korur (yabancı anahtar yok, KARARLAR
/// K3 şema v3): ana fotoğraf aynı reçeteye aittir ve arşivli değildir;
/// reçetenin ilk fotoğrafı kendiliğinden ana olur; ana fotoğraf arşivlenemez.
/// `cihaz_*` alanlarına yazılmaz (B2). Hatalar `VeriHatasi` alt sınıflarıdır.
/// Kullanıcı yüklemeyi durdurdu ("Yükleme durdurulsun mu?" → "Durdur").
final class YuklemeDurduruldu implements Exception {
  const YuklemeDurduruldu();
}

abstract interface class FotografDeposu {
  /// Reçetenin arşivlenmemiş fotoğrafları (baytsız), [fotografSirasi]
  /// sırasıyla: ana ilk, sonra çekim tarihi yeniden eskiye. Fotoğraf ya da
  /// ana fotoğraf değiştikçe yeni liste yayar. Reçete yoksa boş liste.
  Stream<List<Fotograf>> receteFotograflariniIzle(String receteId);

  /// Ana fotoğrafı olan reçetelerin ana fotoğraf Foto L\*a\*b\* değerleri
  /// (reçete kimliği → değer). Reçete listesindeki renk kutusu için
  /// (TASARIM 10.1); ana fotoğraf değiştikçe yeni harita yayar.
  Stream<Map<String, Lab>> anaFotoLablariniIzle();

  /// Ana fotoğrafı olan reçetelerin ana fotoğraf özetleri (reçete kimliği →
  /// Foto L\*a\*b\* + düzeltme bilgisi; K4 Renk bul). Arşivli reçeteler de
  /// haritadadır (süzme çağıranın işi). Bozuk düzeltme bilgisi akışı
  /// düşürmez, [DuzeltmeOkunamadi] olur (B-503). Ana fotoğraf ya da
  /// fotoğraf değiştikçe yeni harita yayar.
  Stream<Map<String, AnaFotoOzeti>> anaFotolariIzle();

  /// Tek fotoğrafı (arşivli de olabilir) izler; yoksa `null` yayar.
  Stream<Fotograf?> tekIzle(String fotografId);

  /// Fotoğrafın JPEG baytları; fotoğraf yoksa `null`.
  Future<Uint8List?> baytGetir(String fotografId);

  /// Fotoğrafı ve baytlarını tek işlemde ekler. Reçetenin henüz ana
  /// fotoğrafı yoksa ya da [FotografGirdisi.anaYap] ise ana yapılır.
  /// Reçete yoksa `KayitBulunamadiHatasi`; girdi geçersizse
  /// `GecersizVeriHatasi`. Arşivli reçeteye de eklenebilir (TASARIM 10.1).
  ///
  /// [id] ekranın bir kez ürettiği kimliktir: aynı kimlikle yeniden
  /// kaydetmede fotoğraf varsa yenisi eklenmez, var olan döner (TASARIM
  /// 15.4). [ilerleme] yüklemenin oranını (0–1) bildirir (TASARIM 15.5);
  /// [ilerleme] hata atarsa ekleme durur ve satır yazılmaz (yükleme
  /// durdurma: [YuklemeDurduruldu]).
  Future<Fotograf> ekle(
    FotografGirdisi girdi, {
    String? id,
    void Function(double oran)? ilerleme,
  });

  /// Fotoğrafı reçetesinin ana fotoğrafı yapar (zaten ana ise değişiklik
  /// yok). Yoksa `KayitBulunamadiHatasi`; arşivliyse
  /// `ArsivliFotografHatasi`.
  Future<void> anaYap(String fotografId);

  /// Fotoğrafı arşivler. Ana fotoğraf ise `AnaFotografArsivlenemezHatasi`;
  /// yoksa `KayitBulunamadiHatasi`.
  Future<void> arsivle(String fotografId);

  /// Arşivden çıkarır ("Geri al"). Yoksa `KayitBulunamadiHatasi`.
  Future<void> arsivdenCikar(String fotografId);
}
