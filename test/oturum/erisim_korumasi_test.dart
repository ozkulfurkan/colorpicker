import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/router/erisim_korumasi.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/features/oturum/veri/oturum.dart';

String? _yon(String konum, {bool oturum = true, Rol? rol = Rol.yonetici}) =>
    erisimYonlendirmesi(konum: Uri.parse(konum), oturumVar: oturum, rol: rol);

void main() {
  group('oturum yokken', () {
    test('her yol girişe; istenen yol "sonra" ile taşınır', () {
      expect(_yon('/receteler', oturum: false), Yollar.giris);
      expect(_yon('/', oturum: false), Yollar.giris);
      final hedef = _yon('/pigmentler/arsiv', oturum: false)!;
      final uri = Uri.parse(hedef);
      expect(uri.path, Yollar.giris);
      expect(uri.queryParameters['sonra'], '/pigmentler/arsiv');
    });

    test('giriş ekranında kalınır', () {
      expect(_yon('/giris', oturum: false), isNull);
      expect(_yon('/giris?sonra=%2Fpigmentler', oturum: false), isNull);
    });
  });

  group('oturum varken', () {
    test('girişten "sonra"ya ya da Reçeteler\'e', () {
      expect(_yon('/giris'), Yollar.receteler);
      expect(_yon('/giris?sonra=%2Fpigmentler'), '/pigmentler');
    });

    test('güvensiz "sonra" yok sayılır', () {
      for (final sonra in [
        'https://kotu.example',
        '//kotu.example/x',
        r'/\kotu.example',
        'pigmentler',
        '/giris',
      ]) {
        final konum = Uri(path: '/giris', queryParameters: {'sonra': sonra});
        expect(
          erisimYonlendirmesi(konum: konum, oturumVar: true, rol: Rol.yonetici),
          Yollar.receteler,
          reason: sonra,
        );
      }
    });

    test('yönetici her yola girer', () {
      for (final yol in [
        Yollar.receteYeni,
        Yollar.iceAktar,
        Yollar.pigmentYeni,
        Yollar.receteDuzenle('r1'),
        Yollar.renkBulOneriKaydet,
      ]) {
        expect(_yon(yol), isNull, reason: yol);
      }
    });

    test('rol bilinmiyorsa yönlendirme yok (kapı bekletir)', () {
      expect(_yon(Yollar.receteYeni, rol: null), isNull);
    });
  });

  group('izleyici (TASARIM 15.3)', () {
    String? iz(String yol) => _yon(yol, rol: Rol.izleyici);

    test('okuma sayfaları açık', () {
      for (final yol in [
        Yollar.receteler,
        Yollar.receteDetay('r1'),
        Yollar.fotografDetay('r1', 'f1'),
        Yollar.pigmentler,
        Yollar.renkBul,
        Yollar.renkBulSonuc,
        Yollar.renkBulOneri,
        Yollar.ayarlar,
      ]) {
        expect(iz(yol), isNull, reason: yol);
      }
    });

    test('reçete formu ve fotoğraf sihirbazı → reçete detayı', () {
      expect(iz(Yollar.receteDuzenle('r1')), Yollar.receteDetay('r1'));
      expect(iz(Yollar.fotografEkle('r1')), Yollar.receteDetay('r1'));
      expect(
        iz(ReceteKonumu.renkBul.duzenle('r1')),
        ReceteKonumu.renkBul.detay('r1'),
      );
    });

    test('yönetim yolları → üst liste / Ayarlar', () {
      expect(iz(Yollar.receteYeni), Yollar.receteler);
      expect(iz(Yollar.receteArsiv), Yollar.receteler);
      expect(iz(Yollar.pigmentYeni), Yollar.pigmentler);
      expect(iz(Yollar.pigmentArsiv), Yollar.pigmentler);
      expect(iz(Yollar.pigmentDuzenle('p1')), Yollar.pigmentler);
      expect(iz(Yollar.bazMalzemeler), Yollar.ayarlar);
      expect(iz(Yollar.bazMalzemeDuzenle('b1')), Yollar.ayarlar);
      expect(iz(Yollar.iceAktar), Yollar.ayarlar);
      expect(iz(Yollar.disaAktar), Yollar.ayarlar);
      expect(iz(Yollar.renkBulOneriKaydet), Yollar.renkBulOneri);
    });

    test('girişten yasak "sonra"ya değil okuma sayfasına', () {
      final konum = Uri(
        path: '/giris',
        queryParameters: {'sonra': Yollar.pigmentYeni},
      );
      expect(
        erisimYonlendirmesi(konum: konum, oturumVar: true, rol: Rol.izleyici),
        Yollar.pigmentler,
      );
    });
  });
}
