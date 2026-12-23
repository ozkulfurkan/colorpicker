import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/veri/yeniden_deneme.dart';
import 'package:renk_recetesi/features/oturum/oturum_saglayicilari.dart';
import 'package:renk_recetesi/features/oturum/veri/oturum.dart';
import 'package:renk_recetesi/features/oturum/veri/oturum_deposu_provider.dart';

import '../yardimcilar/sahte_bulut.dart';

ProviderContainer _kap(SahteOturumDeposu depo) {
  final kap = ProviderContainer(
    retry: yenidenDenemeYok,
    overrides: [oturumDeposuProvider.overrideWithValue(depo)],
  );
  addTearDown(kap.dispose);
  return kap;
}

void main() {
  test('kayıtlı oturum açılışta okunur; rol profilden', () async {
    final kap = _kap(SahteOturumDeposu(oturum: izleyiciOturumu));
    expect(kap.read(oturumProvider).oturum, izleyiciOturumu);
    expect(await kap.read(rolProvider.future), Rol.izleyici);
    expect(kap.read(yoneticiMiProvider), isFalse);
  });

  test('oturum yoksa rol yok', () async {
    final kap = _kap(SahteOturumDeposu());
    expect(kap.read(oturumProvider).oturum, isNull);
    expect(await kap.read(rolProvider.future), isNull);
  });

  test('giriş: oturum ve yönetici rolü', () async {
    final kap = _kap(SahteOturumDeposu());
    await kap
        .read(oturumProvider.notifier)
        .girisYap(eposta: yoneticiOturumu.eposta, parola: 'parola1');
    expect(kap.read(oturumProvider).oturum, yoneticiOturumu);
    expect(await kap.read(rolProvider.future), Rol.yonetici);
    expect(kap.read(yoneticiMiProvider), isTrue);
  });

  test('yanlış parola GirisHatasi; durum değişmez', () async {
    final kap = _kap(SahteOturumDeposu());
    await expectLater(
      kap
          .read(oturumProvider.notifier)
          .girisYap(eposta: yoneticiOturumu.eposta, parola: 'yanlis'),
      throwsA(
        isA<GirisHatasi>()
            .having((h) => h.tur, 'tur', GirisHatasiTuru.yanlisBilgi),
      ),
    );
    expect(kap.read(oturumProvider).oturum, isNull);
  });

  test('kullanıcı çıkışında bildirim yok', () async {
    final depo = SahteOturumDeposu(oturum: yoneticiOturumu);
    final kap = _kap(depo);
    kap.read(oturumProvider);
    await kap.read(oturumProvider.notifier).cikisYap();
    await Future<void>.delayed(Duration.zero);
    final durum = kap.read(oturumProvider);
    expect(durum.oturum, isNull);
    expect(durum.bildirim, isNull);
    expect(durum.sonEposta, isNull);
    expect(depo.cikisSayisi, 1);
  });

  test('oturum kendiliğinden kapanırsa "sona erdi" ve e-posta', () async {
    final depo = SahteOturumDeposu(oturum: yoneticiOturumu);
    final kap = _kap(depo);
    kap.read(oturumProvider);
    depo.oturumuDusur();
    await Future<void>.delayed(Duration.zero);
    final durum = kap.read(oturumProvider);
    expect(durum.oturum, isNull);
    expect(durum.bildirim, OturumBildirimi.sonaErdi);
    expect(durum.sonEposta, yoneticiOturumu.eposta);
  });

  test('profilsiz hesap: rol null, hesapEtkinDegil oturumu kapatır', () async {
    const profilsiz = Oturum(kullaniciId: 'p', eposta: 'p@ornek.test');
    final depo = SahteOturumDeposu(oturum: profilsiz);
    final kap = _kap(depo);
    expect(await kap.read(rolProvider.future), isNull);
    await kap.read(oturumProvider.notifier).hesapEtkinDegil();
    await Future<void>.delayed(Duration.zero);
    final durum = kap.read(oturumProvider);
    expect(durum.oturum, isNull);
    expect(durum.bildirim, OturumBildirimi.hesapEtkinDegil);
    expect(durum.sonEposta, 'p@ornek.test');
    expect(depo.cikisSayisi, 1);
  });

  test('rol okunamazsa hata; yönetici sayılmaz', () async {
    final depo = SahteOturumDeposu(
      oturum: yoneticiOturumu,
      rolHatasi: StateError('ağ'),
    );
    final kap = _kap(depo);
    await expectLater(kap.read(rolProvider.future), throwsStateError);
    expect(kap.read(yoneticiMiProvider), isFalse);
  });

  test('Rol.metindenOku', () {
    expect(Rol.metindenOku('yonetici'), Rol.yonetici);
    expect(Rol.metindenOku('izleyici'), Rol.izleyici);
    expect(Rol.metindenOku('admin'), isNull);
    expect(Rol.metindenOku(null), isNull);
  });
}
