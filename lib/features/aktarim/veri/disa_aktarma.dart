import 'dart:convert';
import 'dart:typed_data';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/core/veri/girdi_sinirlari.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/features/aktarim/veri/aktarim_bicimi.dart';
import 'package:renk_recetesi/features/aktarim/veri/csv.dart';
import 'package:renk_recetesi/features/aktarim/veri/ice_aktarma.dart';
import 'package:renk_recetesi/features/aktarim/veri/zip.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme.dart';
import 'package:renk_recetesi/features/olcumler/veri/olcum.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';

/// Yedeğe giren bir reçete kalemi (kimliklerle; kodlar yazarken çözülür).
final class YedekKalemi {
  const YedekKalemi({
    required this.receteId,
    required this.pigmentId,
    required this.oranPhr,
    required this.sira,
    this.girisMiktari,
    this.girisBirimi,
  });

  final String receteId;
  final String pigmentId;
  final double oranPhr;
  final int sira;

  /// Kullanıcının yazdığı miktar ve birimi (partili reçete, şema v5).
  final double? girisMiktari;
  final MiktarBirimi? girisBirimi;
}

/// Dışa aktarılacak bütün kayıtlar (arşivdekiler dahil, G-207).
final class YedekVerisi {
  const YedekVerisi({
    this.pigmentler = const [],
    this.bazlar = const [],
    this.receteler = const [],
    this.kalemler = const [],
    this.anaFotoLablari = const {},
    this.olcumler = const [],
  });

  final List<Pigment> pigmentler;
  final List<BazMalzeme> bazlar;
  final List<Recete> receteler;
  final List<YedekKalemi> kalemler;

  /// Arşivlenmemiş cihaz ölçümleri.
  final List<CihazOlcum> olcumler;

  /// Reçete kimliği → ana fotoğrafın Foto L\*a\*b\*'i (yalnız düzeltme
  /// bilgisi okunabilenler). Cihaz değeri değildir (B2).
  final Map<String, Lab> anaFotoLablari;
}

/// Ekrandaki "Yedekte olacaklar" sayıları (13.7).
final class YedekSayilari {
  const YedekSayilari({
    this.pigment = 0,
    this.baz = 0,
    this.recete = 0,
    this.kalem = 0,
    this.olcum = 0,
  });

  final int pigment;
  final int baz;
  final int recete;
  final int kalem;
  final int olcum;
}

/// Kod sırası (B4 kodları ASCII; ikili karşılaştırma yeterli).
int _kodSirasi(String a, String b) => a.compareTo(b);

/// Metin hücresi: formül koruması (13.5.1).
String _m(String? metin) => metin == null ? '' : formulKoru(metin);

List<String> _baslik(DosyaTuru tur, {bool foto = false}) => [
      ...tur.sutunlar,
      if (foto) ...[Sutun.fotoL, Sutun.fotoA, Sutun.fotoB],
    ];

/// `pigmentler.csv` (13.5.2), koda göre.
Uint8List pigmentlerCsv(List<Pigment> pigmentler) {
  final sirali = [...pigmentler]..sort((a, b) => _kodSirasi(a.kod, b.kod));
  return csvYaz([
    _baslik(DosyaTuru.pigmentler),
    for (final p in sirali)
      [
        _m(p.kod),
        _m(p.ad),
        Metinler.renkAilesiAdi(p.renkAilesi),
        Metinler.pigmentTipiAdi(p.tip),
        _m(p.tedarikci),
        sayiYaz(p.kgFiyati, GirdiSinirlari.kgFiyatiOndalikEnCok),
        evetHayirYaz(p.stokta),
        p.isiDayanimiC?.toString() ?? '',
        _m(p.notlar),
        evetHayirYaz(p.arsivlendi),
      ],
  ]);
}

/// `baz_malzemeler.csv` (13.5.3), koda göre.
Uint8List bazMalzemelerCsv(List<BazMalzeme> bazlar) {
  final sirali = [...bazlar]..sort((a, b) => _kodSirasi(a.kod, b.kod));
  return csvYaz([
    _baslik(DosyaTuru.bazMalzemeler),
    for (final b in sirali)
      [
        _m(b.kod),
        _m(b.ad),
        Metinler.bazMalzemeTipiAdi(b.tip),
        _m(b.notlar),
        evetHayirYaz(b.arsivlendi),
      ],
  ]);
}

/// `receteler.csv` (13.5.4), koda göre; `foto_l/a/b` ana fotoğraftan,
/// 1 ondalık. `cihaz_*` yazılmaz (13.5.6).
Uint8List recetelerCsv(YedekVerisi veri) {
  final bazKodu = {for (final b in veri.bazlar) b.id: b.kod};
  final sirali = [...veri.receteler]..sort((a, b) => _kodSirasi(a.kod, b.kod));
  return csvYaz([
    _baslik(DosyaTuru.receteler, foto: true),
    for (final r in sirali)
      [
        _m(r.kod),
        _m(r.renkAdi),
        Metinler.renkAilesiAdi(r.renkAilesi),
        _m(bazKodu[r.bazMalzemeId] ?? ''),
        Metinler.receteDurumuAdi(r.durum),
        _m(r.musteri),
        tarihYaz(r.tarih),
        sayiYaz(
            r.numuneKalinligiMm, GirdiSinirlari.numuneKalinligiOndalikEnCok),
        _m(r.notlar),
        evetHayirYaz(r.arsivlendi),
        sayiYaz(r.partiMiktariKg, GirdiSinirlari.miktarOndalikEnCok),
        ..._foto(veri.anaFotoLablari[r.id]),
      ],
  ]);
}

List<String> _foto(Lab? lab) => lab == null
    ? const ['', '', '']
    : [
        lab.l.toStringAsFixed(1).replaceAll('.', ','),
        lab.a.toStringAsFixed(1).replaceAll('.', ','),
        lab.b.toStringAsFixed(1).replaceAll('.', ','),
      ];

/// `recete_pigmentleri.csv` (13.5.5): reçete koduna, sonra sıraya göre.
Uint8List recetePigmentleriCsv(YedekVerisi veri) {
  final receteKodu = {for (final r in veri.receteler) r.id: r.kod};
  final pigmentKodu = {for (final p in veri.pigmentler) p.id: p.kod};
  final sirali = [
    for (final k in veri.kalemler)
      if (receteKodu.containsKey(k.receteId) &&
          pigmentKodu.containsKey(k.pigmentId))
        k,
  ]..sort((a, b) {
      final r = _kodSirasi(receteKodu[a.receteId]!, receteKodu[b.receteId]!);
      return r != 0 ? r : a.sira.compareTo(b.sira);
    });
  return csvYaz([
    _baslik(DosyaTuru.recetePigmentleri),
    for (final k in sirali)
      [
        _m(receteKodu[k.receteId]),
        _m(pigmentKodu[k.pigmentId]),
        oranPhrYaz(k.oranPhr),
        ..._miktarHucreleri(k),
      ],
  ]);
}

/// `olcumler.csv` (17.7): reçete koduna, sonra ölçüm gününe göre. Dalga
/// boyları 0–1 oranıdır; farklı aralıklar aynı dosyada boş hücreyle durur.
/// Reflektans varsa L, a, b cihazın ekranındaki değerdir (yoksa boş).
Uint8List olcumlerCsv(YedekVerisi veri) {
  final receteKodu = {for (final r in veri.receteler) r.id: r.kod};
  final sirali = [
    for (final o in veri.olcumler)
      if (receteKodu.containsKey(o.receteId)) o,
  ]..sort((a, b) {
      final r = _kodSirasi(receteKodu[a.receteId]!, receteKodu[b.receteId]!);
      return r != 0 ? r : a.olusturmaZamani.compareTo(b.olusturmaZamani);
    });
  final nmler = {
    for (final o in sirali)
      if (o.reflektans case final r?)
        for (var i = 0; i < r.degerler.length; i++) r.baslangicNm + r.adimNm * i,
  }.toList()
    ..sort();
  return csvYaz([
    [..._baslik(DosyaTuru.olcumler), for (final nm in nmler) '$nm'],
    for (final o in sirali) _olcumSatiri(o, receteKodu[o.receteId]!, nmler),
  ]);
}

List<String> _olcumSatiri(CihazOlcum o, String receteKod, List<int> nmler) {
  final lab = o.girdi.lab;
  final r = o.reflektans;
  final reflektans = {
    if (r != null)
      for (final (i, d) in r.degerler.indexed) r.baslangicNm + r.adimNm * i: d,
  };
  return [
    _m(receteKod),
    for (final v in [lab?.l, lab?.a, lab?.b]) sayiYaz(v, 6),
    o.kosullar.isik.ad,
    '${o.kosullar.gozlemci}',
    o.kosullar.mod.name.toUpperCase(),
    '${o.kosullar.tekrar}',
    sayiYaz(o.aciklikMm, 6),
    _m(o.cihazAdi),
    sayiYaz(o.kalinlikMm, 6),
    sayiYaz(o.yogunluk, 6),
    if (o.zemin case final z?) Metinler.zeminAdi(z) else '',
    tarihYaz(o.tarih),
    evetHayirYaz(o.gecerli),
    if (r == null) '' else 'oran',
    for (final nm in nmler) sayiYaz(reflektans[nm], 10),
  ];
}

/// `oran_phr` hücresi (14.6, B3): üssüz, en çok 10 ondalık, gereksiz
/// sıfırsız; geri yüklemede kabul edilen hassasiyet budur. 10 ondalıkta 0'a
/// düşen çok küçük phr asla "0" yazılmaz (içe aktarmada hata olurdu): en
/// küçük yazılabilir değer "0,0000000001" yazılır.
String oranPhrYaz(double phr) {
  const ondalik = GirdiSinirlari.oranPhrOndalikEnCokAktarim;
  final metin = sayiYaz(phr, ondalik);
  if (metin != '0' || !(phr > 0)) return metin;
  return '0,${'0' * (ondalik - 1)}1';
}

/// `miktar` ve `birim` hücreleri (14.6): kayıtlıysa, en çok 3 ondalıkla.
/// Hesaplanmış miktar 3 ondalıkta 0'a yuvarlanıyorsa (ör. 0,0001 mg) ikisi
/// de boş yazılır; geri yüklemede miktar phr'den hesaplanır (kural 2).
List<String> _miktarHucreleri(YedekKalemi k) {
  final miktar = k.girisMiktari;
  final birim = k.girisBirimi;
  if (miktar == null || birim == null) return const ['', ''];
  final metin = sayiYaz(miktar, GirdiSinirlari.miktarOndalikEnCok);
  if (metin == '0') return const ['', ''];
  return [metin, birim.name];
}

/// Yedek dosyasının adı: `renk-recetesi-yedek-YYYY-AA-GG.zip` (yerel gün).
String yedekDosyaAdi(DateTime simdi) =>
    'renk-recetesi-yedek-${_isoGun(simdi)}.zip';

/// Rapor dosyasının adı: `ice-aktarma-raporu-YYYY-AA-GG.csv`.
String raporDosyaAdi(DateTime simdi) =>
    'ice-aktarma-raporu-${_isoGun(simdi)}.csv';

const String sablonDosyaAdi = 'renk-recetesi-sablon.zip';

String _isoGun(DateTime t) => '${t.year.toString().padLeft(4, '0')}-'
    '${t.month.toString().padLeft(2, '0')}-'
    '${t.day.toString().padLeft(2, '0')}';

/// Yedek ZIP'i (13.7): beş CSV + OKU-BENI.txt. [simdi] yerel zamandır.
Uint8List yedekZipUret(YedekVerisi veri, DateTime simdi) => zipYaz(
      [
        (DosyaTuru.pigmentler.dosyaAdi, pigmentlerCsv(veri.pigmentler)),
        (DosyaTuru.bazMalzemeler.dosyaAdi, bazMalzemelerCsv(veri.bazlar)),
        (DosyaTuru.receteler.dosyaAdi, recetelerCsv(veri)),
        (
          DosyaTuru.recetePigmentleri.dosyaAdi,
          recetePigmentleriCsv(veri),
        ),
        (DosyaTuru.olcumler.dosyaAdi, olcumlerCsv(veri)),
        ('OKU-BENI.txt', _txt(okuBeniMetni(yedekTarihi: simdi))),
      ],
      zaman: simdi,
    );

/// Şablon ZIP'i (13.2): yalnız başlık satırlı dört CSV + OKU-BENI.txt.
/// Örnek veri satırı yoktur.
Uint8List sablonZipUret() => zipYaz([
      (DosyaTuru.pigmentler.dosyaAdi, csvYaz([_baslik(DosyaTuru.pigmentler)])),
      (DosyaTuru.receteler.dosyaAdi, csvYaz([_baslik(DosyaTuru.receteler)])),
      (
        DosyaTuru.recetePigmentleri.dosyaAdi,
        csvYaz([_baslik(DosyaTuru.recetePigmentleri)]),
      ),
      (
        DosyaTuru.olcumler.dosyaAdi,
        csvYaz([
          [
            ..._baslik(DosyaTuru.olcumler),
            for (var nm = 400; nm <= 700; nm += 10) '$nm',
          ],
        ]),
      ),
      ('OKU-BENI.txt', _txt(okuBeniMetni())),
    ]);

/// Düz metin: UTF-8 BOM'lu, CRLF (Windows Not Defteri doğru açsın).
Uint8List _txt(String metin) => Uint8List.fromList([
      0xEF,
      0xBB,
      0xBF,
      ...utf8.encode(metin.replaceAll('\n', '\r\n')),
    ]);

/// Hata raporu (13.4): `dosya;satir;sutun;durum;neden`, hatalı ve atlanan
/// bütün satırlar; 13.5 biçimi.
Uint8List raporCsv(List<RaporSatiri> rapor) =>
    csvYaz(_raporSatirlari(rapor).toList());

/// [raporCsv]'nin parça parça hâli (UI-7): büyük raporda ekran donmaz.
Future<Uint8List> raporCsvParcali(List<RaporSatiri> rapor) async {
  final metin = StringBuffer();
  await parcalarlaCalistir(csvYazAdimlari(_raporSatirlari(rapor), metin));
  return csvBaytlari(metin);
}

Iterable<List<String>> _raporSatirlari(List<RaporSatiri> rapor) sync* {
  yield const ['dosya', 'satir', 'sutun', 'durum', 'neden'];
  for (final r in rapor) {
    yield [
      _m(r.dosya),
      '${r.satir}',
      _m(r.sutun),
      switch (r.durum) {
        RaporDurumu.hatali => Metinler.raporDurumHatali,
        RaporDurumu.atlandi => Metinler.raporDurumAtlandi,
      },
      _m(r.neden),
    ];
  }
}

/// OKU-BENI.txt: sütunlar, zorunlular, izinli değerler (13.2, 13.5).
/// [yedekTarihi] verilirse yedek notu eklenir (13.7).
String okuBeniMetni({DateTime? yedekTarihi}) {
  String liste<T extends Enum>(List<T> d, String Function(T) ad) =>
      d.map(ad).join(', ');
  final aileler = liste(RenkAilesi.values, Metinler.renkAilesiAdi);
  final b = StringBuffer()
    ..writeln('RENK REÇETESİ — CSV DOSYALARI')
    ..writeln()
    ..writeln('Biçim: ayırıcı noktalı virgül (;), ondalık virgül (1,25), '
        'binlik ayırıcı yok, UTF-8.')
    ..writeln("Türkçe Excel'de \"Farklı Kaydet > CSV UTF-8\" ile kaydedin.")
    ..writeln('Tarih GG.AA.YYYY (07.12.2026). Evet/hayır sütunlarına '
        '"evet" ya da "hayır" yazın.')
    ..writeln('İlk satır sütun adlarıdır; sütun sırası serbesttir. '
        'Boş satırlar atlanır.')
    ..writeln('Aynı kodlu kayıt uygulamada varsa değiştirilmez, atlanır.')
    ..writeln('Fotoğraflar dosyayla gelmez; reçete detayından eklenir.')
    ..writeln()
    ..writeln('pigmentler.csv')
    ..writeln('  kod (zorunlu): en çok ${GirdiSinirlari.kodEnCok} karakter; '
        'harf, rakam, - _ . (ör. P001)')
    ..writeln('  ad (zorunlu): en çok ${GirdiSinirlari.adEnCok} karakter')
    ..writeln('  renk_ailesi (zorunlu): $aileler')
    ..writeln('  tip (zorunlu): '
        '${liste(PigmentTipi.values, Metinler.pigmentTipiAdi)}')
    ..writeln('  tedarikci: en çok ${GirdiSinirlari.tedarikciEnCok} karakter')
    ..writeln('  kg_fiyati: TL/kg, 0 ile 1000000 arası, en çok '
        '${GirdiSinirlari.kgFiyatiOndalikEnCok} ondalık (ör. 125,50)')
    ..writeln('  stokta: evet / hayır (boşsa evet)')
    ..writeln('  isi_dayanimi_c: tam sayı, ${GirdiSinirlari.isiEnAz} ile '
        '${GirdiSinirlari.isiEnCok} arası')
    ..writeln('  notlar: en çok ${GirdiSinirlari.notlarEnCok} karakter')
    ..writeln('  arsivlendi: evet / hayır (boşsa hayır)')
    ..writeln()
    ..writeln('receteler.csv')
    ..writeln('  kod (zorunlu): ör. R001')
    ..writeln('  renk_adi (zorunlu): en çok '
        '${GirdiSinirlari.renkAdiEnCok} karakter')
    ..writeln('  renk_ailesi (zorunlu): pigmentlerle aynı liste')
    ..writeln('  baz_kod (zorunlu): uygulamadaki baz malzemenin kodu '
        '(ör. TPR, PVC-MIK); ad değil')
    ..writeln('  durum: '
        '${liste(ReceteDurumu.values, Metinler.receteDurumuAdi)} '
        '(boşsa Deneme)')
    ..writeln('  musteri: en çok ${GirdiSinirlari.musteriEnCok} karakter')
    ..writeln('  tarih: GG.AA.YYYY (boş bırakılabilir)')
    ..writeln('  numune_kalinligi_mm: 0 ile '
        '${GirdiSinirlari.numuneKalinligiEnCok.toInt()} arası, en çok '
        '${GirdiSinirlari.numuneKalinligiOndalikEnCok} ondalık')
    ..writeln('  notlar: en çok ${GirdiSinirlari.notlarEnCok} karakter')
    ..writeln('  arsivlendi: evet / hayır (boşsa hayır)')
    ..writeln('  parti_miktari_kg: baz malzeme miktarı (kg), 0 ile '
        '${GirdiSinirlari.partiMiktariEnCokKg.toInt()} arası, en çok '
        '${GirdiSinirlari.miktarOndalikEnCok} ondalık (ör. 350); '
        'boş bırakılabilir')
    ..writeln('  foto_l, foto_a, foto_b: yalnız yedekte, bilgi amaçlı; '
        'içe aktarmada okunmaz')
    ..writeln()
    ..writeln('recete_pigmentleri.csv')
    ..writeln('  recete_kod (zorunlu): aynı anda eklenen reçetenin kodu')
    ..writeln('  pigment_kod (zorunlu): uygulamadaki ya da pigmentler.csv '
        'dosyasındaki pigmentin kodu')
    ..writeln('  oran_phr: 0 ile '
        '${GirdiSinirlari.oranPhrEnCok.toInt()} arası (ör. 1,25); '
        'reçetede parti yoksa zorunlu, en çok '
        '${GirdiSinirlari.oranPhrOndalikEnCokAktarim} ondalık')
    ..writeln('  miktar: yalnız partili reçetede; 0\'dan büyük, en çok '
        '${GirdiSinirlari.miktarOndalikEnCok} ondalık (ör. 350)')
    ..writeln('  birim: miktar doluysa zorunlu; g, kg ya da mg')
    ..writeln('  Bir reçetenin satırları dosyadaki sırayla eklenir.')
    ..writeln('  Bir satırı hatalı olan reçete hiç eklenmez.')
    ..writeln()
    ..writeln('Pigmentleri gramla yazmak için receteler.csv\'de '
        'parti_miktari_kg (ör. 350) girin; recete_pigmentleri.csv\'de miktar '
        '(ör. 350) ve birim (g, kg ya da mg) yazın.')
    ..writeln('Parti yoksa oran_phr kullanılır. phr: 100 kg baz malzemeye '
        'katılan pigmentin kg\'ı. İkisi birden yazılırsa miktar geçerlidir.')
    ..writeln()
    ..writeln('olcumler.csv (spektrofotometre ölçümleri)')
    ..writeln('  recete_kod (zorunlu): uygulamadaki ya da receteler.csv '
        'dosyasındaki reçetenin kodu')
    ..writeln('  l, a, b: cihazın gösterdiği değerler (ör. 42,5). Dalga boyu '
        'sütunları doluysa boş bırakılabilir')
    ..writeln('  400, 410, … 700: dalga boyu değerleri; 400-700 arası eksiksiz, '
        'en çok 20 nm aralıkla')
    ..writeln('  reflektans_birimi: yuzde (45,5) ya da oran (0,455). Boşsa '
        'değerlerden anlaşılır; bütün numuneler çok koyuysa yazın')
    ..writeln('  Cihazınızın aralığı farklıysa sütun adlarını değiştirin ya '
        'da sütun ekleyin (ör. 360, 370, …). Kullanmıyorsanız silin.')
    ..writeln('  isik: ${Isik.values.map((i) => i.ad).join(', ')} · '
        'gozlemci: 2 ya da 10 · mod: SCI ya da SCE · tekrar: ölçüm sayısı')
    ..writeln('    (boşsa Ayarlar > Ölçüm koşulları kullanılır)')
    ..writeln('  aciklik_mm, cihaz_adi, kalinlik_mm, yogunluk (g/cm³), '
        'tarih: isteğe bağlı')
    ..writeln('  zemin: ${liste(OlcumZemini.values, Metinler.zeminAdi)}')
    ..writeln('  gecerli: evet yazılırsa reçetenin rengi bu ölçüm olur; '
        'reçetenin ilk ölçümü kendiliğinden geçerlidir')
    ..writeln('  Aynı ölçüm ikinci kez eklenmez.');
  if (yedekTarihi != null) {
    b
      ..writeln()
      ..writeln('baz_malzemeler.csv (yalnız yedekte)')
      ..writeln('  kod, ad, tip ('
          '${liste(BazMalzemeTipi.values, Metinler.bazMalzemeTipiAdi)}), '
          'notlar, arsivlendi')
      ..writeln()
      ..writeln(
          'Bu dosya ${tarihYaz(DateTime.utc(yedekTarihi.year, yedekTarihi.month, yedekTarihi.day))} '
          'tarihinde Renk Reçetesi uygulamasından alındı. '
          'Fotoğraflar dahil değildir.');
  }
  return b.toString();
}
