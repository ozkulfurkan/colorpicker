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

/// İstenen kimlikte kayıt yok.
class KayitBulunamadiHatasi extends VeriHatasi {
  KayitBulunamadiHatasi() : super(Metinler.kayitBulunamadi);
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

/// SQLite benzersizlik ihlali mi? (yerel ve web sürücüsü farklı istisna
/// türleri attığı için metin üzerinden bakılır.)
bool benzersizlikIhlaliMi(Object hata) =>
    hata.toString().contains('UNIQUE constraint failed');

/// [islem]'i çalıştırır; veritabanının UNIQUE ihlalini (ör. eşzamanlı iki
/// kayıt) [KodZatenVarHatasi]'na çevirir.
Future<void> benzersizKodIle(String kod, Future<void> Function() islem) async {
  try {
    await islem();
  } on VeriHatasi {
    rethrow;
  } catch (hata) {
    if (benzersizlikIhlaliMi(hata)) throw KodZatenVarHatasi(kod);
    rethrow;
  }
}
