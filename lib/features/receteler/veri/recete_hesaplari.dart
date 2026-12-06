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

/// Pozitif [gram]'ı kuruşa (0,01 g) yarım yukarı yuvarlar (B-302).
///
/// `(gram * 100).round()` ikili kayan nokta yüzünden 1,005'i 100,4999…
/// yapıp aşağı yuvarlar. Bunun yerine sayının en kısa ondalık yazımı
/// (`toString`, ör. "1.005") üzerinden ondalık olarak yuvarlanır.
int _kurusa(double gram) {
  final yazim = gram.toString();
  if (yazim.contains('e') || gram >= 1e15) return (gram * 100).round();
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
  if (sayi == null || !sayi.isFinite) {
    return (gram: null, hata: Metinler.miktarGecersiz);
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
double toplamGramHesapla(Iterable<ReceteKalemi> kalemler, double bazGram) =>
    kalemler.fold(0, (toplam, k) => toplam + gramHesapla(k.oranPhr, bazGram));
