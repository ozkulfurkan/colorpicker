// Reçete listesi arama ve süzgeç işlevleri (docs/TASARIM.md 9.2, 9.3).

import 'package:flutter_test/flutter_test.dart';

import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/features/receteler/recete_satiri.dart';
import 'package:renk_recetesi/features/receteler/recete_suzgeci.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';

import '../yardimcilar/bellek_baz_malzeme_deposu.dart';
import '../yardimcilar/bellek_pigment_deposu.dart';

final _tpr = ornekBazMalzeme(kod: 'TPR', ad: 'TPR');
final _air = ornekBazMalzeme(
  kod: 'PVC-AIR',
  ad: 'PVC Airblow',
  arsivlendi: true,
);
final _stokta = ornekPigment(kod: 'P001');
final _stoktaYok = ornekPigment(kod: 'P002', stokta: false);

ReceteDetayi _detay(
  String kod, {
  String renkAdi = 'Lacivert',
  RenkAilesi aile = RenkAilesi.mavi,
  String? musteri,
  bool air = false,
  List<bool> kalemStokta = const [true],
  ReceteDurumu durum = ReceteDurumu.deneme,
}) {
  final zaman = DateTime.utc(2026, 12, 6);
  final baz = air ? _air : _tpr;
  return ReceteDetayi(
    recete: Recete(
      id: 'id-$kod',
      kod: kod,
      renkAdi: renkAdi,
      renkAilesi: aile,
      bazMalzemeId: baz.id,
      numuneKalinligiMm: null,
      durum: durum,
      musteri: musteri,
      tarih: null,
      notlar: null,
      arsivlendi: false,
      anaFotografId: null,
      olusturmaZamani: zaman,
      guncellemeZamani: zaman,
    ),
    bazMalzeme: baz,
    kalemler: [
      for (final (i, s) in kalemStokta.indexed)
        ReceteKalemi(
          id: 'k$i',
          pigment: s ? _stokta : _stoktaYok,
          oranPhr: 1,
          sira: i,
        ),
    ],
  );
}

final _liste = [
  _detay('R001', renkAdi: 'Lacivert Mat', musteri: 'İnci Ayakkabı'),
  _detay(
    'R002',
    renkAdi: 'Kırmızı Parlak',
    aile: RenkAilesi.kirmizi,
    air: true,
    kalemStokta: const [true, false],
  ),
  _detay('R003',
      renkAdi: 'IŞIL SİYAH', aile: RenkAilesi.siyah, kalemStokta: const []),
];

List<String> _kodlar(ReceteSuzgeci s) =>
    [for (final d in receteleriSuz(_liste, s)) d.recete.kod];

void main() {
  group('turkceKucukHarf', () {
    test('İ → i, I → ı; diğer harfler küçülür', () {
      expect(turkceKucukHarf('İNCİ'), 'inci');
      expect(turkceKucukHarf('IŞIK'), 'ışık');
      expect(turkceKucukHarf('Lacivert'), 'lacivert');
    });
  });

  group('receteleriSuz', () {
    test('boş süzgeç hepsini sırasıyla döndürür', () {
      expect(_kodlar(const ReceteSuzgeci()), ['R001', 'R002', 'R003']);
      expect(const ReceteSuzgeci().bosMu, isTrue);
    });

    test('arama kod, renk adı ve müşteride; harf büyüklüğüne duyarsız', () {
      expect(_kodlar(const ReceteSuzgeci(arama: 'r002')), ['R002']);
      expect(_kodlar(const ReceteSuzgeci(arama: 'LACİVERT')), ['R001']);
      expect(_kodlar(const ReceteSuzgeci(arama: ' inci ')), ['R001']);
      expect(_kodlar(const ReceteSuzgeci(arama: 'ışıl')), ['R003']);
      expect(_kodlar(const ReceteSuzgeci(arama: 'siyah')), ['R003']);
      expect(_kodlar(const ReceteSuzgeci(arama: 'yok')), isEmpty);
    });

    test('baz, renk ailesi ve yapılabilir süzgeçleri VE ile', () {
      expect(_kodlar(ReceteSuzgeci(bazMalzemeId: _tpr.id)), ['R001', 'R003']);
      expect(
        _kodlar(const ReceteSuzgeci(renkAilesi: RenkAilesi.kirmizi)),
        ['R002'],
      );
      // Boş reçete (R003) ve stokta olmayan pigmentli (R002) yapılamaz.
      expect(_kodlar(const ReceteSuzgeci(yapilabilir: true)), ['R001']);
      expect(
        _kodlar(ReceteSuzgeci(bazMalzemeId: _air.id, yapilabilir: true)),
        isEmpty,
      );
      expect(
        _kodlar(ReceteSuzgeci(arama: 'r', bazMalzemeId: _tpr.id)),
        ['R001', 'R003'],
      );
    });

    test('copyWith seçimi kaldırabilir', () {
      final s = ReceteSuzgeci(bazMalzemeId: _tpr.id);
      expect(s.filtreVar, isTrue);
      expect(s.copyWith(bazMalzemeId: () => null).filtreVar, isFalse);
      expect(s.copyWith(arama: 'x').bazMalzemeId, _tpr.id);
    });
  });

  group('seçenekler yalnız kullanılan değerler', () {
    test('bazlar koda göre (arşivli de), renk aileleri B8 sırasıyla', () {
      expect([for (final b in kullanilanBazlar(_liste)) b.kod],
          ['PVC-AIR', 'TPR']);
      expect(kullanilanRenkAileleri(_liste), [
        RenkAilesi.siyah,
        RenkAilesi.kirmizi,
        RenkAilesi.mavi,
      ]);
    });
  });

  group('satır metinleri (TASARIM 9.2)', () {
    test('alt yazı ve "Pigment eksik" kuralı', () {
      expect(receteAltYazisi(_liste[0]), 'R001 · TPR · 1 pigment');
      expect(
        receteAltYazisi(_liste[1]),
        'R002 · PVC Airblow · 2 pigment · Pigment eksik',
      );
      // Boş reçetede "eksik" denmez.
      expect(receteAltYazisi(_liste[2]), 'R003 · TPR · 0 pigment');
    });

    test('durum metni onaylıda boş', () {
      expect(receteDurumMetni(ReceteDurumu.onayli), '');
      expect(receteDurumMetni(ReceteDurumu.deneme), 'Deneme');
      expect(receteDurumMetni(ReceteDurumu.iptal), 'İptal');
    });
  });
}
