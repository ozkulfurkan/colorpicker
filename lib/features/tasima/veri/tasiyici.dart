import 'package:renk_recetesi/features/tasima/veri/tasima_deposu.dart';

/// Taşımadaki kayıt sayıları (kalemler reçeteyle birlikte taşınır, ayrıca
/// sayılmaz).
final class TasimaSayilari {
  const TasimaSayilari({
    this.baz = 0,
    this.pigment = 0,
    this.recete = 0,
    this.fotograf = 0,
  });

  final int baz;
  final int pigment;
  final int recete;
  final int fotograf;

  int get toplam => baz + pigment + recete + fotograf;

  TasimaSayilari operator -(TasimaSayilari o) => TasimaSayilari(
        baz: baz - o.baz,
        pigment: pigment - o.pigment,
        recete: recete - o.recete,
        fotograf: fotograf - o.fotograf,
      );

  @override
  bool operator ==(Object other) =>
      other is TasimaSayilari &&
      other.baz == baz &&
      other.pigment == pigment &&
      other.recete == recete &&
      other.fotograf == fotograf;

  @override
  int get hashCode => Object.hash(baz, pigment, recete, fotograf);

  @override
  String toString() =>
      'TasimaSayilari(baz: $baz, pigment: $pigment, recete: $recete, '
      'fotograf: $fotograf)';
}

/// Yerel verinin buluta göre durumu.
final class TasimaDurumu {
  const TasimaDurumu({
    this.yerel = const TasimaSayilari(),
    this.eksik = const TasimaSayilari(),
    this.atlanan = const TasimaSayilari(),
    this.kodCakisanReceteler = const [],
  });

  /// Cihazdaki kayıtlar (varsayılan baz malzemeler dahil).
  final TasimaSayilari yerel;

  /// Bulutta henüz olmayan ve taşınabilecek kayıtlar.
  final TasimaSayilari eksik;

  /// Taşınamayanlar: kodu bulutta başka bir reçetede olan reçeteler (ve
  /// fotoğrafları), dosyası ya da düzeltme bilgisi bozuk fotoğraflar.
  final TasimaSayilari atlanan;

  /// Kodu bulutta başka reçetede olan yerel reçetelerin kodları.
  final List<String> kodCakisanReceteler;

  /// Bulutta olanlar (kimliğiyle ya da baz/pigment için koduyla).
  TasimaSayilari get bulutta => yerel - eksik - atlanan;

  /// "Buluta taşı" kartı gösterilsin mi?
  bool get tasinacakVar => eksik.toplam > 0;
}

enum TasimaAsamasi { kayitlar, fotograflar }

final class TasimaIlerlemesi {
  const TasimaIlerlemesi(this.asama, this.tamamlanan, this.toplam);

  final TasimaAsamasi asama;
  final int tamamlanan;
  final int toplam;

  double get oran => toplam == 0 ? 1 : tamamlanan / toplam;
}

/// Bulut sınırları (supabase/migrations/0001_ilk_sema.sql).
const int _fotografBaytEnCok = 5242880;

/// Varsayılan baz malzemeler buluttaki tohumlarla koda göre eşlenir.
///
/// Yerelden buluta tek seferlik taşıma (docs/BULUT.md 7, TASARIM 15.6):
/// - bazlar ve pigmentler **koda göre** buluttakilerle eşlenir (bulutta aynı
///   kod varsa o kayıt kullanılır, yenisi eklenmez); diğerleri ve bütün
///   reçeteler, kalemler, fotoğraflar **kendi kimlikleri ve zamanlarıyla**
///   eklenir,
/// - kayıtlar `toplu_ekle` ile en çok [parcaSatirEnCok] satırlık parçalarla
///   (bir reçete ve kalemleri hep aynı parçada; reçete arşivi kendi
///   parçasında), sonra fotoğraflar önce dosya yüklenip [fotografParcaEnCok]
///   fotoğraflık parçalarla, en son baz/pigment arşiv bayrakları gönderilir,
/// - kimlik korunduğu için yarıda kesilirse yeniden çalıştırılabilir:
///   bulutta olanlar atlanır, kalanlar eklenir,
/// - kodu bulutta başka bir reçetede olan reçete taşınmaz, sonuçta listelenir,
/// - yerel veri silinmez.
final class Tasiyici {
  Tasiyici(
    this._kaynak,
    this._hedef, {
    this.parcaSatirEnCok = 2000,
    this.fotografParcaEnCok = 50,
  });

  final TasimaKaynagi _kaynak;
  final TasimaHedefi _hedef;
  final int parcaSatirEnCok;
  final int fotografParcaEnCok;

  /// Kart için: yerelde kayıt yoksa bulut sorulmaz.
  Future<TasimaDurumu> durum() async {
    final yerel = await _kaynak.oku();
    if (yerel.pigmentler.isEmpty &&
        yerel.receteler.isEmpty &&
        yerel.fotograflar.isEmpty &&
        yerel.bazlar.every((b) => _tohumKodlari.contains(b['kod']))) {
      return TasimaDurumu(yerel: _plan(yerel, null).yerel);
    }
    return _plan(yerel, await _hedef.kimlikler()).durum;
  }

  /// Taşır; sonunda bulutu yeniden okuyup son durumu döndürür. Hata olursa
  /// eklenenler bulutta kalır, hata atılır (yeniden çalıştırılabilir).
  Future<TasimaDurumu> tasi({
    void Function(TasimaIlerlemesi ilerleme)? ilerleme,
  }) async {
    final yerel = await _kaynak.oku();
    final plan = _plan(yerel, await _hedef.kimlikler());
    try {
      final toplam = plan.kayitParcalari.length +
          plan.fotograflar.length +
          (plan.fotograflar.length / fotografParcaEnCok).ceil() +
          (plan.arsivBaz.isEmpty && plan.arsivPigment.isEmpty ? 0 : 1);
      var tamam = 0;
      void bildir(TasimaAsamasi asama) =>
          ilerleme?.call(TasimaIlerlemesi(asama, tamam, toplam));

      bildir(TasimaAsamasi.kayitlar);
      for (final parca in plan.kayitParcalari) {
        await _hedef.topluEkle(parca.json());
        tamam++;
        bildir(TasimaAsamasi.kayitlar);
      }

      for (var bas = 0; bas < plan.fotograflar.length;
          bas += fotografParcaEnCok) {
        final grup = plan.fotograflar.skip(bas).take(fotografParcaEnCok);
        final satirlar = <BulutSatiri>[];
        for (final f in grup) {
          final id = f['id'] as String;
          final receteId = f['recete_id'] as String;
          final bayt = await _kaynak.fotografBayti(id);
          if (bayt != null && bayt.isNotEmpty) {
            await _hedef.fotografYukle(receteId, id, bayt);
            satirlar.add(f);
          }
          tamam++;
          bildir(TasimaAsamasi.fotograflar);
        }
        if (satirlar.isNotEmpty) {
          await _hedef.topluEkle({
            'fotograflar': [
              for (final f in satirlar)
                {...f}..remove('arsivlendi'),
            ],
            'ana_fotograflar': [
              for (final f in satirlar)
                if (yerel.anaFotograflar[f['recete_id']] == f['id'])
                  {'recete_id': f['recete_id'], 'fotograf_id': f['id']},
            ],
            'arsiv': {
              'fotograf': [
                for (final f in satirlar)
                  // Ana fotoğraf arşivlenemez (yerelde de öyle; güvence).
                  if (f['arsivlendi'] == true &&
                      yerel.anaFotograflar[f['recete_id']] != f['id'])
                    f['id'],
              ],
            },
          });
        }
        tamam++;
        bildir(TasimaAsamasi.fotograflar);
      }

      if (plan.arsivBaz.isNotEmpty || plan.arsivPigment.isNotEmpty) {
        await _hedef.topluEkle({
          'arsiv': {'baz': plan.arsivBaz, 'pigment': plan.arsivPigment},
        });
        tamam++;
        bildir(TasimaAsamasi.fotograflar);
      }
    } finally {
      await _hedef.bitti();
    }
    return _plan(yerel, await _hedef.kimlikler()).durum;
  }

  /// [bulut] `null` ise yalnız yerel sayılar (bulut sorulmadı).
  _Plan _plan(YerelVeri v, BulutKimlikleri? bulut) {
    final b = bulut ?? const BulutKimlikleri();
    final yerelSayilar = TasimaSayilari(
      baz: v.bazlar.length,
      pigment: v.pigmentler.length,
      recete: v.receteler.length,
      fotograf: v.fotograflar.length,
    );
    final plan = _Plan(yerelSayilar);
    if (bulut == null) return plan;

    final bulutBaz = b.bazKodlari.values.toSet();
    final bulutPigment = b.pigmentKodlari.values.toSet();
    final bulutRecete = b.receteKodlari.values.toSet();

    // Baz ve pigment: kimlikle bulutta (önceki taşıma) → aynı kimlik; aynı
    // kod bulutta → buluttaki kimlik; yoksa kendi kimliğiyle eklenir.
    final bazHedef = <String, String>{};
    final pigmentHedef = <String, String>{};
    var eksikBaz = 0, eksikPigment = 0;
    final yeniBazlar = <BulutSatiri>[];
    final yeniPigmentler = <BulutSatiri>[];
    void esle(
      List<BulutSatiri> satirlar,
      Set<String> bulutKimlik,
      Map<String, String> bulutKod,
      Map<String, String> hedef,
      List<BulutSatiri> yeniler,
      List<String> arsiv,
    ) {
      for (final s in satirlar) {
        final id = s['id'] as String;
        final arsivli = s['arsivlendi'] == true;
        if (bulutKimlik.contains(id)) {
          hedef[id] = id;
          if (arsivli) arsiv.add(id);
        } else if (bulutKod[s['kod']] case final bulutId?) {
          // Bulutta aynı kodlu kayıt: ona bağlanır, durumuna dokunulmaz.
          hedef[id] = bulutId;
        } else {
          hedef[id] = id;
          yeniler.add({...s}..remove('arsivlendi'));
          if (arsivli) arsiv.add(id);
        }
      }
    }

    esle(v.bazlar, bulutBaz, b.bazKodlari, bazHedef, yeniBazlar,
        plan.arsivBaz);
    esle(v.pigmentler, bulutPigment, b.pigmentKodlari, pigmentHedef,
        yeniPigmentler, plan.arsivPigment);
    eksikBaz = yeniBazlar.length;
    eksikPigment = yeniPigmentler.length;

    final parcalar = plan.kayitParcalari;
    _Parca yer(int satir) {
      if (parcalar.isEmpty ||
          (parcalar.last.satir > 0 &&
              parcalar.last.satir + satir > parcaSatirEnCok)) {
        parcalar.add(_Parca());
      }
      return parcalar.last..satir += satir;
    }

    for (final s in yeniBazlar) {
      yer(1).bazlar.add(s);
    }
    for (final s in yeniPigmentler) {
      yer(1).pigmentler.add(s);
    }

    final kalemler = <String, List<BulutSatiri>>{};
    for (final k in v.kalemler) {
      (kalemler[k['recete_id'] as String] ??= []).add(k);
    }

    final atlananRecete = <String>{};
    var eksikRecete = 0;
    for (final r in v.receteler) {
      final id = r['id'] as String;
      if (bulutRecete.contains(id)) continue;
      final kod = r['kod'] as String;
      if (b.receteKodlari.containsKey(kod)) {
        atlananRecete.add(id);
        plan.kodCakisanReceteler.add(kod);
        continue;
      }
      eksikRecete++;
      final kendiKalemleri = kalemler[id] ?? const [];
      final parca = yer(1 + kendiKalemleri.length);
      parca.receteler.add({
        ...r,
        'baz_malzeme_id': _hedefKimlik(bazHedef, r['baz_malzeme_id']),
      }..remove('arsivlendi'));
      if (r['arsivlendi'] == true) parca.arsivRecete.add(id);
      for (final k in kendiKalemleri) {
        parca.kalemler.add({
          ...k,
          'pigment_id': _hedefKimlik(pigmentHedef, k['pigment_id']),
        });
      }
    }

    var atlananFoto = 0;
    for (final f in v.fotograflar) {
      final receteId = f['recete_id'] as String;
      if (b.fotograflar.contains(f['id'])) continue;
      final boyut = f['boyut_bayt'] as int?;
      if (atlananRecete.contains(receteId) ||
          f['duzeltme_bilgisi'] == null ||
          boyut == null ||
          boyut < 1 ||
          boyut > _fotografBaytEnCok) {
        atlananFoto++;
        continue;
      }
      plan.fotograflar.add(f);
    }

    plan.kodCakisanReceteler.sort();
    plan.eksik = TasimaSayilari(
      baz: eksikBaz,
      pigment: eksikPigment,
      recete: eksikRecete,
      fotograf: plan.fotograflar.length,
    );
    plan.atlanan = TasimaSayilari(
      recete: atlananRecete.length,
      fotograf: atlananFoto,
    );
    return plan;
  }

  static String _hedefKimlik(Map<String, String> hedef, Object? yerelId) {
    final id = hedef[yerelId];
    if (id == null) throw StateError('Kimlik eşlenemedi: $yerelId');
    return id;
  }
}

/// Varsayılan baz malzeme kodları (yerel ve bulut tohumu; B9).
const Set<String> _tohumKodlari = {'TPR', 'PVC-MIK', 'PVC-AIR', 'TPU', 'DIGER'};

final class _Plan {
  _Plan(this.yerel);

  final TasimaSayilari yerel;
  TasimaSayilari eksik = const TasimaSayilari();
  TasimaSayilari atlanan = const TasimaSayilari();
  final List<String> kodCakisanReceteler = [];
  final List<_Parca> kayitParcalari = [];
  final List<BulutSatiri> fotograflar = [];
  final List<String> arsivBaz = [];
  final List<String> arsivPigment = [];

  TasimaDurumu get durum => TasimaDurumu(
        yerel: yerel,
        eksik: eksik,
        atlanan: atlanan,
        kodCakisanReceteler: List.unmodifiable(kodCakisanReceteler),
      );
}

/// Bir `toplu_ekle` çağrısının kayıtları.
final class _Parca {
  int satir = 0;
  final List<BulutSatiri> bazlar = [];
  final List<BulutSatiri> pigmentler = [];
  final List<BulutSatiri> receteler = [];
  final List<BulutSatiri> kalemler = [];
  final List<String> arsivRecete = [];

  Map<String, Object?> json() => {
        'bazlar': bazlar,
        'pigmentler': pigmentler,
        'receteler': receteler,
        'kalemler': kalemler,
        'arsiv': {'recete': arsivRecete},
      };
}
