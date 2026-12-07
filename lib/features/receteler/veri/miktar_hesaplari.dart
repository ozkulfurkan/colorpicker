// Miktarla reçete girişi (K6, docs/TASARIM.md 14.1, 14.2): birim
// dönüşümü, phr ↔ miktar hesabı, uygun birim seçimi ve sayı gösterimi.
// Saf işlevler; veritabanına bağlı değildir.
//
// phr kanonik değerdir (KARARLAR "Reçete miktarla girilir"): miktar yalnız
// kullanıcının nasıl yazdığıdır. phr = miktar_kg ÷ parti_kg × 100.

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/veri/girdi_sinirlari.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';

/// [miktar] ([birim] cinsinden) kaç kg? Bölme ile hesaplanır: 350 g →
/// 0,35 kg (350 × 0,001 kayan noktada 0,35000000000000003 olurdu).
double miktarKg(double miktar, MiktarBirimi birim) => switch (birim) {
      MiktarBirimi.kg => miktar,
      MiktarBirimi.g => miktar / 1000,
      MiktarBirimi.mg => miktar / 1000000,
    };

/// [kg]'ın [birim] cinsinden değeri.
double kgdanBirime(double kg, MiktarBirimi birim) => switch (birim) {
      MiktarBirimi.kg => kg,
      MiktarBirimi.g => kg * 1000,
      MiktarBirimi.mg => kg * 1000000,
    };

/// Miktardan kesin (yuvarlanmamış) phr: `miktar_kg × 100 ÷ parti_kg`.
double phrHesapla(double miktar, MiktarBirimi birim, double partiKg) =>
    miktarKg(miktar, birim) * 100 / partiKg;

/// phr'den [birim] cinsinden miktar: `phr × parti_kg ÷ 100`.
double miktarHesapla(double phr, double partiKg, MiktarBirimi birim) =>
    kgdanBirime(phr * partiKg / 100, birim);

/// Uygulamanın kendisi ürettiği miktar için birim (TASARIM 14.1): gram
/// cinsinden `< 1` → mg, `< 1000` → g, değilse kg.
MiktarBirimi uygunBirim(double gram) {
  if (gram < 1) return MiktarBirimi.mg;
  if (gram < 1000) return MiktarBirimi.g;
  return MiktarBirimi.kg;
}

/// [kg] miktarını uygun birimde verir (TASARIM 14.2): birim, gösterimdeki
/// yuvarlamadan **sonra** seçilir — 999,996 g "1000 g" değil "1 kg",
/// 0,99996 g "1000 mg" değil "1 g" olur. Değer yuvarlanmaz.
({double miktar, MiktarBirimi birim}) uygunMiktar(double kg) {
  var birim = uygunBirim(kg * 1000);
  while (birim != MiktarBirimi.kg) {
    final yuvarlanmis = double.parse(
      ondalikYaz(kgdanBirime(kg, birim), birimOndaligi(birim))
          .replaceAll(',', '.'),
    );
    if (yuvarlanmis < 1000) break;
    birim = birim == MiktarBirimi.mg ? MiktarBirimi.g : MiktarBirimi.kg;
  }
  return (miktar: kgdanBirime(kg, birim), birim: birim);
}

/// İki phr değeri tutarlı mı: göreli fark ≤ 1e-9 (TASARIM 14.1, depo kuralı).
bool phrTutarliMi(double kayitli, double hesaplanan) {
  if (!kayitli.isFinite || !hesaplanan.isFinite) return false;
  final olcek =
      kayitli.abs() > hesaplanan.abs() ? kayitli.abs() : hesaplanan.abs();
  if (olcek == 0) return true;
  return (kayitli - hesaplanan).abs() / olcek <= 1e-9;
}

/// Parti miktarı (kg) denetimi (TASARIM 14.1): sonlu, 0 < x ≤ 10000, en
/// çok 3 ondalık. Veritabanı CHECK'i ve CSV aynı sınırları kullanır.
/// Hata türü ya da `null`.
MiktarHatasi? partiDenetle(double kg) {
  if (!kg.isFinite) return MiktarHatasi.gecersiz;
  if (kg <= 0) return MiktarHatasi.sifirdanBuyukOlmali;
  if (kg > GirdiSinirlari.partiMiktariEnCokKg) return MiktarHatasi.cokBuyuk;
  if (!ondalikUygunMu(kg, GirdiSinirlari.miktarOndalikEnCok)) {
    return MiktarHatasi.ondalik;
  }
  return null;
}

/// Kalem miktarı denetimi: sonlu, > 0; phr ≤ 1000 karşılığı
/// `miktar_kg ≤ parti × 10`. Ondalık sınırı yalnız kullanıcının yazdığı
/// metne uygulanır (form/CSV), burada denetlenmez.
MiktarHatasi? kalemMiktariDenetle(
  double miktar,
  MiktarBirimi birim,
  double partiKg,
) {
  if (!miktar.isFinite) return MiktarHatasi.gecersiz;
  if (miktar <= 0) return MiktarHatasi.sifirdanBuyukOlmali;
  if (phrHesapla(miktar, birim, partiKg) > GirdiSinirlari.oranPhrEnCok) {
    return MiktarHatasi.partiIcinFazla;
  }
  return null;
}

/// Parti için en çok pigment (kg): `parti × 10` (phr ≤ 1000).
double partiIcinEnCokKg(double partiKg) =>
    partiKg * GirdiSinirlari.oranPhrEnCok / 100;

/// Miktar denetiminin sonucu; mesajı çağıran seçer (form ve CSV metinleri
/// farklıdır).
enum MiktarHatasi {
  gecersiz,
  sifirdanBuyukOlmali,
  cokBuyuk,
  ondalik,
  partiIcinFazla,
}

/// [sayi] en çok [ondalik] basamaklı bir ondalık sayı mı (kayan nokta
/// artığına dayanıklı: 350,123 × 1000 = 350123,00000000006). Veritabanı
/// CHECK'i aynı toleransı kullanır.
bool ondalikUygunMu(double sayi, int ondalik) {
  var carpan = 1.0;
  for (var i = 0; i < ondalik; i++) {
    carpan *= 10;
  }
  final olcekli = sayi * carpan;
  return (olcekli - olcekli.roundToDouble()).abs() < 1e-6;
}

/// Pigment uyarısı (TASARIM 14.3.3; kaydı engellemez).
enum MiktarUyarisi { cokFazla, cokAz }

/// phr > 20 → çok fazla; 0 < phr < 0,0001 → çok az.
MiktarUyarisi? miktarUyarisi(double phr) {
  if (phr > 20) return MiktarUyarisi.cokFazla;
  if (phr > 0 && phr < 0.0001) return MiktarUyarisi.cokAz;
  return null;
}

// Gösterim (TASARIM 14.2).

/// [sayi]'yı en çok [ondalik] basamağa yarımı yukarı yuvarlar; gereksiz
/// sıfır yok, ondalık ayırıcı virgül, binlik ayırıcı yok ("12,5", "350").
///
/// Yuvarlama sayının 15 anlamlı basamaklı ondalık yazımı üzerinden yapılır
/// (bkz. `recete_hesaplari.dart` `_kurusa`): 1,005 → "1,01".
String ondalikYaz(double sayi, int ondalik) {
  if (!sayi.isFinite) return '–';
  if (sayi < 0) {
    final metin = ondalikYaz(-sayi, ondalik);
    return metin == '0' ? '0' : '-$metin';
  }
  var yazim = sayi.toStringAsPrecision(15);
  if (yazim.contains('e')) {
    // Çok küçük (< 1e-6) ya da çok büyük sayı: üssüz sabit yazım.
    yazim = sayi.toStringAsFixed(ondalik + 1 > 20 ? 20 : ondalik + 1);
  }
  final parcalar = yazim.split('.');
  final tam = parcalar[0];
  final kesir = (parcalar.length > 1 ? parcalar[1] : '').padRight(
    ondalik + 1,
    '0',
  );
  var rakamlar = BigInt.parse('$tam${kesir.substring(0, ondalik)}');
  if (kesir.codeUnitAt(ondalik) >= 0x35) rakamlar += BigInt.one;
  var metin = rakamlar.toString().padLeft(ondalik + 1, '0');
  var tamKisim = metin.substring(0, metin.length - ondalik);
  var kesirKisim = metin.substring(metin.length - ondalik);
  while (kesirKisim.endsWith('0')) {
    kesirKisim = kesirKisim.substring(0, kesirKisim.length - 1);
  }
  if (tamKisim.isEmpty) tamKisim = '0';
  metin = kesirKisim.isEmpty ? tamKisim : '$tamKisim,$kesirKisim';
  return metin;
}

/// Birimin en çok ondalık sayısı: mg 1, g 2, kg 3.
int birimOndaligi(MiktarBirimi birim) => switch (birim) {
      MiktarBirimi.mg => 1,
      MiktarBirimi.g => 2,
      MiktarBirimi.kg => 3,
    };

/// Hesaplanan miktar: "812,5 mg", "12,5 g", "1,2 kg"; 0 < mg < 0,1 →
/// "< 0,1 mg".
String miktarYaz(double miktar, MiktarBirimi birim) {
  // Birim çevirisinin kayan nokta artığı (1e-7 kg → 0,09999… mg) "< 0,1"
  // sayılmasın.
  if (birim == MiktarBirimi.mg && miktar > 0 && miktar < 0.1 * (1 - 1e-12)) {
    return Metinler.mgAz;
  }
  return '${ondalikYaz(miktar, birimOndaligi(birim))} '
      '${Metinler.birimKisa(birim)}';
}

/// Miktarın ekran okuyucu karşılığı: "350 gram", "0,1 miligramdan az".
String miktarEtiketi(double miktar, MiktarBirimi birim) {
  final metin = miktarYaz(miktar, birim);
  if (metin == Metinler.mgAz) return Metinler.mgAzEtiketi;
  return '${ondalikYaz(miktar, birimOndaligi(birim))} '
      '${Metinler.birimAdi(birim)}';
}

/// Kullanıcının yazdığı miktar (ya da kayıtlı miktar): en çok 3 ondalık,
/// en kısa yazım ("350", "1,2").
String yazilanMiktarYaz(double miktar) =>
    ondalikYaz(miktar, GirdiSinirlari.miktarOndalikEnCok);

/// kg değeri, en çok 3 ondalık ("350", "351,551").
String kgYaz(double kg) => ondalikYaz(kg, 3);

/// Miktardan hesaplanan phr, birimiyle: "0,3429 phr"; 0 < phr < 0,0001 →
/// "< 0,0001 phr".
String hesaplananPhrYaz(double phr) {
  if (phr > 0 && phr < 0.0001) return Metinler.phrAz;
  return '${ondalikYaz(phr, 4)} ${Metinler.phr}';
}

/// [hesaplananPhrYaz]'ın ekran okuyucu karşılığı.
String hesaplananPhrEtiketi(double phr) {
  if (phr > 0 && phr < 0.0001) return Metinler.phrAzEtiketi;
  return hesaplananPhrYaz(phr);
}

/// Form alanına yazılacak sayı: en çok [ondalik] basamak (yarımı yukarı,
/// gereksiz sıfırsız); bu yuvarlamada 0'a düşen çok küçük pozitif değer 4
/// anlamlı basamakla ("0,0002286"). Metin `fiyatCoz` ile geri çözülür.
String alanMetni(double sayi, int ondalik) {
  final kisa = ondalikYaz(sayi, ondalik);
  if (kisa != '0' || !(sayi > 0)) return kisa;
  var yazim = sayi.toStringAsPrecision(4);
  if (yazim.contains('e')) {
    // 4 anlamlı basamak, üssüz: 2.286e-7 → "0.0000002286".
    final us = int.parse(yazim.split('e')[1]);
    final rakamlar = yazim.split('e')[0].replaceAll('.', '');
    yazim = '0.${'0' * (-us - 1)}$rakamlar';
  }
  while (yazim.contains('.') && yazim.endsWith('0')) {
    yazim = yazim.substring(0, yazim.length - 1);
  }
  return yazim.replaceAll('.', ',');
}

/// Parti silinince oran alanında gösterilecek phr (TASARIM 14.3.2): en çok
/// 3 ondalık; 3 ondalıkta 0'a düşen çok küçük değer 4 anlamlı basamakla
/// ("0,0002286").
String phrAlanMetni(double phr) => alanMetni(phr, 3);

/// Hesaplanan miktarın form alanındaki metni: birimin ondalık sayısıyla
/// (mg 1, g 2, kg 3; 14.2), çok küçükse 4 anlamlı basamak.
String miktarAlanMetni(double miktar, MiktarBirimi birim) =>
    alanMetni(miktar, birimOndaligi(birim));

/// Parti / baz miktarı (kg) metninin çözümü: [kg] geçerli değer, [hata]
/// alanın altındaki mesaj. Boş metinde ikisi de `null`.
typedef PartiSonucu = ({double? kg, String? hata});

final RegExp _sayiDeseni = RegExp(r'^-?(\d+([.,]\d*)?|[.,]\d+)$');

/// Parti / baz miktarı metnini (kg) çözer ve denetler (TASARIM 14.3.1,
/// 14.4): virgül ve nokta ondalık ayırıcıdır, binlik ayırıcı yok. Sayı
/// değil → `partiGecersiz`; ≤ 0 → `miktarSifirdanBuyuk`; > 10000 →
/// `partiCokBuyuk`; 3'ten fazla ondalık → `oranOndalik`.
PartiSonucu partiMetniCoz(String metin) {
  final kirpilmis = metin.trim();
  if (kirpilmis.isEmpty) return (kg: null, hata: null);
  final sayi = _sayiDeseni.hasMatch(kirpilmis)
      ? double.tryParse(kirpilmis.replaceAll(',', '.'))
      : null;
  if (sayi == null) return (kg: null, hata: Metinler.partiGecersiz);
  if (sayi.isInfinite) {
    return (
      kg: null,
      hata: sayi > 0 ? Metinler.partiCokBuyuk : Metinler.miktarSifirdanBuyuk,
    );
  }
  if (sayi <= 0) return (kg: null, hata: Metinler.miktarSifirdanBuyuk);
  if (sayi > GirdiSinirlari.partiMiktariEnCokKg) {
    return (kg: null, hata: Metinler.partiCokBuyuk);
  }
  final ayirici = kirpilmis.lastIndexOf(RegExp('[.,]'));
  final ondalik = ayirici < 0 ? 0 : kirpilmis.length - ayirici - 1;
  if (ondalik > GirdiSinirlari.miktarOndalikEnCok) {
    return (kg: null, hata: Metinler.oranOndalik);
  }
  return (kg: sayi, hata: null);
}
