import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/core/veri/girdi_sinirlari.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';

/// Yüzey parlaması dahil (SCI) ya da hariç (SCE).
enum OlcumModu { sci, sce }

/// Numunenin arkasındaki zemin.
enum OlcumZemini { beyaz, gri, siyah, diger }

/// Ölçüm koşulları. Farklı koşulda ölçülen değerler karşılaştırılmaz.
final class OlcumKosullari {
  const OlcumKosullari({
    this.isik = Isik.d65,
    this.gozlemci = 10,
    this.mod = OlcumModu.sci,
    this.tekrar = 3,
  });

  /// Ayarlardan ([json]) okunur; tanınmayan değer varsayılana döner.
  factory OlcumKosullari.jsondan(Map<String, Object?> j) => OlcumKosullari(
        isik: Isik.addan('${j['isik']}') ?? Isik.d65,
        gozlemci: j['gozlemci'] == 2 ? 2 : 10,
        mod: OlcumModu.values.asNameMap()['${j['mod']}'] ?? OlcumModu.sci,
        tekrar: switch (j['tekrar_sayisi']) {
          final num n when n >= 1 && n <= OlcumSinirlari.tekrarEnCok =>
            n.toInt(),
          _ => 3,
        },
      );

  final Isik isik;

  /// Gözlemci açısı: 2 ya da 10 derece.
  final int gozlemci;
  final OlcumModu mod;

  /// Ortalaması alınan ölçüm sayısı.
  final int tekrar;

  Map<String, Object?> get json => {
        'isik': isik.ad,
        'gozlemci': gozlemci,
        'mod': mod.name,
        'tekrar_sayisi': tekrar,
      };

  /// Tekrar sayısı değeri değiştirmez, karşılaştırmaya engel değildir.
  bool karsilastirilabilir(OlcumKosullari o) =>
      isik == o.isik && gozlemci == o.gozlemci && mod == o.mod;

  OlcumKosullari copyWith({
    Isik? isik,
    int? gozlemci,
    OlcumModu? mod,
    int? tekrar,
  }) =>
      OlcumKosullari(
        isik: isik ?? this.isik,
        gozlemci: gozlemci ?? this.gozlemci,
        mod: mod ?? this.mod,
        tekrar: tekrar ?? this.tekrar,
      );

  @override
  bool operator ==(Object other) =>
      other is OlcumKosullari &&
      karsilastirilabilir(other) &&
      other.tekrar == tekrar;

  @override
  int get hashCode => Object.hash(isik, gozlemci, mod, tekrar);
}

/// Yeni ölçümlerin varsayılanları: koşullar ve ölçümden ölçüme değişmeyen
/// bilgiler (Ayarlar'dan bir kez yazılır).
final class OlcumVarsayilani {
  const OlcumVarsayilani({
    this.kosullar = const OlcumKosullari(),
    this.cihazAdi,
    this.aciklikMm,
    this.zemin,
  });

  factory OlcumVarsayilani.jsondan(Map<String, Object?> j) {
    final hamAciklik = j['aciklik_mm'];
    final aciklik = hamAciklik is num ? hamAciklik.toDouble() : null;
    final ad = j['cihaz_adi'];
    return OlcumVarsayilani(
      kosullar: OlcumKosullari.jsondan(j),
      cihazAdi: ad is String ? ad : null,
      aciklikMm: aciklikDenetle(aciklik) == null ? aciklik : null,
      zemin: OlcumZemini.values.asNameMap()['${j['zemin']}'],
    );
  }

  final OlcumKosullari kosullar;
  final String? cihazAdi;
  final double? aciklikMm;
  final OlcumZemini? zemin;

  Map<String, Object?> get json => {
        ...kosullar.json,
        'cihaz_adi': cihazAdi,
        'aciklik_mm': aciklikMm,
        'zemin': zemin?.name,
      };
}

abstract final class OlcumSinirlari {
  static const int tekrarEnCok = 100;
  static const double aciklikEnCok = 100;
  static const double yogunlukEnAz = 0.05;
  static const double yogunlukEnCok = 5;

  /// Cihazın verdiği L*a*b* ile dalga boyundan hesaplanan bundan çok
  /// farklıysa uyarılır.
  static const double hesapFarkiEnCok = 0.5;
}

/// Bu bazlarda köpürme yüzünden yoğunluk rengi belirgin değiştirir.
extension YogunlukOnemi on BazMalzemeTipi {
  bool get yogunlukOnemli => switch (this) {
        BazMalzemeTipi.tr_light ||
        BazMalzemeTipi.pvc_mikrolayt ||
        BazMalzemeTipi.pvc_airblow =>
          true,
        _ => false,
      };
}

/// Formdan ya da CSV'den gelen ölçüm. [lab] ve [reflektans]'tan en az biri
/// dolu olmalı.
final class OlcumGirdisi {
  const OlcumGirdisi({
    this.id,
    this.lab,
    this.reflektans,
    this.kosullar = const OlcumKosullari(),
    this.aciklikMm,
    this.cihazAdi,
    this.kalinlikMm,
    this.yogunluk,
    this.zemin,
    this.tarih,
    this.beklenen,
  });

  /// Düzenlenen ölçümün kimliği; yenide `null`.
  final String? id;

  /// Cihazın ekranındaki değer.
  final Lab? lab;
  final Reflektans? reflektans;
  final OlcumKosullari kosullar;
  final double? aciklikMm;
  final String? cihazAdi;
  final double? kalinlikMm;

  /// g/cm³.
  final double? yogunluk;
  final OlcumZemini? zemin;
  final DateTime? tarih;

  /// Düzenlenen ölçümün formda görülen güncelleme zamanı; bu arada başkası
  /// değiştirdiyse kayıt reddedilir (B-211).
  final DateTime? beklenen;

  /// Kullanılacak değer: reflektans varsa ondan hesaplanan.
  Lab? get kullanilanLab =>
      reflektans
          ?.lab(isik: kosullar.isik, gozlemci: kosullar.gozlemci)
          .sinirli ??
      lab;

  /// Cihazın değeri ile hesaplanan arasındaki ΔE2000 (ikisi de varsa).
  double? get hesapFarki {
    final l = lab, r = kullanilanLab;
    return l == null || reflektans == null || r == null
        ? null
        : deltaE2000(l, r);
  }

  /// Doğrular ve metni temizler; geçersizse [GecersizVeriHatasi].
  OlcumGirdisi normallestir() {
    final ad = bosIseNull(cihazAdi);
    final hata = denetle() ??
        uzunlukDenetle(ad, Metinler.cihazAdi, GirdiSinirlari.adEnCok);
    if (hata != null) throw GecersizVeriHatasi(hata);
    return OlcumGirdisi(
      id: id,
      lab: lab,
      reflektans: reflektans,
      kosullar: kosullar,
      aciklikMm: aciklikMm,
      cihazAdi: ad,
      kalinlikMm: kalinlikMm,
      yogunluk: yogunluk,
      zemin: zemin,
      tarih: tarih,
      beklenen: beklenen,
    );
  }

  String? denetle() {
    final l = lab;
    if (l == null && reflektans == null) return Metinler.olcumDegeriYok;
    if (l != null && !l.aralikta) return Metinler.labSinirDisi;
    if (reflektans?.gecerli == false) return Metinler.reflektansGecersiz;
    if (kosullar.tekrar < 1 || kosullar.tekrar > OlcumSinirlari.tekrarEnCok) {
      return Metinler.tekrarGecersiz;
    }
    return numuneKalinligiDenetle(kalinlikMm) ??
        aciklikDenetle(aciklikMm) ??
        yogunlukDenetle(yogunluk) ??
        receteTarihiDenetle(tarih);
  }
}

String? aciklikDenetle(double? mm) =>
    mm == null || (mm > 0 && mm <= OlcumSinirlari.aciklikEnCok)
        ? null
        : Metinler.aciklikGecersiz;

String? yogunlukDenetle(double? d) => d == null ||
        (d >= OlcumSinirlari.yogunlukEnAz && d <= OlcumSinirlari.yogunlukEnCok)
    ? null
    : Metinler.yogunlukGecersiz;

/// Kayıtlı cihaz ölçümü. Fotoğraftan çıkan renk hiçbir zaman buraya
/// yazılmaz ve bununla karıştırılmaz.
final class CihazOlcum {
  const CihazOlcum({
    required this.id,
    required this.receteId,
    required this.lab,
    this.cihazinLab,
    this.reflektans,
    this.kosullar = const OlcumKosullari(),
    this.aciklikMm,
    this.cihazAdi,
    this.kalinlikMm,
    this.yogunluk,
    this.zemin,
    this.tarih,
    this.gecerli = false,
    this.modeleDahil = true,
    required this.olusturmaZamani,
    required this.guncellemeZamani,
  });

  final String id;
  final String receteId;

  /// Kullanılan değer ([kosullar]'da).
  final Lab lab;

  /// Reflektansla birlikte girilen, cihazın ekranındaki değer.
  final Lab? cihazinLab;
  final Reflektans? reflektans;
  final OlcumKosullari kosullar;
  final double? aciklikMm;
  final String? cihazAdi;
  final double? kalinlikMm;
  final double? yogunluk;
  final OlcumZemini? zemin;
  final DateTime? tarih;

  /// Reçetenin rengi sayılan ölçüm (reçete başına bir).
  final bool gecerli;

  /// `false` ise formülasyon modeli bu ölçümden öğrenmez.
  final bool modeleDahil;
  final DateTime olusturmaZamani;
  final DateTime guncellemeZamani;

  CihazOlcum kopyala({bool? gecerli, bool? modeleDahil}) => CihazOlcum(
        id: id,
        receteId: receteId,
        lab: lab,
        cihazinLab: cihazinLab,
        reflektans: reflektans,
        kosullar: kosullar,
        aciklikMm: aciklikMm,
        cihazAdi: cihazAdi,
        kalinlikMm: kalinlikMm,
        yogunluk: yogunluk,
        zemin: zemin,
        tarih: tarih,
        gecerli: gecerli ?? this.gecerli,
        modeleDahil: modeleDahil ?? this.modeleDahil,
        olusturmaZamani: olusturmaZamani,
        guncellemeZamani: guncellemeZamani,
      );

  double? get hesapFarki =>
      cihazinLab == null ? null : deltaE2000(cihazinLab!, lab);

  /// Bu ölçümün [hedef] koşullarındaki rengi; karşılaştırılamıyorsa `null`.
  /// Dalga boyu verisi varsa ışık ve gözlemci çevrilebilir, SCI/SCE
  /// çevrilemez.
  Lab? labKosulda(OlcumKosullari hedef) {
    if (kosullar.karsilastirilabilir(hedef)) return lab;
    if (kosullar.mod != hedef.mod) return null;
    return reflektans?.lab(isik: hedef.isik, gozlemci: hedef.gozlemci);
  }

  OlcumGirdisi get girdi => OlcumGirdisi(
        id: id,
        lab: reflektans == null ? lab : cihazinLab,
        reflektans: reflektans,
        kosullar: kosullar,
        aciklikMm: aciklikMm,
        cihazAdi: cihazAdi,
        kalinlikMm: kalinlikMm,
        yogunluk: yogunluk,
        zemin: zemin,
        tarih: tarih,
        beklenen: guncellemeZamani,
      );
}
