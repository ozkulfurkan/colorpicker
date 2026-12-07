import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/core/bulut/supabase_istemcisi.dart';
import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/core/veri/girdi_sinirlari.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_saglayicilari.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf.dart';
import 'package:renk_recetesi/features/oneri/veri/recete_onerisi.dart';
import 'package:renk_recetesi/features/receteler/recete_saglayicilari.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';
import 'package:renk_recetesi/features/receteler/veri/recete_hesaplari.dart';
import 'package:renk_recetesi/features/renk_bul/renk_bul_saglayicilari.dart';
import 'package:renk_recetesi/features/renk_bul/sonuc_satiri.dart';
import 'package:renk_recetesi/features/renk_bul/veri/renk_bul.dart';

/// Önerinin girdisi (TASARIM 12): hedef (Renk bul araması) ve seçilen baz.
/// Yalnız bellektedir (11.5 ile aynı aile); adrese yazılmaz.
final class OneriSecimi {
  const OneriSecimi({required this.arama, required this.baz});

  final RenkBulAramasi arama;
  final BazMalzeme baz;
}

final oneriSecimiProvider =
    NotifierProvider<OneriSecimiDenetcisi, OneriSecimi?>(
  OneriSecimiDenetcisi.new,
);

class OneriSecimiDenetcisi extends Notifier<OneriSecimi?> {
  @override
  OneriSecimi? build() {
    ref.watch(oturumKullanicisiProvider); // çıkışta sıfırlanır
    return null;
  }

  void koy(OneriSecimi secim) => state = secim;

  void temizle() => state = null;
}

/// "Reçete olarak kaydet" ile açılan formun ön değerleri ve notları
/// (TASARIM 12.4). Yalnız bellekte; form açılırken okunur.
final class OneriFormu {
  const OneriFormu({required this.degerler, required this.notlar});

  final OneriFormDegerleri degerler;
  final String notlar;
}

final oneriFormuProvider = NotifierProvider<OneriFormuDenetcisi, OneriFormu?>(
  OneriFormuDenetcisi.new,
);

class OneriFormuDenetcisi extends Notifier<OneriFormu?> {
  @override
  OneriFormu? build() {
    ref.watch(oturumKullanicisiProvider); // çıkışta sıfırlanır
    return null;
  }

  void koy(OneriFormu form) => state = form;

  void temizle() => state = null;
}

/// Öneri motorunun girdisi: arşivsiz reçeteler ve ana fotoğraflar. Biri
/// hata verirse hata, biri yükleniyorsa yükleniyor.
typedef OneriVerisi = ({
  List<ReceteDetayi> receteler,
  Map<String, AnaFotoOzeti> anaFotolar,
});

final oneriVerisiProvider = Provider.autoDispose<AsyncValue<OneriVerisi>>(
  (ref) {
    final receteler = ref.watch(etkinRecetelerProvider);
    final fotolar = ref.watch(anaFotolarProvider);
    for (final kaynak in <AsyncValue<Object>>[receteler, fotolar]) {
      if (kaynak case AsyncError(:final error, :final stackTrace)) {
        return AsyncError(error, stackTrace);
      }
    }
    if (!receteler.hasValue || !fotolar.hasValue) return const AsyncLoading();
    return AsyncData((
      receteler: receteler.requireValue,
      anaFotolar: fotolar.requireValue,
    ));
  },
);

/// Baz kimliği → uygun aday reçete sayısı (baz seçimi alt sayfası, 12.2).
final oneriAdaySayilariProvider =
    Provider.autoDispose<AsyncValue<Map<String, int>>>(
  (ref) => ref.watch(oneriVerisiProvider).whenData(
        (v) => oneriAdaySayilari(
          receteler: v.receteler,
          anaFotolar: v.anaFotolar,
        ),
      ),
);

/// Güven düzeyinin sözcüğü ve açıklaması (TASARIM 12.3).
String guvenSozcugu(OneriGuveni g) => switch (g) {
      OneriGuveni.iyi => Metinler.guvenIyi,
      OneriGuveni.orta => Metinler.guvenOrta,
      OneriGuveni.dusuk => Metinler.guvenDusuk,
    };

String guvenAciklamasi(OneriGuveni g) => switch (g) {
      OneriGuveni.iyi => Metinler.guvenIyiAciklama,
      OneriGuveni.orta => Metinler.guvenOrtaAciklama,
      OneriGuveni.dusuk => Metinler.guvenDusukAciklama,
    };

/// Önerili formun notları (TASARIM 12.4): beş satırlık kalıp; en çok
/// [GirdiSinirlari.notlarEnCok] karakter.
String oneriNotuOlustur(
  ReceteOnerisi oneri,
  RenkBulAramasi arama,
  DateTime bugun,
) {
  String iki(int s) => s.toString().padLeft(2, '0');
  final tarih = '${iki(bugun.day)}.${iki(bugun.month)}.${bugun.year}';
  final hedefKaynak = arama.kaynak == HedefKaynagi.elle
      ? Metinler.hedefElleGirildi
      : '${Metinler.hedefFotograftan}, ${switch (arama.zemin) {
          ZeminTuru.beyaz => Metinler.beyazZemineGoreDuzeltildi,
          ZeminTuru.gri => Metinler.griZemineGoreDuzeltildi,
          null => Metinler.duzeltmesiz,
        }.toLowerCase()}';
  final yuzdeler = oneri.kaynakYuzdeleri;
  final kaynaklar = oneri.agirlikliKaynaklar;
  final metin = Metinler.oneriNotu(
    tarih: tarih,
    hedefLab: fotoLabYaz(arama.lab),
    hedefKaynak: hedefKaynak,
    tahminiLab: fotoLabYaz(oneri.tahminiLab),
    deltaE: deltaESayisi(oneri.tahminiDeltaE),
    guvenDuzeyi: guvenSozcugu(oneri.guven),
    disDeger: oneri.disDeger,
    kaynaklar: [
      for (var i = 0; i < kaynaklar.length; i++)
        '${kaynaklar[i].detay.recete.kod} ${Metinler.yuzde(yuzdeler[i])}',
    ],
    arsivliler: [
      for (final k in oneri.arsivliCikarilan)
        '${k.pigment.kod} ${phrYaz(k.oranPhr)} ${Metinler.phr}',
    ],
  );
  return metin.length <= GirdiSinirlari.notlarEnCok
      ? metin
      : metin.substring(0, GirdiSinirlari.notlarEnCok);
}
