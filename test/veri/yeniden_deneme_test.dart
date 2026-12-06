import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:renk_recetesi/core/veri/yeniden_deneme.dart';

void main() {
  test('yenidenDenemeYok hiçbir denemede bekleme süresi vermez', () {
    expect(yenidenDenemeYok(0, Exception('x')), isNull);
    expect(yenidenDenemeYok(5, StateError('y')), isNull);
  });

  test('Hata veren sağlayıcı kendiliğinden yeniden çalışmaz', () async {
    var cagri = 0;
    final saglayici = FutureProvider<int>((ref) async {
      cagri++;
      throw Exception('veritabanı açılamadı');
    });
    final kap = ProviderContainer(retry: yenidenDenemeYok);
    addTearDown(kap.dispose);
    final dinleyici = kap.listen(saglayici, (_, __) {});
    addTearDown(dinleyici.close);

    await expectLater(kap.read(saglayici.future), throwsA(anything));
    await Future<void>.delayed(const Duration(milliseconds: 600));
    expect(cagri, 1);
    expect(kap.read(saglayici).hasError, isTrue);
  });
}
