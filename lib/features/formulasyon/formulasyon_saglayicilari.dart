import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/core/bulut/supabase_istemcisi.dart';
import 'package:renk_recetesi/core/bulut/yenileme.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme.dart';
import 'package:renk_recetesi/features/formulasyon/veri/baz_modeli.dart';
import 'package:renk_recetesi/features/formulasyon/veri/hedef.dart';
import 'package:renk_recetesi/features/formulasyon/veri/model_kaydi.dart';
import 'package:renk_recetesi/features/formulasyon/veri/supabase_model_kaydi_deposu.dart';
import 'package:renk_recetesi/features/olcumler/olcum_saglayicilari.dart';
import 'package:renk_recetesi/features/olcumler/veri/olcum.dart';
import 'package:renk_recetesi/features/oturum/oturum_saglayicilari.dart';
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
    this.bilgi,
    this.kod = '',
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

  /// Formun üstündeki açıklama; `null`: ilk deneme açıklaması.
  final String? bilgi;

  /// Geri okunun yığın boşken gideceği yol.
  final String ustYol;

  /// Önerilen kod; değiştirilebilir.
  final String kod;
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

final modelKaydiDeposuProvider = Provider<ModelKaydiDeposu>((ref) {
  ref.watch(oturumKullanicisiProvider);
  return SupabaseModelKaydiDeposu(
    ref.watch(supabaseIstemcisiProvider),
    ref.watch(yenileyiciProvider),
  );
});

final _modelKaydiProvider =
    StreamProvider.autoDispose.family<ModelKaydi?, String>(
  (ref, bazId) => ref.watch(modelKaydiDeposuProvider).izle(bazId),
);

/// Son hesaplanan modeller; veri değişmedikçe yeniden hesaplanmaz. Çıkışta
/// silinir.
final _modelOnbellegiProvider = Provider<Map<String, Future<BazModeli>>>((ref) {
  ref.watch(oturumKullanicisiProvider);
  return {};
});

/// Bir ölçüm değişikliğinde eski ve yeni model birlikte gerekir.
const int _onbellekEnCok = 12;

/// Bazın kullanılan modeli ve bekletilen ölçümler ([modelSec]). Hesap küçük
/// parçalarla yapılır, arayüz donmaz. Yöneticide karar kaydedilir.
final modelSecimiProvider =
    FutureProvider.autoDispose.family<ModelSecimi, String>((ref, bazId) async {
  final onbellek = ref.watch(_modelOnbellegiProvider);
  final hepsi = ref.watch(etkinRecetelerProvider.future);
  final varsayilan = ref.watch(olcumVarsayilaniProvider.future);
  final kayit = ref.watch(_modelKaydiProvider(bazId).future);
  final depo = ref.watch(modelKaydiDeposuProvider);
  final yonetici = ref.watch(yoneticiMiProvider);
  final receteler = [
    for (final r in await hepsi)
      if (r.recete.bazMalzemeId == bazId) r,
  ];
  final kosullar = (await varsayilan).kosullar;
  final secim = await modelSec(
    receteler: receteler,
    kosullar: kosullar,
    kayit: await kayit,
    kur: (liste) {
      final imza = _imza(liste, kosullar);
      // Sona taşı: en eski kullanılan ilk atılır.
      final model = onbellek.remove(imza) ??
          BazModeli.kur(receteler: liste, kosullar: kosullar);
      onbellek[imza] = model;
      while (onbellek.length > _onbellekEnCok) {
        onbellek.remove(onbellek.keys.first);
      }
      return model;
    },
  );
  if (secim.yeniKayit case final k? when yonetici) {
    // Yazılamazsa sonraki açılışta aynı karar yeniden verilir.
    unawaited(depo.yaz(bazId, k).onError((_, __) {}));
  }
  return secim;
});

/// Bazın kullanılan modeli.
final bazModeliProvider = FutureProvider.autoDispose.family<BazModeli, String>(
    (ref, bazId) async =>
        (await ref.watch(modelSecimiProvider(bazId).future)).model);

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
