// olcumler.csv (docs/TASARIM.md 17.7): okuma, satır satır hatalar, dışa
// aktarma ve gidiş-dönüş. Veriler uydurmadır.

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/features/aktarim/veri/aktarim_bicimi.dart';
import 'package:renk_recetesi/features/aktarim/veri/disa_aktarma.dart';
import 'package:renk_recetesi/features/aktarim/veri/ice_aktarma.dart';
import 'package:renk_recetesi/features/olcumler/veri/olcum.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';

import '../yardimcilar/bellek_aktarim_deposu.dart';
import '../yardimcilar/bellek_baz_malzeme_deposu.dart';
import '../yardimcilar/bellek_pigment_deposu.dart';
import '../yardimcilar/bellek_recete_deposu.dart';

final _simdi = DateTime(2026, 12, 7, 10);
final _mevcut = MevcutKayitlar(
  bazlar: {'TPR': const MevcutKayit('b', arsivli: false)},
  receteler: {
    for (final k in ['R1', 'R2']) k: MevcutKayit('id-$k', arsivli: false),
  },
);

SecilenDosya _d(String ad, String metin) =>
    SecilenDosya(ad, Uint8List.fromList(utf8.encode(metin)));

OnIzleme _on(String metin, {MevcutKayitlar? m, List<SecilenDosya>? ek}) =>
    dogrula(
      dosyalariOku([_d('olcumler.csv', metin), ...?ek]),
      m ?? _mevcut,
      simdi: _simdi,
    );

List<String> _hatalar(OnIzleme o) =>
    [for (final r in o.hatalar) '${r.satir}:${r.sutun}:${r.neden}'];

final _nm = [for (var n = 400; n <= 700; n += 10) n];

void main() {
  test('tür tanınır; recete_kodu / L* / tekrar_sayisi yazılışları okunur', () {
    final o = _on(
      'recete_kodu;L*;a*;b*;isik;gozlemci;mod;tekrar_sayisi;aciklik_mm;'
      'cihaz_adi;kalinlik_mm;yogunluk;zemin;olcum_tarihi;gecerli\n'
      'r1;42,5;-3,25;10;TL84;2°;sce;5;8;Uydurma cihaz;2,5;0,65;Siyah;'
      '09.03.2026;evet',
    );
    expect(o.rapor, isEmpty);
    final p = o.plan.olcumler.single;
    expect(p.receteKod, 'R1');
    expect(p.gecerli, isTrue);
    final g = p.girdi;
    expect(g.lab, const Lab(42.5, -3.25, 10));
    expect(
      g.kosullar,
      const OlcumKosullari(
        isik: Isik.tl84,
        gozlemci: 2,
        mod: OlcumModu.sce,
        tekrar: 5,
      ),
    );
    expect(g.aciklikMm, 8);
    expect(g.kalinlikMm, 2.5);
    expect(g.yogunluk, 0.65);
    expect(g.zemin, OlcumZemini.siyah);
    expect(tarihYaz(g.tarih), '09.03.2026');
    expect(o.ozet[DosyaTuru.olcumler]!.eklenecek, 1);
    expect(o.plan.kayitSayisi, 1);
  });

  test('boş koşullar Ayarlar\'daki varsayılandan gelir', () {
    final o = _on(
      'recete_kod;l;a;b\nR1;40;1;2',
      m: MevcutKayitlar(
        receteler: _mevcut.receteler,
        olcumKosullari: const OlcumKosullari(mod: OlcumModu.sce, tekrar: 1),
      ),
    );
    final k = o.plan.olcumler.single.girdi.kosullar;
    expect(k.mod, OlcumModu.sce);
    expect(k.tekrar, 1);
    expect(k.isik, Isik.d65);
  });

  test('dalga boyu: yüzde bütün dosyada tanınır, Lab reflektanstan', () {
    final koyu = _nm.map((_) => '0,8').join(';');
    final acik = _nm.map((_) => '45,5').join(';');
    final o = _on(
      'recete_kod;${_nm.map((n) => 'R$n nm').join(';')}\nR1;$koyu\nR2;$acik',
    );
    expect(o.rapor, isEmpty);
    // Koyu satır tek başına oran gibi görünür; dosyada yüzde vardır.
    final r = o.plan.olcumler.first.girdi;
    expect(r.reflektans!.degerler.first, closeTo(0.008, 1e-12));
    expect(r.reflektans!.baslangicNm, 400);
    expect(r.reflektans!.adimNm, 10);
    expect(r.kullanilanLab!.l, closeTo(7.2, 0.2));
  });

  test('farklı aralıklar aynı dosyada; ara boşluk satır hatası', () {
    String satir(String kod, double? Function(int nm) f) =>
        '$kod;${_nm.map((n) => sayiYaz(f(n), 4)).join(';')}';
    final o = _on([
      'recete_kod;${_nm.join(';')}',
      satir('R1', (n) => n % 20 == 0 ? 40 : null),
      satir('R2', (n) => n == 450 ? null : 40),
      satir('R2', (n) => n < 420 ? 40 : null),
      satir('R2', (_) => null),
    ].join('\n'));
    expect(o.plan.olcumler.single.girdi.reflektans!.adimNm, 20);
    expect(_hatalar(o), [
      '3:450:${Metinler.csvDalgaBoyuEksik}',
      '4:400:${Metinler.dalgaBoyuAz(2)}',
      '5:l:${Metinler.olcumDegeriYok}',
    ]);
  });

  test('koyu numuneler: % işareti, birim sütunu ya da Lab yoksa satırda '
      'sorulur', () {
    String satir(String d) => _nm.map((_) => d).join(';');
    final bas = 'recete_kod;l;a;b;reflektans_birimi;${_nm.join(';')}';
    double l(OnIzleme o) => o.plan.olcumler.single.girdi.kullanilanLab!.l;
    expect(_hatalar(_on('$bas\nR1;;;;;${satir('0,8')}')),
        ['2:reflektans_birimi:${Metinler.csvBirimBelirsiz}']);
    expect(l(_on('$bas\nR1;;;;;${satir('0,8%')}')), closeTo(7.2, 0.2));
    expect(l(_on('$bas\nR1;;;;yüzde;${satir('0,8')}')), closeTo(7.2, 0.2));
    expect(l(_on('$bas\nR1;;;;oran;${satir('0,8')}')), closeTo(91.7, 0.2));
    expect(l(_on('$bas\nR1;7;0;0;;${satir('0,8')}')), closeTo(7.2, 0.2));
    expect(l(_on('$bas\nR1;;;;;${satir('45,5%')}')), closeTo(73.2, 0.2));
    expect(_hatalar(_on('$bas\nR1;20;40;0;yuzde;${satir('45,5')}')),
        ['2:l:${Metinler.csvLabUyusmuyor}']);
  });

  test('satır satır hatalar', () {
    final o = _on('recete_kod;l;a;b;isik;gozlemci;mod;yogunluk\n'
        'YOK;40;1;2;;;;\n'
        'R1;140;1;2;;;;\n'
        'R1;40;;2;;;;\n'
        'R1;40;1;2;güneş;5;abc;\n'
        'R1;40;1;2;;;;99\n'
        'R1;40;1;2;;;;');
    final h = _hatalar(o);
    expect(h.first, '2:recete_kod:${Metinler.csvOlcumReceteYok('YOK')}');
    expect(h.where((x) => x.startsWith('3:l:')), hasLength(1));
    expect(h.where((x) => x.startsWith('4:a:')), hasLength(1));
    expect(h.where((x) => x.startsWith('5:')), hasLength(3));
    expect(h.where((x) => x.startsWith('6:yogunluk:')), hasLength(1));
    expect(o.ozet[DosyaTuru.olcumler]!.hatali, 5);
    expect(o.plan.olcumler, hasLength(1));
  });

  test('aynı dosyadaki yeni reçeteye bağlanır; hatalı reçete ölçümü düşürür',
      () {
    final o = _on(
      'recete_kod;l;a;b\nYENI;40;1;2\nBOZUK;40;1;2',
      ek: [
        _d(
          'receteler.csv',
          'kod;renk_adi;renk_ailesi;baz_kod;durum\n'
              'YENI;A;mavi;TPR;deneme\nBOZUK;A;mavi;YOKBAZ;deneme',
        ),
      ],
    );
    expect(o.plan.olcumler.single.receteKod, 'YENI');
    expect(_hatalar(o).last, '3:recete_kod:${Metinler.csvReceteHatali(3)}');
  });

  test('recete_pigmentleri ölçüm sanılmaz', () {
    expect(turuTani({'recete_kod', 'pigment_kod', 'oran_phr'}),
        DosyaTuru.recetePigmentleri);
    expect(turuTani({'recete_kod', '400', '410'}), DosyaTuru.olcumler);
    expect(dalgaBoyuBasligi('2024'), isNull);
    expect(dalgaBoyuBasligi('r400nm'), 400);
  });

  test('gidiş-dönüş: dışa aktarılan ölçümler boş uygulamaya aynen gelir; '
      'ikinci yükleme atlanır', () async {
    BellekAktarimDeposu depo(
      BellekBazMalzemeDeposu bazlar,
      BellekPigmentDeposu pigmentler,
    ) =>
        BellekAktarimDeposu(
          pigmentler: pigmentler,
          bazlar: bazlar,
          receteler: BellekReceteDeposu(pigmentler: pigmentler, bazlar: bazlar),
        );
    final baz = ornekBazMalzeme(kod: 'TPR', ad: 'TPR');
    final kaynak = depo(
      BellekBazMalzemeDeposu([baz]),
      BellekPigmentDeposu([]),
    );
    final receteler = kaynak.receteler as BellekReceteDeposu;
    final d = await receteler.ekle(ReceteGirdisi(
      kod: 'R1',
      renkAdi: 'Uydurma',
      renkAilesi: RenkAilesi.mavi,
      bazMalzemeId: baz.id,
      kalemler: const [],
    ));
    final spektral = OlcumGirdisi(
      lab: const Lab(74, 7, 23),
      reflektans: Reflektans(
        baslangicNm: 400,
        adimNm: 10,
        degerler: [for (var i = 0; i < 31; i++) 0.1234567 + i / 50],
      ),
      kosullar: const OlcumKosullari(),
      cihazAdi: '=1+1',
      zemin: OlcumZemini.beyaz,
      tarih: DateTime.utc(2026, 3, 9),
    ).normallestir();
    receteler
      ..olcumYaz(
        d.recete.id,
        const OlcumGirdisi(
          lab: Lab(40, 1, 2),
          kosullar: OlcumKosullari(gozlemci: 2),
        ),
        gecerli: true,
      )
      ..olcumYaz(d.recete.id, spektral, gecerli: true);

    final zip = SecilenDosya(
      'yedek.zip',
      yedekZipUret(await kaynak.yedekVerisi(), _simdi),
    );
    final hedef = depo(BellekBazMalzemeDeposu([]), BellekPigmentDeposu([]));
    final veri = dosyalariOku([zip]);
    expect((await hedef.ekle(veri, simdi: _simdi)).olcum, 2);
    final geri = (await hedef.receteler.izle().first).single;
    final g = geri.gecerliOlcum!;
    expect(g.reflektans!.degerler[3], closeTo(0.1834567, 1e-10));
    expect(g.labKosulda(const OlcumKosullari()), isNotNull);
    expect(g.cihazAdi, contains('=1+1'));
    expect(g.zemin, OlcumZemini.beyaz);
    expect(tarihYaz(g.tarih), '09.03.2026');

    final on = dogrula(veri, await hedef.mevcutKayitlar(), simdi: _simdi);
    expect(on.plan.olcumler, isEmpty);
    expect(on.ozet[DosyaTuru.olcumler]!.zatenVar, 2);
  });
}
