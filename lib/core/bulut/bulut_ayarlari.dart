import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Bulut (Supabase) bağlantı ayarları (docs/BULUT.md 5).
///
/// Değerler depoda ve kodda YOKTUR; derlemede verilir:
/// `--dart-define=SUPABASE_URL=… --dart-define=SUPABASE_ANON_KEY=…`.
/// Anahtar alanına "publishable" anahtar da yazılabilir. İkisinden biri boş
/// ya da adres geçersizse uygulama "Yapılandırma eksik" ekranını gösterir
/// (sessizce yerel moda düşmez).
final class BulutAyarlari {
  const BulutAyarlari({required this.adres, required this.anahtar});

  /// Derlemede verilen değerler.
  static const BulutAyarlari ortamdan = BulutAyarlari(
    adres: String.fromEnvironment('SUPABASE_URL'),
    anahtar: String.fromEnvironment('SUPABASE_ANON_KEY'),
  );

  /// Değersiz ayar (başlatma başarısız olursa da kullanılır).
  static const BulutAyarlari bos = BulutAyarlari(adres: '', anahtar: '');

  /// Proje adresi, ör. `https://<proje>.supabase.co`.
  final String adres;

  /// Herkese açık (anon / publishable) anahtar. Gizli değildir; bütün
  /// koruma veritabanı kurallarındadır (RLS). `service_role` asla buraya
  /// yazılmaz.
  final String anahtar;

  static const Set<String> _yerelSunucular = {'localhost', '127.0.0.1'};

  /// Geçerli adres; yoksa `null`. Yalnız `https` (yerel geliştirme sunucusu
  /// için `http://localhost` / `http://127.0.0.1`), yol, sorgu, kullanıcı
  /// bilgisi yok.
  Uri? get gecerliAdres {
    final uri = Uri.tryParse(adres.trim());
    if (uri == null || uri.host.isEmpty) return null;
    final guvenli = uri.scheme == 'https' ||
        (uri.scheme == 'http' && _yerelSunucular.contains(uri.host));
    if (!guvenli) return null;
    if (uri.userInfo.isNotEmpty || uri.hasQuery || uri.hasFragment) {
      return null;
    }
    if (uri.path.isNotEmpty && uri.path != '/') return null;
    return uri;
  }

  /// CSP `connect-src` için kaynak (ör. `https://abc.supabase.co`).
  String? get kaynak => gecerliAdres?.origin;

  /// Adres geçerli ve anahtar dolu (boşluk içermez) mu?
  bool get tamam {
    final a = anahtar.trim();
    return gecerliAdres != null && a.isNotEmpty && !a.contains(RegExp(r'\s'));
  }
}

/// Uygulamanın bulut ayarları. Testlerde sahte değerle değiştirilir;
/// `main` başlatma başarısızsa [BulutAyarlari.bos] verir.
final bulutAyarlariProvider =
    Provider<BulutAyarlari>((ref) => BulutAyarlari.ortamdan);
