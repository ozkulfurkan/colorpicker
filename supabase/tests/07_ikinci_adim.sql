-- İki adımlı doğrulama: yazma yalnız aal2 oturumunda (docs/BULUT.md 2).
begin;
select plan(20);
\ir _ortak.psql

-- Yalnız parolayla girmiş yönetici: okur (henüz kurulum yok), hiçbir şey yazamaz.
select test_yardim.oturum('yonetici_aal1');
select is((select count(*)::int from public.recete), 1, 'kurulum öncesi yönetici okur');
select throws_ok(
  $$ insert into public.pigment (kod, ad, renk_ailesi, tip) values ('P9', 'P9', 'sari', 'toz') $$,
  '42501', null, 'aal1 yönetici pigment ekleyemez');
select throws_ok(
  $$ insert into public.baz_malzeme (kod, ad, tip) values ('BZ9', 'BZ9', 'tpr') $$,
  '42501', null, 'aal1 yönetici baz ekleyemez');
select throws_ok(
  $$ insert into public.recete (kod, renk_adi, renk_ailesi, baz_malzeme_id)
     values ('R9', 'X', 'mavi', '10000000-0000-4000-8000-000000000001') $$,
  '42501', null, 'aal1 yönetici reçete ekleyemez');
select throws_ok(
  $$ insert into public.recete_kalem (recete_id, pigment_id, oran_phr, sira)
     values ('30000000-0000-4000-8000-000000000001', '20000000-0000-4000-8000-000000000002', 1, 1) $$,
  '42501', null, 'aal1 yönetici kalem ekleyemez');
select throws_ok(
  $$ insert into storage.objects (bucket_id, name) values ('fotograflar',
     '30000000-0000-4000-8000-000000000001/50000000-0000-4000-8000-000000000009.jpg') $$,
  '42501', null, 'aal1 yönetici fotoğraf yükleyemez');
select throws_ok($$ select public.recete_ekle('{}', '[]') $$, '42501', null, 'aal1 recete_ekle kapalı');
select throws_ok(
  $$ select public.recete_guncelle('30000000-0000-4000-8000-000000000001', now(), '{}', '[]') $$,
  '42501', null, 'aal1 recete_guncelle kapalı');
select throws_ok($$ select public.fotograf_ekle('{}', false) $$, '42501', null, 'aal1 fotograf_ekle kapalı');
select throws_ok($$ select public.toplu_ekle('{}') $$, '42501', null, 'aal1 toplu_ekle kapalı');
update public.recete set renk_adi = 'Değişti';
update public.pigment set ad = 'Değişti';
delete from public.recete_kalem;
select test_yardim.oturum('postgres');
select is((select renk_adi from public.recete where kod = 'R1'), 'Kırmızı', 'aal1 reçete güncelleyemez');
select is((select count(*)::int from public.pigment where ad = 'Değişti'), 0, 'aal1 pigment güncelleyemez');
select is((select count(*)::int from public.recete_kalem), 1, 'aal1 kalem silemez');

-- Doğrulanmamış (yarım) kurulum okumayı kapatmaz; doğrulanmış olan kapatır.
insert into auth.mfa_factors (id, user_id, factor_type, status, created_at, updated_at, secret)
values ('60000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-00000000000a',
  'totp', 'unverified', now(), now(), 'X');
select test_yardim.oturum('yonetici_aal1');
select is((select count(*)::int from public.recete), 1, 'yarım kurulum okumayı kapatmaz');
select test_yardim.oturum('postgres');
update auth.mfa_factors set status = 'verified' where id = '60000000-0000-4000-8000-000000000001';
select test_yardim.oturum('yonetici_aal1');
select is_empty($$ select 1 from public.recete $$, 'kurulumdan sonra yalnız parolayla reçete okunamaz');
select is_empty($$ select 1 from public.gecmis $$, 'kurulumdan sonra yalnız parolayla geçmiş okunamaz');
select is_empty($$ select 1 from storage.objects $$, 'kurulumdan sonra yalnız parolayla fotoğraf okunamaz');
select isnt_empty($$ select 1 from public.profil $$, 'kendi rolünü okuyabilir (kod ekranı için)');
select test_yardim.oturum('yonetici');
select is((select count(*)::int from public.recete), 1, 'kodla girince okur');
select lives_ok($$ update public.pigment set stokta = false where kod = 'P1' $$, 'kodla girince yazar');

select * from finish();
rollback;
