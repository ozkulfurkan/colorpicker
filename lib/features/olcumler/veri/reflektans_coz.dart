import 'package:renk_recetesi/core/renk/renk.dart';

/// Yapıştırılan metin neden okunamadı.
enum ReflektansHatasi {
  bos,
  sayiDegil,
  virgulBelirsiz,
  azDeger,
  aralikBilinmiyor,

  /// Koyu numune: değerler yüzde de oran da olabilir, sorulur.
  birimBelirsiz,
  sinirDisi,
}

final class ReflektansCozumu {
  const ReflektansCozumu({
    this.reflektans,
    this.hata,
    this.ayrinti,
    this.yuzdeydi = false,
    this.degerSayisi = 0,
    this.aralikMetinden = false,
  });

  final Reflektans? reflektans;
  final ReflektansHatasi? hata;

  /// Okunamayan parça ([ReflektansHatasi.sayiDegil]).
  final String? ayrinti;

  /// Değerler yüzde olarak verilmişti (0–100).
  final bool yuzdeydi;
  final int degerSayisi;

  /// Dalga boyları metnin içindeydi.
  final bool aralikMetinden;
}

/// Değerler yüzde mi (0–100), oran mı (0–1)? `null`: anlaşılamıyor. Siyah
/// numunenin yüzde değerleri 2'nin altında kalabilir; tahmin edilirse siyah
/// beyaz okunur.
bool? reflektansYuzdeMi(double enCok) => enCok > Reflektans.enCokOran
    ? true
    : enCok < 0.1
        ? false
        : null;

/// Cihazların yaygın aralıkları: değer sayısı → (başlangıç, adım).
const Map<int, (int, int)> _yayginAraliklar = {
  16: (400, 20),
  31: (400, 10),
  33: (380, 10),
  35: (390, 10),
  36: (380, 10),
  39: (360, 10),
  40: (360, 10),
  41: (380, 10),
  43: (360, 10),
  61: (400, 5),
  81: (380, 5),
  85: (360, 5),
  301: (400, 1),
  401: (380, 1),
};

/// Tek kutuya yapıştırılan dalga boyu verisini okur: Excel sütunu, satırı,
/// CSV; dalga boylarıyla birlikte (iki sütun / iki satır) ya da yalnız
/// değerler. Yüzde (0–100) ve oran (0–1) biçimini tanır. Aralık
/// anlaşılamazsa [baslangicNm] ve [adimNm] istenir; metindeki dalga boyları
/// her zaman önceliklidir. Yüzde mi oran mı belirsizse [yuzde] ya da cihazın
/// L\*a\*b\*'i ([cihazLab] ile [isik], [gozlemci]) karar verir.
ReflektansCozumu reflektansCoz(
  String metin, {
  int? baslangicNm,
  int? adimNm,
  bool? yuzde,
  Lab? cihazLab,
  Isik isik = Isik.d65,
  int gozlemci = 10,
}) {
  final yuzdeIsareti = metin.contains('%');
  final temiz = metin.replaceAll('%', ' ').replaceAll('\u00a0', ' ');
  if (temiz.trim().isEmpty) {
    return const ReflektansCozumu(hata: ReflektansHatasi.bos);
  }

  // Virgül ondalık mı, ayırıcı mı?
  final baskaAyirici = RegExp(r'[\t\n\r;]|\d +[\d.,]').hasMatch(temiz.trim());
  final noktali = RegExp(r'\d\.\d').hasMatch(temiz);
  final ondalikVirgul = !noktali && RegExp(r'\d,\d').hasMatch(temiz);
  final bool virgulAyirici;
  if (!ondalikVirgul) {
    virgulAyirici = true;
  } else if (baskaAyirici) {
    // "12, 15, 18": virgülden sonra boşluk varsa ayırıcıdır.
    virgulAyirici = false;
  } else {
    // Yalnız virgül var: "12,15,18" ayırıcı; "0,12,0,15" ikisi birden.
    final parcalar = temiz.split(',').map((p) => p.trim()).toList();
    final ciftler = [
      for (var i = 0; i < parcalar.length; i += 2) parcalar[i],
    ];
    if (parcalar.length > 2 && ciftler.every((p) => p == '0' || p == '1')) {
      return const ReflektansCozumu(hata: ReflektansHatasi.virgulBelirsiz);
    }
    virgulAyirici = true;
  }

  final satirlar = <List<double>>[];
  for (final satir in temiz.split(RegExp(r'[\r\n]+'))) {
    final sayilar = <double>[];
    for (var parca in satir.split(
      RegExp(virgulAyirici ? r'[\t;, "]+' : r'[\t; "]+'),
    )) {
      parca = parca.replaceAll(RegExp(r'^,+|,+$'), '');
      if (parca.isEmpty) continue;
      final dalgaBoyu = RegExp(r'^[Rr]?(\d{3,4})(?:nm)?$').firstMatch(parca);
      final yazi = dalgaBoyu?.group(1) ?? parca.replaceAll(',', '.');
      final sayi = double.tryParse(yazi);
      if (sayi != null && sayi.isFinite) {
        sayilar.add(sayi);
      } else if (RegExp(r'\d').hasMatch(parca) &&
          !RegExp(r'^[A-Za-z(]').hasMatch(parca)) {
        return ReflektansCozumu(
          hata: ReflektansHatasi.sayiDegil,
          ayrinti: parca.length > 20 ? parca.substring(0, 20) : parca,
        );
      }
      // Rakamla başlamayan başlık sözcükleri ("Dalga", "Reflectance") atlanır.
    }
    if (sayilar.isNotEmpty) satirlar.add(sayilar);
  }
  final tumu = [for (final s in satirlar) ...s];
  if (tumu.isEmpty) return const ReflektansCozumu(hata: ReflektansHatasi.bos);

  // Dalga boyları da verildiyse aralık oradan okunur.
  (int, int)? aralik;
  var degerler = tumu;
  if (satirlar.length >= Reflektans.enAzDeger &&
      satirlar.every((s) => s.length == 2)) {
    aralik = _esitAdim([for (final s in satirlar) s[0]]);
    if (aralik != null) degerler = [for (final s in satirlar) s[1]];
  }
  if (aralik == null && tumu.length.isEven) {
    final yari = tumu.length ~/ 2;
    aralik = _esitAdim(tumu.sublist(0, yari));
    if (aralik != null) degerler = tumu.sublist(yari);
  }
  if (aralik == null && tumu.length.isEven) {
    aralik = _esitAdim([for (var i = 0; i < tumu.length; i += 2) tumu[i]]);
    if (aralik != null) {
      degerler = [for (var i = 1; i < tumu.length; i += 2) tumu[i]];
    }
  }

  final aralikMetinden = aralik != null;
  final n = degerler.length;
  if (n < Reflektans.enAzDeger) {
    return ReflektansCozumu(hata: ReflektansHatasi.azDeger, degerSayisi: n);
  }
  if (!aralikMetinden && baslangicNm != null && adimNm != null) {
    aralik = (baslangicNm, adimNm);
  }
  aralik ??= _yayginAraliklar[n];

  final enCok = degerler.reduce((a, b) => a > b ? a : b);
  if (aralik == null) {
    return ReflektansCozumu(
      hata: ReflektansHatasi.aralikBilinmiyor,
      degerSayisi: n,
    );
  }
  final (bas, adim) = aralik;
  Reflektans kur(bool yuzde) => Reflektans(
        baslangicNm: bas,
        adimNm: adim,
        degerler: [for (final d in degerler) yuzde ? d / 100 : d],
      );
  var birim = yuzdeIsareti ? true : (yuzde ?? reflektansYuzdeMi(enCok));
  if (birim == null && cihazLab != null && kur(false).gecerli) {
    double fark(bool y) =>
        deltaE2000(cihazLab, kur(y).lab(isik: isik, gozlemci: gozlemci));
    birim = fark(true) < fark(false);
  }
  if (birim == null) {
    return ReflektansCozumu(
      hata: ReflektansHatasi.birimBelirsiz,
      degerSayisi: n,
      aralikMetinden: aralikMetinden,
    );
  }
  final r = kur(birim);
  return ReflektansCozumu(
    reflektans: r.gecerli ? r : null,
    hata: r.gecerli ? null : ReflektansHatasi.sinirDisi,
    yuzdeydi: birim,
    degerSayisi: n,
    aralikMetinden: aralikMetinden,
  );
}

/// Eşit adımla artan dalga boyları mı? (başlangıç, adım) ya da `null`.
(int, int)? _esitAdim(List<double> nm) {
  if (nm.length < Reflektans.enAzDeger) return null;
  final adim = nm[1] - nm[0];
  if (adim < 1 || adim != adim.roundToDouble()) return null;
  if (nm.first < 300 || nm.last > 1100) return null;
  if (nm.first != nm.first.roundToDouble()) return null;
  for (var i = 1; i < nm.length; i++) {
    if ((nm[i] - nm[i - 1] - adim).abs() > 1e-9) return null;
  }
  return (nm.first.toInt(), adim.toInt());
}
