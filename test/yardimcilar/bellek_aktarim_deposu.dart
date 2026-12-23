import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/rendering.dart' show Rect;

import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/features/aktarim/aktarim_saglayicilari.dart';
import 'package:renk_recetesi/features/aktarim/veri/aktarim_deposu.dart';
import 'package:renk_recetesi/features/aktarim/veri/disa_aktarma.dart';
import 'package:renk_recetesi/features/aktarim/veri/ice_aktarma.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme_deposu.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf_deposu.dart';
import 'package:renk_recetesi/features/olcumler/veri/olcum.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment_deposu.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';
import 'package:renk_recetesi/features/receteler/veri/recete_deposu.dart';

import 'bellek_recete_deposu.dart';

/// Bellekteki depolar üzerinde [AktarimDeposu] (widget testleri). İşlem
/// (transaction) yoktur; gerçek tek işlem davranışı Drift testindedir.
class BellekAktarimDeposu implements AktarimDeposu {
  BellekAktarimDeposu({
    required this.pigmentler,
    required this.bazlar,
    required this.receteler,
    this.fotograflar,
  });

  final PigmentDeposu pigmentler;
  final BazMalzemeDeposu bazlar;
  final ReceteDeposu receteler;
  final FotografDeposu? fotograflar;

  /// `true` ise `ekle` hata atar (geri alma senaryosu).
  bool ekleHatasi = false;

  /// Verilirse `ekle` bu tamamlanana dek bekler (ekleme sürerken durumu).
  Completer<void>? ekleBekle;

  /// `true` ise `yedekVerisi` hata atar.
  bool yedekHatasi = false;

  /// Ölçümler [BellekReceteDeposu]'nda durur; başka depoda ölçüm yoktur.
  Future<List<CihazOlcum>> _olcumler() async {
    final depo = receteler;
    if (depo is! BellekReceteDeposu) return const [];
    return [
      for (final r in await _tumReceteler())
        ...await depo.olcumleriIzle(r.recete.id).first,
    ];
  }

  Future<List<ReceteDetayi>> _tumReceteler() async =>
      [...await receteler.izle().first, ...await receteler.arsivIzle().first];

  @override
  Future<MevcutKayitlar> mevcutKayitlar() async => MevcutKayitlar(
        bazlar: {
          for (final b in await bazlar.listele(arsivlilerDahil: true))
            b.kod: MevcutKayit(b.id, arsivli: b.arsivlendi),
        },
        pigmentler: {
          for (final p in await pigmentler.listele(arsivlilerDahil: true))
            p.kod: MevcutKayit(p.id, arsivli: p.arsivlendi),
        },
        receteler: {
          for (final r in await _tumReceteler())
            r.recete.kod:
                MevcutKayit(r.recete.id, arsivli: r.recete.arsivlendi),
        },
        olcumler: {
          for (final o in await _olcumler())
            olcumImzasi(
              (await receteler.getir(o.receteId))!.recete.kod,
              o.lab,
              o.kosullar,
              o.tarih,
              dalgaBoyu: o.reflektans != null,
            ),
        },
      );

  @override
  Future<EklemeSonucu> ekle(OkunanVeri veri, {DateTime? simdi}) async {
    if (ekleHatasi) throw StateError('ekleme hatası');
    await ekleBekle?.future;
    final mevcut = await mevcutKayitlar();
    final plan = dogrula(veri, mevcut, simdi: simdi ?? DateTime.now()).plan;
    final bazId = {for (final e in mevcut.bazlar.entries) e.key: e.value.id};
    final pigmentId = {
      for (final e in mevcut.pigmentler.entries) e.key: e.value.id,
    };
    final receteId = {
      for (final e in mevcut.receteler.entries) e.key: e.value.id,
    };
    final arsiv = <Future<void> Function()>[];
    for (final p in plan.bazlar) {
      final b = await bazlar.ekle(p.girdi);
      bazId[b.kod] = b.id;
      if (p.arsiv) arsiv.add(() => bazlar.arsivle(b.id));
    }
    for (final p in plan.pigmentler) {
      final y = await pigmentler.ekle(p.girdi);
      pigmentId[y.kod] = y.id;
      if (p.arsiv) arsiv.add(() => pigmentler.arsivle(y.id));
    }
    for (final p in plan.receteler) {
      final g = p.girdi;
      final r = await receteler.ekle(ReceteGirdisi(
        kod: g.kod,
        renkAdi: g.renkAdi,
        renkAilesi: g.renkAilesi,
        bazMalzemeId: bazId[p.bazKod]!,
        numuneKalinligiMm: g.numuneKalinligiMm,
        durum: g.durum,
        musteri: g.musteri,
        tarih: g.tarih,
        notlar: g.notlar,
        kalemler: [
          for (final k in p.kalemler)
            ReceteKalemGirdisi(
              pigmentId: pigmentId[k.pigmentKod]!,
              oranPhr: k.oranPhr,
            ),
        ],
      ));
      receteId[g.kod] = r.recete.id;
      if (p.arsiv) arsiv.add(() => receteler.arsivle(r.recete.id));
    }
    for (final o in plan.olcumler) {
      (receteler as BellekReceteDeposu).olcumYaz(
        receteId[o.receteKod]!,
        o.girdi,
        gecerli: o.gecerli,
      );
    }
    for (final a in arsiv) {
      await a();
    }
    return EklemeSonucu(
      pigment: plan.pigmentler.length,
      baz: plan.bazlar.length,
      recete: plan.receteler.length,
      kalem: plan.kalemSayisi,
      olcum: plan.olcumler.length,
    );
  }

  @override
  Future<YedekVerisi> yedekVerisi() async {
    if (yedekHatasi) throw StateError('yedek hatası');
    final tum = await _tumReceteler();
    final fotolar = await fotograflar?.anaFotolariIzle().first ?? const {};
    return YedekVerisi(
      pigmentler: await pigmentler.listele(arsivlilerDahil: true),
      bazlar: await bazlar.listele(arsivlilerDahil: true),
      receteler: [for (final r in tum) r.recete],
      kalemler: [
        for (final r in tum)
          for (final k in r.kalemler)
            YedekKalemi(
              receteId: r.recete.id,
              pigmentId: k.pigment.id,
              oranPhr: k.oranPhr,
              sira: k.sira,
            ),
      ],
      olcumler: await _olcumler(),
      anaFotoLablari: <String, Lab>{
        for (final e in fotolar.entries)
          if (e.value.duzeltme is! DuzeltmeOkunamadi) e.key: e.value.fotoLab,
      },
    );
  }

  @override
  Stream<YedekSayilari> sayilariIzle() async* {
    final tum = await _tumReceteler();
    yield YedekSayilari(
      pigment: (await pigmentler.listele(arsivlilerDahil: true)).length,
      baz: (await bazlar.listele(arsivlilerDahil: true)).length,
      recete: tum.length,
      kalem: tum.fold(0, (t, r) => t + r.kalemler.length),
      olcum: (await _olcumler()).length,
    );
  }
}

/// Sırayla verilen seçimleri döndüren sahte dosya seçici (`null` = iptal).
class SahteDosyaSecici implements DosyaSecici {
  SahteDosyaSecici([List<List<SecilenDosya>?>? secimler])
      : secimler = [...?secimler];

  final List<List<SecilenDosya>?> secimler;
  int cagri = 0;

  /// `true` ise `sec` hata atar (izin, okuma hatası).
  bool hata = false;

  @override
  Future<List<SecilenDosya>?> sec() async {
    cagri++;
    if (hata) throw StateError('seçici hatası');
    return secimler.isEmpty ? null : secimler.removeAt(0);
  }
}

/// Paylaşılan dosyaları kaydeden sahte paylaşıcı.
class SahteDosyaPaylasici implements DosyaPaylasici {
  SahteDosyaPaylasici({this.sonuc = PaylasimSonucu.paylasildi});

  PaylasimSonucu sonuc;
  bool hata = false;
  final List<(String ad, Uint8List bayt, String mime)> paylasilanlar = [];

  @override
  Future<PaylasimSonucu> paylas(
    String ad,
    Uint8List bayt, {
    required String mime,
    Rect? konum,
  }) async {
    if (hata) throw StateError('paylaşım hatası');
    paylasilanlar.add((ad, bayt, mime));
    return sonuc;
  }
}

/// Testlerde yedek ZIP'i aynı iş parçacığında hazırlanır.
Future<Uint8List> senkronYedek(YedekVerisi veri, DateTime simdi) async =>
    yedekZipUret(veri, simdi);
