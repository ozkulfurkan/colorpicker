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
        'disarida': [for (final id in bekletilen) _kisa(id)]..sort(),
      };

  bool bekletiliyor(String olcumId) =>
      bekletilen.contains(olcumId) || bekletilen.contains(_kisa(olcumId));

  /// `ayar.deger` en çok 4096 bayt: UUID'nin rastgele son 12 hanesi saklanır.
  static String _kisa(String id) =>
      id.length <= 12 ? id : id.substring(id.length - 12);

  static const int bekletilenEnCok = 240;

  /// Reçetenin modeli etkileyen son değişikliği: ölçüm, gramlar ya da
  /// arşivden çıkarma.
  static DateTime degisme(ReceteDetayi r) {
    final o = r.gecerliOlcum!.guncellemeZamani.toUtc();
    final k = r.recete.guncellemeZamani.toUtc();
    return o.isAfter(k) ? o : k;
  }

  static DateTime sonDegisme(Iterable<ReceteDetayi> receteler) =>
      receteler.map(degisme).reduce((x, y) => x.isAfter(y) ? x : y);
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
/// uyumsuz ölçümler bekletilir; sonraki ölçümlerle birlikte yeniden denenir.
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
  final sonZaman = ModelKaydi.sonDegisme(hepsi);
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
    (ModelKaydi.degisme(r).isAfter(kayit.bilinen)
            ? yeni
            : kayit.bekletiliyor(o.id)
                ? bekleyen
                : eski)
        .add(r);
  }
  // Bekletilenlerden biri düzeltildi, arşivlendi ya da modelden çıkarıldıysa
  // kalanlar yeniden denenir.
  if (yeni.isEmpty && bekleyen.length == kayit.bekletilen.length) {
    return ModelSecimi(model: await kur(eski), bekletilen: bekleyen);
  }
  final hepsiyle = await kur(hepsi);
  final eskisi = await kur(eski);
  if (eskisi.eksik != null || !_kotulesti(eskisi, hepsiyle)) {
    return kabul(hepsiyle);
  }
  // Kötüleştiren ölçümler ayıklanır: en uyumsuzdan başlayarak bekletilir.
  final hatalar = {
    for (final n in hepsiyle.numuneler) n.detay.recete.id: n.hata,
  };
  double hata(ReceteDetayi r) => hatalar[r.recete.id] ?? double.infinity;
  final adaylar = [...bekleyen, ...yeni]..sort((x, y) {
      final d = hata(x).compareTo(hata(y));
      return d != 0 ? d : x.recete.id.compareTo(y.recete.id);
    });
  var model = eskisi;
  var alinan = 0, sigmayan = adaylar.length;
  while (sigmayan - alinan > 1) {
    final orta = (alinan + sigmayan) ~/ 2;
    final deneme = await kur([...eski, ...adaylar.take(orta)]);
    if (_kotulesti(eskisi, deneme)) {
      sigmayan = orta;
    } else {
      (alinan, model) = (orta, deneme);
    }
  }
  final disarida = adaylar.sublist(alinan);
  if (disarida.length <= ModelKaydi.bekletilenEnCok) {
    return kabul(model, disarida);
  }
  // Kayda sığmaz. Yeni model kendi başına iyiyse eskiyen, eski modeldir;
  // değilse kayıt değişmez ve eski model kullanılır.
  return hepsiyle.eksik == null
      ? kabul(hepsiyle)
      : ModelSecimi(model: model, bekletilen: disarida);
}

/// İki modelde de sınanan reçetelerde [yeni]nin hatası belirgin büyük mü?
bool _kotulesti(BazModeli eski, BazModeli yeni) {
  if (eski.eksik == null && yeni.eksik != null) return true;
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
