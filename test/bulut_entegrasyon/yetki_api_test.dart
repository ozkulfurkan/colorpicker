// Yetki, uygulamanın depoları olmadan doğrudan API'ye karşı (docs/BULUT.md 2):
// izleyici ve ikinci adımı geçmemiş yönetici hiçbir şey yazamaz, girişsiz
// hiçbir tablo ve fotoğraf okunamaz.

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:renk_recetesi/core/veri/kimlik.dart';
import 'package:renk_recetesi/features/gecmis/veri/gecmis.dart';
import 'package:renk_recetesi/features/gecmis/veri/gecmis_deposu.dart';
import 'package:renk_recetesi/features/oturum/veri/oturum.dart';
import 'package:renk_recetesi/features/oturum/veri/supabase_oturum_deposu.dart';

import 'ortak.dart';

/// `public` şemasındaki bütün tablolar; yeni tablo eklenince buraya da
/// eklenir (`supabase/tests/09_tablolar.sql` yeni tabloda kırmızı olur).
const _tablolar = [
  'profil',
  'baz_malzeme',
  'pigment',
  'recete',
  'recete_kalem',
  'fotograf',
  'gecmis',
  'cihaz_olcum',
  'ayar',
];

const _rpcler = {
  'recete_ekle': {'p_recete': <String, Object>{}, 'p_kalemler': <Object>[]},
  'recete_guncelle': {
    'p_id': '30000000-0000-4000-8000-000000000001',
    'p_beklenen': '2026-01-01T00:00:00Z',
    'p_recete': <String, Object>{},
    'p_kalemler': <Object>[],
  },
  'fotograf_ekle': {'p_fotograf': <String, Object>{}, 'p_ana_yap': false},
  'toplu_ekle': {'p': <String, Object>{}},
  'olcum_kaydet': {
    'p_recete_id': '30000000-0000-4000-8000-000000000001',
    'p_olcum': <String, Object>{'l': 1, 'a': 1, 'b': 1},
  },
  'olcum_gecerli_yap': {'p_id': '30000000-0000-4000-8000-000000000001'},
  'olcum_arsivle': {'p_id': '30000000-0000-4000-8000-000000000001'},
  'olcum_toplu_ekle': {'p': <Object>[]},
};

final Matcher _yetkiYok = throwsA(
  isA<PostgrestException>().having((e) => e.code, 'code', '42501'),
);

void main() {
  HttpOverrides.global = null;
  final atla = supabaseYoksaAtla;

  group('doğrudan API yetkileri', () {
    late SupabaseClient yonetici;
    late String recete;
    late String pigment;
    late String baz;
    late String yol;

    setUpAll(() async {
      yonetici = await kullaniciIstemcisi('yonetici');
      baz = yeniKimlik();
      pigment = yeniKimlik();
      recete = yeniKimlik();
      await yonetici.from('baz_malzeme').insert(
          {'id': baz, 'kod': benzersizKod('B'), 'ad': 'Baz', 'tip': 'tpr'});
      await yonetici.from('pigment').insert({
        'id': pigment,
        'kod': benzersizKod('P'),
        'ad': 'Pigment',
        'renk_ailesi': 'mavi',
        'tip': 'toz',
      });
      await yonetici.rpc<Object?>('recete_ekle', params: {
        'p_recete': {
          'id': recete,
          'kod': benzersizKod('R'),
          'renk_adi': 'Mavi',
          'renk_ailesi': 'mavi',
          'baz_malzeme_id': baz,
        },
        'p_kalemler': [
          {'pigment_id': pigment, 'oran_phr': 1},
        ],
      });
      yol = '$recete/${yeniKimlik()}.jpg';
      await yonetici.storage.from('fotograflar').uploadBinary(
            yol,
            Uint8List.fromList([0xff, 0xd8, 0xff, 0xd9]),
            fileOptions: const FileOptions(contentType: 'image/jpeg'),
          );
    });

    Future<void> yazamaz(SupabaseClient istemci) async {
      await expectLater(
        istemci.from('pigment').insert({
          'kod': benzersizKod('X'),
          'ad': 'X',
          'renk_ailesi': 'mavi',
          'tip': 'toz',
        }),
        _yetkiYok,
      );
      await expectLater(
        istemci.from('baz_malzeme').insert(
            {'kod': benzersizKod('X'), 'ad': 'X', 'tip': 'tpr'}),
        _yetkiYok,
      );
      await expectLater(
        istemci.from('recete').insert({
          'kod': benzersizKod('X'),
          'renk_adi': 'X',
          'renk_ailesi': 'mavi',
          'baz_malzeme_id': baz,
        }),
        _yetkiYok,
      );
      await expectLater(
        istemci.from('recete_kalem').insert({
          'recete_id': recete,
          'pigment_id': pigment,
          'oran_phr': 2,
          'sira': 1,
        }),
        _yetkiYok,
      );
      // RLS güncelleme ve silmeyi 0 satıra indirir (kendi rolü dahil).
      for (final (tablo, id, alan) in [
        ('pigment', pigment, {'ad': 'Y'}),
        ('baz_malzeme', baz, {'ad': 'Y'}),
        ('recete', recete, {'renk_adi': 'Y'}),
      ]) {
        final satirlar =
            await istemci.from(tablo).update(alan).eq('id', id).select('id');
        expect(satirlar, isEmpty, reason: tablo);
      }
      await istemci.from('recete_kalem').delete().eq('recete_id', recete);
      expect(
        await yonetimIstemcisi
            .from('recete_kalem')
            .select('id')
            .eq('recete_id', recete),
        hasLength(1),
      );
      await expectLater(
        istemci.from('profil').update({'rol': 'yonetici'}).eq(
            'kullanici_id', istemci.auth.currentUser!.id),
        _yetkiYok,
      );
      await expectLater(istemci.from('gecmis').delete().gte('id', 0), _yetkiYok);
      for (final MapEntry(key: ad, value: girdi) in _rpcler.entries) {
        await expectLater(istemci.rpc<Object?>(ad, params: girdi), _yetkiYok,
            reason: ad);
      }
      final kova = istemci.storage.from('fotograflar');
      await expectLater(
        kova.uploadBinary(
          '$recete/${yeniKimlik()}.jpg',
          Uint8List.fromList([0xff, 0xd8, 0xff, 0xd9]),
          fileOptions: const FileOptions(contentType: 'image/jpeg'),
        ),
        throwsA(isA<StorageException>()),
      );
      await kova.remove([yol]);
      expect(
        await yonetimIstemcisi.storage.from('fotograflar').download(yol),
        isNotEmpty,
      );
    }

    test('izleyici okur ama hiçbir şey yazamaz', () async {
      final izleyici = await kullaniciIstemcisi('izleyici');
      expect(await izleyici.from('recete').select('id').eq('id', recete),
          hasLength(1));
      expect(await izleyici.from('recete_kalem').select('id').limit(1),
          isNotEmpty);
      expect(await izleyici.storage.from('fotograflar').download(yol),
          isNotEmpty);
      await yazamaz(izleyici);
    });

    test('yalnız parolayla girmiş yönetici hiçbir şey yazamaz', () async {
      await yazamaz(await kullaniciIstemcisi('yonetici', ikinciAdim: false));
    });

    test('girişsiz hiçbir tablo, işlev ve fotoğraf okunamaz', () async {
      final anon = anonIstemci();
      for (final tablo in _tablolar) {
        await expectLater(anon.from(tablo).select().limit(1), _yetkiYok,
            reason: tablo);
      }
      for (final MapEntry(key: ad, value: girdi) in _rpcler.entries) {
        await expectLater(anon.rpc<Object?>(ad, params: girdi), _yetkiYok,
            reason: ad);
      }
      final kova = anon.storage.from('fotograflar');
      await expectLater(
          kova.download(yol), throwsA(isA<StorageException>()));
      await expectLater(
          kova.createSignedUrl(yol, 60), throwsA(isA<StorageException>()));
      expect(await kova.list(path: recete), isEmpty);
      // Herkese açık adres de çalışmaz (kova özel).
      final http = HttpClient();
      final yanit =
          await (await http.getUrl(Uri.parse(kova.getPublicUrl(yol)))).close();
      expect(yanit.statusCode, isNot(200));
      http.close();
    });

    test('profili olmayan hesap hiçbir kayıt görmez', () async {
      final profilsiz = await kullaniciIstemcisi(null);
      for (final tablo in _tablolar) {
        expect(await profilsiz.from(tablo).select().limit(1), isEmpty,
            reason: tablo);
      }
      await expectLater(profilsiz.storage.from('fotograflar').download(yol),
          throwsA(isA<StorageException>()));
    });
  }, skip: atla);

  group('uygulamanın oturum deposu', () {
    test('kurulum → kod → yazma; yeniden girişte kod istenir', () async {
      final istemci = await kullaniciIstemcisi('yonetici', ikinciAdim: false);
      final eposta = istemci.auth.currentUser!.email!;
      final depo = SupabaseOturumDeposu(istemci);
      expect(await depo.ikinciAdim(Rol.yonetici), IkinciAdim.kurulumGerekli);
      expect(await depo.ikinciAdim(Rol.izleyici), IkinciAdim.tamam);
      // Yarım bırakılan kurulum yenisini engellemez.
      await depo.ikinciAdimKur();
      final kurulum = await depo.ikinciAdimKur();
      expect(kurulum.adres, startsWith('otpauth://totp/'));
      await expectLater(
        depo.ikinciAdimDogrula('000000'),
        throwsA(isA<IkinciAdimHatasi>().having(
            (h) => h.tur, 'tur', IkinciAdimHatasiTuru.yanlisKod)),
      );
      await depo.ikinciAdimDogrula(totpKodu(kurulum.anahtar));
      expect(await depo.ikinciAdim(Rol.yonetici), IkinciAdim.tamam);
      final kod = benzersizKod('M');
      await istemci
          .from('baz_malzeme')
          .insert({'kod': kod, 'ad': 'M', 'tip': 'tpr'});

      // Yeni giriş: yalnız parola yetmez, okuma da kapalı.
      final ikinci = anonIstemci();
      final depo2 = SupabaseOturumDeposu(ikinci);
      final oturum =
          await depo2.girisYap(eposta: eposta, parola: 'yerel-test-parolasi-1');
      expect(await depo2.rolGetir(oturum.kullaniciId), Rol.yonetici);
      expect(await depo2.ikinciAdim(Rol.yonetici), IkinciAdim.kodGerekli);
      expect(await ikinci.from('baz_malzeme').select('id'), isEmpty);
      // Aynı kod ikinci kez kullanılabilir mi sunucuya bağlı: sonraki kod.
      await depo2.ikinciAdimDogrula(totpKodu(
        kurulum.anahtar,
        zaman: DateTime.now().add(const Duration(seconds: 30)),
      ));
      expect(await ikinci.from('baz_malzeme').select('id').eq('kod', kod),
          hasLength(1));
    });

    test('geçmiş: ekleme ve değişiklik okunur', () async {
      final istemci = await kullaniciIstemcisi('yonetici');
      final id = yeniKimlik();
      final baz = (await istemci.from('baz_malzeme').select('id').limit(1))
          .single['id'];
      await istemci.from('recete').insert({
        'id': id,
        'kod': benzersizKod('G'),
        'renk_adi': 'Eski',
        'renk_ailesi': 'mavi',
        'baz_malzeme_id': baz,
      });
      await istemci.from('recete').update({'renk_adi': 'Yeni'}).eq('id', id);
      final olaylar =
          gecmisOlaylari(await SupabaseGecmisDeposu(istemci).receteGecmisi(id));
      expect(olaylar.map((o) => o.satirlar), [
        ['Renk adı: Yeni (önceki: Eski)'],
        ['Reçete eklendi'],
      ]);
      expect(olaylar.first.kim, istemci.auth.currentUser!.email);
    });
  }, skip: atla);
}
