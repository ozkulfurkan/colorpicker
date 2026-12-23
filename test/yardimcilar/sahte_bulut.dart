import 'dart:async';

import 'package:flutter_riverpod/misc.dart' show Override;

import 'package:renk_recetesi/core/bulut/bulut_ayarlari.dart';
import 'package:renk_recetesi/features/oturum/veri/oturum.dart';
import 'package:renk_recetesi/features/oturum/veri/oturum_deposu.dart';
import 'package:renk_recetesi/features/oturum/veri/oturum_deposu_provider.dart';
import 'package:renk_recetesi/features/tasima/tasima_saglayicilari.dart';

/// Testlerde kullanılan sahte bulut ayarları (gerçek proje değil; hiçbir
/// istek gönderilmez).
const BulutAyarlari testBulutAyarlari = BulutAyarlari(
  adres: 'https://ornek-proje.supabase.co',
  anahtar: 'test-anahtari',
);

const Oturum yoneticiOturumu =
    Oturum(kullaniciId: 'yonetici-id', eposta: 'yonetici@ornek.test');
const Oturum izleyiciOturumu =
    Oturum(kullaniciId: 'izleyici-id', eposta: 'izleyici@ornek.test');

/// Bellekteki sahte oturum deposu. Hesaplar e-posta → (parola, oturum,
/// rol); rol `null` ise profil yok. Rol zaman uyumlu döner (testlerde ek
/// kare gerekmez); [rolHatasi] verilirse rol okunamaz.
class SahteOturumDeposu implements OturumDeposu {
  SahteOturumDeposu({
    Oturum? oturum,
    Map<String, Rol?>? roller,
    Map<String, String>? parolalar,
    this.rolHatasi,
  })  : _oturum = oturum,
        roller = roller ??
            {
              yoneticiOturumu.kullaniciId: Rol.yonetici,
              izleyiciOturumu.kullaniciId: Rol.izleyici,
            },
        parolalar = parolalar ??
            {
              yoneticiOturumu.eposta: 'parola1',
              izleyiciOturumu.eposta: 'parola2',
            };

  Oturum? _oturum;
  final Map<String, Rol?> roller;
  final Map<String, String> parolalar;
  Object? rolHatasi;

  /// Verilirse giriş bu hatayı atar.
  Object? girisHatasi;

  /// Girişi bekletmek için (gösterge testleri).
  Completer<void>? girisBeklet;

  int cikisSayisi = 0;
  int rolOkumaSayisi = 0;
  final _akis = StreamController<Oturum?>.broadcast();

  @override
  Oturum? get mevcut => _oturum;

  @override
  Stream<Oturum?> get degisiklikler => _akis.stream;

  /// Sunucu tarafında oturumun kapanması (süre doldu).
  void oturumuDusur() {
    _oturum = null;
    _akis.add(null);
  }

  @override
  Future<Oturum> girisYap({
    required String eposta,
    required String parola,
  }) async {
    await girisBeklet?.future;
    final hata = girisHatasi;
    if (hata != null) throw hata;
    if (parolalar[eposta] != parola) {
      throw const GirisHatasi(GirisHatasiTuru.yanlisBilgi);
    }
    final id = eposta == yoneticiOturumu.eposta
        ? yoneticiOturumu.kullaniciId
        : eposta == izleyiciOturumu.eposta
            ? izleyiciOturumu.kullaniciId
            : '$eposta-id';
    final oturum = Oturum(kullaniciId: id, eposta: eposta);
    _oturum = oturum;
    _akis.add(oturum);
    return oturum;
  }

  @override
  Future<void> cikisYap() async {
    cikisSayisi++;
    _oturum = null;
    _akis.add(null);
  }

  @override
  FutureOr<Rol?> rolGetir(String kullaniciId) {
    rolOkumaSayisi++;
    final hata = rolHatasi;
    if (hata != null) return Future.error(hata);
    return roller[kullaniciId];
  }

  /// İkinci adım durumu (varsayılan: tamam). Doğru kod [dogruKod].
  IkinciAdim ikinciAdimDurumu = IkinciAdim.tamam;
  static const String dogruKod = '123456';
  int kurulumSayisi = 0;

  /// Sunucuda yarım kalmış bir kurulum var mı?
  bool yarimKurulum = false;

  /// Verilirse kurulum ve doğrulama bu hatayı atar.
  IkinciAdimHatasi? ikinciAdimHatasi;

  @override
  FutureOr<IkinciAdim> ikinciAdim(Rol rol) =>
      rol == Rol.yonetici ? ikinciAdimDurumu : IkinciAdim.tamam;

  @override
  Future<IkinciAdimKurulumu> ikinciAdimKur() async {
    kurulumSayisi++;
    final hata = ikinciAdimHatasi;
    if (hata != null) throw hata;
    return IkinciAdimKurulumu(
      anahtar: 'ABCDEFGHABCDEFGH',
      adres: 'otpauth://totp/ornek?secret=ABCDEFGHABCDEFGH',
      yenilendi: yarimKurulum,
    );
  }

  @override
  Future<void> ikinciAdimDogrula(String kod) async {
    final hata = ikinciAdimHatasi;
    if (hata != null) throw hata;
    if (kod != dogruKod) {
      throw const IkinciAdimHatasi(IkinciAdimHatasiTuru.yanlisKod);
    }
    ikinciAdimDurumu = IkinciAdim.tamam;
  }
}

/// Uygulamayı testte açmak için bulut sağlayıcılarının sahteleri. Varsayılan:
/// yönetici oturumu açık.
List<Override> bulutTestOverrides({
  Oturum? oturum = yoneticiOturumu,
  OturumDeposu? oturumDeposu,
  bool tasimaVerisiYok = true,
}) =>
    [
      bulutAyarlariProvider.overrideWithValue(testBulutAyarlari),
      // Gerçek (dosyalı) yerel veritabanı açılmasın: taşınacak veri yok.
      if (tasimaVerisiYok) tasimaDurumuProvider.overrideWith((ref) => null),
      oturumDeposuProvider.overrideWithValue(
        oturumDeposu ?? SahteOturumDeposu(oturum: oturum),
      ),
    ];
