/// Formdaki sayı alanlarının metin ↔ sayı dönüşümleri (docs/TASARIM.md 7.4).

final RegExp _fiyatDeseni = RegExp(r'^-?(\d+([.,]\d*)?|[.,]\d+)$');

/// Kg fiyatı metnini sayıya çevirir. Virgül ve nokta ondalık ayırıcı kabul
/// edilir ("245,5", "245.5"). Boş ya da sayı değilse (ör. "12,5,3", "abc",
/// "1e3") `null`. Eksi değerler sayı olarak döner; sınır kontrolü çağıranda.
double? fiyatCoz(String metin) {
  final kirpilmis = metin.trim();
  if (!_fiyatDeseni.hasMatch(kirpilmis)) return null;
  return double.tryParse(kirpilmis.replaceAll(',', '.'));
}

/// Kg fiyatını formda gösterilecek metne çevirir: ondalık ayırıcı virgül,
/// gereksiz ",0" yok (245.5 → "245,5", 245.0 → "245").
String fiyatYaz(double fiyat) {
  var metin = fiyat.toString();
  if (metin.endsWith('.0')) metin = metin.substring(0, metin.length - 2);
  return metin.replaceAll('.', ',');
}

/// Isı dayanımı metnini tamsayıya çevirir; boş ya da sayı değilse `null`.
int? sicaklikCoz(String metin) {
  final kirpilmis = metin.trim();
  if (!RegExp(r'^\d+$').hasMatch(kirpilmis)) return null;
  return int.tryParse(kirpilmis);
}
