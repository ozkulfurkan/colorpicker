import 'dart:math' as math;

import 'package:renk_recetesi/features/formulasyon/veri/baz_modeli.dart';
import 'package:renk_recetesi/features/olcumler/veri/olcum.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';

/// Bir bazın modeline hangi ölçümlerin alındığı (`ayar`, `model:<baz>`).
final class ModelKaydi {
  const ModelKaydi({required this.bilinen, this.bekletilen = const {}});

  /// Kayıt bozuksa `null` (yeniden oluşur).
  static ModelKaydi? jsondan(Object? json) {
    if (json is! Map) return null;
    final bilinen = DateTime.tryParse('${json['bilinen']}');
    final disarida = json['disarida'];
    if (bilinen == null) return null;
    return ModelKaydi(
      bilinen: bilinen.toUtc(),
      bekletilen: {
        if (disarida is List)
          for (final id in disarida)
            if (id is String) id,
      },
    );
  }

  /// Bu zamana kadarki ölçümlerin modele alınıp alınmayacağına karar verildi.
  final DateTime bilinen;

  /// Doğrulamayı kötüleştirdiği için modele alınmayan ölçümler.
  final Set<String> bekletilen;

  Map<String, Object?> get json => {
        'bilinen': bilinen.toIso8601String(),
        'disarida': bekletilen.toList()..sort(),
      };

  /// `ayar.deger` en çok 4096 bayttır.
  static const int bekletilenEnCok = 50;
}

/// Model kayıtlarına erişim; yalnız yönetici yazabilir.
abstract interface class ModelKaydiDeposu {
  Stream<ModelKaydi?> izle(String bazId);

  Future<void> yaz(String bazId, ModelKaydi kayit);
}

/// Kullanılan model ve bekletilen ölçümlerin reçeteleri.
final class ModelSecimi {
  const ModelSecimi({
    required this.model,
    this.bekletilen = const [],
    this.yeniKayit,
  });

  final BazModeli model;
  final List<ReceteDetayi> bekletilen;

  /// Değişen kayıt; `null`: yazılacak bir şey yok.
  final ModelKaydi? yeniKayit;
}

/// Yeni ölçümlerle modeli yeniden kurar. Daha önce modelde olan reçetelerin
/// doğrulaması yeni ölçümlerle belirgin kötüleşiyorsa eski model kalır ve
/// yeni ölçümler bekletilir; sonraki ölçümlerle birlikte yeniden denenir.
Future<ModelSecimi> modelSec({
  required Iterable<ReceteDetayi> receteler,
  required OlcumKosullari kosullar,
  required ModelKaydi? kayit,
  required Future<BazModeli> Function(List<ReceteDetayi>) kur,
}) async {
  final hepsi = [
    for (final r in receteler)
      if (r.gecerliOlcum?.modeleDahil ?? false) r,
  ];
  if (hepsi.isEmpty) return ModelSecimi(model: await kur(hepsi));
  final sonZaman = hepsi
      .map((r) => r.gecerliOlcum!.guncellemeZamani.toUtc())
      .reduce((x, y) => x.isAfter(y) ? x : y);
  ModelSecimi kabul(BazModeli model,
          [List<ReceteDetayi> disarida = const []]) =>
      ModelSecimi(
        model: model,
        bekletilen: disarida,
        yeniKayit: ModelKaydi(
          bilinen: sonZaman,
          bekletilen: {for (final r in disarida) r.gecerliOlcum!.id},
        ),
      );
  if (kayit == null) return kabul(await kur(hepsi));

  final eski = <ReceteDetayi>[], bekleyen = <ReceteDetayi>[];
  final yeni = <ReceteDetayi>[];
  for (final r in hepsi) {
    final o = r.gecerliOlcum!;
    (o.guncellemeZamani.isAfter(kayit.bilinen)
            ? yeni
            : kayit.bekletilen.contains(o.id)
                ? bekleyen
                : eski)
        .add(r);
  }
  if (yeni.isEmpty) {
    return ModelSecimi(model: await kur(eski), bekletilen: bekleyen);
  }
  final hepsiyle = await kur(hepsi);
  final eskisi = await kur(eski);
  if (eskisi.eksik != null || !_kotulesti(eskisi, hepsiyle)) {
    return kabul(hepsiyle);
  }
  if (bekleyen.isNotEmpty) {
    final yenilerle = await kur([...eski, ...yeni]);
    if (!_kotulesti(eskisi, yenilerle)) return kabul(yenilerle, bekleyen);
  }
  final disarida = [...bekleyen, ...yeni];
  // Bu kadar çok ölçüm uymuyorsa eskiyen, modelin kendisidir.
  return disarida.length > ModelKaydi.bekletilenEnCok
      ? kabul(hepsiyle)
      : kabul(eskisi, disarida);
}

/// İki modelde de sınanan reçetelerde [yeni]nin hatası belirgin büyük mü?
bool _kotulesti(BazModeli eski, BazModeli yeni) {
  final hatalar = {
    for (final n in yeni.numuneler) n.detay.recete.id: n.hata,
  };
  final x = <double>[], y = <double>[];
  for (final n in eski.numuneler) {
    final (a, b) = (n.hata, hatalar[n.detay.recete.id]);
    if (a == null || b == null) continue;
    x.add(a);
    y.add(b);
  }
  final onceki = DogrulamaOzeti.hesapla(x), sonraki = DogrulamaOzeti.hesapla(y);
  if (onceki == null || sonraki == null) return false;
  return sonraki.puan > math.max(onceki.puan * 1.1, onceki.puan + 0.1);
}
