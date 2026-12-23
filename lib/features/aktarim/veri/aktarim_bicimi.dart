import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/veri/girdi_sinirlari.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/features/aktarim/veri/csv.dart';

/// CSV sütun adları (TASARIM 13.5). Türkçe snake_case, ASCII.
abstract final class Sutun {
  static const String kod = 'kod';
  static const String ad = 'ad';
  static const String renkAilesi = 'renk_ailesi';
  static const String tip = 'tip';
  static const String tedarikci = 'tedarikci';
  static const String kgFiyati = 'kg_fiyati';
  static const String stokta = 'stokta';
  static const String isiDayanimiC = 'isi_dayanimi_c';
  static const String notlar = 'notlar';
  static const String arsivlendi = 'arsivlendi';
  static const String renkAdi = 'renk_adi';
  static const String bazKod = 'baz_kod';
  static const String durum = 'durum';
  static const String musteri = 'musteri';
  static const String tarih = 'tarih';
  static const String numuneKalinligiMm = 'numune_kalinligi_mm';
  static const String fotoL = 'foto_l';
  static const String fotoA = 'foto_a';
  static const String fotoB = 'foto_b';
  static const String receteKod = 'recete_kod';
  static const String pigmentKod = 'pigment_kod';
  static const String oranPhr = 'oran_phr';

  /// K6 (TASARIM 14.6): reçetenin parti miktarı (kg), kalemin miktarı ve
  /// birimi. Üçü de isteğe bağlıdır.
  static const String partiMiktariKg = 'parti_miktari_kg';
  static const String miktar = 'miktar';
  static const String birim = 'birim';

  /// K9 (TASARIM 17.7): cihaz ölçümleri. Dalga boyları ayrı sütunlardır;
  /// başlıkları nm değeridir ("400", "410", … ya da "400nm", "R400").
  static const String l = 'l';
  static const String a = 'a';
  static const String b = 'b';
  static const String isik = 'isik';
  static const String gozlemci = 'gozlemci';
  static const String mod = 'mod';
  static const String tekrar = 'tekrar';
  static const String aciklikMm = 'aciklik_mm';
  static const String cihazAdi = 'cihaz_adi';
  static const String kalinlikMm = 'kalinlik_mm';
  static const String yogunluk = 'yogunluk';
  static const String zemin = 'zemin';
  static const String gecerli = 'gecerli';

  /// "yuzde" ya da "oran"; boşsa değerlerden anlaşılır.
  static const String reflektansBirimi = 'reflektans_birimi';

  /// Aynı sütunun kabul edilen başka yazılışları.
  static const Map<String, String> esAnlam = {
    'recete_kodu': receteKod,
    'l*': l,
    'a*': a,
    'b*': b,
    'tekrar_sayisi': tekrar,
    'olcum_tarihi': tarih,
  };

  /// Yazılmaz, okunmaz; dosyada varsa sessizce yok sayılır (13.5.1).
  static const Set<String> sessizYokSayilan = {
    'id',
    'olusturma_zamani',
    'guncelleme_zamani',
  };
}

/// CSV dosya türleri; sıra özet ve hata listesi sırasıdır (13.4).
enum DosyaTuru {
  pigmentler(
    'pigmentler.csv',
    Metinler.turPigmentler,
    [
      Sutun.kod,
      Sutun.ad,
      Sutun.renkAilesi,
      Sutun.tip,
      Sutun.tedarikci,
      Sutun.kgFiyati,
      Sutun.stokta,
      Sutun.isiDayanimiC,
      Sutun.notlar,
      Sutun.arsivlendi,
    ],
    {Sutun.kod, Sutun.ad, Sutun.renkAilesi, Sutun.tip},
  ),
  bazMalzemeler(
    'baz_malzemeler.csv',
    Metinler.turBazMalzemeler,
    [Sutun.kod, Sutun.ad, Sutun.tip, Sutun.notlar, Sutun.arsivlendi],
    {Sutun.kod, Sutun.ad, Sutun.tip},
  ),
  receteler(
    'receteler.csv',
    Metinler.turReceteler,
    [
      Sutun.kod,
      Sutun.renkAdi,
      Sutun.renkAilesi,
      Sutun.bazKod,
      Sutun.durum,
      Sutun.musteri,
      Sutun.tarih,
      Sutun.numuneKalinligiMm,
      Sutun.notlar,
      Sutun.arsivlendi,
      Sutun.partiMiktariKg,
    ],
    {Sutun.kod, Sutun.renkAdi, Sutun.renkAilesi, Sutun.bazKod},
  ),

  /// `oran_phr` koşullu zorunludur (14.6): dosyada `oran_phr` ya da
  /// `miktar` sütunundan en az biri olmalı ([birindenBiri]).
  recetePigmentleri(
    'recete_pigmentleri.csv',
    Metinler.turRecetePigmentleri,
    [
      Sutun.receteKod,
      Sutun.pigmentKod,
      Sutun.oranPhr,
      Sutun.miktar,
      Sutun.birim
    ],
    {Sutun.receteKod, Sutun.pigmentKod},
    birindenBiri: [Sutun.oranPhr, Sutun.miktar],
  ),

  /// L, a, b ya da dalga boyu sütunları gerekir ([dalgaBoyuBasligi]).
  olcumler(
    'olcumler.csv',
    Metinler.turOlcumler,
    [
      Sutun.receteKod,
      Sutun.l,
      Sutun.a,
      Sutun.b,
      Sutun.isik,
      Sutun.gozlemci,
      Sutun.mod,
      Sutun.tekrar,
      Sutun.aciklikMm,
      Sutun.cihazAdi,
      Sutun.kalinlikMm,
      Sutun.yogunluk,
      Sutun.zemin,
      Sutun.tarih,
      Sutun.gecerli,
      Sutun.reflektansBirimi,
    ],
    {Sutun.receteKod},
  );

  const DosyaTuru(
    this.dosyaAdi,
    this.turAdi,
    this.sutunlar,
    this.zorunlu, {
    this.birindenBiri = const [],
  });

  /// Şablondaki ve yedekteki dosya adı.
  final String dosyaAdi;

  /// Ekrandaki tür adı ("Reçete pigmentleri").
  final String turAdi;

  /// İçe aktarmada okunan sütunlar; şablonun ve dışa aktarmanın sırası.
  final List<String> sutunlar;
  final Set<String> zorunlu;

  /// Boş değilse dosyada bu sütunlardan en az biri olmalı; hiçbiri yoksa
  /// hata ilkinin adıyla verilir (`sutunYok(oran_phr)`).
  final List<String> birindenBiri;
}

/// Başlık hücresini anahtara çevirir (13.5.1): görünmez karakterler atılır,
/// trim, Türkçe harf → ASCII, küçük harf; boşluk ve `-` → `_`.
/// `Renk_Adı` → `renk_adi`.
String baslikAnahtari(String ham) => kodNormallestir(metinTemizle(ham))
    .toLowerCase()
    .replaceAll(RegExp(r'[\s-]+'), '_');

final RegExp _dalgaBoyu = RegExp(r'^r?(\d{3,4})(?:_?nm)?$');

/// Dalga boyu sütununun nm değeri ("400", "R400", "400 nm"); değilse `null`.
int? dalgaBoyuBasligi(String anahtar) {
  final nm = int.tryParse(_dalgaBoyu.firstMatch(anahtar)?[1] ?? '');
  return nm != null && nm >= 300 && nm <= 1100 ? nm : null;
}

/// Başlık anahtarlarından dosya türünü tanır (13.5.1; dosya adı önemsiz).
/// Dönen tür için zorunlu sütun eksikse `sutunYok` hatası çağıranın işidir.
/// Tanınmazsa `null`.
DosyaTuru? turuTani(Set<String> s) {
  if (s.contains(Sutun.receteKod) &&
      !s.contains(Sutun.pigmentKod) &&
      (s.contains(Sutun.l) || s.any((x) => dalgaBoyuBasligi(x) != null))) {
    return DosyaTuru.olcumler;
  }
  if (s.contains(Sutun.receteKod) || s.contains(Sutun.pigmentKod)) {
    return DosyaTuru.recetePigmentleri;
  }
  if (s.contains(Sutun.renkAdi) || s.contains(Sutun.bazKod)) {
    return DosyaTuru.receteler;
  }
  if (s.contains(Sutun.kod) && s.contains(Sutun.renkAilesi)) {
    return DosyaTuru.pigmentler;
  }
  if (s.contains(Sutun.kod) && s.contains(Sutun.ad) && s.contains(Sutun.tip)) {
    return DosyaTuru.bazMalzemeler;
  }
  return null;
}

/// Hücre okuma sonucu: değer ya da hata nedeni (13.5.7).
typedef Okunan<T> = ({T? deger, String? hata});

Okunan<T> _deger<T>(T? d) => (deger: d, hata: null);
Okunan<T> _hata<T>(String h) => (deger: null, hata: h);

/// Metin alanı (13.5.1): kırpılır, formül koruması (`'`) kaldırılır,
/// `metinTemizle` (G-301) uygulanır; boşsa zorunluda [Metinler.csvBos],
/// değilse `null`; uzunluk [enCok] kod noktası.
Okunan<String> metinOku(
  String ham, {
  required bool zorunlu,
  required int enCok,
  bool satirli = false,
}) {
  final temiz = bosIseNull(
    formulKorumasiniKaldir(ham.trim()),
    satirSonuKalsin: satirli,
  );
  if (temiz == null) {
    return zorunlu ? _hata(Metinler.csvBos) : _deger(null);
  }
  if (temiz.runes.length > enCok) return _hata(Metinler.csvCokUzun(enCok));
  return _deger(temiz);
}

/// Kod alanı (formla aynı kural, B4): trim + Türkçe harf → ASCII + büyük
/// harf; 1–20 karakter, yalnız `A-Z 0-9 - _ .` ([kodDeseni]).
Okunan<String> kodOku(String ham) {
  final kod = kodNormallestir(metinTemizle(formulKorumasiniKaldir(ham.trim())));
  if (kod.isEmpty) return _hata(Metinler.csvBos);
  if (kod.runes.length > GirdiSinirlari.kodEnCok) {
    return _hata(Metinler.csvCokUzun(GirdiSinirlari.kodEnCok));
  }
  if (!kodDeseni.hasMatch(kod)) return _hata(Metinler.csvKodKarakter);
  return _deger(kod);
}

final RegExp _virgullu = RegExp(r'^[+-]?\d+(,\d+)?$');
final RegExp _noktali = RegExp(r'^[+-]?\d+(\.\d+)?$');

/// Ondalık sayı (13.5.1): `;`/sekme dosyasında virgül ([virgul]), `,`
/// dosyasında nokta; binlik ayırıcı yok. Boşsa zorunluda hata, değilse
/// `null`. [altHaric] ise değer [alt]'tan büyük olmalı ([Metinler.csvSifirdanBuyuk]).
/// [ornek] virgüllü yazılır ("125,50"); nokta dosyasında çevrilir.
Okunan<double> sayiOku(
  String ham, {
  required bool virgul,
  required bool zorunlu,
  required int ondalikEnCok,
  required double alt,
  required double ust,
  required String ornek,
  bool altHaric = false,
}) {
  final metin = ham.trim();
  if (metin.isEmpty) return zorunlu ? _hata(Metinler.csvBos) : _deger(null);
  final dogru = virgul ? _virgullu : _noktali;
  final yanlis = virgul ? _noktali : _virgullu;
  if (!dogru.hasMatch(metin)) {
    if (yanlis.hasMatch(metin) && metin.contains(virgul ? '.' : ',')) {
      return _hata(
        virgul ? Metinler.csvOndalikVirgul : Metinler.csvOndalikNokta,
      );
    }
    return _hata(
      Metinler.csvSayiDegil(virgul ? ornek : ornek.replaceAll(',', '.')),
    );
  }
  final noktali = metin.replaceAll(',', '.');
  var deger = double.parse(noktali);
  // `-0` → 0.0: eksi sıfır alt sınırı 0 olan alana negatif işaretle
  // girmesin (B-K5-02).
  if (deger == 0) deger = 0.0;
  if (altHaric && !(deger > alt)) return _hata(Metinler.csvSifirdanBuyuk);
  if (deger < alt || deger > ust || !deger.isFinite) {
    return _hata(Metinler.csvAralik(_sayiMetni(alt), _sayiMetni(ust)));
  }
  if (ondalikSayisi(noktali) > ondalikEnCok) {
    return _hata(Metinler.csvOndalikSayisi(ondalikEnCok));
  }
  return _deger(deger);
}

/// Tam sayı (ör. ısı dayanımı). Kesirli değer [Metinler.csvTamSayi];
/// `220,0` tam sayı sayılır.
Okunan<int> tamSayiOku(
  String ham, {
  required bool virgul,
  required int alt,
  required int ust,
  required String ornek,
}) {
  final sayi = sayiOku(
    ham,
    virgul: virgul,
    zorunlu: false,
    ondalikEnCok: 1 << 20,
    alt: double.negativeInfinity,
    ust: double.infinity,
    ornek: ornek,
  );
  if (sayi.hata != null) {
    // Aralık iletisi sonsuz sınır yazmasın.
    return _hata(sayi.hata!);
  }
  final d = sayi.deger;
  if (d == null) return _deger(null);
  if (d != d.truncateToDouble()) return _hata(Metinler.csvTamSayi);
  if (d < alt || d > ust) {
    return _hata(Metinler.csvAralik('$alt', '$ust'));
  }
  return _deger(d.toInt());
}

/// Ondalık noktadan sonraki anlamlı basamak sayısı (sondaki sıfırlar
/// sayılmaz): `1.250` → 2.
int ondalikSayisi(String noktali) {
  final nokta = noktali.indexOf('.');
  if (nokta < 0) return 0;
  var kesir = noktali.substring(nokta + 1);
  while (kesir.endsWith('0')) {
    kesir = kesir.substring(0, kesir.length - 1);
  }
  return kesir.length;
}

String _sayiMetni(double x) =>
    x == x.truncateToDouble() ? x.toInt().toString() : sayiYaz(x, 3);

const Set<String> _evet = {'evet', 'e', '1', 'true'};
const Set<String> _hayir = {'hayir', 'h', '0', 'false'};

/// Evet/hayır (13.5.1): `evet`/`hayır`, `e`/`h`, `1`/`0`, `true`/`false`
/// (büyük/küçük harf ve Türkçe harf duyarsız). Boşsa [varsayilan].
Okunan<bool> evetHayirOku(String ham, {required bool varsayilan}) {
  final a = baslikAnahtari(ham);
  if (a.isEmpty) return _deger(varsayilan);
  if (_evet.contains(a)) return _deger(true);
  if (_hayir.contains(a)) return _deger(false);
  return _hata(Metinler.csvEvetHayir);
}

/// Sabit liste değeri (13.5.1): görünen Türkçe ad (`Kırmızı`,
/// `PVC Mikrolayt`) ya da ASCII anahtar (`kirmizi`, `pvc_mikrolayt`);
/// büyük/küçük harf ve Türkçe harf duyarsız. Liste `T.values`'dan gelir.
Okunan<T> listeOku<T extends Enum>(
  String ham,
  List<T> degerler,
  String Function(T) gorunenAd, {
  required bool zorunlu,
  T? varsayilan,
}) {
  final a = baslikAnahtari(ham);
  if (a.isEmpty) {
    return zorunlu ? _hata(Metinler.csvBos) : _deger(varsayilan);
  }
  for (final d in degerler) {
    if (a == d.name || a == baslikAnahtari(gorunenAd(d))) return _deger(d);
  }
  return _hata(
    Metinler.csvGecersizDeger(
      metinTemizle(ham).trim(),
      degerler.map(gorunenAd).join(', '),
    ),
  );
}

const Map<String, MiktarBirimi> _birimler = {
  'g': MiktarBirimi.g,
  'gr': MiktarBirimi.g,
  'gram': MiktarBirimi.g,
  'kg': MiktarBirimi.kg,
  'kilogram': MiktarBirimi.kg,
  'mg': MiktarBirimi.mg,
  'miligram': MiktarBirimi.mg,
};

/// Kalem birimi (14.6): `g`, `kg`, `mg`; `gr`, `gram`, `kilogram`,
/// `miligram` da kabul (büyük/küçük harf ve Türkçe harf duyarsız). Boşsa
/// `null` (zorunluluğu çağıran denetler).
Okunan<MiktarBirimi> birimOku(String ham) {
  final a = baslikAnahtari(formulKorumasiniKaldir(ham.trim()));
  if (a.isEmpty) return _deger(null);
  final birim = _birimler[a];
  if (birim != null) return _deger(birim);
  return _hata(
    Metinler.csvGecersizDeger(
      metinTemizle(ham).trim(),
      MiktarBirimi.values.map((b) => b.name).join(', '),
    ),
  );
}

final RegExp _tarihTr = RegExp(r'^(\d{1,2})\.(\d{1,2})\.(\d{4})$');
final RegExp _tarihIso = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

/// Tarih (13.5.1): `GG.AA.YYYY`, `G.A.YYYY` ya da `YYYY-AA-GG`; saat yok.
/// Yıl 2000 … [simdi] yılı + 5 (G-303). Gün, UTC gece yarısı döner.
Okunan<DateTime> tarihOku(String ham, {required DateTime simdi}) {
  final metin = ham.trim();
  if (metin.isEmpty) return _deger(null);
  int gun, ay, yil;
  final tr = _tarihTr.firstMatch(metin);
  final iso = _tarihIso.firstMatch(metin);
  if (tr != null) {
    gun = int.parse(tr[1]!);
    ay = int.parse(tr[2]!);
    yil = int.parse(tr[3]!);
  } else if (iso != null) {
    yil = int.parse(iso[1]!);
    ay = int.parse(iso[2]!);
    gun = int.parse(iso[3]!);
  } else {
    return _hata(Metinler.csvTarihBicim);
  }
  final tarih = DateTime.utc(yil, ay, gun);
  if (tarih.year != yil || tarih.month != ay || tarih.day != gun) {
    // 31.02.2026 gibi takvimde olmayan gün.
    return _hata(Metinler.csvTarihBicim);
  }
  final ust = simdi.year + GirdiSinirlari.receteTarihiIleriYil;
  if (yil < GirdiSinirlari.receteTarihiIlkYil || yil > ust) {
    return _hata(Metinler.csvTarihAralik(ust));
  }
  return _deger(tarih);
}

/// Sayıyı virgüllü, en çok [ondalik] basamakla, sondaki sıfırlar atılarak
/// yazar: `125.5` → `125,5`; `null` → boş.
String sayiYaz(double? x, int ondalik) {
  if (x == null) return '';
  var metin = x.toStringAsFixed(ondalik);
  if (metin.contains('.')) {
    while (metin.endsWith('0')) {
      metin = metin.substring(0, metin.length - 1);
    }
    if (metin.endsWith('.')) metin = metin.substring(0, metin.length - 1);
  }
  if (metin == '-0') metin = '0';
  return metin.replaceAll('.', ',');
}

/// Takvim günü `GG.AA.YYYY` (UTC günü); `null` → boş.
String tarihYaz(DateTime? t) {
  if (t == null) return '';
  final u = t.toUtc();
  String iki(int n) => n.toString().padLeft(2, '0');
  return '${iki(u.day)}.${iki(u.month)}.${u.year.toString().padLeft(4, '0')}';
}

String evetHayirYaz(bool b) => b ? 'evet' : 'hayır';
