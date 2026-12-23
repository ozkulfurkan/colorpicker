import 'dart:async';

import 'package:renk_recetesi/core/veri/kimlik.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/core/veri/zaman.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme_deposu.dart';
import 'package:renk_recetesi/features/formulasyon/veri/hedef.dart';
import 'package:renk_recetesi/features/olcumler/veri/olcum.dart';
import 'package:renk_recetesi/features/olcumler/veri/olcum_deposu.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment_deposu.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';
import 'package:renk_recetesi/features/receteler/veri/recete_deposu.dart';

/// Bellekte çalışan sahte [ReceteDeposu]. Pigment ve baz malzeme bilgisini
/// verilen depolardan okur; doğrulama kuralları gerçek depoyla aynıdır
/// (`normallestir`, `kalemleriDenetle`, `bazMalzemeyiDenetle`; sözleşme
/// testi `test/veri/recete_deposu_test.dart`).
///
/// `izle` / `arsivIzle` pigment ve baz malzeme değişikliklerinde de yeni
/// liste yayar (B-304).
class BellekReceteDeposu implements ReceteDeposu {
  BellekReceteDeposu({
    required PigmentDeposu pigmentler,
    required BazMalzemeDeposu bazlar,
    DateTime Function()? saat,
  })  : _pigmentDeposu = pigmentler,
        _bazDeposu = bazlar,
        _saat = saat ?? DateTime.now;

  final PigmentDeposu _pigmentDeposu;
  final BazMalzemeDeposu _bazDeposu;
  final DateTime Function() _saat;
  final Map<String, Recete> _receteler = {};
  final Map<String, List<_Kalem>> _kalemler = {};
  final StreamController<void> _degisti = StreamController<void>.broadcast();

  /// Reçete kimliği → arşivlenmemiş ölçümler ([BellekOlcumDeposu] ile
  /// ortak).
  final Map<String, List<CihazOlcum>> olcumler = {};

  /// Hedef kimliği → hedef; reçete kimliği → (hedef kimliği, deneme no).
  final Map<String, RenkHedefi> hedefler = {};
  final Map<String, (String, int)> denemeler = {};

  /// `true` ise `izle` / `arsivIzle` hata ile biter.
  bool izleHatasi = false;

  /// `true` ise `ekle` / `guncelle` beklenmeyen hata atar.
  bool kayitHatasi = false;

  /// `true` ise `arsivle` / `arsivdenCikar` beklenmeyen hata atar.
  bool arsivHatasi = false;

  /// `ekle` ve `guncelle` çağrı sayıları (çift dokunuş testleri).
  int ekleCagrisi = 0;
  int guncelleCagrisi = 0;

  DateTime _simdi() => milisaniyeyeKirp(_saat());

  Future<List<ReceteDetayi>> _liste(bool arsivli) async {
    final secilen = _receteler.values
        .where((r) => r.arsivlendi == arsivli)
        .toList()
      ..sort((a, b) => a.kod.compareTo(b.kod));
    return [for (final r in secilen) await _detay(r)];
  }

  /// İlk listeyi, sonra bu depo, pigment deposu ya da baz deposu her
  /// değiştiğinde yeni listeyi yayar (B-304; Drift deposu gibi). Yayınlar
  /// sırayla hesaplanır; abonelik bitince kaynak akışlar da kapanır.
  Stream<T> _izle<T>(Future<T> Function() hesapla) {
    late final StreamController<T> denetci;
    final abonelikler = <StreamSubscription<Object?>>[];
    var sira = Future<void>.value();

    void yay() {
      sira = sira.then((_) async {
        try {
          final liste = await hesapla();
          if (!denetci.isClosed) denetci.add(liste);
        } catch (hata, iz) {
          if (!denetci.isClosed) denetci.addError(hata, iz);
        }
      });
    }

    denetci = StreamController<T>(
      onListen: () {
        if (izleHatasi) {
          denetci
            ..addError(StateError('test: izle hatası'))
            ..close();
          return;
        }
        yay();
        // Kaynak deponun akış hatası (ör. `izleHatasi`) reçete akışını
        // bozmaz; o deponun kendi ekranı hatayı gösterir.
        void yoksay(Object _) {}
        abonelikler
          ..add(_degisti.stream.listen((_) => yay()))
          // İlk yayın (mevcut durum) atlanır; yalnız değişiklikler.
          ..add(
            _pigmentDeposu
                .izle(arsivlilerDahil: true)
                .skip(1)
                .listen((_) => yay(), onError: yoksay),
          )
          ..add(
            _bazDeposu
                .izle(arsivlilerDahil: true)
                .skip(1)
                .listen((_) => yay(), onError: yoksay),
          );
      },
      // İptal beklenmez: `async*` kaynak akışlar bir sonraki `yield`'e kadar
      // iptali tamamlamaz; beklenirse `first` hiç dönmez.
      onCancel: () {
        for (final abonelik in abonelikler) {
          abonelik.cancel();
        }
      },
    );
    return denetci.stream;
  }

  @override
  Stream<List<ReceteDetayi>> izle() => _izle(() => _liste(false));

  @override
  Stream<List<ReceteDetayi>> arsivIzle() => _izle(() => _liste(true));

  @override
  Stream<ReceteDetayi?> tekIzle(String id) => _izle(() => getir(id));

  @override
  Future<ReceteDetayi?> getir(String id) async {
    final r = _receteler[id];
    return r == null ? null : _detay(r);
  }

  Future<ReceteDetayi> _detay(Recete r) async {
    final baz = await _bazDeposu.getir(r.bazMalzemeId);
    final kalemler = <ReceteKalemi>[];
    for (final k in _kalemler[r.id] ?? const <_Kalem>[]) {
      kalemler.add(
        ReceteKalemi(
          id: k.id,
          pigment: (await _pigmentDeposu.getir(k.pigmentId))!,
          oranPhr: k.oranPhr,
          sira: k.sira,
          girisMiktari: k.girisMiktari,
          girisBirimi: k.girisBirimi,
        ),
      );
    }
    return ReceteDetayi(
      recete: r,
      bazMalzeme: baz!,
      kalemler: kalemler,
      gecerliOlcum: olcumler[r.id]?.where((o) => o.gecerli).firstOrNull,
      hedef: hedefler[denemeler[r.id]?.$1],
    );
  }

  Future<Map<String, Pigment>> _pigmentler(
    List<ReceteKalemGirdisi> kalemler,
  ) async {
    final sonuc = <String, Pigment>{};
    for (final k in kalemler) {
      final p = await _pigmentDeposu.getir(k.pigmentId);
      if (p != null) sonuc[p.id] = p;
    }
    return sonuc;
  }

  void _kodBosMu(String kod, {String? haricId}) {
    for (final r in _receteler.values) {
      if (r.kod == kod && r.id != haricId) throw KodZatenVarHatasi(kod);
    }
  }

  @override
  Future<ReceteDetayi> ekle(ReceteGirdisi girdi, {String? id}) async {
    ekleCagrisi++;
    if (kayitHatasi) throw StateError('test: kayıt hatası');
    final g = girdi.normallestir();
    final kimlik = id ?? yeniKimlik();
    if (_receteler.containsKey(kimlik)) return (await getir(kimlik))!;
    _kodBosMu(g.kod);
    bazMalzemeyiDenetle(await _bazDeposu.getir(g.bazMalzemeId));
    kalemleriDenetle(g.kalemler, await _pigmentler(g.kalemler));
    final simdi = _simdi();
    if (g.hedef case final h?) {
      hedefler.putIfAbsent(h.id, () => h);
      denemeler[kimlik] =
          (h.id, denemeler.values.where((d) => d.$1 == h.id).length + 1);
    }
    _receteler[kimlik] = _yeni(kimlik, g, simdi, simdi,
        arsivlendi: false, denemeNo: denemeler[kimlik]?.$2);
    _kalemler[kimlik] = [
      for (final (sira, k) in g.kalemler.indexed)
        _Kalem(yeniKimlik(), k.pigmentId, k.oranPhr, sira, k.girisMiktari,
            k.girisBirimi),
    ];
    if (g.olcum != null) olcumYaz(kimlik, g.olcum!, gecerli: true);
    _degisti.add(null);
    return (await getir(kimlik))!;
  }

  @override
  Future<ReceteDetayi> guncelle(
    String id,
    ReceteGirdisi girdi, {
    DateTime? beklenen,
  }) async {
    guncelleCagrisi++;
    if (kayitHatasi) throw StateError('test: kayıt hatası');
    // Önce kayıt aranır, sonra girdi doğrulanır (B-301).
    final eski = _receteler[id];
    if (eski == null) throw KayitBulunamadiHatasi();
    beklenenZamaniDenetle(eski.guncellemeZamani, beklenen);
    final g = girdi.normallestir();
    _kodBosMu(g.kod, haricId: id);
    bazMalzemeyiDenetle(
      await _bazDeposu.getir(g.bazMalzemeId),
      eskiBazId: eski.bazMalzemeId,
    );
    final eskiKalemler = _kalemler[id] ?? const <_Kalem>[];
    kalemleriDenetle(
      g.kalemler,
      await _pigmentler(g.kalemler),
      eskiPigmentIdleri: {for (final k in eskiKalemler) k.pigmentId},
    );
    final eskiByPigment = {for (final k in eskiKalemler) k.pigmentId: k};
    _receteler[id] = _yeni(
      id,
      g,
      eski.olusturmaZamani,
      _simdi(),
      arsivlendi: eski.arsivlendi,
      anaFotografId: eski.anaFotografId,
      denemeNo: eski.denemeNo,
    );
    _kalemler[id] = [
      for (final (sira, k) in g.kalemler.indexed)
        _Kalem(
          eskiByPigment[k.pigmentId]?.id ?? yeniKimlik(),
          k.pigmentId,
          k.oranPhr,
          sira,
          k.girisMiktari,
          k.girisBirimi,
        ),
    ];
    if (g.olcum != null) olcumYaz(id, g.olcum!, gecerli: true);
    _degisti.add(null);
    return (await getir(id))!;
  }

  /// Göç 0003 `ozel.olcum_yaz` ile aynı kural.
  void olcumYaz(String receteId, OlcumGirdisi girdi, {bool gecerli = false}) {
    if (!_receteler.containsKey(receteId)) throw KayitBulunamadiHatasi();
    final g = girdi.normallestir();
    final liste = olcumler[receteId] ??= [];
    final eski = liste.where((o) => o.id == g.id).firstOrNull;
    liste.remove(eski);
    final simdi = _simdi();
    final yeni = CihazOlcum(
      id: g.id ?? yeniKimlik(),
      receteId: receteId,
      lab: g.kullanilanLab!,
      cihazinLab: g.reflektans == null ? null : g.lab,
      reflektans: g.reflektans,
      kosullar: g.kosullar,
      aciklikMm: g.aciklikMm,
      cihazAdi: g.cihazAdi,
      kalinlikMm: g.kalinlikMm,
      yogunluk: g.yogunluk,
      zemin: g.zemin,
      tarih: g.tarih,
      gecerli: eski?.gecerli ?? false,
      modeleDahil: eski?.modeleDahil ?? true,
      olusturmaZamani: eski?.olusturmaZamani ?? simdi,
      guncellemeZamani: simdi,
    );
    liste.add(yeni);
    if (gecerli || !liste.any((o) => o.gecerli)) olcumGecerliYap(yeni.id);
    _degisti.add(null);
  }

  void olcumGecerliYap(String id) {
    final liste = olcumler.values.firstWhere(
      (l) => l.any((o) => o.id == id),
      orElse: () => throw KayitBulunamadiHatasi(),
    );
    for (var i = 0; i < liste.length; i++) {
      liste[i] = liste[i].kopyala(gecerli: liste[i].id == id);
    }
    _degisti.add(null);
  }

  void olcumModeleKat(String id, bool dahil) {
    for (final liste in olcumler.values) {
      for (var i = 0; i < liste.length; i++) {
        if (liste[i].id == id) {
          liste[i] = liste[i].kopyala(modeleDahil: dahil);
        }
      }
    }
    _degisti.add(null);
  }

  void olcumArsivle(String id) {
    for (final liste in olcumler.values) {
      final eski = liste.where((o) => o.id == id).firstOrNull;
      if (eski == null) continue;
      liste.remove(eski);
      if (eski.gecerli && liste.isNotEmpty) {
        olcumGecerliYap(([...liste]..sort(olcumSirasi)).first.id);
      }
      _degisti.add(null);
      return;
    }
    throw KayitBulunamadiHatasi();
  }

  Stream<List<CihazOlcum>> olcumleriIzle(String receteId) => _izle(
        () async => [...?olcumler[receteId]]..sort(olcumSirasi),
      );

  @override
  Future<void> arsivle(String id) async => _arsivDegistir(id, true);

  @override
  Future<void> arsivdenCikar(String id) async => _arsivDegistir(id, false);

  /// Yalnız testler için: Drift'te `FotografDeposu`'nun yazdığı
  /// `recete.ana_fotograf_id`'yi taklit eder (bellek fotoğraf deposu bunu
  /// yazmaz).
  void anaFotografIdYaz(String id, String? fotografId) =>
      _kopyala(id, anaFotografId: fotografId, anaYaz: true);

  @override
  Future<void> onayla(String id) async {
    if (!_receteler.containsKey(id)) throw KayitBulunamadiHatasi();
    _kopyala(id, durum: ReceteDurumu.onayli, guncelleme: _simdi());
  }

  void _arsivDegistir(String id, bool arsivlendi) {
    if (arsivHatasi) throw StateError('test: arşiv hatası');
    if (!_receteler.containsKey(id)) throw KayitBulunamadiHatasi();
    _kopyala(id, arsivlendi: arsivlendi, guncelleme: _simdi());
  }

  void hedefFotografiVar(String hedefId) {
    final h = hedefler[hedefId]!;
    hedefler[hedefId] = RenkHedefi(id: h.id, renk: h.renk, fotografVar: true);
    _degisti.add(null);
  }

  void _kopyala(
    String id, {
    ReceteDurumu? durum,
    bool? arsivlendi,
    String? anaFotografId,
    bool anaYaz = false,
    DateTime? guncelleme,
  }) {
    final r = _receteler[id]!;
    _receteler[id] = Recete(
      id: r.id,
      kod: r.kod,
      renkAdi: r.renkAdi,
      renkAilesi: r.renkAilesi,
      bazMalzemeId: r.bazMalzemeId,
      numuneKalinligiMm: r.numuneKalinligiMm,
      durum: durum ?? r.durum,
      musteri: r.musteri,
      tarih: r.tarih,
      notlar: r.notlar,
      arsivlendi: arsivlendi ?? r.arsivlendi,
      anaFotografId: anaYaz ? anaFotografId : r.anaFotografId,
      olusturmaZamani: r.olusturmaZamani,
      guncellemeZamani: guncelleme ?? r.guncellemeZamani,
      partiMiktariKg: r.partiMiktariKg,
      denemeNo: r.denemeNo,
    );
    _degisti.add(null);
  }

  static Recete _yeni(
    String id,
    ReceteGirdisi g,
    DateTime olusturma,
    DateTime guncelleme, {
    required bool arsivlendi,
    String? anaFotografId,
    int? denemeNo,
  }) =>
      Recete(
        id: id,
        kod: g.kod,
        renkAdi: g.renkAdi,
        renkAilesi: g.renkAilesi,
        bazMalzemeId: g.bazMalzemeId,
        numuneKalinligiMm: g.numuneKalinligiMm,
        durum: g.durum,
        musteri: g.musteri,
        tarih: g.tarih,
        notlar: g.notlar,
        arsivlendi: arsivlendi,
        anaFotografId: anaFotografId,
        olusturmaZamani: olusturma,
        guncellemeZamani: guncelleme,
        partiMiktariKg: g.partiMiktariKg,
        denemeNo: denemeNo,
      );
}

class _Kalem {
  _Kalem(
    this.id,
    this.pigmentId,
    this.oranPhr,
    this.sira, [
    this.girisMiktari,
    this.girisBirimi,
  ]);

  final String id;
  final String pigmentId;
  final double oranPhr;
  final int sira;
  final double? girisMiktari;
  final MiktarBirimi? girisBirimi;
}
