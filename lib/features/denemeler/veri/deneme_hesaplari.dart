import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/core/veri/girdi_sinirlari.dart';
import 'package:renk_recetesi/features/formulasyon/veri/baz_modeli.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';

/// Denemenin istenen renge farkı.
final class DenemeFarki {
  const DenemeFarki(this.istenen, this.sonuc);

  /// Hedef ya da ölçüm yoksa, koşulları karşılaştırılamıyorsa `null`.
  static DenemeFarki? hesapla(ReceteDetayi d) {
    final (hedef, olcum) = (d.hedef, d.gecerliOlcum);
    if (hedef == null || olcum == null) return null;
    final c = hedef.renk.karsilastir(olcum);
    return c == null ? null : DenemeFarki(c.$1, c.$2);
  }

  final Lab istenen;
  final Lab sonuc;

  double get deltaE => deltaE2000(istenen, sonuc);

  /// Ekranda yazan bir ondalıklı değerle: "ΔE 2,0" tutmuş sayılır.
  bool get tuttu =>
      (deltaE * 10).round() <= FormulasyonAyarlari.hedefDeltaE * 10;

  /// "biraz koyu, biraz sarı": sonuç istenene göre nasıl? İstenen renk zaten
  /// belirgin sarıysa ve sonuç daha az sarıysa "mavi" değil "daha az sarı".
  String get yon {
    const belirgin = 15.0;
    String? sozcuk(double d, String arti, String eksi,
        {double istenen = 0, String? azArti, String? azEksi}) {
      final b = d.abs();
      if (b < 0.5) return null;
      final ad = d > 0
          ? (istenen < -belirgin && d < -istenen ? azEksi! : arti)
          : (istenen > belirgin && -d < istenen ? azArti! : eksi);
      // Tutan renkte "çok" demek yanıltır.
      return b < 2.5 || tuttu
          ? Metinler.yonBiraz(ad)
          : b < 6
              ? ad
              : Metinler.yonCok(ad);
    }

    final parcalar = [
      sozcuk(sonuc.l - istenen.l, Metinler.yonAcik, Metinler.yonKoyu),
      sozcuk(sonuc.a - istenen.a, Metinler.yonKirmizi, Metinler.yonYesil,
          istenen: istenen.a,
          azArti: Metinler.yonAzKirmizi,
          azEksi: Metinler.yonAzYesil),
      sozcuk(sonuc.b - istenen.b, Metinler.yonSari, Metinler.yonMavi,
          istenen: istenen.b,
          azArti: Metinler.yonAzSari,
          azEksi: Metinler.yonAzMavi),
    ].nonNulls;
    return parcalar.isEmpty ? Metinler.yonYok : parcalar.join(', ');
  }
}

/// Aynı hedefin denemeleri, sırayla.
List<ReceteDetayi> hedefinDenemeleri(
        Iterable<ReceteDetayi> receteler, String hedefId) =>
    [
      for (final r in receteler)
        if (r.hedef?.id == hedefId) r,
    ]..sort(
        (x, y) => (x.recete.denemeNo ?? 0).compareTo(y.recete.denemeNo ?? 0));

/// Ay başına, ilk denemede tutan (ΔE ≤ 2) hedefler; yeniden eskiye. İlk
/// denemesi ölçülmemiş hedef sayılmaz. Arşivli denemeler de verilmelidir;
/// yoksa oran olduğundan iyi görünür.
List<({int yil, int ay, int sayi, int tutan})> ilkDenemeOzeti(
    Iterable<ReceteDetayi> receteler, String bazId) {
  final aylar = <(int, int), (int, int)>{};
  for (final r in receteler) {
    if (r.recete.denemeNo != 1 || r.recete.bazMalzemeId != bazId) continue;
    final fark = DenemeFarki.hesapla(r);
    if (fark == null) continue;
    final z = r.recete.olusturmaZamani.toLocal();
    aylar.update(
        (z.year, z.month), (s) => (s.$1 + 1, s.$2 + (fark.tuttu ? 1 : 0)),
        ifAbsent: () => (1, fark.tuttu ? 1 : 0));
  }
  return [
    for (final e in aylar.entries)
      (yil: e.key.$1, ay: e.key.$2, sayi: e.value.$1, tutan: e.value.$2),
  ]..sort((x, y) => (y.yil * 12 + y.ay).compareTo(x.yil * 12 + x.ay));
}

/// Sonraki denemenin önerilen kodu: D001 → D001-2 → D001-3; sığmazsa boş.
String sonrakiDenemeKodu(Recete onceki, int no) {
  final eski = onceki.denemeNo;
  final ek = '-$eski';
  final taban = eski != null && eski > 1 && onceki.kod.endsWith(ek)
      ? onceki.kod.substring(0, onceki.kod.length - ek.length)
      : onceki.kod;
  final kod = '$taban-$no';
  return kod.length <= GirdiSinirlari.kodEnCok ? kod : '';
}
