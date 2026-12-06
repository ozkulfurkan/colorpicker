// Reçetenin hesaplanan alanları (şartname "Veri modeli", KARARLAR B5, B7,
// "boş reçete" kararı). Saf işlevler; veritabanına bağlı değildir.

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/veri/girdi_sinirlari.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';

/// Kalemlerin phr toplamı; boş reçetede 0.
double toplamPhrHesapla(Iterable<ReceteKalemi> kalemler) =>
    kalemler.fold(0, (toplam, k) => toplam + k.oranPhr);

/// Reçetedeki pigment sayısı; boş reçetede 0. Aynı pigment bir reçetede
/// iki kez olamaz (B6), yine de farklı pigmentler sayılır.
int pigmentSayisiHesapla(Iterable<ReceteKalemi> kalemler) =>
    kalemler.map((k) => k.pigment.id).toSet().length;

/// "Şu an yapılabilir": en az bir kalem var ve bütün kalem pigmentleri
/// stokta ve arşivsiz (B5). Boş reçete yapılabilir sayılmaz.
bool yapilabilirMi(Iterable<ReceteKalemi> kalemler) =>
    kalemler.isNotEmpty &&
    kalemler.every((k) => k.pigment.stokta && !k.pigment.arsivlendi);

/// Pigment gramı: phr × baz_g / 100 (B7). [bazGram] kullanıcının girdiği
/// baz malzeme miktarıdır.
///
/// [oranPhr] ya da [bazGram] negatif, NaN veya sonsuzsa [ArgumentError]
/// atar (B-303): ekran bu değerleri önceden reddeder; buraya ulaşırsa
/// yanlış gram gösterilmesin.
double gramHesapla(double oranPhr, double bazGram) {
  if (!oranPhr.isFinite || oranPhr < 0) {
    throw ArgumentError.value(oranPhr, 'oranPhr', 'sonlu ve ≥ 0 olmalı');
  }
  if (!bazGram.isFinite || bazGram < 0) {
    throw ArgumentError.value(bazGram, 'bazGram', 'sonlu ve ≥ 0 olmalı');
  }
  return oranPhr * bazGram / 100;
}

/// Gramı ekranda gösterilecek metne çevirir (B7, TASARIM 9): 0,01 g'a
/// yarım yukarı yuvarlanır, ondalık ayırıcı virgül, binlik ayırıcı **yok**
/// ("1234,50 g"; girişteki "1.000" ile karışmasın); 0'dan büyük ama 0,01 g
/// altı değerler "< 0,01 g" yazılır. Negatif değer eksi işaretiyle yazılır
/// (B-303; normalde oluşmaz).
String gramYaz(double gram) {
  if (!gram.isFinite) return '– g';
  if (gram < 0) return '-${_kurusYaz(_kurusa(-gram))} g';
  if (gram > 0 && gram < 0.01) return Metinler.gramCokAz;
  return '${_kurusYaz(_kurusa(gram))} g';
}

/// Pozitif [gram]'ı kuruşa (0,01 g) yarım yukarı yuvarlar (B-302, B-401).
///
/// `(gram * 100).round()` ikili kayan nokta yüzünden 1,005'i 100,4999…
/// yapıp aşağı yuvarlar. Bunun yerine sayı önce 15 anlamlı basamağa
/// yazılır (toplamalarda biriken ~1e-16 göreli artık böylece silinir:
/// 10988,614999999998 → "10988.6150000000"), sonra bu ondalık yazım
/// üzerinden yuvarlanır. Gram değerleri en çok 14 anlamlı basamaklıdır
/// (phr 3, baz 2 ondalık; ≤ 1e9 g), dolayısıyla 15 basamak kesindir.
int _kurusa(double gram) {
  if (gram >= 1e15) return (gram * 100).round();
  final yazim = gram.toStringAsPrecision(15);
  if (yazim.contains('e')) return (gram * 100).round();
  final parcalar = yazim.split('.');
  final ondalik = (parcalar.length > 1 ? parcalar[1] : '').padRight(3, '0');
  var kurus =
      int.parse(parcalar[0]) * 100 + int.parse(ondalik.substring(0, 2));
  if (ondalik.codeUnitAt(2) >= 0x35) kurus++; // üçüncü basamak ≥ 5
  return kurus;
}

String _kurusYaz(int kurus) {
  final tam = kurus ~/ 100;
  final ondalik = (kurus % 100).toString().padLeft(2, '0');
  return '$tam,$ondalik';
}

/// Oranı (phr) ekranda gösterilecek metne çevirir: en çok 3 ondalık
/// (formdaki hassasiyet), gereksiz sıfır yok, ondalık ayırıcı virgül,
/// binlik ayırıcı yok (0,1 + 0,2 → "0,3"; 3,75 → "3,75"; 2 → "2"; B-308).
String phrYaz(double phr) {
  if (!phr.isFinite) return '–';
  var metin = phr.toStringAsFixed(3);
  if (metin.contains('.')) {
    while (metin.endsWith('0')) {
      metin = metin.substring(0, metin.length - 1);
    }
    if (metin.endsWith('.')) metin = metin.substring(0, metin.length - 1);
  }
  if (metin == '-0') metin = '0';
  return metin.replaceAll('.', ',');
}

/// Baz malzeme miktarı alanının çözümü (TASARIM 9.6): [gram] geçerli
/// miktar, [hata] alanın altındaki mesaj. Boş metinde ikisi de `null`
/// (gram sütunu gizli, hata yok).
typedef BazMiktariSonucu = ({double? gram, String? hata});

final RegExp _miktarDeseni = RegExp(r'^-?(\d+([.,]\d*)?|[.,]\d+)$');

/// Baz malzeme miktarı metnini çözer ve denetler: virgül ve nokta ondalık
/// ayırıcıdır ("1.000" bir gramdır; binlik ayırıcı yok, karar 6). Sayı
/// değil → `miktarGecersiz`; ≤ 0 → `miktarSifirdanBuyuk`;
/// > [GirdiSinirlari.bazMiktariEnCok] → `miktarCokBuyuk`.
BazMiktariSonucu bazMiktariCoz(String metin) {
  final kirpilmis = metin.trim();
  if (kirpilmis.isEmpty) return (gram: null, hata: null);
  final sayi = _miktarDeseni.hasMatch(kirpilmis)
      ? double.tryParse(kirpilmis.replaceAll(',', '.'))
      : null;
  if (sayi == null) return (gram: null, hata: Metinler.miktarGecersiz);
  // Desene uyan ama sonsuza taşan rakam dizisi (B-404) "çok büyük"tür.
  if (sayi.isInfinite) {
    return (
      gram: null,
      hata: sayi > 0 ? Metinler.miktarCokBuyuk : Metinler.miktarSifirdanBuyuk
    );
  }
  if (sayi <= 0) return (gram: null, hata: Metinler.miktarSifirdanBuyuk);
  if (sayi > GirdiSinirlari.bazMiktariEnCok) {
    return (gram: null, hata: Metinler.miktarCokBuyuk);
  }
  return (gram: sayi, hata: null);
}

/// Reçeteyi yapılamaz kılan kalem pigmentleri, kalem sırasıyla (B5).
/// [arsivde] `true` ise pigment arşivde (stok durumundan önce gelir);
/// değilse stokta yok.
List<({Pigment pigment, bool arsivde})> eksikPigmentler(
  Iterable<ReceteKalemi> kalemler,
) =>
    [
      for (final k in kalemler)
        if (k.pigment.arsivlendi || !k.pigment.stokta)
          (pigment: k.pigment, arsivde: k.pigment.arsivlendi),
    ];

/// Kalemlerin [bazGram] için yuvarlanmamış gram toplamı (TASARIM 9.6:
/// toplam, satırların yuvarlanmış toplamı değildir).
///
/// Kesin hesaplanır (B-401): oranlar binde bir phr tamsayıya çevrilip
/// toplanır (oran en çok 3 ondalık), baz miktarı en kısa ondalık yazımıyla
/// tamsayı × 10^-n olur; çarpım `BigInt` ile yapılır ve sonuç tek bir
/// ondalık metinden `double`'a çevrilir. Böylece 16,753 + 73,872 phr ×
/// 193,44 g tam 175,305 g olur ("175,31 g"), kayan nokta toplamı gibi
/// 175,30499999999998 olmaz.
double toplamGramHesapla(Iterable<ReceteKalemi> kalemler, double bazGram) {
  // Geçersiz oran ya da bazda ArgumentError (B-303); kesin yolun
  // kullanılamadığı durumda (3'ten fazla ondalıklı eski oran, üslü yazım)
  // yedek değer de budur.
  final yaklasik = kalemler.fold<double>(
    0,
    (toplam, k) => toplam + gramHesapla(k.oranPhr, bazGram),
  );
  var binPhr = 0;
  for (final k in kalemler) {
    final bin = (k.oranPhr * 1000).round();
    if (bin / 1000 != k.oranPhr) return yaklasik;
    binPhr += bin;
  }
  final baz = _ondalikCoz(bazGram);
  if (baz == null) return yaklasik;
  // gram = binPhr / 1000 × baz / 100 = binPhr × tam / 10^(5 + olcek).
  final pay = BigInt.from(binPhr) * baz.tam;
  return _ondalikDouble(pay, 5 + baz.olcek);
}

/// "Toplam karışım": baz miktarı + pigment toplamı, kesin hesapla (B-401).
double toplamKarisimHesapla(
  Iterable<ReceteKalemi> kalemler,
  double bazGram,
) {
  final toplam = toplamGramHesapla(kalemler, bazGram);
  final a = _ondalikCoz(bazGram);
  final b = _ondalikCoz(toplam);
  if (a == null || b == null) return bazGram + toplam;
  final olcek = a.olcek > b.olcek ? a.olcek : b.olcek;
  final pay = a.tam * BigInt.from(10).pow(olcek - a.olcek) +
      b.tam * BigInt.from(10).pow(olcek - b.olcek);
  return _ondalikDouble(pay, olcek);
}

/// Sonlu, negatif olmayan [sayi]'nın en kısa ondalık yazımını
/// `tam × 10^-olcek` olarak döndürür; üslü yazımda `null`.
({BigInt tam, int olcek})? _ondalikCoz(double sayi) {
  if (!sayi.isFinite || sayi < 0) return null;
  final yazim = sayi.toString();
  if (yazim.contains('e')) return null;
  final parcalar = yazim.split('.');
  final ondalik = parcalar.length > 1 ? parcalar[1] : '';
  return (tam: BigInt.parse('${parcalar[0]}$ondalik'), olcek: ondalik.length);
}

/// `pay × 10^-olcek` değerine en yakın `double`.
double _ondalikDouble(BigInt pay, int olcek) {
  final metin = pay.toString().padLeft(olcek + 1, '0');
  final tamKisim = metin.substring(0, metin.length - olcek);
  final ondalik = metin.substring(metin.length - olcek);
  return double.parse(olcek == 0 ? tamKisim : '$tamKisim.$ondalik');
}
