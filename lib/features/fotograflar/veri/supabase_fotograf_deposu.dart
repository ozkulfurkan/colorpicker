import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:renk_recetesi/core/bulut/bulut_hatasi.dart';
import 'package:renk_recetesi/core/bulut/postgrest.dart';
import 'package:renk_recetesi/core/bulut/yenileme.dart';
import 'package:renk_recetesi/core/renk/renk.dart';
import 'package:renk_recetesi/core/veri/kimlik.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf.dart';
import 'package:renk_recetesi/features/fotograflar/veri/fotograf_deposu.dart';

/// [FotografDeposu]'nun Supabase uygulaması (docs/BULUT.md 2, 4, 5).
///
/// - Satırlar `fotograf` tablosunda; JPEG baytları özel `fotograflar`
///   kovasında, yol `<recete_id>/<fotograf_id>.jpg`.
/// - Ekleme: önce dosya yüklenir (yüzdeli ilerleme), sonra RPC
///   `fotograf_ekle` satırı yazar ve gerekirse ana yapar. Yükleme başarılı,
///   satır başarısızsa yeniden denemede aynı kimlikle dosya "zaten var"
///   sayılır (yinelenmez).
/// - Gösterim: imzalı adres yok, oturumlu indirme; baytlar oturum boyunca
///   bellekte önbelleklenir (fotoğraf değişmez; çıkış trafiği azalır).
///   Depo oturum değişince yeniden kurulduğu için çıkışta önbellek atılır.
final class SupabaseFotografDeposu implements FotografDeposu {
  SupabaseFotografDeposu(
    this._istemci,
    this._yenileyici, {
    this.onbellekBaytEnCok = 64 * 1024 * 1024,
  });

  final SupabaseClient _istemci;
  final Yenileyici _yenileyici;

  /// İstemcinin oturumlu HTTP istemcisi (erişim anahtarını ve `apikey`'i
  /// kendisi ekler, süresi dolmuşsa yeniler).
  http.Client get _http => _istemci.rest.httpClient ?? http.Client();

  static const String kova = 'fotograflar';

  /// Önbelleğin en çok tutacağı bayt (en eski kullanılan önce atılır).
  final int onbellekBaytEnCok;

  final LinkedHashMap<String, Uint8List> _onbellek = LinkedHashMap();
  int _onbellekBayt = 0;

  /// Fotoğraf kimliği → reçete kimliği (dosya yolu için; listelerden dolar).
  final Map<String, String> _receteKimlikleri = {};

  static const String _sutunlar =
      'id, recete_id, cekim_tarihi, bolge_x, bolge_y, bolge_gen, bolge_yuk, '
      'duzeltme_bilgisi, ham_r, ham_g, ham_b, foto_l, foto_a, foto_b, '
      'arsivlendi, olusturma_zamani, guncelleme_zamani, '
      'recete!fotograf_recete_id_fkey(ana_fotograf_id)';

  /// Önbellekteki fotoğraf sayısı (testler için).
  int get onbellekSayisi => _onbellek.length;

  static String dosyaYolu(String receteId, String fotografId) =>
      '$receteId/$fotografId.jpg';

  DuzeltmeBilgisi _duzeltme(String id, Object? json) {
    final d = DuzeltmeBilgisi.cozVeyaOkunamadi(jsonEncode(json));
    if (d is DuzeltmeOkunamadi) {
      developer.log('Fotoğraf $id: düzeltme bilgisi okunamadı',
          name: 'renk_recetesi.fotograf');
    }
    return d;
  }

  Fotograf _modele(Satir s) {
    final id = s['id'] as String;
    final receteId = s['recete_id'] as String;
    _receteKimlikleri[id] = receteId;
    final recete = s['recete'] as Satir?;
    return Fotograf(
      id: id,
      receteId: receteId,
      cekimTarihi: zamanOku(s['cekim_tarihi']),
      bolge: NumuneBolgesi(
        x: ondalikOku(s['bolge_x'])!,
        y: ondalikOku(s['bolge_y'])!,
        gen: ondalikOku(s['bolge_gen'])!,
        yuk: ondalikOku(s['bolge_yuk'])!,
      ),
      duzeltme: _duzeltme(id, s['duzeltme_bilgisi']),
      hamOrtalama: Srgb(ondalikOku(s['ham_r'])!, ondalikOku(s['ham_g'])!,
          ondalikOku(s['ham_b'])!),
      fotoLab: Lab(ondalikOku(s['foto_l'])!, ondalikOku(s['foto_a'])!,
          ondalikOku(s['foto_b'])!),
      ana: recete?['ana_fotograf_id'] == id,
      arsivlendi: s['arsivlendi'] as bool,
      olusturmaZamani: zamanOku(s['olusturma_zamani']),
      guncellemeZamani: zamanOku(s['guncelleme_zamani']),
    );
  }

  Future<Fotograf?> _tek(String fotografId) async {
    if (!uuidMi(fotografId)) return null;
    return bulutla(() async {
      final satir = await _istemci
          .from('fotograf')
          .select(_sutunlar)
          .eq('id', fotografId)
          .maybeSingle();
      return satir == null ? null : _modele(satir);
    });
  }

  @override
  Stream<List<Fotograf>> receteFotograflariniIzle(String receteId) =>
      cekmeAkisi(_yenileyici, () async {
        if (!uuidMi(receteId)) return const <Fotograf>[];
        return bulutla(() async {
          final satirlar = await sayfaliOku(() => _istemci
              .from('fotograf')
              .select(_sutunlar)
              .eq('recete_id', receteId)
              .eq('arsivlendi', false)
              .order('id'));
          return satirlar.map(_modele).toList()..sort(fotografSirasi);
        });
      });

  /// Ana fotoğrafı olan reçeteler ve ana fotoğrafın değerleri.
  Future<List<(String, Satir)>> _anaFotolar() => bulutla(() async {
        final satirlar = await sayfaliOku(() => _istemci
            .from('recete')
            .select('id, ana:fotograf!recete_ana_fotograf_fk('
                'id, foto_l, foto_a, foto_b, duzeltme_bilgisi, arsivlendi)')
            .not('ana_fotograf_id', 'is', null)
            .order('id'));
        return [
          for (final s in satirlar)
            if (s['ana'] case final Satir ana when ana['arsivlendi'] == false)
              (s['id'] as String, ana),
        ];
      });

  static Lab _lab(Satir f) => Lab(ondalikOku(f['foto_l'])!,
      ondalikOku(f['foto_a'])!, ondalikOku(f['foto_b'])!);

  @override
  Stream<Map<String, Lab>> anaFotoLablariniIzle() =>
      cekmeAkisi(_yenileyici, () async {
        return {for (final (id, f) in await _anaFotolar()) id: _lab(f)};
      });

  @override
  Stream<Map<String, AnaFotoOzeti>> anaFotolariIzle() =>
      cekmeAkisi(_yenileyici, anaFotoOzetleri);

  /// [anaFotolariIzle]'nin tek seferlik okuması (yedek, aktarım deposu).
  Future<Map<String, AnaFotoOzeti>> anaFotoOzetleri() async => {
        for (final (id, f) in await _anaFotolar())
          id: AnaFotoOzeti(
            fotografId: f['id'] as String,
            fotoLab: _lab(f),
            duzeltme: _duzeltme(f['id'] as String, f['duzeltme_bilgisi']),
          ),
      };

  @override
  Stream<Fotograf?> tekIzle(String fotografId) =>
      cekmeAkisi(_yenileyici, () => _tek(fotografId));

  @override
  Future<Uint8List?> baytGetir(String fotografId) async {
    final onbellekte = _onbellek.remove(fotografId);
    if (onbellekte != null) {
      _onbellek[fotografId] = onbellekte; // en son kullanılan
      return onbellekte;
    }
    var receteId = _receteKimlikleri[fotografId];
    if (receteId == null) {
      receteId = (await _tek(fotografId))?.receteId;
      if (receteId == null) return null;
    }
    return dosyaGetir(receteId, fotografId);
  }

  /// `<klasör>/<kimlik>.jpg`; önbellekten ya da kovadan.
  Future<Uint8List> dosyaGetir(String klasor, String fotografId) async {
    final onbellekte = _onbellek[fotografId];
    if (onbellekte != null) return onbellekte;
    final yol = dosyaYolu(klasor, fotografId);
    final bayt = await bulutla(
      () => _istemci.storage.from(kova).download(yol),
      zamanAsimi: const Duration(seconds: 60),
    );
    _onbellegeKoy(fotografId, bayt);
    return bayt;
  }

  void _onbellegeKoy(String id, Uint8List bayt) {
    if (bayt.length > onbellekBaytEnCok) return;
    // Aynı fotoğraf aynı anda iki kez istenmiş olabilir.
    _onbellekBayt -= _onbellek.remove(id)?.length ?? 0;
    _onbellek[id] = bayt;
    _onbellekBayt += bayt.length;
    while (_onbellekBayt > onbellekBaytEnCok && _onbellek.isNotEmpty) {
      final eski = _onbellek.keys.first;
      _onbellekBayt -= _onbellek.remove(eski)!.length;
    }
  }

  @override
  Future<Fotograf> ekle(
    FotografGirdisi girdi, {
    String? id,
    void Function(double oran)? ilerleme,
  }) async {
    final cekim = fotografGirdisiniDenetle(girdi, simdi: DateTime.now());
    final kimlik = id ?? yeniKimlik();
    try {
      final mevcut = await _tek(kimlik);
      if (mevcut != null) {
        ilerleme?.call(1);
        return mevcut;
      }
      if (!uuidMi(girdi.receteId)) throw KayitBulunamadiHatasi();
      final recete = await bulutla(() => _istemci
          .from('recete')
          .select('id')
          .eq('id', girdi.receteId)
          .maybeSingle());
      if (recete == null) throw KayitBulunamadiHatasi();

      final d = girdi.dosya;
      await _yukle(dosyaYolu(girdi.receteId, kimlik), d.bayt, ilerleme);

      final b = girdi.bolge;
      final h = girdi.hamOrtalama;
      final lab = girdi.fotoLab;
      await bulutla(() async {
        try {
          await _istemci.rpc<Object?>('fotograf_ekle', params: {
            'p_fotograf': {
              'id': kimlik,
              'recete_id': girdi.receteId,
              'cekim_tarihi': zamanYaz(cekim),
              'bolge_x': b.x,
              'bolge_y': b.y,
              'bolge_gen': b.gen,
              'bolge_yuk': b.yuk,
              'duzeltme_bilgisi': girdi.duzeltme.toJson(),
              'ham_r': h.r,
              'ham_g': h.g,
              'ham_b': h.b,
              'foto_l': lab.l,
              'foto_a': lab.a,
              'foto_b': lab.b,
              'genislik': d.genislik,
              'yukseklik': d.yukseklik,
              'boyut_bayt': d.bayt.length,
              'mime': d.mime,
            },
            'p_ana_yap': girdi.anaYap,
          });
        } catch (hata) {
          // Yanıt gelmeden kopan ilk deneme yazılmış olabilir.
          if (benzersizlikHatasiMi(hata) && await _tek(kimlik) != null) return;
          rethrow;
        }
      });
      // Az önce yüklenen baytlar önbelleğe (detayda yeniden indirilmez).
      _onbellegeKoy(kimlik, Uint8List.fromList(d.bayt));
    } finally {
      await _yenileyici.yazmadanSonra();
    }
    final eklenen = await _tek(kimlik);
    if (eklenen == null) throw KayitBulunamadiHatasi();
    return eklenen;
  }

  /// Dosyayı `<recete_id>/<fotograf_id>.jpg` olarak yükler (yerelden
  /// buluta taşıma); zaten varsa başarılı sayılır.
  Future<void> dosyaYukle(
    String receteId,
    String fotografId,
    List<int> bayt,
  ) =>
      _yukle(dosyaYolu(receteId, fotografId), bayt, null);

  /// Dosyayı kovaya yükler; gönderilen bayt oranını [ilerleme]'ye bildirir.
  /// Dosya zaten varsa (aynı kimlikle yeniden deneme) başarılı sayılır.
  ///
  /// `storage.uploadBinary` ilerleme vermediği için istek elle kurulur
  /// (aynı adres ve başlıklar). Web'de tarayıcı gövdeyi tek parça
  /// gönderdiğinden oran başta ve sonda bildirilir.
  Future<void> _yukle(
    String yol,
    List<int> bayt,
    void Function(double oran)? ilerleme,
  ) async {
    final depolama = _istemci.storage;
    final adres = Uri.parse('${depolama.url}/object/$kova/$yol');
    final istek = _IlerlemeliIstek(adres, bayt, ilerleme)
      ..headers.addAll({
        'content-type': 'image/jpeg',
        'cache-control': 'max-age=31536000',
        'x-upsert': 'false',
      });
    ilerleme?.call(0);
    final yanit = await bulutla(
      () async => http.Response.fromStream(await _http.send(istek)),
      zamanAsimi: const Duration(minutes: 2),
    );
    if (yanit.statusCode >= 200 && yanit.statusCode < 300) {
      ilerleme?.call(1);
      return;
    }
    final hata = _depolamaHatasi(yanit);
    if (hata.statusCode == '409' ||
        hata.message.toLowerCase().contains('already exists')) {
      ilerleme?.call(1);
      return;
    }
    throw bulutHatasi(hata);
  }

  static StorageException _depolamaHatasi(http.Response yanit) {
    var mesaj = '';
    var durum = '${yanit.statusCode}';
    try {
      final govde = jsonDecode(yanit.body);
      if (govde is Map) {
        mesaj = '${govde['message'] ?? govde['error'] ?? ''}';
        final ic = govde['statusCode'];
        if (ic != null) durum = '$ic';
      }
    } catch (_) {}
    return StorageException(mesaj, statusCode: durum);
  }

  @override
  Future<void> anaYap(String fotografId) async {
    final foto = await _tek(fotografId);
    if (foto == null) throw KayitBulunamadiHatasi();
    if (foto.ana) return;
    if (foto.arsivlendi) throw ArsivliFotografHatasi();
    await _yaz('recete', foto.receteId, () => _istemci
        .from('recete')
        .update({'ana_fotograf_id': fotografId})
        .eq('id', foto.receteId)
        .select('id'));
  }

  @override
  Future<void> arsivle(String fotografId) async {
    final foto = await _tek(fotografId);
    if (foto == null) throw KayitBulunamadiHatasi();
    if (foto.ana) throw AnaFotografArsivlenemezHatasi();
    await _arsivYaz(fotografId, true);
  }

  @override
  Future<void> arsivdenCikar(String fotografId) async {
    if (await _tek(fotografId) == null) throw KayitBulunamadiHatasi();
    await _arsivYaz(fotografId, false);
  }

  Future<void> _arsivYaz(String fotografId, bool arsivli) =>
      _yaz('fotograf', fotografId, () =>
      _istemci
          .from('fotograf')
          .update({'arsivlendi': arsivli})
          .eq('id', fotografId)
          .select('id'));

  Future<void> _yaz(
    String tablo,
    String id,
    Future<List<Satir>> Function() islem,
  ) async {
    try {
      await bulutla(() async {
        if ((await islem()).isEmpty) await guncellenemedi(_istemci, tablo, id);
      });
    } finally {
      await _yenileyici.yazmadanSonra();
    }
  }
}

/// Gövdesi parça parça okunan istek: okunan (gönderilmeye verilen) bayt
/// oranı bildirilir. Yerel platformda soket geri basıncı uyguladığı için
/// oran gerçek gönderime yakındır.
final class _IlerlemeliIstek extends http.BaseRequest {
  _IlerlemeliIstek(Uri adres, this._bayt, this._ilerleme)
      : super('POST', adres) {
    contentLength = _bayt.length;
  }

  final List<int> _bayt;
  final void Function(double oran)? _ilerleme;

  static const int _parca = 32 * 1024;

  @override
  http.ByteStream finalize() {
    super.finalize();
    Stream<List<int>> akis() async* {
      for (var i = 0; i < _bayt.length; i += _parca) {
        final son = i + _parca < _bayt.length ? i + _parca : _bayt.length;
        yield _bayt.sublist(i, son);
        _ilerleme?.call(son / _bayt.length * 0.95);
      }
    }

    return http.ByteStream(akis());
  }
}
