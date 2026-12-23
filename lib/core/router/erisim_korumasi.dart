import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/features/oturum/veri/oturum.dart';

/// Yönlendiricinin genel koruması (TASARIM 15.1–15.3):
///
/// - Oturum yoksa her yol `/giris`'e gider; istenen yol `sonra` ile taşınır.
/// - Oturum varken `/giris` → `sonra` (güvenliyse) ya da Reçeteler.
/// - İzleyici form ve yönetim yollarına doğrudan adresle girerse okuma
///   sayfasına çevrilir ([izleyiciYonlendirmesi]).
///
/// Yönlendirme gerekmiyorsa `null`.
String? erisimYonlendirmesi({
  required Uri konum,
  required bool oturumVar,
  required Rol? rol,
}) {
  final yol = konum.path;
  final giristeMi = yol == Yollar.giris;
  if (!oturumVar) {
    if (giristeMi) return null;
    final hedef = konum.toString();
    if (yol == Yollar.kok || yol == Yollar.receteler || yol.isEmpty) {
      return Yollar.giris;
    }
    return Uri(path: Yollar.giris, queryParameters: {'sonra': hedef})
        .toString();
  }
  if (giristeMi) {
    final sonra = guvenliSonra(konum.queryParameters['sonra']);
    if (sonra == null) return Yollar.receteler;
    return rol == Rol.izleyici
        ? (izleyiciYonlendirmesi(Uri.parse(sonra).path) ?? sonra)
        : sonra;
  }
  if (rol == Rol.izleyici) return izleyiciYonlendirmesi(yol);
  return null;
}

/// `sonra` yalnız uygulama içi bir yolsa kabul edilir (başka siteye ya da
/// tekrar girişe yönlendirme yok).
String? guvenliSonra(String? sonra) {
  if (sonra == null || sonra.isEmpty) return null;
  if (!sonra.startsWith('/') || sonra.startsWith('//')) return null;
  if (sonra.contains(r'\')) return null;
  final uri = Uri.tryParse(sonra);
  if (uri == null || uri.hasScheme || uri.hasAuthority) return null;
  if (uri.path == Yollar.giris) return null;
  return sonra;
}

/// İzleyicinin giremeyeceği yollar için okuma sayfası; girebiliyorsa `null`
/// (TASARIM 15.3): reçete formu → reçete detayı, diğerleri → üst liste /
/// Ayarlar. Fotoğraf sihirbazı → reçete detayı, önerili form → öneri.
String? izleyiciYonlendirmesi(String yol) {
  if (yol.startsWith('${Yollar.ayarlar}/')) return Yollar.ayarlar;
  if (yol.startsWith('${Yollar.pigmentler}/')) return Yollar.pigmentler;
  if (yol == Yollar.receteYeni ||
      yol == Yollar.receteArsiv ||
      yol == Yollar.receteEksikler) {
    return Yollar.receteler;
  }
  if (yol == Yollar.renkBulOneriKaydet) return Yollar.renkBulOneri;
  final olcum = RegExp(r'^(.+)/olcum(/[^/]+)?$').firstMatch(yol);
  if (olcum != null) return olcum[1];
  for (final son in const ['/duzenle', '/fotograf-ekle']) {
    if (yol.endsWith(son)) return yol.substring(0, yol.length - son.length);
  }
  return null;
}
