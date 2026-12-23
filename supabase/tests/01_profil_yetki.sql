-- Profil, roller ve tablo/işlev yetkileri (docs/BULUT.md 2, 6).
begin;
select plan(31);
\ir _ortak.psql

-- Yeni hesap otomatik izleyici.
select is(
  (select rol from public.profil where kullanici_id = '00000000-0000-4000-8000-00000000000b'),
  'izleyici', 'yeni hesap izleyici olarak başlar');
insert into auth.users (id, email)
  values ('00000000-0000-4000-8000-00000000000d', 'yeni@ornek.test');
select is(
  (select rol from public.profil where kullanici_id = '00000000-0000-4000-8000-00000000000d'),
  'izleyici', 'sonradan açılan hesap da izleyici olur');
select throws_ok(
  $$ update public.profil set rol = 'patron' where kullanici_id = '00000000-0000-4000-8000-00000000000d' $$,
  '23514', null, 'geçersiz rol reddedilir');
delete from auth.users where id = '00000000-0000-4000-8000-00000000000d';
select is(
  (select count(*)::int from public.profil where kullanici_id = '00000000-0000-4000-8000-00000000000d'),
  0, 'hesap silinince profil de silinir');

-- Her kullanıcı yalnız kendi profilini görür.
select test_yardim.oturum('izleyici');
select results_eq(
  $$ select kullanici_id::text, rol from public.profil $$,
  $$ values ('00000000-0000-4000-8000-00000000000b', 'izleyici') $$,
  'izleyici yalnız kendi profilini görür');
select test_yardim.oturum('yonetici');
select results_eq(
  $$ select kullanici_id::text, rol from public.profil $$,
  $$ values ('00000000-0000-4000-8000-00000000000a', 'yonetici') $$,
  'yönetici yalnız kendi profilini görür');
select test_yardim.oturum('profilsiz');
select is_empty($$ select 1 from public.profil $$, 'profilsiz hesap profil görmez');

-- Rol istemciden değiştirilemez (yazma yetkisi yok).
select test_yardim.oturum('izleyici');
select throws_ok(
  $$ update public.profil set rol = 'yonetici' where kullanici_id = auth.uid() $$,
  '42501', null, 'izleyici kendi rolünü değiştiremez');
select throws_ok(
  $$ insert into public.profil (kullanici_id, rol) values (auth.uid(), 'yonetici') $$,
  '42501', null, 'izleyici profil ekleyemez');
select throws_ok(
  $$ delete from public.profil $$,
  '42501', null, 'izleyici profil silemez');
select test_yardim.oturum('profilsiz');
select throws_ok(
  $$ insert into public.profil (kullanici_id, rol) values (auth.uid(), 'yonetici') $$,
  '42501', null, 'profilsiz hesap kendine profil açamaz');
select test_yardim.oturum('yonetici');
select throws_ok(
  $$ update public.profil set rol = 'izleyici' $$,
  '42501', null, 'yönetici de rolü istemciden değiştiremez');

-- anon hiçbir tabloya erişemez.
select test_yardim.oturum('anon');
select throws_ok($$ select 1 from public.profil $$, '42501', null, 'anon profil okuyamaz');
select throws_ok($$ select 1 from public.baz_malzeme $$, '42501', null, 'anon baz okuyamaz');
select throws_ok($$ select 1 from public.pigment $$, '42501', null, 'anon pigment okuyamaz');
select throws_ok($$ select 1 from public.recete $$, '42501', null, 'anon reçete okuyamaz');
select throws_ok($$ select 1 from public.recete_kalem $$, '42501', null, 'anon kalem okuyamaz');
select throws_ok($$ select 1 from public.fotograf $$, '42501', null, 'anon fotoğraf okuyamaz');
select throws_ok(
  $$ insert into public.pigment (kod, ad, renk_ailesi, tip) values ('ANON', 'Anon', 'beyaz', 'toz') $$,
  '42501', null, 'anon pigment ekleyemez');
select throws_ok($$ select public.toplu_ekle('{}') $$, '42501', null, 'anon toplu_ekle çağıramaz');
select throws_ok($$ select public.recete_ekle('{}', '[]') $$, '42501', null, 'anon recete_ekle çağıramaz');
select throws_ok($$ select ozel.yonetici_mi() $$, '42501', null, 'anon ozel şemasına erişemez');
select test_yardim.oturum('postgres');

-- Yetki tablosu (ikinci kat).
select ok(not has_schema_privilege('anon', 'ozel', 'usage'), 'ozel şeması anon''a kapalı');
select ok(has_schema_privilege('authenticated', 'ozel', 'usage'), 'ozel şeması oturuma açık (RLS yardımcıları)');
select ok(not has_function_privilege('anon', 'public.recete_guncelle(uuid, timestamptz, jsonb, jsonb, jsonb)', 'execute'),
  'anon recete_guncelle yetkisi yok');
select ok(not has_function_privilege('anon', 'public.fotograf_ekle(jsonb, boolean)', 'execute'),
  'anon fotograf_ekle yetkisi yok');
select ok(has_function_privilege('authenticated', 'public.toplu_ekle(jsonb)', 'execute'),
  'oturum RPC çağırabilir (yetkiyi işlev içi denetim ve RLS verir)');
select ok(not has_table_privilege('authenticated', 'public.profil', 'insert,update,delete'),
  'profil tablosunda yazma yetkisi yok');
select ok(not has_table_privilege('authenticated', 'public.pigment', 'delete')
  and not has_table_privilege('authenticated', 'public.baz_malzeme', 'delete')
  and not has_table_privilege('authenticated', 'public.recete', 'delete')
  and not has_table_privilege('authenticated', 'public.fotograf', 'delete'),
  'yalnız reçete kalemi silinebilir (B5)');
select ok(has_table_privilege('authenticated', 'public.recete_kalem', 'delete'),
  'reçete kalemi silme yetkisi var');
select is(
  (select array_agg(c.relname::text order by c.relname) from pg_class c
   join pg_namespace n on n.oid = c.relnamespace
   where n.nspname = 'public' and c.relkind = 'r' and not c.relrowsecurity),
  null, 'public şemasındaki her tabloda RLS açık');

select * from finish();
rollback;
