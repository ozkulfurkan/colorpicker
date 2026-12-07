-- Storage: özel `fotograflar` kovası ve storage.objects politikaları
-- (docs/BULUT.md 2). Storage API isteği oturumun rolüyle çalıştırır;
-- burada aynı rolle doğrudan tabloya yazılır. Boyut / MIME sınırını
-- Storage API kova ayarından uygular; burada ayarın kendisi sınanır.
begin;
select plan(18);
\ir _ortak.psql

select results_eq(
  $$ select public, file_size_limit, allowed_mime_types from storage.buckets where id = 'fotograflar' $$,
  $$ values (false, 5242880::bigint, array['image/jpeg']) $$,
  'kova herkese açık değil, 5 MB, yalnız JPEG');

-- Yükleme: yalnız yönetici, yol <recete_uuid>/<fotograf_uuid>.jpg, reçete var.
select test_yardim.oturum('yonetici');
select lives_ok(
  $$ insert into storage.objects (bucket_id, name) values ('fotograflar',
     '30000000-0000-4000-8000-000000000001/50000000-0000-4000-8000-000000000002.jpg') $$,
  'yönetici geçerli yola yükler');
select throws_ok(
  $$ insert into storage.objects (bucket_id, name) values ('fotograflar',
     '30000000-0000-4000-8000-000000000001/50000000-0000-4000-8000-000000000003.png') $$,
  '42501', null, '.jpg dışı uzantı reddedilir');
select throws_ok(
  $$ insert into storage.objects (bucket_id, name) values ('fotograflar',
     '30000000-0000-4000-8000-000000000001/50000000-0000-4000-8000-00000000000A.jpg') $$,
  '42501', null, 'büyük harfli kimlik reddedilir');
select throws_ok(
  $$ insert into storage.objects (bucket_id, name) values ('fotograflar',
     '30000000-0000-4000-8000-000000000001/alt/50000000-0000-4000-8000-000000000003.jpg') $$,
  '42501', null, 'alt klasör reddedilir');
select throws_ok(
  $$ insert into storage.objects (bucket_id, name) values ('fotograflar',
     '50000000-0000-4000-8000-000000000003.jpg') $$,
  '42501', null, 'reçete klasörsüz yol reddedilir');
select throws_ok(
  $$ insert into storage.objects (bucket_id, name) values ('fotograflar',
     '../30000000-0000-4000-8000-000000000001/50000000-0000-4000-8000-000000000003.jpg') $$,
  '42501', null, 'üst dizin denemesi reddedilir');
select throws_ok(
  $$ insert into storage.objects (bucket_id, name) values ('fotograflar',
     '30000000-0000-4000-8000-000000000099/50000000-0000-4000-8000-000000000003.jpg') $$,
  '42501', null, 'olmayan reçeteye yükleme reddedilir');
select throws_ok(
  $$ insert into storage.objects (bucket_id, name) values ('baska',
     '30000000-0000-4000-8000-000000000001/50000000-0000-4000-8000-000000000003.jpg') $$,
  '42501', null, 'başka kovaya yükleme reddedilir');

-- Güncelleme ve silme politikası yok: 0 satır.
update storage.objects set metadata = '{"x": 1}' where bucket_id = 'fotograflar';
select set_config('storage.allow_delete_query', 'true', true);
delete from storage.objects where bucket_id = 'fotograflar';
select set_config('storage.allow_delete_query', 'false', true);
select test_yardim.oturum('postgres');
select is((select count(*)::int from storage.objects where bucket_id = 'fotograflar'), 2,
  'yönetici dosya silemez');
select is((select count(*)::int from storage.objects where metadata is not null), 0,
  'yönetici dosya üzerine yazamaz');

-- Okuma: üyeler; profilsiz ve anon görmez.
select test_yardim.oturum('yonetici');
select is((select count(*)::int from storage.objects), 2, 'yönetici dosyaları görür');
select test_yardim.oturum('izleyici');
select is((select count(*)::int from storage.objects), 2, 'izleyici dosyaları görür');
select throws_ok(
  $$ insert into storage.objects (bucket_id, name) values ('fotograflar',
     '30000000-0000-4000-8000-000000000001/50000000-0000-4000-8000-000000000004.jpg') $$,
  '42501', null, 'izleyici yükleyemez');
select test_yardim.oturum('profilsiz');
select is_empty($$ select 1 from storage.objects $$, 'profilsiz dosya görmez');
select throws_ok(
  $$ insert into storage.objects (bucket_id, name) values ('fotograflar',
     '30000000-0000-4000-8000-000000000001/50000000-0000-4000-8000-000000000004.jpg') $$,
  '42501', null, 'profilsiz yükleyemez');
select test_yardim.oturum('anon');
select is_empty($$ select 1 from storage.objects $$, 'anon dosya görmez');
select throws_ok(
  $$ insert into storage.objects (bucket_id, name) values ('fotograflar',
     '30000000-0000-4000-8000-000000000001/50000000-0000-4000-8000-000000000004.jpg') $$,
  '42501', null, 'anon yükleyemez');

select * from finish();
rollback;
