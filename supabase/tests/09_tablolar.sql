-- Hiçbir tablo korumasız kalmasın: yeni tablo eklenince bu liste ve
-- test/bulut_entegrasyon/yetki_api_test.dart birlikte güncellenir.
begin;
select plan(5);

select set_eq(
  $$ select tablename::text from pg_tables where schemaname = 'public' $$,
  array['profil', 'baz_malzeme', 'pigment', 'recete', 'recete_kalem', 'fotograf', 'gecmis', 'cihaz_olcum', 'ayar', 'hedef'],
  'public şemasındaki tablolar bilinen liste');
select is_empty(
  $$ select tablename from pg_tables where schemaname = 'public' and not rowsecurity $$,
  'her tabloda satır düzeyi güvenlik açık');
select is_empty(
  $$ select t.tablename, y.yetki from pg_tables t
     cross join unnest(array['SELECT', 'INSERT', 'UPDATE', 'DELETE', 'TRUNCATE']) y(yetki)
     where t.schemaname = 'public'
       and has_table_privilege('anon', format('public.%I', t.tablename), y.yetki) $$,
  'girişsiz rolün hiçbir tabloda yetkisi yok');
select is_empty(
  $$ select p.proname from pg_proc p join pg_namespace n on n.oid = p.pronamespace
     where n.nspname = 'public' and has_function_privilege('anon', p.oid, 'EXECUTE') $$,
  'girişsiz rol hiçbir işlevi çağıramaz');
select is_empty(
  $$ select viewname from pg_views where schemaname = 'public' $$,
  'RLS''yi atlayabilecek görünüm yok');

select * from finish();
rollback;
