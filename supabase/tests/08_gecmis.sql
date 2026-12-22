-- Değişiklik geçmişi: kim, ne zaman, eski, yeni; değiştirilemez.
begin;
select plan(25);
\ir _ortak.psql

select test_yardim.oturum('yonetici');
select is(
  (select array_agg(tablo || ':' || islem order by id) from public.gecmis
   where recete_id = '30000000-0000-4000-8000-000000000001'),
  array['recete:ekleme', 'recete_kalem:ekleme', 'recete:degisiklik'],
  'ekleme ve ana fotoğraf değişikliği kayıtlı');

update public.pigment set kg_fiyati = 250, stokta = false where kod = 'P1';
select results_eq(
  $$ select eski, yeni, islem, kullanici_eposta, kullanici_id from public.gecmis order by id desc limit 1 $$,
  $$ values ('{"kg_fiyati": null, "stokta": true}'::jsonb, '{"kg_fiyati": 250, "stokta": false}'::jsonb,
     'degisiklik', 'yonetici@ornek.test', '00000000-0000-4000-8000-00000000000a'::uuid) $$,
  'pigment değişikliği: yalnız değişen alanlar, kim');
select ok((select zaman from public.gecmis order by id desc limit 1) = now(), 'zaman işlem zamanı');

select lives_ok($$
  select public.recete_guncelle('30000000-0000-4000-8000-000000000001',
    (select guncelleme_zamani from public.recete where kod = 'R1'),
    '{"kod": "R1", "renk_adi": "Koyu kırmızı", "renk_ailesi": "kirmizi", "durum": "deneme",
      "baz_malzeme_id": "10000000-0000-4000-8000-000000000001"}',
    '[{"pigment_id": "20000000-0000-4000-8000-000000000001", "oran_phr": 2}]') $$, 'reçete güncellenir');
select is(
  (select yeni ->> 'renk_adi' from public.gecmis where tablo = 'recete' order by id desc limit 1),
  'Koyu kırmızı', 'reçetenin yeni değeri');
select is(
  (select eski ->> 'renk_adi' from public.gecmis where tablo = 'recete' order by id desc limit 1),
  'Kırmızı', 'reçetenin eski değeri');
select is(
  (select yeni ? 'kod' from public.gecmis where tablo = 'recete' order by id desc limit 1),
  false, 'değişmeyen alan yazılmaz');
select results_eq(
  $$ select eski ->> 'oran_phr', yeni ->> 'oran_phr', yeni ->> 'pigment_kod', yeni ? 'giris_birimi'
     from public.gecmis where tablo = 'recete_kalem' order by id desc limit 1 $$,
  $$ values ('1.5', '2', 'P1', true) $$,
  'kalem değişikliği pigment koduyla');
delete from public.recete_kalem;
select results_eq(
  $$ select islem, eski ->> 'pigment_kod', yeni from public.gecmis order by id desc limit 1 $$,
  $$ values ('silme', 'P1', null::jsonb) $$, 'kalem silme eski değerle');

-- Yalnız sıra değişince kayıt yok.
insert into public.recete_kalem (recete_id, pigment_id, oran_phr, sira) values
  ('30000000-0000-4000-8000-000000000001', '20000000-0000-4000-8000-000000000002', 1, 0);
create temp table once on commit drop as select count(*) n from public.gecmis;
update public.recete_kalem set sira = 5;
select is((select count(*) from public.gecmis), (select n from once), 'yalnız sıra değişince kayıt yok');

-- İstemci yazamaz, değiştiremez, silemez.
select throws_ok(
  $$ insert into public.gecmis (tablo, kayit_id, islem) values ('pigment', gen_random_uuid(), 'ekleme') $$,
  '42501', null, 'yönetici geçmişe elle ekleyemez');
select throws_ok($$ update public.gecmis set yeni = '{}' $$, '42501', null, 'yönetici geçmişi değiştiremez');
select throws_ok($$ delete from public.gecmis $$, '42501', null, 'yönetici geçmişi silemez');
select throws_ok($$ truncate public.gecmis $$, '42501', null, 'yönetici geçmişi boşaltamaz');
select test_yardim.oturum('izleyici');
select isnt_empty($$ select 1 from public.gecmis $$, 'izleyici geçmişi görür');
select throws_ok($$ delete from public.gecmis $$, '42501', null, 'izleyici geçmişi silemez');
select throws_ok(
  $$ insert into public.gecmis (tablo, kayit_id, islem) values ('pigment', gen_random_uuid(), 'ekleme') $$,
  '42501', null, 'izleyici geçmişe ekleyemez');
select test_yardim.oturum('profilsiz');
select is_empty($$ select 1 from public.gecmis $$, 'profilsiz geçmişi görmez');
select test_yardim.oturum('anon');
select throws_ok($$ select 1 from public.gecmis $$, '42501', null, 'anon geçmişi okuyamaz');
select test_yardim.oturum('postgres');
select throws_ok($$ update public.gecmis set yeni = '{}' $$, '42501',
  'Geçmiş kayıtları değiştirilemez ve silinemez.', 'tablo sahibi bile değiştiremez');
select throws_ok($$ delete from public.gecmis $$, '42501', null, 'tablo sahibi bile silemez');
select throws_ok($$ truncate public.gecmis $$, '42501', null, 'tablo sahibi bile boşaltamaz');
set local role service_role;
select throws_ok($$ delete from public.gecmis $$, '42501', null, 'servis rolü silemez');
select throws_ok(
  $$ insert into public.gecmis (tablo, kayit_id, islem) values ('pigment', gen_random_uuid(), 'ekleme') $$,
  '42501', null, 'servis rolü elle ekleyemez');
reset role;

-- Kullanıcı silinse de geçmiş kalır.
delete from auth.users where id = '00000000-0000-4000-8000-00000000000a';
select isnt_empty($$ select 1 from public.gecmis where kullanici_eposta = 'yonetici@ornek.test' $$,
  'kullanıcı silinse de geçmiş kalır');

select * from finish();
rollback;
