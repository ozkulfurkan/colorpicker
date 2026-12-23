import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/core/bulut/supabase_istemcisi.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme.dart';
import 'package:renk_recetesi/features/formulasyon/veri/baz_modeli.dart';
import 'package:renk_recetesi/features/formulasyon/veri/hedef.dart';
import 'package:renk_recetesi/features/olcumler/olcum_saglayicilari.dart';
import 'package:renk_recetesi/features/olcumler/veri/olcum.dart';
import 'package:renk_recetesi/features/receteler/recete_saglayicilari.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';

/// "Renk formüle et" girdisi (TASARIM 18). Yalnız bellektedir.
final class FormulIstegi {
  const FormulIstegi({
    required this.baz,
    required this.sarjKg,
    required this.hedef,
    this.hedefFotografi,
  });

  final BazMalzeme baz;
  final double sarjKg;

  /// Kimliği girişte bir kez üretilir: aynı sonuçtan kaydedilen bütün
  /// denemeler aynı hedefe bağlanır.
  final RenkHedefi hedef;

  /// JPEG; yalnız görsel kayıt.
  final Uint8List? hedefFotografi;
}

final formulIstegiProvider =
    NotifierProvider<BellekDenetcisi<FormulIstegi>, FormulIstegi?>(
  BellekDenetcisi.new,
);

/// Bir hedefin yeni denemesiyle dolu açılacak reçete formu.
final class DenemeFormu {
  const DenemeFormu({
    required this.hedef,
    required this.bazMalzemeId,
    required this.partiKg,
    required this.gramlar,
    required this.notlar,
    required this.ustYol,
    this.renkAdi,
    this.renkAilesi,
    this.musteri,
    this.hedefFotografi,
  });

  final RenkHedefi hedef;
  final String bazMalzemeId;
  final double partiKg;

  /// (pigment kimliği, gram).
  final List<(String, double)> gramlar;
  final String notlar;

  /// Geri okunun yığın boşken gideceği yol.
  final String ustYol;
  final String? renkAdi;
  final RenkAilesi? renkAilesi;
  final String? musteri;

  /// Hedefle birlikte yüklenecek fotoğraf.
  final Uint8List? hedefFotografi;
}

final denemeFormuProvider =
    NotifierProvider<BellekDenetcisi<DenemeFormu>, DenemeFormu?>(
  BellekDenetcisi.new,
);

/// Ekranlar arasında bellekte taşınan değer; çıkışta silinir.
class BellekDenetcisi<T> extends Notifier<T?> {
  @override
  T? build() {
    ref.watch(oturumKullanicisiProvider);
    return null;
  }

  void koy(T deger) => state = deger;

  void temizle() => state = null;
}

/// Hesaplanmış modeller; veri değişmedikçe yeniden hesaplanmaz. Çıkışta
/// silinir.
final _modelOnbellegiProvider =
    Provider<Map<String, (String, Future<BazModeli>)>>((ref) {
  ref.watch(oturumKullanicisiProvider);
  return {};
});

/// Bazın güncel modeli. Hesap küçük parçalarla yapılır, arayüz donmaz.
final bazModeliProvider =
    FutureProvider.autoDispose.family<BazModeli, String>((ref, bazId) async {
  final onbellek = ref.watch(_modelOnbellegiProvider);
  final hepsi = ref.watch(etkinRecetelerProvider.future);
  final varsayilan = ref.watch(olcumVarsayilaniProvider.future);
  final receteler = [
    for (final r in await hepsi)
      if (r.recete.bazMalzemeId == bazId) r,
  ];
  final kosullar = (await varsayilan).kosullar;
  final imza = _imza(receteler, kosullar);
  final hazir = onbellek[bazId];
  if (hazir != null && hazir.$1 == imza) return hazir.$2;
  final hesap = BazModeli.kur(receteler: receteler, kosullar: kosullar);
  onbellek[bazId] = (imza, hesap);
  return hesap;
});

/// Modeli ya da gösterilen bilgileri değiştiren her şey.
String _imza(List<ReceteDetayi> receteler, OlcumKosullari k) => [
      '${k.isik.name}|${k.gozlemci}|${k.mod.name}',
      for (final r in receteler)
        [
          r.recete.id,
          r.recete.guncellemeZamani.microsecondsSinceEpoch,
          r.gecerliOlcum?.id,
          r.gecerliOlcum?.guncellemeZamani.microsecondsSinceEpoch,
          r.gecerliOlcum?.modeleDahil,
          for (final x in r.kalemler)
            '${x.pigment.id}=${x.oranPhr}@'
                '${x.pigment.guncellemeZamani.microsecondsSinceEpoch}',
        ].join(','),
    ].join('\n');
