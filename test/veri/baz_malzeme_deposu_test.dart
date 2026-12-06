import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/core/veri/veritabani.dart';
import 'package:renk_recetesi/core/veri/veritabani_provider.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme_deposu_provider.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/drift_baz_malzeme_deposu.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment_deposu_provider.dart';

void main() {
  late Veritabani db;
  late DateTime simdi;
  late DriftBazMalzemeDeposu depo;

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  setUp(() {
    db = Veritabani(NativeDatabase.memory());
    simdi = DateTime.utc(2026, 12, 6, 9);
    depo = DriftBazMalzemeDeposu(db, saat: () => simdi);
  });

  tearDown(() => db.close());

  test('Varsayılan 5 baz malzeme koda göre sıralı listelenir', () async {
    final liste = await depo.listele();
    expect(
      liste.map((b) => b.kod),
      ['DIGER', 'PVC-AIR', 'PVC-MIK', 'TPR', 'TPU'],
    );
  });

  test('Ekle: kod normalleşir; aynı kod ikinci kez eklenemez', () async {
    final yeni = await depo.ekle(
      BazMalzemeGirdisi(kod: ' eva ', ad: 'EVA', tip: BazMalzemeTipi.diger),
    );
    expect(yeni.kod, 'EVA');
    expect(yeni.olusturmaZamani, simdi);

    await expectLater(
      depo.ekle(
        BazMalzemeGirdisi(kod: 'Eva', ad: 'EVA 2', tip: BazMalzemeTipi.diger),
      ),
      throwsA(isA<KodZatenVarHatasi>()),
    );
    // Varsayılan bir kodla da çakışır.
    await expectLater(
      depo.ekle(
        BazMalzemeGirdisi(kod: 'tpr', ad: 'TPR 2', tip: BazMalzemeTipi.tpr),
      ),
      throwsA(isA<KodZatenVarHatasi>()),
    );
    expect(await depo.listele(), hasLength(6));
  });

  test('Arşivle / arşivden çıkar; güncelleme zamanı ilerler', () async {
    final tpu = (await depo.listele()).singleWhere((b) => b.kod == 'TPU');

    simdi = simdi.add(const Duration(hours: 1));
    await depo.arsivle(tpu.id);
    expect((await depo.listele()).map((b) => b.kod), isNot(contains('TPU')));
    final arsivli = (await depo.getir(tpu.id))!;
    expect(arsivli.arsivlendi, isTrue);
    expect(arsivli.guncellemeZamani, simdi);
    expect(arsivli.olusturmaZamani, tpu.olusturmaZamani);

    await depo.arsivdenCikar(tpu.id);
    expect((await depo.listele()).map((b) => b.kod), contains('TPU'));
  });

  test('Güncelle: ad ve not değişir, boş ad reddedilir', () async {
    final tpr = (await depo.listele()).singleWhere((b) => b.kod == 'TPR');

    final guncel = await depo.guncelle(
      tpr.id,
      BazMalzemeGirdisi(
        kod: 'TPR',
        ad: 'TPR (şeffaf)',
        tip: BazMalzemeTipi.tpr,
        notlar: ' Yaz serisi ',
      ),
    );
    expect(guncel.ad, 'TPR (şeffaf)');
    expect(guncel.notlar, 'Yaz serisi');

    await expectLater(
      depo.guncelle(
        tpr.id,
        BazMalzemeGirdisi(kod: 'TPR', ad: '', tip: BazMalzemeTipi.tpr),
      ),
      throwsA(isA<GecersizVeriHatasi>()),
    );
  });

  test('Sağlayıcılar bellek içi veritabanıyla çalışır', () async {
    final kapsayici = ProviderContainer(
      overrides: [veritabaniProvider.overrideWithValue(db)],
    );
    addTearDown(kapsayici.dispose);

    expect(await kapsayici.read(bazMalzemeDeposuProvider).listele(),
        hasLength(5));
    expect(await kapsayici.read(pigmentDeposuProvider).listele(), isEmpty);
  });
}
