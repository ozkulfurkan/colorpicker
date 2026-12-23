import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/features/oturum/veri/oturum.dart';
import 'package:renk_recetesi/features/oturum/veri/oturum_deposu_provider.dart';

/// Giriş ekranında bir kez gösterilecek bilgi (TASARIM 15.1, 15.2).
enum OturumBildirimi {
  /// Oturum kullanıcı çıkmadan kapandı (süresi doldu / iptal edildi).
  sonaErdi,

  /// Hesabın profili (rolü) yok: oturum kapatıldı.
  hesapEtkinDegil,
}

/// Oturum durumu: açık oturum ya da (kapalıysa) giriş ekranına bilgi.
final class OturumDurumu {
  const OturumDurumu({this.oturum, this.bildirim, this.sonEposta});

  final Oturum? oturum;

  /// Oturum kendiliğinden kapandıysa nedeni.
  final OturumBildirimi? bildirim;

  /// Giriş ekranında e-posta alanına yazılacak adres (yalnız bildirimle).
  final String? sonEposta;
}

/// Oturumu tutar; depo akışını dinler, giriş ve çıkışı yapar.
class OturumBildirici extends Notifier<OturumDurumu> {
  @override
  OturumDurumu build() {
    final depo = ref.watch(oturumDeposuProvider);
    final abonelik = depo.degisiklikler.listen(_degisti, onError: (_) {});
    ref.onDispose(abonelik.cancel);
    return OturumDurumu(oturum: depo.mevcut);
  }

  void _degisti(Oturum? yeni) {
    final eski = state.oturum;
    if (yeni == null) {
      // Kullanıcının kendi çıkışında durum önceden boşaltılır; burada
      // yakalanan kapanış istenmeden olandır.
      if (eski == null) return;
      state = OturumDurumu(
        bildirim: OturumBildirimi.sonaErdi,
        sonEposta: eski.eposta,
      );
    } else if (yeni != eski) {
      state = OturumDurumu(oturum: yeni);
    }
  }

  /// Giriş; başarısızsa `GirisHatasi` atar, durum değişmez.
  Future<void> girisYap({
    required String eposta,
    required String parola,
  }) async {
    final oturum = await ref
        .read(oturumDeposuProvider)
        .girisYap(eposta: eposta, parola: parola);
    state = OturumDurumu(oturum: oturum);
  }

  /// Kullanıcının çıkışı (Ayarlar → Hesap).
  Future<void> cikisYap() async {
    if (state.oturum == null) return;
    state = const OturumDurumu();
    await ref.read(oturumDeposuProvider).cikisYap();
  }

  /// Profili olmayan hesap: oturum kapatılır, giriş ekranı nedenini yazar.
  Future<void> hesapEtkinDegil() async {
    final eski = state.oturum;
    if (eski == null) return;
    state = OturumDurumu(
      bildirim: OturumBildirimi.hesapEtkinDegil,
      sonEposta: eski.eposta,
    );
    await ref.read(oturumDeposuProvider).cikisYap();
  }
}

/// Açık oturum (TASARIM 15.2).
final oturumProvider =
    NotifierProvider<OturumBildirici, OturumDurumu>(OturumBildirici.new);

/// Oturumdaki kullanıcının rolü (`profil` tablosundan). Oturum yoksa ya da
/// profil yoksa `null`.
final rolProvider = FutureProvider<Rol?>((ref) {
  final id = ref.watch(oturumProvider.select((d) => d.oturum?.kullaniciId));
  if (id == null) return null;
  return ref.watch(oturumDeposuProvider).rolGetir(id);
});

/// Oturumun iki adımlı doğrulama durumu; rol bilinmiyorsa `null`. Kod
/// doğrulanınca ekran bu sağlayıcıyı yeniler.
final ikinciAdimProvider = FutureProvider<IkinciAdim?>((ref) {
  final rol = ref.watch(rolProvider).value;
  if (rol == null) return null;
  return ref.watch(oturumDeposuProvider).ikinciAdim(rol);
});

/// Değiştiren düğmeler yalnız yöneticiye gösterilir (TASARIM 15.3). Rol
/// bilinmiyorsa (yükleniyor, hata) `false`: önce gizle.
final yoneticiMiProvider = Provider<bool>(
  (ref) => ref.watch(rolProvider).value == Rol.yonetici,
);
