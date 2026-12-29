// Katsayıları bilinen uydurma pigmentler ve onlardan "basılmış" reçeteler.
// Gerçek reçete ya da pigmentle ilgisi yoktur.

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme.dart';
import 'package:renk_recetesi/features/formulasyon/veri/hedef.dart';
import 'package:renk_recetesi/features/formulasyon/veri/km_modeli.dart';
import 'package:renk_recetesi/features/olcumler/veri/olcum.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';

final _zaman = DateTime.utc(2026);

double _tepe(double nm, double merkez, double en) =>
    math.exp(-(nm - merkez) * (nm - merkez) / (2 * en * en));

/// Gerçek (uydurma) dünya: pigmentlerin K ve S'si ve yüzey sabitleri.
class UydurmaDunya {
  UydurmaDunya({
    this.tohum = 7,
    this.yuzey = (k1: 0.04, k2: 0.5),
    this.mod = OlcumModu.sci,
    this.stoksuz = const {},
    this.gucKaybi = 0,
  });

  final int tohum;
  final YuzeySabitleri yuzey;
  final OlcumModu mod;

  /// Stokta olmayan pigmentlerin sıraları.
  final Set<int> stoksuz;

  /// Doz arttıkça pigmentin renk gücündeki kayıp (dağılım). Modelin fiziğinde
  /// yoktur: gerçek üretim gibi, tahmini bilinen dozların dışında yanıltır.
  final double gucKaybi;

  late final YuzeyDonusumu _donusum =
      YuzeyDonusumu(yuzey, sci: mod == OlcumModu.sci);

  static const _tanimlar = <(String, RenkAilesi, double, double)>[
    // kod, aile, S, ortalama phr
    ('BEYAZ', RenkAilesi.beyaz, 8, 2),
    ('SIYAH', RenkAilesi.siyah, 0.4, 0.05),
    ('SARI', RenkAilesi.sari, 1.5, 0.4),
    ('KIRMIZI', RenkAilesi.kirmizi, 1.2, 0.3),
    ('MAVI', RenkAilesi.mavi, 0.6, 0.2),
    ('YESIL', RenkAilesi.yesil, 0.7, 0.25),
    ('OKSIT-S', RenkAilesi.sari, 2.5, 0.8),
    ('OKSIT-K', RenkAilesi.kirmizi, 2.8, 0.7),
    ('MOR', RenkAilesi.mor, 0.5, 0.15),
    ('TURUNCU', RenkAilesi.turuncu, 1.4, 0.3),
  ];

  static double _k(int p, double nm) => switch (p) {
        0 => 0.02 + 0.3 * _tepe(nm, 390, 15),
        1 => 60,
        2 => 25 / (1 + math.exp((nm - 500) / 12)) + 0.05,
        3 => 28 / (1 + math.exp((nm - 590) / 10)) + 0.08,
        4 => 30 * _tepe(nm, 620, 50) + 1,
        5 => 22 * _tepe(nm, 650, 45) + 12 * _tepe(nm, 430, 35) + 0.8,
        6 => 9 / (1 + math.exp((nm - 545) / 20)) + 0.5,
        7 => 11 / (1 + math.exp((nm - 585) / 15)) + 0.9,
        8 => 26 * _tepe(nm, 560, 40) + 1.2,
        _ => 26 / (1 + math.exp((nm - 545) / 11)) + 0.05,
      };

  static double _s(int p, double nm) =>
      _tanimlar[p].$3 * (1 + 0.15 * (550 - nm) / 150);

  late final List<Pigment> pigmentler = [
    for (final (i, t) in _tanimlar.indexed)
      Pigment(
        id: 'p$i',
        kod: t.$1,
        ad: 'Uydurma ${t.$1}',
        renkAilesi: t.$2,
        tip: PigmentTipi.toz,
        tedarikci: null,
        kgFiyati: 100.0 + 50 * i,
        stokta: !stoksuz.contains(i),
        isiDayanimiC: null,
        notlar: null,
        arsivlendi: false,
        olusturmaZamani: _zaman,
        guncellemeZamani: _zaman,
      ),
  ];

  final baz = BazMalzeme(
    id: 'baz1',
    kod: 'BAZ-1',
    ad: 'Uydurma baz',
    tip: BazMalzemeTipi.tpr,
    notlar: null,
    arsivlendi: false,
    olusturmaZamani: _zaman,
    guncellemeZamani: _zaman,
  );

  /// Verilen bileşimin gürültüsüz eğrisi.
  Reflektans bas(Map<int, double> phr) => Reflektans(
        baslangicNm: 400,
        adimNm: 10,
        degerler: [
          for (var nm = 400.0; nm <= 700; nm += 10) _yansima(phr, nm),
        ],
      );

  double _yansima(Map<int, double> phr, double nm) {
    var k = 0.06 + 0.25 * _tepe(nm, 400, 35), s = 1.0;
    phr.forEach((p, miktar) {
      final c = miktar / (1 + gucKaybi * miktar / _tanimlar[p].$4);
      k += c * _k(p, nm);
      s += c * _s(p, nm);
    });
    return _donusum.disa(k / s).$1;
  }

  OlcumKosullari get kosullar => OlcumKosullari(mod: mod);

  FormulasyonHedefi hedef(Map<int, double> phr, {bool egri = true}) {
    final r = bas(phr);
    return FormulasyonHedefi(
        lab: r.lab(), reflektans: egri ? r : null, kosullar: kosullar);
  }

  ReceteDetayi recete(
    String id,
    Map<int, double> phr, {
    Reflektans? olculen,
    bool egri = true,
    OlcumKosullari? kosul,
    double? partiKg,
    DateTime? degisme,
  }) {
    final r = olculen ?? bas(phr);
    return ReceteDetayi(
      recete: Recete(
        id: id,
        kod: 'UR-$id',
        renkAdi: 'Uydurma renk',
        renkAilesi: RenkAilesi.diger,
        bazMalzemeId: baz.id,
        numuneKalinligiMm: null,
        durum: ReceteDurumu.onayli,
        musteri: null,
        tarih: null,
        notlar: null,
        partiMiktariKg: partiKg,
        arsivlendi: false,
        anaFotografId: null,
        olusturmaZamani: _zaman,
        guncellemeZamani: degisme ?? _zaman,
      ),
      bazMalzeme: baz,
      kalemler: [
        for (final (i, e) in phr.entries.indexed)
          ReceteKalemi(
              id: '$id-$i',
              pigment: pigmentler[e.key],
              oranPhr: e.value,
              sira: i),
      ],
      gecerliOlcum: CihazOlcum(
        id: 'o$id',
        receteId: id,
        lab: r.lab(),
        reflektans: egri ? r : null,
        kosullar: kosul ?? kosullar,
        gecerli: true,
        olusturmaZamani: _zaman,
        guncellemeZamani: _zaman,
      ),
    );
  }

  /// [sayi] reçete. [tartim]: tartım hatası (oran), [olcum]: cihaz ve
  /// numune gürültüsü (oran); 0 = gürültüsüz.
  List<ReceteDetayi> receteler(
    int sayi, {
    double tartim = 0,
    double olcum = 0,
    bool egri = true,
  }) {
    final rnd = math.Random(tohum);
    double gauss() =>
        math.sqrt(-2 * math.log(1 - rnd.nextDouble())) *
        math.cos(2 * math.pi * rnd.nextDouble());
    return [
      for (var n = 0; n < sayi; n++)
        () {
          final boy = 2 + rnd.nextInt(3);
          final secilen = <int>{if (rnd.nextDouble() < 0.65) 0};
          while (secilen.length < boy) {
            secilen.add(rnd.nextInt(pigmentler.length));
          }
          final phr = {
            for (final p in secilen)
              p: double.parse(
                  (_tanimlar[p].$4 * math.exp(rnd.nextDouble() * 2.4 - 1.2))
                      .toStringAsFixed(3)),
          };
          final gercek = {
            for (final e in phr.entries)
              e.key: e.value * (1 + tartim * gauss()),
          };
          final r = bas(gercek);
          final genel = 1 + olcum * gauss();
          return recete(
            n.toString().padLeft(4, '0'),
            phr,
            egri: egri,
            olculen: Reflektans(
              baslangicNm: 400,
              adimNm: 10,
              degerler: Float64List.fromList([
                for (final v in r.degerler)
                  (v * genel + olcum * 0.1 * gauss()).clamp(0.001, 1.2),
              ]),
            ),
          );
        }(),
    ];
  }
}
