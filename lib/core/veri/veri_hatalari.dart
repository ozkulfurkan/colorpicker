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

/// Kodu kaydetmeden önce normalleştirir: baş/son boşluk atılır, büyük harf (B4).
///
/// Dart'ın `toUpperCase` dönüşümü yerelden bağımsızdır ("i" → "I").
String kodNormallestir(String kod) => kod.trim().toUpperCase();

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
