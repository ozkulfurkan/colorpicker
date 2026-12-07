import 'dart:async';
import 'dart:typed_data';

import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/core/veri/kimlik.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/core/veri/zaman.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf_deposu.dart';
import 'package:renk_recetesi/features/receteler/veri/recete_deposu.dart';

/// Bellekte çalışan sahte [FotografDeposu]. Reçetenin varlığını verilen
/// [ReceteDeposu]'ndan okur; ana fotoğraf bilgisini kendisi tutar (reçete
/// modelindeki `anaFotografId` bu sahte depoda güncellenmez). Doğrulama
/// gerçek depoyla aynıdır (`fotografGirdisiniDenetle`; sözleşme testi
/// `test/veri/fotograf_deposu_test.dart`).
class BellekFotografDeposu implements FotografDeposu {
  BellekFotografDeposu({
    required ReceteDeposu receteler,
    DateTime Function()? saat,
  })  : _receteler = receteler,
        _saat = saat ?? DateTime.now;

  final ReceteDeposu _receteler;
  final DateTime Function() _saat;
  final Map<String, Fotograf> _fotograflar = {};
  final Map<String, Uint8List> _baytlar = {};

  /// Reçete kimliği → ana fotoğraf kimliği.
  final Map<String, String> _ana = {};
  final StreamController<void> _degisti = StreamController<void>.broadcast();

  /// `true` ise izleme akışları hata ile biter.
  bool izleHatasi = false;

  /// Verilirse izleme akışlarının ilk değeri bu tamamlanana kadar gelmez
  /// (yükleniyor durumunu test etmek için).
  Completer<void>? izleKapisi;

  /// `true` ise `ekle` beklenmeyen hata atar.
  bool kayitHatasi = false;

  /// `true` ise `anaYap` / `arsivle` / `arsivdenCikar` beklenmeyen hata atar.
  bool degisiklikHatasi = false;

  /// `true` ise `baytGetir` hata atar (dosya okunamadı).
  bool baytHatasi = false;

  int ekleCagrisi = 0;

  /// Verilirse `ekle` (yüzde 40'ı bildirdikten sonra) bu tamamlanana kadar
  /// bekler.
  Completer<void>? ekleKapisi;

  /// Verilirse `ekle` yüklemenin ortasında bu hatayı atar (ör.
  /// `BaglantiYokHatasi`).
  Object? ekleHatasi;

  DateTime _simdi() => milisaniyeyeKirp(_saat());

  Fotograf _guncel(Fotograf f) => Fotograf(
        id: f.id,
        receteId: f.receteId,
        cekimTarihi: f.cekimTarihi,
        bolge: f.bolge,
        duzeltme: f.duzeltme,
        hamOrtalama: f.hamOrtalama,
        fotoLab: f.fotoLab,
        ana: _ana[f.receteId] == f.id,
        arsivlendi: f.arsivlendi,
        olusturmaZamani: f.olusturmaZamani,
        guncellemeZamani: f.guncellemeZamani,
      );

  Stream<T> _izle<T>(T Function() hesapla) {
    late final StreamController<T> denetci;
    StreamSubscription<void>? abonelik;
    denetci = StreamController<T>(
      onListen: () {
        if (izleHatasi) {
          denetci
            ..addError(StateError('test: izle hatası'))
            ..close();
          return;
        }
        void basla() {
          if (denetci.isClosed) return;
          denetci.add(hesapla());
          abonelik = _degisti.stream.listen((_) {
            if (!denetci.isClosed) denetci.add(hesapla());
          });
        }

        final kapi = izleKapisi;
        if (kapi == null) {
          basla();
        } else {
          kapi.future.then((_) => basla());
        }
      },
      onCancel: () => abonelik?.cancel(),
    );
    return denetci.stream;
  }

  /// Testler için anlık liste (akışsız; widget testlerinde FakeAsync).
  List<Fotograf> receteFotograflari(String receteId) => [
        for (final f in _fotograflar.values)
          if (f.receteId == receteId && !f.arsivlendi) _guncel(f),
      ]..sort(fotografSirasi);

  @override
  Stream<List<Fotograf>> receteFotograflariniIzle(String receteId) =>
      _izle(() => receteFotograflari(receteId));

  @override
  Stream<Map<String, Lab>> anaFotoLablariniIzle() => _izle(() => {
        for (final MapEntry(key: receteId, value: fotoId) in _ana.entries)
          if (_fotograflar[fotoId] case final f? when !f.arsivlendi)
            receteId: f.fotoLab,
      });

  @override
  Stream<Map<String, AnaFotoOzeti>> anaFotolariIzle() => _izle(() => {
        for (final MapEntry(key: receteId, value: fotoId) in _ana.entries)
          if (_fotograflar[fotoId] case final f? when !f.arsivlendi)
            receteId: AnaFotoOzeti(
              fotografId: f.id,
              fotoLab: f.fotoLab,
              duzeltme: f.duzeltme,
            ),
      });

  /// Test: fotoğrafın kayıtlı düzeltme bilgisini bozuk [ham] metinle
  /// değiştirir (Drift'teki bozuk JSON satırının karşılığı; B-503).
  void duzeltmeyiBoz(String fotografId, String ham) {
    final f = _fotograflar[fotografId]!;
    _fotograflar[fotografId] = Fotograf(
      id: f.id,
      receteId: f.receteId,
      cekimTarihi: f.cekimTarihi,
      bolge: f.bolge,
      duzeltme: DuzeltmeBilgisi.cozVeyaOkunamadi(ham),
      hamOrtalama: f.hamOrtalama,
      fotoLab: f.fotoLab,
      ana: f.ana,
      arsivlendi: f.arsivlendi,
      olusturmaZamani: f.olusturmaZamani,
      guncellemeZamani: f.guncellemeZamani,
    );
    _degisti.add(null);
  }

  @override
  Stream<Fotograf?> tekIzle(String fotografId) => _izle(() {
        final f = _fotograflar[fotografId];
        return f == null ? null : _guncel(f);
      });

  @override
  Future<Uint8List?> baytGetir(String fotografId) async {
    if (baytHatasi) throw StateError('test: bayt hatası');
    return _baytlar[fotografId];
  }

  @override
  Future<Fotograf> ekle(
    FotografGirdisi girdi, {
    String? id,
    void Function(double oran)? ilerleme,
  }) async {
    ekleCagrisi++;
    if (kayitHatasi) throw StateError('test: kayıt hatası');
    final simdi = _simdi();
    final cekim = fotografGirdisiniDenetle(girdi, simdi: simdi);
    if (await _receteler.getir(girdi.receteId) == null) {
      throw KayitBulunamadiHatasi();
    }
    final kimlik = id ?? yeniKimlik();
    final mevcut = _fotograflar[kimlik];
    if (mevcut != null) return _guncel(mevcut);
    // Yükleme benzetimi: yarıda bildir, kapı açılınca bitir (TASARIM 15.5).
    ilerleme?.call(0.4);
    await ekleKapisi?.future;
    final hata = ekleHatasi;
    if (hata != null) throw hata;
    ilerleme?.call(1);
    _fotograflar[kimlik] = Fotograf(
      id: kimlik,
      receteId: girdi.receteId,
      cekimTarihi: cekim,
      bolge: girdi.bolge,
      // Gerçek depo gibi JSON'dan geçer.
      duzeltme: DuzeltmeBilgisi.coz(girdi.duzeltme.kodla()),
      hamOrtalama: girdi.hamOrtalama,
      fotoLab: girdi.fotoLab,
      ana: false,
      arsivlendi: false,
      olusturmaZamani: simdi,
      guncellemeZamani: simdi,
    );
    _baytlar[kimlik] = Uint8List.fromList(girdi.dosya.bayt);
    if (!_ana.containsKey(girdi.receteId) || girdi.anaYap) {
      _ana[girdi.receteId] = kimlik;
    }
    _degisti.add(null);
    return _guncel(_fotograflar[kimlik]!);
  }

  Fotograf _bul(String fotografId) {
    if (degisiklikHatasi) throw StateError('test: değişiklik hatası');
    final f = _fotograflar[fotografId];
    if (f == null) throw KayitBulunamadiHatasi();
    return f;
  }

  @override
  Future<void> anaYap(String fotografId) async {
    final f = _bul(fotografId);
    if (_ana[f.receteId] == f.id) return;
    if (f.arsivlendi) throw ArsivliFotografHatasi();
    _ana[f.receteId] = f.id;
    _degisti.add(null);
  }

  @override
  Future<void> arsivle(String fotografId) async {
    final f = _bul(fotografId);
    if (_ana[f.receteId] == f.id) throw AnaFotografArsivlenemezHatasi();
    _arsivYaz(f, true);
  }

  @override
  Future<void> arsivdenCikar(String fotografId) async {
    _arsivYaz(_bul(fotografId), false);
  }

  void _arsivYaz(Fotograf f, bool arsivli) {
    _fotograflar[f.id] = Fotograf(
      id: f.id,
      receteId: f.receteId,
      cekimTarihi: f.cekimTarihi,
      bolge: f.bolge,
      duzeltme: f.duzeltme,
      hamOrtalama: f.hamOrtalama,
      fotoLab: f.fotoLab,
      ana: false,
      arsivlendi: arsivli,
      olusturmaZamani: f.olusturmaZamani,
      guncellemeZamani: _simdi(),
    );
    _degisti.add(null);
  }
}
