import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/features/aktarim/veri/aktarim_bicimi.dart';
import 'package:renk_recetesi/features/aktarim/veri/disa_aktarma.dart';
import 'package:renk_recetesi/features/aktarim/veri/csv.dart';
import 'package:renk_recetesi/features/aktarim/veri/ice_aktarma.dart';
import 'package:renk_recetesi/features/aktarim/veri/zip.dart';

final _simdi = DateTime(2026, 12, 7, 10);

SecilenDosya _d(String ad, String metin) =>
    SecilenDosya(ad, Uint8List.fromList(utf8.encode(metin)));

const _pigmentBaslik =
    'kod;ad;renk_ailesi;tip;tedarikci;kg_fiyati;stokta;isi_dayanimi_c;notlar;arsivlendi';
const _receteBaslik = 'kod;renk_adi;renk_ailesi;baz_kod;durum;musteri;tarih;'
    'numune_kalinligi_mm;notlar;arsivlendi';
const _kalemBaslik = 'recete_kod;pigment_kod;oran_phr';

final _bosUygulama = MevcutKayitlar(
  bazlar: {
    'TPR': const MevcutKayit('b-tpr', arsivli: false),
    'PVC-MIK': const MevcutKayit('b-pvc', arsivli: false),
    'ESKI': const MevcutKayit('b-eski', arsivli: true),
  },
);

OnIzleme _on(List<SecilenDosya> d, [MevcutKayitlar? m]) =>
    dogrula(dosyalariOku(d), m ?? _bosUygulama, simdi: _simdi);

List<String> _hatalar(OnIzleme o) => [
      for (final r in o.hatalar)
        '${r.dosya}:${r.satir}:${r.sutun ?? '-'}:${r.neden}',
    ];

void main() {
  group('dosyalariOku', () {
    test('tür başlıktan tanınır; satır sayısı; dosya adı önemsiz', () {
      final v = dosyalariOku([
        _d('pigmentler 2.csv', '$_pigmentBaslik\nP1;A;Beyaz;Toz;;;;;;\n\n'),
        _d('x.csv', '$_kalemBaslik\nR1;P1;1'),
      ]);
      expect(v.dosyalar.map((d) => d.tur),
          [DosyaTuru.pigmentler, DosyaTuru.recetePigmentleri]);
      expect(v.dosyalar.first.satirSayisi, 1);
      expect(v.dosya(DosyaTuru.pigmentler)!.ad, 'pigmentler 2.csv');
    });

    test('dosya düzeyi hatalar', () {
      final v = dosyalariOku([
        _d('a.csv', 'x;y\n1;2'),
        _d('b.csv', 'kod;renk_adi;baz_kod\nR1;A;TPR'),
        _d('c.csv', 'kod;ad;Ad;renk_ailesi;tip'),
        _d('d.csv', '$_kalemBaslik\nR1;P1;1'),
        _d('e.csv', '$_kalemBaslik\nR2;P1;1'),
        _d('f.zip', 'PK\x03\x04bozuk'),
      ]);
      expect(v.dosyalar.map((d) => d.hata), [
        Metinler.dosyaTaninmadi,
        Metinler.sutunYok('renk_ailesi'),
        Metinler.sutunTekrar('ad'),
        null,
        Metinler.ayniTurIkiDosya,
        Metinler.zipOkunamadi,
      ]);
      expect(v.hicbiriOkunamadi, isFalse);
    });

    test('ZIP içindeki CSV\'ler "yedek.zip › ad" olarak okunur', () {
      final zip = zipYaz([
        ('pigmentler.csv', csvYaz([DosyaTuru.pigmentler.sutunlar])),
        ('receteler.csv', csvYaz([DosyaTuru.receteler.sutunlar])),
      ]);
      final v = dosyalariOku([SecilenDosya('yedek.zip', zip)]);
      expect(v.dosyalar.map((d) => d.ad),
          ['yedek.zip › pigmentler.csv', 'yedek.zip › receteler.csv']);
    });

    test(
        'ZIP girdi ve dosya adlarındaki denetim/yön karakterleri atılır '
        '(G-604)', () {
      final zip = zipYaz([
        (
          'pigment\u202Evsc.csv',
          csvYaz([DosyaTuru.pigmentler.sutunlar]),
        ),
      ]);
      final v = dosyalariOku([SecilenDosya('ye\u200Bdek\u0007.zip', zip)]);
      expect(v.dosyalar.single.ad, 'yedek.zip › pigmentvsc.csv');
    });

    test('cihaz_*, foto_* ve tanınmayan sütunlar ayrı; id sessizce yok', () {
      final o = _on([
        _d(
            'r.csv',
            'id;kod;renk_adi;renk_ailesi;baz_kod;Cihaz_L;cihaz_a;'
                'foto_l;Renk Kodu;x1;x2;x3;x4;x5\n'
                'u;R1;A;Beyaz;TPR;50;1;60;a;;;;;'),
      ]);
      expect(o.cihazSutunlari, ['cihaz_l', 'cihaz_a']);
      expect(o.fotoSutunlari, ['foto_l']);
      expect(o.taninmayanSutunlar, ['Renk Kodu', 'x1', 'x2', 'x3', 'x4', 'x5']);
      expect(
        Metinler.sutunAdlari(o.taninmayanSutunlar),
        'Renk Kodu, x1, x2, x3, x4 ve 1 sütun daha',
      );
      // Cihaz değeri plana hiç girmez.
      expect(o.plan.receteler.single.girdi.kod, 'R1');
    });
  });

  group('dogrula', () {
    test('geçerli pigment, reçete ve kalemler plana girer; sıra dosyadan', () {
      final o = _on([
        _d(
            'p.csv',
            '$_pigmentBaslik\n'
                "p1;Titan;Beyaz;Toz;'=Acme;125,50;hayır;220;\"a\nb\";evet\n"
                'P2;Kırmızı;kirmizi;masterbatch;;;;;;'),
        _d(
            'r.csv',
            '$_receteBaslik\n'
                'R1;Bej;Bej;tpr;Onaylı;Müşteri;07.12.2026;2,5;not;\n'
                'R2;Gri;Gri;PVC-MIK;;;;;;evet'),
        _d('k.csv', '$_kalemBaslik\nR1;P2;0,5\nR2;P1;1\nR1;P1;1,25'),
      ]);
      expect(_hatalar(o), isEmpty);
      expect(o.ozet[DosyaTuru.pigmentler]!.eklenecek, 2);
      expect(o.ozet[DosyaTuru.receteler]!.eklenecek, 2);
      expect(o.ozet[DosyaTuru.recetePigmentleri]!.eklenecek, 3);
      final p1 = o.plan.pigmentler.first;
      expect(p1.girdi.kod, 'P1');
      expect(p1.girdi.tedarikci, '=Acme');
      expect(p1.girdi.kgFiyati, 125.5);
      expect(p1.girdi.stokta, isFalse);
      expect(p1.girdi.isiDayanimiC, 220);
      expect(p1.girdi.notlar, 'a\nb');
      expect(p1.arsiv, isTrue);
      expect(o.plan.pigmentler.last.girdi.stokta, isTrue);
      final r1 = o.plan.receteler.first;
      expect(r1.bazKod, 'TPR');
      expect(r1.girdi.durum, ReceteDurumu.onayli);
      expect(r1.girdi.tarih, DateTime.utc(2026, 12, 7));
      expect(r1.girdi.numuneKalinligiMm, 2.5);
      expect(r1.kalemler.map((k) => k.pigmentKod), ['P2', 'P1']);
      expect(o.plan.receteler.last.girdi.durum, ReceteDurumu.deneme);
      expect(o.plan.receteler.last.arsiv, isTrue);
      expect(o.plan.kayitSayisi, 7);
    });

    test('aynı kod uygulamada varsa atlanır; kalemleri "atlanacak"', () {
      final mevcut = MevcutKayitlar(
        bazlar: _bosUygulama.bazlar,
        pigmentler: {'P1': const MevcutKayit('p1', arsivli: false)},
        receteler: {'R1': const MevcutKayit('r1', arsivli: false)},
      );
      final o = _on([
        _d('p.csv', '$_pigmentBaslik\nP1;Titan;Beyaz;Toz;;;;;;'),
        // Uygulamada olan satırın diğer hataları önemsenmez.
        _d('r.csv', '$_receteBaslik\nr1;;;YOK;;;;;;'),
        _d('k.csv', '$_kalemBaslik\nR1;P1;1\nR1;P1;0'),
      ], mevcut);
      expect(_hatalar(o), isEmpty);
      expect(o.ozet[DosyaTuru.pigmentler]!.zatenVar, 1);
      expect(o.ozet[DosyaTuru.receteler]!.zatenVar, 1);
      expect(o.ozet[DosyaTuru.recetePigmentleri]!.zatenVar, 2);
      expect(o.plan.bos, isTrue);
      expect(
        o.rapor.map((r) => (r.durum, r.neden)),
        [
          (RaporDurumu.atlandi, Metinler.csvZatenVar),
          (RaporDurumu.atlandi, Metinler.csvZatenVar),
          (RaporDurumu.atlandi, Metinler.csvReceteZatenVar),
          (RaporDurumu.atlandi, Metinler.csvReceteZatenVar),
        ],
      );
      expect(o.eklenmeyenSatirSayisi, 4);
    });

    test('alan hataları: sütun ve Excel satır numarasıyla, birden çok', () {
      final o = _on([
        _d(
            'pigmentler.csv',
            '$_pigmentBaslik\n'
                ';;Lacivert;Toz;;12.5;belki;20,5;;\n'
                'P1;A;Beyaz;Toz;;-1;;600;;\n'
                'P1;B;Beyaz;Toz;;;;;;'),
      ]);
      expect(_hatalar(o), [
        'pigmentler.csv:2:kod:${Metinler.csvBos}',
        'pigmentler.csv:2:ad:${Metinler.csvBos}',
        'pigmentler.csv:2:renk_ailesi:${Metinler.csvGecersizDeger('Lacivert', RenkAilesi.values.map(Metinler.renkAilesiAdi).join(', '))}',
        'pigmentler.csv:2:kg_fiyati:${Metinler.csvOndalikVirgul}',
        'pigmentler.csv:2:stokta:${Metinler.csvEvetHayir}',
        'pigmentler.csv:2:isi_dayanimi_c:${Metinler.csvTamSayi}',
        'pigmentler.csv:3:kg_fiyati:${Metinler.csvAralik('0', '1000000')}',
        'pigmentler.csv:3:isi_dayanimi_c:${Metinler.csvAralik('0', '500')}',
        'pigmentler.csv:4:kod:${Metinler.csvKodTekrar(3)}',
      ]);
      expect(o.ozet[DosyaTuru.pigmentler]!.hatali, 3);
      expect(o.hataliSatirSayisi, 3);
      expect(o.plan.bos, isTrue);
    });

    test('virgül ayırıcılı dosyada ondalık nokta', () {
      final o = _on([
        _d(
            'p.csv',
            'kod,ad,renk_ailesi,tip,kg_fiyati\n'
                'P1,A,Beyaz,Toz,1.5\nP2,B,Beyaz,Toz,"1,5"'),
      ]);
      expect(o.plan.pigmentler.single.girdi.kgFiyati, 1.5);
      expect(_hatalar(o), ['p.csv:3:kg_fiyati:${Metinler.csvOndalikNokta}']);
    });

    test('baz: yok, arşivde, ad yazılmış', () {
      final o = _on([
        _d(
            'r.csv',
            '$_receteBaslik\n'
                'R1;A;Beyaz;PVC-X;;;;;;\n'
                'R2;A;Beyaz;ESKI;;;;;;\n'
                'R3;A;Beyaz;PVC Mikrolayt;;;;;;'),
      ]);
      expect(_hatalar(o), [
        'r.csv:2:baz_kod:${Metinler.csvBazYok('PVC-X')}',
        'r.csv:3:baz_kod:${Metinler.csvArsivde('ESKI')}',
        'r.csv:4:baz_kod:${Metinler.csvKodKarakter}',
      ]);
    });

    test(
        'pigment satırı: pigment yok / arşivde / pigment dosyasında hatalı / '
        'tekrar / oran; reçete yok', () {
      final mevcut = MevcutKayitlar(
        bazlar: _bosUygulama.bazlar,
        pigmentler: {
          'P-ESKI': const MevcutKayit('pe', arsivli: true),
          'P-VAR': const MevcutKayit('pv', arsivli: false),
        },
      );
      final o = _on([
        _d('p.csv', '$_pigmentBaslik\nP-HATA;;Beyaz;Toz;;;;;;'),
        _d('r.csv',
            '$_receteBaslik\nR1;A;Beyaz;TPR;;;;;;\nR2;B;Beyaz;TPR;;;;;;'),
        _d(
            'k.csv',
            '$_kalemBaslik\n'
                'R1;P-YOK;1\n'
                'R1;P-ESKI;1\n'
                'R1;P-HATA;1\n'
                'R2;P-VAR;1\n'
                'R2;P-VAR;2\n'
                'R2;P-VAR;0\n'
                'R9;P-VAR;1'),
      ], mevcut);
      expect(_hatalar(o), [
        'p.csv:2:ad:${Metinler.csvBos}',
        // Reçeteler: kalemleri hatalı olduğu için.
        'r.csv:2:-:${Metinler.csvKalemHatali(2)}',
        'r.csv:3:-:${Metinler.csvKalemHatali(6)}',
        'k.csv:2:pigment_kod:${Metinler.csvPigmentYok('P-YOK')}',
        'k.csv:3:pigment_kod:${Metinler.csvArsivde('P-ESKI')}',
        'k.csv:4:pigment_kod:${Metinler.csvPigmentHatali(2)}',
        'k.csv:5:-:${Metinler.csvReceteHatali(3)}',
        'k.csv:6:pigment_kod:${Metinler.csvKalemTekrar(5)}',
        'k.csv:7:pigment_kod:${Metinler.csvKalemTekrar(5)}',
        'k.csv:7:oran_phr:${Metinler.csvSifirdanBuyuk}',
        'k.csv:8:recete_kod:${Metinler.csvReceteYok('R9')}',
      ]);
      expect(o.ozet[DosyaTuru.receteler]!.hatali, 2);
      expect(o.ozet[DosyaTuru.recetePigmentleri]!.hatali, 7);
      expect(o.plan.receteler, isEmpty, reason: 'yarım reçete olmaz');
    });

    test('hatalı reçetenin hatasız kalemleri de hatalı sayılır', () {
      final o = _on([
        _d('r.csv', '$_receteBaslik\nR1;;Beyaz;TPR;;;;;;'),
        _d('k.csv', '$_kalemBaslik\nR1;P1;1'),
        _d('p.csv', '$_pigmentBaslik\nP1;A;Beyaz;Toz;;;;;;'),
      ]);
      expect(_hatalar(o), [
        'r.csv:2:renk_adi:${Metinler.csvBos}',
        'k.csv:2:-:${Metinler.csvReceteHatali(2)}',
      ]);
      expect(o.plan.pigmentler, hasLength(1));
    });

    test('arşivli pigment dosyadan gelirse reçetede kullanılabilir', () {
      final o = _on([
        _d('p.csv', '$_pigmentBaslik\nP1;A;Beyaz;Toz;;;;;;evet'),
        _d('r.csv', '$_receteBaslik\nR1;A;Beyaz;TPR;;;;;;'),
        _d('k.csv', '$_kalemBaslik\nR1;P1;1'),
      ]);
      expect(_hatalar(o), isEmpty);
      expect(o.plan.pigmentler.single.arsiv, isTrue);
      expect(o.plan.receteler.single.kalemler, hasLength(1));
    });

    test('yedekteki baz dosyası: yeni baz reçetede kullanılır', () {
      final o = _on([
        _d(
            'b.csv',
            'kod;ad;tip;notlar;arsivlendi\n'
                'TPR;TPR;TPR;;\nYENI;Yeni;Diğer;;evet\nBOZUK;;Diğer;;'),
        _d('r.csv',
            '$_receteBaslik\nR1;A;Beyaz;YENI;;;;;;\nR2;A;Beyaz;BOZUK;;;;;;'),
      ]);
      expect(o.ozet[DosyaTuru.bazMalzemeler]!.zatenVar, 1);
      expect(o.ozet[DosyaTuru.bazMalzemeler]!.eklenecek, 1);
      expect(o.plan.bazlar.single.arsiv, isTrue);
      expect(o.plan.receteler.single.bazKod, 'YENI');
      expect(_hatalar(o).last, 'r.csv:3:baz_kod:${Metinler.csvBazHatali(4)}');
    });

    test('yalnız kalem dosyası uyarısı', () {
      final o = _on([_d('k.csv', '$_kalemBaslik\nR1;P1;1')]);
      expect(o.yalnizKalemDosyasi, isTrue);
      expect(_hatalar(o).first, contains(Metinler.csvReceteYok('R1')));
    });

    test('rapor CSV: hatalı ve atlanan, formül korumalı', () {
      final o = _on([
        _d('=kotu.csv', '$_pigmentBaslik\nP1;;Beyaz;Toz;;;;;;'),
      ], MevcutKayitlar(bazlar: _bosUygulama.bazlar));
      final t = csvOku(raporCsv(o.rapor));
      expect(t.baslik, ['dosya', 'satir', 'sutun', 'durum', 'neden']);
      expect(t.satirlar.single.hucreler,
          ["'=kotu.csv", '2', 'ad', 'Hatalı', Metinler.csvBos]);
    });

    test('çok reçeteli kalem dosyası: kalemler reçetesine, sırayla (B-K5-04)',
        () {
      const n = 5000;
      final o = _on([
        _d('p.csv',
            '$_pigmentBaslik\nP1;A;Beyaz;Toz;;;;;;\nP2;B;Beyaz;Toz;;;;;;'),
        _d(
            'r.csv',
            [
              _receteBaslik,
              for (var i = 0; i < n; i++) 'R$i;A;Bej;TPR;;;;;;',
            ].join('\n')),
        _d(
            'k.csv',
            [
              _kalemBaslik,
              for (var i = 0; i < n; i++) 'R$i;P2;1',
              for (var i = 0; i < n; i++) 'R$i;P1;2',
            ].join('\n')),
      ]);
      expect(_hatalar(o), isEmpty);
      expect(o.plan.receteler, hasLength(n));
      for (final r in o.plan.receteler) {
        expect(r.kalemler.map((k) => k.pigmentKod), ['P2', 'P1']);
      }
      expect(o.plan.kalemSayisi, 2 * n);
    });

    test('parça parça doğrulama aynı sonucu verir ve ara verir (UI-7)',
        () async {
      final secilen = [
        _d(
            'p.csv',
            [
              _pigmentBaslik,
              for (var i = 0; i < 1200; i++)
                'P$i;Ad;Beyaz;Toz;;${i % 7 == 0 ? 'x' : '1'};;;;',
            ].join('\n')),
        _d(
            'r.csv',
            [
              _receteBaslik,
              for (var i = 0; i < 700; i++) 'R$i;A;Bej;TPR;;;;;;',
            ].join('\n')),
        _d(
            'k.csv',
            [
              _kalemBaslik,
              for (var i = 0; i < 700; i++) 'R$i;P${i + 1};1',
            ].join('\n')),
      ];
      final esz = _on(secilen);
      final veri = await dosyalariOkuParcali(secilen);
      var bitti = false;
      final gelecek = dogrulaParcali(veri, _bosUygulama, simdi: _simdi)
        ..then((_) => bitti = true);
      await Future<void>.delayed(Duration.zero);
      expect(bitti, isFalse, reason: 'ilk parçadan sonra ara vermeli');
      final parcali = await gelecek;
      expect(_hatalar(parcali), _hatalar(esz));
      expect(parcali.plan.kayitSayisi, esz.plan.kayitSayisi);
      expect(parcali.ozet[DosyaTuru.recetePigmentleri]!.hatali,
          esz.ozet[DosyaTuru.recetePigmentleri]!.hatali);
      expect(await raporCsvParcali(parcali.rapor), raporCsv(esz.rapor));
    });

    test('satır sınırına yakın dosya makul sürede doğrulanır', () {
      final satirlar = [
        for (var i = 0; i < 20000; i++) 'P$i;Ad $i;Beyaz;Toz;;1,5;;;;',
      ];
      final sure = Stopwatch()..start();
      final o = _on([_d('p.csv', '$_pigmentBaslik\n${satirlar.join('\n')}')]);
      sure.stop();
      expect(o.plan.pigmentler, hasLength(20000));
      expect(sure.elapsed, lessThan(const Duration(seconds: 10)));
    });
  });
}
