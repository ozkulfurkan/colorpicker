import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/core/dosya/gecici_kopya.dart';
import 'package:renk_recetesi/core/foto/fotograf_hazirlama.dart';
import 'package:renk_recetesi/core/foto/fotograf_pikselleri.dart';
import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/widgets/bilgi_cubugu.dart';
import 'package:renk_recetesi/core/widgets/onay_diyalogu.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_saglayicilari.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_secici.dart';

/// Fotoğrafı seçer ve hazırlar (TASARIM 10.2, 10.9): iOS'ta kaynak alt
/// sayfası ([baslik] başlıklı), web'de doğrudan dosya seçici; izin
/// reddedilirse "Ayarları aç" diyaloğu; hazırlama hataları SnackBar.
/// İptal sessizdir. Hazırlama sürerken [hazirlaniyor] `true`, bitince
/// `false` ile çağrılır (yalnız ekran hâlâ açıksa).
///
/// "Fotoğraf ekle" (K3) ve Renk bul "Fotoğraftan" (K4) ortak kullanır.
/// Başarıda hazır JPEG ve çözülmüş pikseller döner; aksi hâlde `null`.
Future<(HazirFotograf, FotografPikselleri)?> fotografSecVeHazirla(
  ConsumerState<ConsumerStatefulWidget> ekran, {
  required String baslik,
  required ValueChanged<bool> hazirlaniyor,
}) async {
  final ref = ekran.ref;
  final secici = ref.read(fotografSeciciProvider);
  final hazirlayici = ref.read(fotografHazirlayiciProvider);
  final mesajci = ScaffoldMessenger.maybeOf(ekran.context);

  var kaynak = FotografKaynagi.galeri;
  if (secici.kaynakSecimiVar) {
    final secilen = await _kaynakSor(ekran.context, secici, baslik);
    if (secilen == null || !ekran.mounted) return null;
    kaynak = secilen;
  }

  final XFile? dosya;
  try {
    dosya = await secici.sec(kaynak);
  } on KameraIzniHatasi {
    if (ekran.mounted) {
      await _izinSor(ekran.context, secici, Metinler.kameraIzniBaslik,
          Metinler.kameraIzniAciklama);
    }
    return null;
  } on GaleriIzniHatasi {
    if (ekran.mounted) {
      await _izinSor(ekran.context, secici, Metinler.galeriIzniBaslik,
          Metinler.galeriIzniAciklama);
    }
    return null;
  } catch (_) {
    if (ekran.mounted) {
      bilgiGoster(mesajci, ekran.context, Metinler.fotografAcilamadi);
    }
    return null;
  }
  // İptal hata değildir: mesaj yok.
  if (dosya == null) return null;
  if (!ekran.mounted) {
    await geciciKopyayiSil(dosya.path);
    return null;
  }

  hazirlaniyor(true);
  String? hata;
  (HazirFotograf, FotografPikselleri)? sonuc;
  try {
    // 30 MB'tan büyük dosya belleğe okunmadan reddedilir.
    if (await dosya.length() > FotografSinirlari.girdiBaytEnCok) {
      throw const FotografIslemeHatasi(FotografHatasi.cokBuyuk);
    }
    sonuc = await hazirlayici(await dosya.readAsBytes());
  } on FotografIslemeHatasi catch (h) {
    hata = h.mesaj;
  } catch (_) {
    hata = Metinler.fotografHazirlanamadi;
  } finally {
    await geciciKopyayiSil(dosya.path);
  }
  if (!ekran.mounted) return null;
  hazirlaniyor(false);
  if (hata != null || sonuc == null) {
    bilgiGoster(mesajci, ekran.context, hata ?? Metinler.fotografHazirlanamadi);
    return null;
  }
  return sonuc;
}

Future<FotografKaynagi?> _kaynakSor(
  BuildContext context,
  FotografSecici secici,
  String baslik,
) {
  final kameraVar = secici.kameraVar;
  return showModalBottomSheet<FotografKaynagi>(
    context: context,
    showDragHandle: true,
    useRootNavigator: true,
    // UI-403: küçük ekran + büyük yazıda yükseklik 9/16 sınırına takılmasın;
    // içerik sığmazsa kaydırılır.
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(Kose.kLg)),
    ),
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Bosluk.b4,
                0,
                Bosluk.b4,
                Bosluk.b2,
              ),
              child: Semantics(
                header: true,
                child: Text(
                  baslik,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ),
            if (kameraVar)
              ListTile(
                minTileHeight: 56,
                leading: const Icon(Icons.photo_camera_outlined),
                title: const Text(Metinler.kameraIleCek),
                onTap: () => Navigator.of(context).pop(FotografKaynagi.kamera),
              ),
            ListTile(
              minTileHeight: 56,
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text(Metinler.galeridenSec),
              onTap: () => Navigator.of(context).pop(FotografKaynagi.galeri),
            ),
            const SizedBox(height: Bosluk.b2),
          ],
        ),
      ),
    ),
  );
}

Future<void> _izinSor(
  BuildContext context,
  FotografSecici secici,
  String baslik,
  String aciklama,
) async {
  final ayarlar = await showDialog<bool>(
    context: context,
    builder: (context) => OnayDiyalogu(
      baslik: baslik,
      icerik: [aciklama],
      onayMetni: Metinler.ayarlariAc,
    ),
  );
  if (ayarlar == true) {
    try {
      await secici.ayarlariAc();
    } catch (_) {
      // Ayarlar açılamazsa yapılacak bir şey yok.
    }
  }
}
