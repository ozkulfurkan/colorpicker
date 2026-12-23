// Taşıma testleri için örnek eski yerel veritabanı (Drift, bellek içi).

import 'package:image/image.dart' as img;

import 'package:renk_recetesi/core/foto/fotograf_hazirlama.dart';
import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/veri/veritabani.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/drift_baz_malzeme_deposu.dart';
import 'package:renk_recetesi/features/fotograflar/veri/drift_fotograf_deposu.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf.dart';
import 'package:renk_recetesi/features/pigmentler/veri/drift_pigment_deposu.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';
import 'package:renk_recetesi/features/receteler/veri/drift_recete_deposu.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';

/// Örnek yerel verinin kimlikleri.
final class YerelOrnek {
  late String tprId;
  late String ozelBazId;
  late String pigment1;
  late String pigment2;
  late String recete1;
  late String recete2;
  late String recete3;
  late String foto1;
  late String foto2;
  late String foto3;
}

FotografGirdisi _foto(String receteId, {bool ana = false}) => FotografGirdisi(
      receteId: receteId,
      dosya: HazirFotograf(
        bayt: img.encodeJpg(img.Image(width: 16, height: 12)),
        genislik: 16,
        yukseklik: 12,
        cekimTarihi: DateTime.utc(2025, 1, 5, 10),
        cekimTarihiExiften: true,
      ),
      bolge: const NumuneBolgesi(x: 0.4, y: 0.4, gen: 0.2, yuk: 0.25),
      duzeltme: const Duzeltmesiz(),
      hamOrtalama: const Srgb(0.2, 0.3, 0.6),
      fotoLab: const Lab(42.1, 3.2, -28),
      anaYap: ana,
    );

/// Tohum TPR + 1 arşivli özel baz, 2 pigment (biri arşivli), 3 reçete
/// (biri arşivli, biri partili; arşivli baz/pigmenti kullanan var), 3
/// fotoğraf (r1: ana + arşivli, r2: bir). Kodların sonuna [ek] eklenir.
Future<YerelOrnek> yerelOrnekKur(Veritabani db, {String ek = ''}) async {
  final o = YerelOrnek();
  DateTime saat() => DateTime.utc(2025, 3, 4, 5, 6, 7, 890);
  final bazlar = DriftBazMalzemeDeposu(db, saat: saat);
  final pigmentler = DriftPigmentDeposu(db, saat: saat);
  final receteler = DriftReceteDeposu(db, saat: saat);
  final fotograflar = DriftFotografDeposu(db, saat: saat);

  o.tprId = (await bazlar.izle().first)
      .firstWhere((b) => b.kod == 'TPR')
      .id;
  o.ozelBazId = (await bazlar.ekle(BazMalzemeGirdisi(
          kod: 'OZEL$ek', ad: 'Özel baz', tip: BazMalzemeTipi.diger)))
      .id;
  o.pigment1 = (await pigmentler.ekle(PigmentGirdisi(
          kod: 'P1$ek',
          ad: 'Mavi',
          renkAilesi: RenkAilesi.mavi,
          tip: PigmentTipi.toz)))
      .id;
  o.pigment2 = (await pigmentler.ekle(PigmentGirdisi(
          kod: 'P2$ek',
          ad: 'Sarı',
          renkAilesi: RenkAilesi.sari,
          tip: PigmentTipi.toz)))
      .id;
  o.recete1 = (await receteler.ekle(ReceteGirdisi(
    kod: 'R1$ek',
    renkAdi: 'Lacivert',
    renkAilesi: RenkAilesi.mavi,
    bazMalzemeId: o.tprId,
    durum: ReceteDurumu.onayli,
    tarih: DateTime.utc(2025, 2, 3),
    kalemler: [
      ReceteKalemGirdisi(pigmentId: o.pigment1, oranPhr: 1.5),
      ReceteKalemGirdisi(pigmentId: o.pigment2, oranPhr: 0.25),
    ],
  )))
      .recete
      .id;
  o.recete2 = (await receteler.ekle(ReceteGirdisi(
    kod: 'R2$ek',
    renkAdi: 'Sarı',
    renkAilesi: RenkAilesi.sari,
    bazMalzemeId: o.ozelBazId,
    durum: ReceteDurumu.deneme,
    partiMiktariKg: 25,
    kalemler: [
      ReceteKalemGirdisi.miktarla(
        pigmentId: o.pigment2,
        miktar: 50,
        birim: MiktarBirimi.g,
        partiKg: 25,
      ),
    ],
  )))
      .recete
      .id;
  o.recete3 = (await receteler.ekle(ReceteGirdisi(
    kod: 'R3$ek',
    renkAdi: 'Eski',
    renkAilesi: RenkAilesi.gri,
    bazMalzemeId: o.tprId,
    durum: ReceteDurumu.iptal,
    kalemler: [ReceteKalemGirdisi(pigmentId: o.pigment1, oranPhr: 2)],
  )))
      .recete
      .id;
  o.foto1 = (await fotograflar.ekle(_foto(o.recete1))).id;
  o.foto2 = (await fotograflar.ekle(_foto(o.recete1))).id;
  o.foto3 = (await fotograflar.ekle(_foto(o.recete2))).id;
  await fotograflar.arsivle(o.foto2);
  await receteler.arsivle(o.recete3);
  await pigmentler.arsivle(o.pigment2);
  await bazlar.arsivle(o.ozelBazId);
  return o;
}
