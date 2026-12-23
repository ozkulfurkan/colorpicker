import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/features/receteler/veri/miktar_hesaplari.dart';
import 'package:renk_recetesi/features/receteler/veri/recete_hesaplari.dart';

enum GecmisIslemi { ekleme, degisiklik, silme }

/// Geçmişteki tek satır değişikliği (`gecmis` tablosu, docs/BULUT.md 11).
final class GecmisKaydi {
  const GecmisKaydi({
    required this.id,
    required this.zaman,
    required this.islemNo,
    required this.kim,
    required this.tablo,
    required this.islem,
    this.eski = const {},
    this.yeni = const {},
  });

  final int id;
  final DateTime zaman;

  /// Aynı kaydetmede değişen satırlarda aynıdır.
  final int islemNo;

  /// Değiştirenin e-postası; panelden/SQL ile yapıldıysa `null`.
  final String? kim;
  final String tablo;
  final GecmisIslemi islem;
  final Map<String, Object?> eski;
  final Map<String, Object?> yeni;
}

/// Ekrandaki tek olay: bir kaydetmenin bütün değişiklikleri.
final class GecmisOlayi {
  const GecmisOlayi({
    required this.zaman,
    required this.kim,
    required this.satirlar,
  });

  final DateTime zaman;
  final String? kim;

  /// Sade Türkçe değişiklik cümleleri.
  final List<String> satirlar;
}

/// Kayıtları (yeni → eski) kaydetme başına bir olayda toplar. Ekranda
/// anlatılacak değişikliği olmayan kaydetme atlanır.
List<GecmisOlayi> gecmisOlaylari(List<GecmisKaydi> kayitlar) {
  // İşlem numarası geri yüklenen projede baştan başlar; zamanla birlikte tektir.
  final gruplar = <(int, DateTime), List<GecmisKaydi>>{};
  for (final k in kayitlar) {
    (gruplar[(k.islemNo, k.zaman)] ??= []).add(k);
  }
  return [
    for (final grup in gruplar.values)
      if (_grupSatirlari(grup) case final satirlar when satirlar.isNotEmpty)
        GecmisOlayi(
          zaman: grup.first.zaman,
          kim: grup.first.kim,
          satirlar: satirlar,
        ),
  ];
}

List<String> _grupSatirlari(List<GecmisKaydi> grup) {
  final sirali = [...grup]..sort((a, b) => a.id.compareTo(b.id));
  // Reçete satırları önce, kalemler sonra.
  return [
    for (final k in sirali)
      if (k.tablo == 'recete') ..._receteSatirlari(k),
    for (final k in sirali)
      if (k.tablo == 'recete_kalem') ..._kalemSatirlari(k),
    ..._olcumSatirlari([
      for (final k in sirali)
        if (k.tablo == 'cihaz_olcum') k,
    ]),
  ];
}

List<String> _receteSatirlari(GecmisKaydi k) {
  if (k.islem == GecmisIslemi.ekleme) return const [Metinler.gecmisEklendi];
  final sonuc = <String>[];
  for (final MapEntry(key: alan, value: ad) in _alanlar.entries) {
    if (!k.yeni.containsKey(alan)) continue;
    sonuc.add(Metinler.gecmisDegisti(
      ad,
      _deger(alan, k.eski[alan]),
      _deger(alan, k.yeni[alan]),
    ));
  }
  // Notlar uzun olabilir; eski ve yeni hâli yazılmaz.
  if (k.yeni.containsKey('notlar')) sonuc.add(Metinler.gecmisNotlar);
  if (k.yeni.containsKey('ana_fotograf_id')) {
    sonuc.add(Metinler.gecmisAnaFotograf);
  }
  if (k.yeni['arsivlendi'] case final bool arsivlendi) {
    sonuc.add(
      arsivlendi ? Metinler.gecmisArsivlendi : Metinler.gecmisArsivdenCikti,
    );
  }
  return sonuc;
}

/// Cihaz ölçümü değişiklikleri. İlk ölçüm eklenince geçerli de olur; o
/// zaman yalnız "eklendi" yazılır.
List<String> _olcumSatirlari(List<GecmisKaydi> kayitlar) {
  final eklendi = kayitlar.any((k) => k.islem == GecmisIslemi.ekleme);
  final sonuc = <String>{};
  for (final k in kayitlar) {
    if (k.islem == GecmisIslemi.ekleme) {
      final lab = [
        for (final alan in const ['l', 'a', 'b'])
          ondalikYaz(((k.yeni[alan] as num?) ?? 0).toDouble(), 1)
              .replaceFirst('-', '−'),
      ];
      sonuc.add(Metinler.gecmisOlcumEklendi(
        Metinler.fotoLabDeger(lab[0], lab[1], lab[2]),
      ));
      continue;
    }
    if (k.yeni['arsivlendi'] == true) {
      sonuc.add(Metinler.gecmisOlcumArsivlendi);
    } else if (k.yeni.keys.any((a) => a != 'gecerli')) {
      sonuc.add(Metinler.gecmisOlcumDegisti);
    }
    if (k.yeni['gecerli'] == true && !eklendi) {
      sonuc.add(Metinler.gecmisGecerliOlcum);
    }
  }
  return sonuc.toList();
}

/// Ekranda gösterilen reçete alanları (sütun → ad), form sırasıyla.
const Map<String, String> _alanlar = {
  'kod': Metinler.kod,
  'renk_adi': Metinler.renkAdi,
  'renk_ailesi': Metinler.renkAilesi,
  'baz_kod': Metinler.bazMalzeme,
  'parti_miktari_kg': Metinler.partiMiktari,
  'durum': Metinler.durum,
  'musteri': Metinler.musteri,
  'tarih': Metinler.tarih,
  'numune_kalinligi_mm': Metinler.numuneKalinligi,
};

String _deger(String alan, Object? deger) {
  if (deger == null) return Metinler.gecmisBos;
  final metin = '$deger';
  return switch (alan) {
    'renk_ailesi' => switch (RenkAilesi.values.asNameMap()[metin]) {
        final aile? => Metinler.renkAilesiAdi(aile),
        null => metin,
      },
    'durum' => switch (ReceteDurumu.values.asNameMap()[metin]) {
        final durum? => Metinler.receteDurumuAdi(durum),
        null => metin,
      },
    'parti_miktari_kg' => '${kgYaz((deger as num).toDouble())} ${Metinler.kg}',
    'numune_kalinligi_mm' =>
      '${ondalikYaz((deger as num).toDouble(), 2)} ${Metinler.mm}',
    'tarih' => metin.split('-').reversed.join('.'),
    _ => metin,
  };
}

List<String> _kalemSatirlari(GecmisKaydi k) {
  final kod = '${k.yeni['pigment_kod'] ?? k.eski['pigment_kod'] ?? ''}';
  switch (k.islem) {
    case GecmisIslemi.ekleme:
      return [Metinler.gecmisKalemEklendi(kod, _miktar(k.yeni))];
    case GecmisIslemi.silme:
      return [Metinler.gecmisKalemCikarildi(kod, _miktar(k.eski))];
    case GecmisIslemi.degisiklik:
      final eski = _miktar(k.eski);
      final yeni = _miktar(k.yeni);
      return [if (eski != yeni) Metinler.gecmisDegisti(kod, eski, yeni)];
  }
}

/// Kalemin miktarı: girildiği birimle, yoksa phr.
String _miktar(Map<String, Object?> kalem) {
  final miktar = (kalem['giris_miktari'] as num?)?.toDouble();
  final birim = MiktarBirimi.values.asNameMap()['${kalem['giris_birimi']}'];
  if (miktar != null && birim != null) return miktarYaz(miktar, birim);
  final phr = (kalem['oran_phr'] as num?)?.toDouble();
  return phr == null ? '' : '${phrYaz(phr)} ${Metinler.phr}';
}
