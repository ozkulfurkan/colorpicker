// Formdaki sayı alanlarının metin ↔ sayı dönüşümleri (docs/TASARIM.md 7.4).

final RegExp _fiyatDeseni = RegExp(r'^-?(\d+([.,]\d*)?|[.,]\d+)$');

/// Kg fiyatı metnini sayıya çevirir. Virgül ve nokta ondalık ayırıcı kabul
/// edilir ("245,5", "245.5"). Boş ya da sayı değilse (ör. "12,5,3", "abc",
/// "1e3") ya da sonlu değilse (ör. 400 haneli sayı, G-201) `null`. Eksi
/// değerler sayı olarak döner; sınır kontrolü çağıranda.
double? fiyatCoz(String metin) {
  final kirpilmis = metin.trim();
  if (!_fiyatDeseni.hasMatch(kirpilmis)) return null;
  final fiyat = double.tryParse(kirpilmis.replaceAll(',', '.'));
  if (fiyat == null || !fiyat.isFinite) return null;
  return fiyat;
}

/// Fiyat metnindeki ondalık basamak sayısı ("245,50" → 2, "245" → 0).
int fiyatOndalikSayisi(String metin) {
  final kirpilmis = metin.trim();
  final ayirici = kirpilmis.lastIndexOf(RegExp('[.,]'));
  return ayirici < 0 ? 0 : kirpilmis.length - ayirici - 1;
}

/// Kg fiyatını formda gösterilecek metne çevirir: ondalık ayırıcı virgül,
/// gereksiz sıfır yok (245.5 → "245,5", 245.0 → "245"). Bilimsel gösterim
/// ("1e-7", "1e+21") üretmez (UI-206); metin [fiyatCoz] ile aynı sayıya döner.
String fiyatYaz(double fiyat) {
  if (!fiyat.isFinite) return fiyat.toString();
  if (fiyat == 0) return '0';
  final String metin;
  if (fiyat.abs() >= 1e21) {
    // `toStringAsFixed` bu büyüklükte üslü yazar; tam sayı basamakları.
    metin = BigInt.from(fiyat).toString();
  } else {
    metin = _enKisaOndalik(fiyat);
  }
  return metin.replaceAll('.', ',');
}

/// Geri çözülünce aynı sayıyı veren en az ondalıklı yazım (en çok 20 hane).
String _enKisaOndalik(double fiyat) {
  for (var hane = 0; hane <= 20; hane++) {
    final aday = fiyat.toStringAsFixed(hane);
    if (double.parse(aday) == fiyat) return aday;
  }
  // 20 haneye sığmayan çok küçük değer: sondaki sıfırlar atılır.
  var metin = fiyat.toStringAsFixed(20);
  while (metin.endsWith('0')) {
    metin = metin.substring(0, metin.length - 1);
  }
  if (metin.endsWith('.')) metin = metin.substring(0, metin.length - 1);
  return metin;
}

/// Isı dayanımı metnini tamsayıya çevirir; boş ya da sayı değilse `null`.
int? sicaklikCoz(String metin) {
  final kirpilmis = metin.trim();
  if (!RegExp(r'^\d+$').hasMatch(kirpilmis)) return null;
  return int.tryParse(kirpilmis);
}
