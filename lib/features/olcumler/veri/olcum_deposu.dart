import 'package:renk_recetesi/features/olcumler/veri/olcum.dart';

/// Cihaz ölçümlerine erişim. Reçetenin ilk ölçümü kendiliğinden geçerli
/// olur; geçerli ölçüm hep tektir. Hatalar `VeriHatasi` alt sınıflarıdır.
abstract interface class OlcumDeposu {
  /// Reçetenin arşivlenmemiş ölçümleri: geçerli ilk, sonra yeniden eskiye.
  Stream<List<CihazOlcum>> izle(String receteId);

  /// Yeni ölçüm ekler; [girdi]`.id` doluysa o ölçümü günceller.
  Future<void> kaydet(
    String receteId,
    OlcumGirdisi girdi, {
    bool gecerli = false,
  });

  Future<void> gecerliYap(String id);

  /// Arşivler; geçerliyse yerine kalan en yeni ölçüm geçer.
  Future<void> arsivle(String id);

  /// Şüpheli ölçüm formülasyon modeline katılmayabilir.
  Future<void> modeleKat(String id, {required bool dahil});

  /// Yeni ölçümlerin varsayılanları (bütün kullanıcılara ortak ayar).
  Stream<OlcumVarsayilani> varsayilaniIzle();
  Future<void> varsayilaniYaz(OlcumVarsayilani v);
}

/// Gösterim sırası: geçerli ilk, sonra ölçüm tarihi yeniden eskiye
/// (tarihsiz en sonda), sonra eklenme yeniden eskiye.
int olcumSirasi(CihazOlcum a, CihazOlcum b) {
  if (a.gecerli != b.gecerli) return a.gecerli ? -1 : 1;
  final (ta, tb) = (a.tarih, b.tarih);
  if (ta != tb) {
    if (ta == null) return 1;
    if (tb == null) return -1;
    return tb.compareTo(ta);
  }
  return b.olusturmaZamani.compareTo(a.olusturmaZamani);
}
