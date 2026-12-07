import 'package:renk_recetesi/features/aktarim/veri/disa_aktarma.dart';
import 'package:renk_recetesi/features/aktarim/veri/ice_aktarma.dart';

/// Gerçekte eklenen kayıt sayıları (TASARIM 13.6).
final class EklemeSonucu {
  const EklemeSonucu({
    this.pigment = 0,
    this.baz = 0,
    this.recete = 0,
    this.kalem = 0,
  });

  final int pigment;
  final int baz;
  final int recete;
  final int kalem;

  int get toplam => pigment + baz + recete + kalem;
}

/// İçe / dışa aktarmanın veri erişimi (K5). Bugün Drift (yerel), ileride
/// Supabase. Doğrulama kuralları depoda değil, saf `dogrula`'dadır; depo
/// onları ekleme anında, aynı işlem içinde yeniden uygular.
abstract interface class AktarimDeposu {
  /// Uygulamadaki baz, pigment ve reçete kodları (arşivliler dahil).
  Future<MevcutKayitlar> mevcutKayitlar();

  /// [veri]'yi tek veritabanı işleminde ekler: işlem içinde kayıtlar
  /// yeniden okunur ve `dogrula` yeniden çalışır (ön izlemeden sonra veri
  /// değişmiş olabilir, 13.3); planın tamamı eklenir, `arsivlendi = evet`
  /// olanlar en sonda arşivlenir (13.5.7). Hata olursa hiçbir şey
  /// yazılmaz. [simdi] testler içindir.
  Future<EklemeSonucu> ekle(OkunanVeri veri, {DateTime? simdi});

  /// Bütün kayıtlar (arşivdekiler dahil) ve ana fotoğraf Foto L*a*b*'leri.
  Future<YedekVerisi> yedekVerisi();

  /// "Yedekte olacaklar" sayıları; veri değiştikçe yeni değer yayar.
  Stream<YedekSayilari> sayilariIzle();
}
