import 'package:renk_recetesi/core/l10n/metinler.dart';

/// Veri katmanının kullanıcıya gösterilebilir hataları.
///
/// [mesaj] Türkçedir ve doğrudan ekranda gösterilebilir.
sealed class VeriHatasi implements Exception {
  VeriHatasi(this.mesaj);

  final String mesaj;

  @override
  String toString() => mesaj;
}

/// Aynı kod (trim + büyük harf sonrası) başka bir kayıtta zaten var (B4).
class KodZatenVarHatasi extends VeriHatasi {
  KodZatenVarHatasi(this.kod) : super(Metinler.kodZatenVar(kod));

  final String kod;
}

/// Zorunlu alan boş ya da değer geçersiz.
class GecersizVeriHatasi extends VeriHatasi {
  GecersizVeriHatasi(super.mesaj);
}

/// Arşivli pigment reçeteye yeni kalem olarak eklenmek istendi (B5).
/// Form bu hatayı pigment koduyla ayrıca gösterir (TASARIM 9.5.3).
class ArsivliPigmentHatasi extends GecersizVeriHatasi {
  ArsivliPigmentHatasi(this.pigmentKod)
      : super(Metinler.arsivliPigmentEklenemez(pigmentKod));

  final String pigmentKod;
}

/// Arşivli fotoğraf ana fotoğraf yapılmak istendi (TASARIM 10.8).
class ArsivliFotografHatasi extends GecersizVeriHatasi {
  ArsivliFotografHatasi() : super(Metinler.arsivliFotografAnaOlamaz);
}

/// Reçetenin ana fotoğrafı arşivlenmek istendi (TASARIM 10.8): önce başka
/// bir fotoğraf ana yapılmalı.
class AnaFotografArsivlenemezHatasi extends VeriHatasi {
  AnaFotografArsivlenemezHatasi() : super(Metinler.anaArsivlenemez);
}

/// Partili reçetede kalemin miktarı ile phr'si tutarsız, ya da parti ile
/// kalem miktarları birlikte dolu/boş değil (K6, TASARIM 14.1). Arayüz
/// bunu engellediği için beklenmez; mesaj `receteKaydedilemedi`.
class MiktarTutarsizHatasi extends GecersizVeriHatasi {
  MiktarTutarsizHatasi() : super(Metinler.receteKaydedilemedi);
}

/// İstenen kimlikte kayıt yok.
class KayitBulunamadiHatasi extends VeriHatasi {
  KayitBulunamadiHatasi() : super(Metinler.kayitBulunamadi);
}

/// İnternet yok, sunucuya ulaşılamadı ya da zaman aşımı (K8, BULUT 5).
class BaglantiYokHatasi extends VeriHatasi {
  BaglantiYokHatasi() : super(Metinler.baglantiYok);
}

/// Kayıt düzenlenirken başkası tarafından değiştirildi (B-211, `RR409`).
/// Form açık kalır; kullanıcı güncel hâlini yükler (TASARIM 15.4).
class CakismaHatasi extends VeriHatasi {
  CakismaHatasi() : super(Metinler.cakisma);
}

/// İyimser eşzamanlılık (B-211, docs/BULUT.md 3): [beklenen] verildiyse ve
/// kayıttaki [mevcut] `guncellemeZamani` ile (milisaniye) aynı değilse
/// [CakismaHatasi]. Yerel ve bellek depoları veritabanı tetikleyicisinin
/// kuralını bununla uygular.
void beklenenZamaniDenetle(DateTime mevcut, DateTime? beklenen) {
  if (beklenen == null) return;
  if (beklenen.millisecondsSinceEpoch != mevcut.millisecondsSinceEpoch) {
    throw CakismaHatasi();
  }
}

/// Bu işlem için yetki yok (izleyici yazmaya çalıştı, `42501`, 401/403).
class YetkiYokHatasi extends VeriHatasi {
  YetkiYokHatasi() : super(Metinler.yetkiYok);
}

/// Oturum süresi doldu ve yenilenemedi; giriş ekranına dönülür.
class OturumSonaErdiHatasi extends VeriHatasi {
  OturumSonaErdiHatasi() : super(Metinler.oturumSonaErdi);
}

/// Sunucu hatası (beklenmeyen kod, 5xx).
class SunucuHatasi extends VeriHatasi {
  SunucuHatasi() : super(Metinler.sunucuyaUlasilamadi);
}

/// Koddaki Türkçe harflerin ASCII karşılıkları (B-201).
const Map<String, String> _turkceAscii = {
  'ı': 'I',
  'i': 'I',
  'İ': 'I',
  'ş': 'S',
  'Ş': 'S',
  'ğ': 'G',
  'Ğ': 'G',
  'ü': 'U',
  'Ü': 'U',
  'ö': 'O',
  'Ö': 'O',
  'ç': 'C',
  'Ç': 'C',
};

final RegExp _turkceHarf = RegExp('[ıiİşŞğĞüÜöÖçÇ]');

/// Kodu kaydetmeden önce normalleştirir (B4, B-201): baş/son boşluk atılır,
/// Türkçe harfler ASCII karşılığına çevrilir ("ı", "i", "İ" → "I",
/// "ş" → "S", "ğ" → "G", "ü" → "U", "ö" → "O", "ç" → "C"), sonra büyük harf.
///
/// İzin verilen karakterler ve uzunluk `kodDenetle` ile denetlenir.
String kodNormallestir(String kod) => kod
    .trim()
    .replaceAllMapped(_turkceHarf, (eslesme) => _turkceAscii[eslesme[0]]!)
    .toUpperCase();

/// Reçetede aynı pigment iki kez var (B6: UNIQUE(recete_id, pigment_id)).
class KalemTekrarHatasi extends VeriHatasi {
  KalemTekrarHatasi(this.pigmentKod)
      : super(Metinler.kalemTekrar(pigmentKod));

  /// Tekrarlanan pigmentin kodu (bilinmiyorsa boş).
  final String pigmentKod;
}

/// SQLite benzersizlik hata metnindeki `tablo.sütun` listesi.
final RegExp _benzersizlikDeseni =
    RegExp(r'UNIQUE constraint failed: (\w+\.\w+(?:, \w+\.\w+)*)');

/// [hata] bir SQLite benzersizlik (UNIQUE / birincil anahtar) ihlaliyse
/// ihlal edilen `tablo.sütun` adları (ör. `{'pigment.kod'}`,
/// `{'recete_kalem.recete_id', 'recete_kalem.pigment_id'}`); değilse `null`.
///
/// Yerel ve web sürücüsü farklı istisna türleri attığı için metin üzerinden
/// bakılır (B-205).
Set<String>? benzersizlikSutunlari(Object hata) {
  final eslesme = _benzersizlikDeseni.firstMatch(hata.toString());
  if (eslesme == null) return null;
  return eslesme[1]!.split(', ').toSet();
}

/// [hata] SQLite benzersizlik ihlali mi? [sutun] (`tablo.sütun`) verilirse
/// yalnız o sütunun ihlali sayılır; ör. `pigment.kod` verildiğinde birincil
/// anahtar (`pigment.id`) çakışması `false` döner (B-205).
bool benzersizlikIhlaliMi(Object hata, {String? sutun}) {
  final sutunlar = benzersizlikSutunlari(hata);
  if (sutunlar == null) return false;
  return sutun == null || sutunlar.contains(sutun);
}

/// [islem]'i çalıştırır; veritabanının [tablo]`.kod` UNIQUE ihlalini (ör.
/// eşzamanlı iki kayıt) [KodZatenVarHatasi]'na çevirir. Başka sütunların
/// ihlali (birincil anahtar vb.) aynen geçer (B-205).
Future<void> benzersizKodIle(
  String tablo,
  String kod,
  Future<void> Function() islem,
) async {
  try {
    await islem();
  } on VeriHatasi {
    rethrow;
  } catch (hata) {
    if (benzersizlikIhlaliMi(hata, sutun: '$tablo.kod')) {
      throw KodZatenVarHatasi(kod);
    }
    rethrow;
  }
}
