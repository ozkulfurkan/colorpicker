// Backend K3 test turu (docs/test-raporlari/backend-k3-2026-12-06.md).
//
// - Foto L*a*b*'nin uçtan uca sayısal doğruluğu: PNG/JPEG → hazırlama →
//   bölge ve zemin örneği → tek referans düzeltmesi → fotoLab. Beklenen
//   değerler bağımsız olarak python3/numpy ile hesaplandı (IEC 61966-2-1
//   aktarım işlevi, aynı matris, CIE ε/κ); JPEG nicemlemesi için ΔE00 < 1.
// - Display P3 PNG'nin uçtan uca sonucu (P3 → sRGB matrisi python ile
//   birincillerden yeniden türetildi, en büyük fark 5e-8).
// - Ölçekli JPEG çözmede EXIF yönü, 16 bit PNG.
// - Kayıtlı ham değer + düzeltme bilgisinden Foto L*a*b*'nin yeniden
//   hesaplanabilmesi (B13 gerekçesi), iki depoda.
// - K2½: kalem silme yolunun 500'lük parçalara bölünmesi (> 500 kalem).
// - Açık bulgular `skip` ile (B-5xx); açılınca kırmızıdır.

import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'package:renk_recetesi/core/foto/fotograf_hazirlama.dart';
import 'package:renk_recetesi/core/foto/fotograf_pikselleri.dart';
import 'package:renk_recetesi/core/foto/renk_profili.dart';
import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/veri/veritabani.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/drift_baz_malzeme_deposu.dart';
import 'package:renk_recetesi/features/fotograflar/fotograf_saglayicilari.dart';
import 'package:renk_recetesi/features/fotograflar/veri/drift_fotograf_deposu.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf_deposu.dart';
import 'package:renk_recetesi/features/pigmentler/veri/drift_pigment_deposu.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';
import 'package:renk_recetesi/features/receteler/veri/drift_recete_deposu.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';
import 'package:renk_recetesi/features/receteler/veri/recete_deposu.dart';

import '../yardimcilar/bellek_baz_malzeme_deposu.dart';
import '../yardimcilar/bellek_fotograf_deposu.dart';
import '../yardimcilar/bellek_pigment_deposu.dart';
import '../yardimcilar/bellek_recete_deposu.dart';
import '../yardimcilar/icc_profili.dart';

final DateTime _simdi = DateTime.utc(2026, 12, 6, 9);

/// Sol yarı zemin, sağ yarı numune; PNG (kayıpsız girdi).
Uint8List _ikiYari(List<int> zemin, List<int> numune,
    {int gen = 1200, int yuk = 800}) {
  final g = img.Image(width: gen, height: yuk);
  img.fillRect(g,
      x1: 0,
      y1: 0,
      x2: gen ~/ 2 - 1,
      y2: yuk - 1,
      color: img.ColorRgb8(zemin[0], zemin[1], zemin[2]));
  img.fillRect(g,
      x1: gen ~/ 2,
      y1: 0,
      x2: gen - 1,
      y2: yuk - 1,
      color: img.ColorRgb8(numune[0], numune[1], numune[2]));
  return img.encodePng(g);
}

const _numuneBolgesi = NumuneBolgesi(x: 0.65, y: 0.3, gen: 0.2, yuk: 0.3);

void _labYakin(Lab gercek, List<double> beklenen, {double esik = 1}) {
  final d = deltaE2000(gercek, Lab(beklenen[0], beklenen[1], beklenen[2]));
  expect(d, lessThan(esik), reason: '$gercek ≠ $beklenen (ΔE00 $d)');
}

ReferansDuzeltmesi _gecerli(ReferansSonucu s) => switch (s) {
      ReferansGecerli(:final duzeltme) => duzeltme,
      ReferansHatali(:final hata) => fail('beklenmeyen hata: $hata'),
    };

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  group('Foto L*a*b* uçtan uca (python ile bağımsız hesap)', () {
    // python3: sRGB (180,60,40) → L 42,9005 a 47,5413 b 38,3420.
    const hamBeklenen = [42.9005, 47.5413, 38.3420];

    FotografPikselleri hazirla(Uint8List girdi) =>
        FotografPikselleri.coz(fotografiHazirla(girdi, simdi: _simdi).bayt);

    test('düzeltmesiz: bölge ortalaması bağımsız hesapla eşleşir', () {
      final p = hazirla(_ikiYari([232, 226, 208], [180, 60, 40]));
      final s = p.bolgeyiOrnekle(_numuneBolgesi);
      _labYakin(fotoLab(s.ortalama), hamBeklenen);
      expect(s.uyari, isNull);
    });

    test('beyaz zemin (232,226,208) → hedef L*95: python ile eşleşir', () {
      final p = hazirla(_ikiYari([232, 226, 208], [180, 60, 40]));
      final z = p.zeminOrnegi(x: 0.25, y: 0.5);
      final d = _gecerli(ReferansDuzeltmesi.tekReferansKur(
        zemin: z.ortalama,
        tur: ZeminTuru.beyaz,
        zeminDoymusOran: z.doymusOran,
      ));
      // Düzeltilmiş zemin tam hedefte (nötr, L*95).
      final zLab = d.uygula(z.ortalama).lab;
      expect(zLab.l, closeTo(95, 1e-6));
      expect(zLab.a, closeTo(0, 1e-6));
      expect(zLab.b, closeTo(0, 1e-6));
      // python3: L 44,9067 a 48,2946 b 36,4853.
      final s = p.bolgeyiOrnekle(_numuneBolgesi);
      _labYakin(fotoLab(s.ortalama, duzeltme: d), [44.9067, 48.2946, 36.4853]);
    });

    test('gri zemin (120,118,128) → hedef L*50: python ile eşleşir', () {
      final p = hazirla(_ikiYari([120, 118, 128], [180, 60, 40]));
      final z = p.zeminOrnegi(x: 0.25, y: 0.5);
      final d = _gecerli(ReferansDuzeltmesi.tekReferansKur(
          zemin: z.ortalama, tur: ZeminTuru.gri));
      // python3: L 42,6650 a 46,6456 b 39,8571.
      final s = p.bolgeyiOrnekle(_numuneBolgesi);
      _labYakin(fotoLab(s.ortalama, duzeltme: d), [42.6650, 46.6456, 39.8571]);
    });

    test('Display P3 PNG (200,90,60) → sRGB → L*a*b* python ile eşleşir', () {
      final g = img.Image(width: 800, height: 600);
      img.fill(g, color: img.ColorRgb8(200, 90, 60));
      g.iccProfile = img.IccProfile(
          'ICC_PROFILE',
          img.IccProfileCompression.none,
          iccProfiliUret(birinciller: p3Birincilleri, aciklama: 'Display P3'));
      final h = fotografiHazirla(img.encodePng(g), simdi: _simdi);
      expect(h.kaynakProfil.tur, RenkProfiliTuru.displayP3);
      final s = FotografPikselleri.coz(h.bayt).bolgeyiOrnekle(
          const NumuneBolgesi(x: 0.3, y: 0.3, gen: 0.3, yuk: 0.3));
      // python3: P3 → doğrusal sRGB matrisi, sRGB 8 bit (215,7; 81,0; 48,6),
      // L 52,5731 a 51,2427 b 45,7700.
      final (r, gg, b) = s.ortalama.sekizBit;
      expect(
          (r - 216).abs() <= 1 && (gg - 81).abs() <= 1 && (b - 49).abs() <= 1,
          isTrue,
          reason: '($r, $gg, $b)');
      _labYakin(s.lab, [52.5731, 51.2427, 45.7700], esik: 0.5);
    });

    test('bölge ortalaması doğrusal ışıkta: yarı kırmızı yarı mavi', () {
      // python3: doğrusal (0,5; 0; 0,5) → L 44,5786 a 77,9686 b −48,2768.
      final bayt = Uint8List.fromList([
        for (var i = 0; i < 50; i++) ...[255, 0, 0],
        for (var i = 0; i < 50; i++) ...[0, 0, 255],
      ]);
      final s = bolgeyiAnalizEt(bayt, kanalSayisi: 3);
      _labYakin(s.lab, [44.5786, 77.9686, -48.2768], esik: 1e-3);
      expect(s.karisik, isTrue);
      // Doymuş oran %50 → önce "çok parlak".
      expect(s.uyari, BolgeUyarisi.cokParlak);
    });

    test('doymuş oran sınırı: tam %5 uyarı vermez, üstü verir', () {
      Uint8List bolge(int doymus) => Uint8List.fromList([
            for (var i = 0; i < 100; i++)
              ...(i < doymus ? [250, 120, 120] : [200, 120, 120]),
          ]);
      expect(bolgeyiAnalizEt(bolge(5), kanalSayisi: 3).cokParlak, isFalse);
      expect(bolgeyiAnalizEt(bolge(6), kanalSayisi: 3).cokParlak, isTrue);
      // 249 doymuş sayılmaz.
      final alti = Uint8List.fromList([
        for (var i = 0; i < 10; i++) ...[249, 249, 249]
      ]);
      expect(bolgeyiAnalizEt(alti, kanalSayisi: 3).doymusOran, 0);
    });

    test('ölçekli çözülen büyük JPEG\'de de EXIF yönü uygulanır', () {
      // 3400 px → 1/2 ölçekte çözülür; yön 6 (90° saat yönü).
      final g = img.Image(width: 3400, height: 2600);
      img.fillRect(g,
          x1: 0, y1: 0, x2: 1699, y2: 2599, color: img.ColorRgb8(255, 0, 0));
      img.fillRect(g,
          x1: 1700, y1: 0, x2: 3399, y2: 2599, color: img.ColorRgb8(0, 0, 255));
      g.exif.imageIfd.orientation = 6;
      final h = fotografiHazirla(img.encodeJpg(g), simdi: _simdi);
      expect(h.yukseklik, 1600);
      expect(h.genislik, lessThan(h.yukseklik));
      final p = FotografPikselleri.coz(h.bayt);
      final ust = p.bolgeyiOrnekle(
          const NumuneBolgesi(x: 0.4, y: 0.1, gen: 0.2, yuk: 0.2));
      final alt = p.bolgeyiOrnekle(
          const NumuneBolgesi(x: 0.4, y: 0.7, gen: 0.2, yuk: 0.2));
      expect(ust.ortalama.sekizBit.$1, greaterThan(240));
      expect(alt.ortalama.sekizBit.$3, greaterThan(240));
    });

    test('16 bit PNG 8 bite doğru ölçeklenir', () {
      final g = img.Image(width: 600, height: 500, format: img.Format.uint16);
      for (final p in g) {
        p
          ..r = 0x8080
          ..g = 0x4040
          ..b = 0xC0C0;
      }
      final p = hazirla(img.encodePng(g));
      final (r, gg, b) = p
          .bolgeyiOrnekle(
              const NumuneBolgesi(x: 0.2, y: 0.2, gen: 0.5, yuk: 0.5))
          .ortalama
          .sekizBit;
      expect((r - 128).abs(), lessThanOrEqualTo(1));
      expect((gg - 64).abs(), lessThanOrEqualTo(1));
      expect((b - 192).abs(), lessThanOrEqualTo(1));
    });
  });

  group('Zemin doğrulaması', () {
    test('B-501: renkli (nötr olmayan) zemin "beyaz zemin" olarak reddedilir',
        () {
      // Sarı numuneye dokunulup "Beyaz zemin" seçildiğinde (L* 87, b* 75):
      // mavi kanal kazancı ×19,4 olur; nötr gri (128) numune python3 ile
      // L 62,3 a 25,8 b −58,5 (canlı mavi) çıkar.
      final sonuc = ReferansDuzeltmesi.tekReferansKur(
        zemin: Srgb.sekizBit(240, 220, 60),
        tur: ZeminTuru.beyaz,
      );
      expect(sonuc, isA<ReferansHatali>());
      expect((sonuc as ReferansHatali).hata, ReferansHatasi.zeminUyumsuz);
      // Kroma sınırı (C*ab 12) çevresi: açık krem zemin kabul, belirgin
      // sarımsı zemin ret.
      expect(
          ReferansDuzeltmesi.tekReferansKur(
              zemin: Srgb.sekizBit(232, 226, 208), tur: ZeminTuru.beyaz),
          isA<ReferansGecerli>());
      expect(
          ReferansDuzeltmesi.tekReferansKur(
              zemin: Srgb.sekizBit(235, 225, 180), tur: ZeminTuru.beyaz),
          isA<ReferansHatali>());
    });

    test('B-502: "Gri zemin" seçilip beyaz zemine dokunulursa reddedilir', () {
      // Beyaz zemin (242) gri hedefe (L*50) çekilir; (180,60,40) numune
      // python3 ile L 42,9 → 18,9 olur.
      final sonuc = ReferansDuzeltmesi.tekReferansKur(
        zemin: Srgb.sekizBit(242, 242, 242),
        tur: ZeminTuru.gri,
      );
      expect(sonuc, isA<ReferansHatali>());
      expect((sonuc as ReferansHatali).hata, ReferansHatasi.zeminUyumsuz);
      // L* ≈ 74 gri kabul (sınır 75).
      expect(
          ReferansDuzeltmesi.tekReferansKur(
              zemin: Srgb.sekizBit(181, 181, 181), tur: ZeminTuru.gri),
          isA<ReferansGecerli>());
    });

    test('mevcut alt sınırlar: beyaz L*<60, gri L*<20, doymuş zemin', () {
      ReferansHatasi? hata(ReferansSonucu s) =>
          s is ReferansHatali ? s.hata : null;
      // L* ≈ 59,6 / 60,6 civarı griler.
      expect(
          hata(ReferansDuzeltmesi.tekReferansKur(
              zemin: Srgb.sekizBit(143, 143, 143), tur: ZeminTuru.beyaz)),
          ReferansHatasi.zeminCokKoyu);
      expect(
          hata(ReferansDuzeltmesi.tekReferansKur(
              zemin: Srgb.sekizBit(146, 146, 146), tur: ZeminTuru.beyaz)),
          isNull);
      expect(
          hata(ReferansDuzeltmesi.tekReferansKur(
              zemin: Srgb.sekizBit(45, 45, 45), tur: ZeminTuru.gri)),
          ReferansHatasi.zeminCokKoyu);
      expect(
          hata(ReferansDuzeltmesi.tekReferansKur(
              zemin: Srgb.sekizBit(250, 200, 200), tur: ZeminTuru.beyaz)),
          ReferansHatasi.zeminCokParlak);
      expect(
          hata(ReferansDuzeltmesi.tekReferansKur(
              zemin: Srgb.sekizBit(230, 230, 230),
              tur: ZeminTuru.beyaz,
              zeminDoymusOran: 0.051)),
          ReferansHatasi.zeminCokParlak);
    });
  });

  test('Foto L*a*b* gösterimi yarımda yukarı yuvarlar', () {
    // python3: 0,05…99,95 aralığındaki bütün x,x5 değerlerinde v*10 ≥ n,5.
    expect(labSayiYaz(1.45), '1,5');
    expect(labSayiYaz(-1.45), '−1,5');
    expect(labSayiYaz(-0.04), '0,0');
  });

  group('Kayıtlı değerlerden yeniden hesap (B13)', () {
    final uygulamalar = <String,
        Future<(ReceteDeposu, FotografDeposu, String, Veritabani?)> Function()>{
      'Drift': () async {
        final db = Veritabani(NativeDatabase.memory());
        final bazId = (await DriftBazMalzemeDeposu(db).listele()).first.id;
        return (
          DriftReceteDeposu(db, saat: () => _simdi) as ReceteDeposu,
          DriftFotografDeposu(db, saat: () => _simdi) as FotografDeposu,
          bazId,
          db,
        );
      },
      'Bellek': () async {
        final bazlar = BellekBazMalzemeDeposu();
        final r = BellekReceteDeposu(
            pigmentler: BellekPigmentDeposu(),
            bazlar: bazlar,
            saat: () => _simdi);
        final baz = await bazlar.ekle(
            BazMalzemeGirdisi(kod: 'TPR', ad: 'TPR', tip: BazMalzemeTipi.tpr));
        return (
          r as ReceteDeposu,
          BellekFotografDeposu(receteler: r, saat: () => _simdi)
              as FotografDeposu,
          baz.id,
          null,
        );
      },
    };

    uygulamalar.forEach((ad, kur) {
      test('$ad: ham + zemin bilgisinden aynı Foto L*a*b* çıkar', () async {
        final (receteler, depo, bazId, db) = await kur();
        addTearDown(() async => db?.close());
        final recete = await receteler.ekle(ReceteGirdisi(
          kod: 'R1',
          renkAdi: 'Kırmızı',
          renkAilesi: RenkAilesi.kirmizi,
          bazMalzemeId: bazId,
          kalemler: const [],
        ));
        final hazir = fotografiHazirla(_ikiYari([232, 226, 208], [180, 60, 40]),
            simdi: _simdi);
        final p = FotografPikselleri.coz(hazir.bayt);
        final z = p.zeminOrnegi(x: 0.25, y: 0.5);
        final s = p.bolgeyiOrnekle(_numuneBolgesi);
        final d = _gecerli(ReferansDuzeltmesi.tekReferansKur(
            zemin: z.ortalama, tur: ZeminTuru.beyaz));
        Srgb kirp(Srgb c) =>
            Srgb(c.r.clamp(0, 1), c.g.clamp(0, 1), c.b.clamp(0, 1));
        final f = await depo.ekle(FotografGirdisi(
          receteId: recete.recete.id,
          dosya: hazir,
          bolge: _numuneBolgesi,
          duzeltme: ZeminDuzeltmesi(
            tur: ZeminTuru.beyaz,
            zemin: ReferansNoktasi(x: 0.25, y: 0.5, rgb: kirp(z.ortalama)),
          ),
          hamOrtalama: kirp(s.ortalama),
          fotoLab: fotoLab(s.ortalama, duzeltme: d),
        ));
        final okunan = (await depo.tekIzle(f.id).first)!;
        final bilgi = okunan.duzeltme as ZeminDuzeltmesi;
        final yeniden = fotoLab(
          okunan.hamOrtalama,
          duzeltme: _gecerli(ReferansDuzeltmesi.tekReferansKur(
              zemin: bilgi.zemin.rgb, tur: bilgi.tur)),
        );
        expect(deltaE2000(yeniden, okunan.fotoLab), lessThan(1e-9));
        // Baytlar aynen döner; kayıtlı JPEG yeniden ölçülünce aynı ham değer.
        final bayt = (await depo.baytGetir(f.id))!;
        expect(bayt, hazir.bayt);
        final tekrar =
            FotografPikselleri.coz(bayt).bolgeyiOrnekle(okunan.bolge);
        expect(tekrar.ortalama, s.ortalama);
        // Reçete listesi renk kutusu aynı değeri görür.
        expect((await depo.anaFotoLablariniIzle().first)[recete.recete.id],
            okunan.fotoLab);
      });
    });
  });

  group('Drift: bozuk duzeltme_bilgisi satırı', () {
    late Veritabani db;
    late DriftFotografDeposu depo;
    late String receteId;
    late String iyiId;

    setUp(() async {
      db = Veritabani(NativeDatabase.memory());
      final bazId = (await DriftBazMalzemeDeposu(db).listele()).first.id;
      receteId = (await DriftReceteDeposu(db, saat: () => _simdi).ekle(
              ReceteGirdisi(
                  kod: 'R1',
                  renkAdi: 'Mavi',
                  renkAilesi: RenkAilesi.mavi,
                  bazMalzemeId: bazId,
                  kalemler: const [])))
          .recete
          .id;
      depo = DriftFotografDeposu(db, saat: () => _simdi);
      iyiId = (await depo.ekle(FotografGirdisi(
        receteId: receteId,
        dosya: HazirFotograf(
          // Gerçek küçük JPEG (depo SOF boyutunu denetler, G-402).
          bayt: img.encodeJpg(img.Image(width: 16, height: 12)),
          genislik: 16,
          yukseklik: 12,
          cekimTarihi: DateTime.utc(2026, 12, 1),
          cekimTarihiExiften: true,
        ),
        bolge: _numuneBolgesi,
        duzeltme: const Duzeltmesiz(),
        hamOrtalama: const Srgb(0.2, 0.3, 0.4),
        fotoLab: const Lab(30, 1, -10),
      )))
          .id;
      // Senkronizasyon/elle düzenleme ile gelmiş bozuk JSON'lu satır.
      await db.customStatement(
        'INSERT INTO fotograf (id, recete_id, cekim_tarihi, bolge_x, bolge_y, '
        'bolge_gen, bolge_yuk, duzeltme_bilgisi, ham_r, ham_g, ham_b, foto_l, '
        'foto_a, foto_b, arsivlendi, olusturma_zamani, guncelleme_zamani) '
        "VALUES ('bozuk', ?, '2026-12-01T00:00:00.000Z', 0.1, 0.1, 0.2, 0.2, "
        "'{\"v\":2}', 0.5, 0.5, 0.5, 50, 0, 0, 0, "
        "'2026-12-01T00:00:00.000Z', '2026-12-01T00:00:00.000Z')",
        [receteId],
      );
    });

    tearDown(() => db.close());

    test('B-503: tek bozuk satır reçetenin bütün fotoğraf listesini düşürmez',
        () async {
      final liste = await depo.receteFotograflariniIzle(receteId).first;
      expect(liste.map((f) => f.id), contains(iyiId));
      final bozuk = liste.singleWhere((f) => f.id == 'bozuk');
      expect(bozuk.duzeltme, const DuzeltmeOkunamadi('{"v":2}'));
      expect(bozuk.duzeltme.gecerliMi, isFalse);
      expect(duzeltmeEtiketi(bozuk.duzeltme), Metinler.duzeltmeOkunamadi);
      expect(bozuk.fotoLab, const Lab(50, 0, 0));
    });

    test('bozuk satır yalnız ana fotoğraf haritasını etkilemez', () async {
      // anaFotoLablariniIzle JSON okumaz: harita yine gelir.
      final harita = await depo.anaFotoLablariniIzle().first;
      expect(harita[receteId], const Lab(30, 1, -10));
    });
    test('K4: anaFotolariIzle bozuk düzeltmeyi "okunamadı" verir, düşmez',
        () async {
      // Bozuk satırı ana yap (doğrudan SQL; depo arşivsiz olanı kabul eder).
      await depo.anaYap('bozuk');
      final harita = await depo.anaFotolariIzle().first;
      expect(harita[receteId]!.fotografId, 'bozuk');
      expect(harita[receteId]!.duzeltme, const DuzeltmeOkunamadi('{"v":2}'));
      expect(harita[receteId]!.fotoLab, const Lab(50, 0, 0));
      await depo.anaYap(iyiId);
      expect((await depo.anaFotolariIzle().first)[receteId]!.duzeltme,
          const Duzeltmesiz());
    });
  });

  group('K2½: IN sorgusu parçalama (Drift, > 500 kalem)', () {
    late Veritabani db;
    late DriftReceteDeposu receteler;
    late List<Pigment> pigmentler;
    late String bazId;

    setUp(() async {
      db = Veritabani(NativeDatabase.memory());
      receteler = DriftReceteDeposu(db, saat: () => _simdi);
      bazId = (await DriftBazMalzemeDeposu(db).listele()).first.id;
      final pd = DriftPigmentDeposu(db);
      pigmentler = [
        for (var i = 0; i < 1201; i++)
          await pd.ekle(PigmentGirdisi(
            kod: 'P$i',
            ad: 'Pigment $i',
            renkAilesi: RenkAilesi.mavi,
            tip: PigmentTipi.toz,
          )),
      ];
    });

    tearDown(() => db.close());

    ReceteGirdisi girdi(Iterable<Pigment> ps) => ReceteGirdisi(
          kod: 'COK',
          renkAdi: 'Çok kalemli',
          renkAilesi: RenkAilesi.mavi,
          bazMalzemeId: bazId,
          kalemler: [
            for (final p in ps)
              ReceteKalemGirdisi(pigmentId: p.id, oranPhr: 0.001),
          ],
        );

    test('1201 kalem eklenir; 1198\'i silinip 3 kalır (silme 3 parça)',
        timeout: const Timeout(Duration(minutes: 3)), () async {
      final r = await receteler.ekle(girdi(pigmentler));
      expect(r.kalemler, hasLength(1201));
      final kalan = [pigmentler[0], pigmentler[600], pigmentler[1200]];
      final eskiIdler = {
        for (final k in r.kalemler)
          if (kalan.any((p) => p.id == k.pigment.id)) k.pigment.id: k.id,
      };
      final g = await receteler.guncelle(r.recete.id, girdi(kalan));
      expect(g.kalemler.map((k) => k.pigment.id), kalan.map((p) => p.id));
      // Kalan kalemler kimliğini korur.
      for (final k in g.kalemler) {
        expect(k.id, eskiIdler[k.pigment.id]);
      }
      final sayi = (await db.select(db.receteKalemTablosu).get()).length;
      expect(sayi, 3);
    });

    test('1201 kalemin hepsi silinir (boş reçete)',
        timeout: const Timeout(Duration(minutes: 3)), () async {
      final r = await receteler.ekle(girdi(pigmentler));
      final g = await receteler.guncelle(r.recete.id, girdi(const []));
      expect(g.kalemler, isEmpty);
      expect((await db.select(db.receteKalemTablosu).get()).length, 0);
    });
  });
}
