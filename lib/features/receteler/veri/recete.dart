import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/veri/girdi_sinirlari.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/core/veri/zaman.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme.dart';
import 'package:renk_recetesi/features/formulasyon/veri/hedef.dart';
import 'package:renk_recetesi/features/olcumler/veri/olcum.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';
import 'package:renk_recetesi/features/receteler/veri/miktar_hesaplari.dart';
import 'package:renk_recetesi/features/receteler/veri/recete_hesaplari.dart';

/// Arşivdeki bir reçetenin başlık bilgileri (depo katmanının modeli).
///
/// `foto_*` alanı yoktur (B2); fotoğraf değeri K3'te [anaFotografId] ile
/// seçilen fotoğraftan okunur. Cihaz ölçümleri ayrı tablodadır
/// ([ReceteDetayi.gecerliOlcum]); eski `cihaz_*` sütunları kullanılmaz.
class Recete {
  Recete({
    required this.id,
    required this.kod,
    required this.renkAdi,
    required this.renkAilesi,
    required this.bazMalzemeId,
    required this.numuneKalinligiMm,
    required this.durum,
    required this.musteri,
    required this.tarih,
    required this.notlar,
    required this.arsivlendi,
    required this.anaFotografId,
    required this.olusturmaZamani,
    required this.guncellemeZamani,
    this.partiMiktariKg,
    this.denemeNo,
  });

  final String id;
  final String kod;
  final String renkAdi;
  final RenkAilesi renkAilesi;
  final String bazMalzemeId;

  /// mm.
  final double? numuneKalinligiMm;
  final ReceteDurumu durum;
  final String? musteri;

  /// Reçete günü, UTC gece yarısı.
  final DateTime? tarih;
  final String? notlar;
  final bool arsivlendi;

  /// K3'te fotoğraf tablosuna bağlanır.
  final String? anaFotografId;

  /// UTC.
  final DateTime olusturmaZamani;

  /// UTC; her değişiklikte yenilenir.
  final DateTime guncellemeZamani;

  /// Parti miktarı (baz malzeme, kg; K6). Doluysa kalemler miktarla
  /// girilmiştir ([ReceteKalemi.girisMiktari]).
  final double? partiMiktariKg;

  /// Hedefinin kaçıncı denemesi ([ReceteDetayi.hedef]); deneme değilse
  /// `null`.
  final int? denemeNo;
}

/// Reçetedeki bir pigment ve oranı. [pigment] arşivli olabilir (eski
/// reçetelerde görünür, B5).
class ReceteKalemi {
  ReceteKalemi({
    required this.id,
    required this.pigment,
    required this.oranPhr,
    required this.sira,
    this.girisMiktari,
    this.girisBirimi,
  });

  final String id;
  final Pigment pigment;

  /// 100 birim baz malzemeye eklenen pigment miktarı (kanonik değer).
  final double oranPhr;

  /// Reçetedeki sıra (0'dan başlar).
  final int sira;

  /// Kullanıcının yazdığı miktar ve birimi (partili reçetede; K6).
  final double? girisMiktari;
  final MiktarBirimi? girisBirimi;
}

/// Reçete, baz malzemesi ve sıralı kalemleri; hesaplanan alanlarla.
class ReceteDetayi {
  ReceteDetayi({
    required this.recete,
    required this.bazMalzeme,
    required this.kalemler,
    this.gecerliOlcum,
    this.hedef,
  });

  final Recete recete;
  final BazMalzeme bazMalzeme;

  /// `sira`'ya göre sıralı.
  final List<ReceteKalemi> kalemler;

  /// Reçetenin rengi sayılan cihaz ölçümü (yoksa `null`).
  final CihazOlcum? gecerliOlcum;

  /// Bu reçete bir rengi tutturma denemesiyse istenen renk.
  final RenkHedefi? hedef;

  double get toplamPhr => toplamPhrHesapla(kalemler);

  int get pigmentSayisi => pigmentSayisiHesapla(kalemler);

  /// Tüm kalem pigmentleri stokta ve arşivsiz; boş reçete yapılamaz.
  bool get yapilabilir => yapilabilirMi(kalemler);
}

/// Formdan gelen bir kalem: pigment ve oranı. Sıra, listedeki yeridir.
///
/// Partili reçetede [girisMiktari] + [girisBirimi] doludur ve [oranPhr]
/// ondan yuvarlanmadan hesaplanmış olmalıdır ([ReceteKalemGirdisi.miktarla]).
class ReceteKalemGirdisi {
  ReceteKalemGirdisi({
    required this.pigmentId,
    required this.oranPhr,
    this.girisMiktari,
    this.girisBirimi,
  });

  /// Miktarla girilen kalem: phr miktardan kesin hesaplanır.
  factory ReceteKalemGirdisi.miktarla({
    required String pigmentId,
    required double miktar,
    required MiktarBirimi birim,
    required double partiKg,
  }) =>
      ReceteKalemGirdisi(
        pigmentId: pigmentId,
        oranPhr: phrHesapla(miktar, birim, partiKg),
        girisMiktari: miktar,
        girisBirimi: birim,
      );

  final String pigmentId;
  final double oranPhr;
  final double? girisMiktari;
  final MiktarBirimi? girisBirimi;
}

/// Reçete ekleme/düzenleme formundan gelen değerler; kalemler dahil.
/// Depo kalemleri tek işlemde yazar; düzenlemede eski kalemlerin yerini
/// bu liste alır.
class ReceteGirdisi {
  ReceteGirdisi({
    required this.kod,
    required this.renkAdi,
    required this.renkAilesi,
    required this.bazMalzemeId,
    this.numuneKalinligiMm,
    this.durum = ReceteDurumu.deneme,
    this.musteri,
    this.tarih,
    this.notlar,
    this.kalemler = const [],
    this.partiMiktariKg,
    this.olcum,
    this.hedef,
  });

  final String kod;
  final String renkAdi;
  final RenkAilesi renkAilesi;
  final String bazMalzemeId;
  final double? numuneKalinligiMm;
  final ReceteDurumu durum;
  final String? musteri;
  final DateTime? tarih;
  final String? notlar;
  final List<ReceteKalemGirdisi> kalemler;

  /// Parti miktarı (kg; K6). Doluysa her kalem miktarla girilmiştir.
  final double? partiMiktariKg;

  /// Reçeteyle birlikte yazılacak ve geçerli olacak ölçüm; `null` ise
  /// ölçümlere dokunulmaz.
  final OlcumGirdisi? olcum;

  /// Yeni reçete bu hedefin sıradaki denemesi olur (kimlik istemcide
  /// üretilir; hedef yoksa birlikte eklenir). Güncellemede yok sayılır.
  final RenkHedefi? hedef;

  /// Doğrular ve normalleştirir: kod (B4, B-201), metinler görünmez
  /// karakterlerden temizlenip (G-301) trim, boş isteğe bağlı metinler
  /// `null`, tarih gün başına (UTC) ve yılı 2000 … bu yıl + 5 (G-303),
  /// oranlar sonlu ve 0 < phr ≤ 1000. Geçersizse [GecersizVeriHatasi].
  ///
  /// Pigmentlere bağlı kurallar (tekrar, arşiv) [kalemleriDenetle]'dedir.
  ReceteGirdisi normallestir() {
    final yeniKod = kodNormallestir(kod);
    final yeniRenkAdi = metinTemizle(renkAdi).trim();
    final yeniMusteri = bosIseNull(musteri);
    final yeniNotlar = bosIseNull(notlar, satirSonuKalsin: true);
    final hata = kodDenetle(yeniKod) ??
        (yeniRenkAdi.isEmpty ? Metinler.renkAdiBos : null) ??
        uzunlukDenetle(
          yeniRenkAdi,
          Metinler.renkAdi,
          GirdiSinirlari.renkAdiEnCok,
        ) ??
        numuneKalinligiDenetle(numuneKalinligiMm) ??
        uzunlukDenetle(
          yeniMusteri,
          Metinler.musteri,
          GirdiSinirlari.musteriEnCok,
        ) ??
        uzunlukDenetle(
            yeniNotlar, Metinler.notlar, GirdiSinirlari.notlarEnCok) ??
        receteTarihiDenetle(tarih) ??
        _ilkHata(kalemler.map((k) => oranPhrDenetle(k.oranPhr))) ??
        partiHatasi(partiMiktariKg);
    if (hata != null) throw GecersizVeriHatasi(hata);
    miktarTutarliliginiDenetle(partiMiktariKg, kalemler);
    final gun = tarih;
    return ReceteGirdisi(
      kod: yeniKod,
      renkAdi: yeniRenkAdi,
      renkAilesi: renkAilesi,
      bazMalzemeId: bazMalzemeId,
      numuneKalinligiMm: numuneKalinligiMm,
      durum: durum,
      musteri: yeniMusteri,
      tarih: gun == null ? null : gunBasi(gun),
      notlar: yeniNotlar,
      kalemler: List.unmodifiable(kalemler),
      partiMiktariKg: partiMiktariKg,
      olcum: olcum?.normallestir(),
      hedef: hedef,
    );
  }
}

String? partiHatasi(double? kg) {
  if (kg == null) return null;
  return switch (partiDenetle(kg)) {
    null => null,
    MiktarHatasi.sifirdanBuyukOlmali => Metinler.miktarSifirdanBuyuk,
    MiktarHatasi.cokBuyuk => Metinler.partiCokBuyuk,
    MiktarHatasi.ondalik => Metinler.oranOndalik,
    _ => Metinler.partiGecersiz,
  };
}

/// Miktar tutarlılığı (TASARIM 14.1, depo kuralı; her depo uygulaması aynı
/// kuralı kullanır): parti doluysa her kalemde miktar + birim dolu, miktar
/// sonlu ve > 0, phr miktardan hesaplananla göreli ≤ 1e-9 farklı; parti
/// boşsa hiçbir kalemde miktar/birim yok. Uymazsa [MiktarTutarsizHatasi].
void miktarTutarliliginiDenetle(
  double? partiKg,
  Iterable<ReceteKalemGirdisi> kalemler,
) {
  for (final k in kalemler) {
    final miktar = k.girisMiktari;
    final birim = k.girisBirimi;
    if (partiKg == null) {
      if (miktar != null || birim != null) throw MiktarTutarsizHatasi();
      continue;
    }
    if (miktar == null || birim == null) throw MiktarTutarsizHatasi();
    if (!miktar.isFinite || miktar <= 0) throw MiktarTutarsizHatasi();
    if (!phrTutarliMi(k.oranPhr, phrHesapla(miktar, birim, partiKg))) {
      throw MiktarTutarsizHatasi();
    }
  }
}

/// Kalemlerin pigmentlere bağlı kuralları (B5, B6; her depo uygulaması
/// aynı kuralı kullanır):
/// - aynı pigment iki kez → [KalemTekrarHatasi],
/// - bilinmeyen pigment → [GecersizVeriHatasi],
/// - arşivli pigment yalnız reçetede zaten varsa ([eskiPigmentIdleri])
///   kalabilir; yeni kalem olarak eklenemez → [GecersizVeriHatasi].
void kalemleriDenetle(
  List<ReceteKalemGirdisi> kalemler,
  Map<String, Pigment> pigmentler, {
  Set<String> eskiPigmentIdleri = const {},
}) {
  final gorulen = <String>{};
  for (final kalem in kalemler) {
    final pigment = pigmentler[kalem.pigmentId];
    if (!gorulen.add(kalem.pigmentId)) {
      throw KalemTekrarHatasi(pigment?.kod ?? '');
    }
    if (pigment == null) {
      throw GecersizVeriHatasi(Metinler.pigmentBulunamadi);
    }
    if (pigment.arsivlendi && !eskiPigmentIdleri.contains(pigment.id)) {
      throw ArsivliPigmentHatasi(pigment.kod);
    }
  }
}

/// Baz malzeme kuralı: bilinmeyen baz seçilemez; arşivli baz yalnız
/// reçetede zaten seçiliyse ([eskiBazId]) kalabilir.
void bazMalzemeyiDenetle(BazMalzeme? baz, {String? eskiBazId}) {
  if (baz == null) throw GecersizVeriHatasi(Metinler.bazMalzemeBulunamadi);
  if (baz.arsivlendi && baz.id != eskiBazId) {
    throw GecersizVeriHatasi(Metinler.arsivliBazMalzemeSecilemez(baz.kod));
  }
}

String? _ilkHata(Iterable<String?> hatalar) {
  for (final hata in hatalar) {
    if (hata != null) return hata;
  }
  return null;
}
