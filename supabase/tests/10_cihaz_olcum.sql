-- Cihaz ölçümü ve ortak ayarlar (göç 0003): yetki, sınırlar, tek geçerli
-- ölçüm, reçeteyle tek işlem, geçmiş.
begin;
select plan(48);
\ir _ortak.psql

select is((select tip from public.baz_malzeme where kod = 'TR-LIGHT'), 'tr_light', 'TR Light bazı var');

-- Yetki
select test_yardim.oturum('anon');
select throws_ok($$ select 1 from public.cihaz_olcum $$, '42501', null, 'girişsiz okuyamaz');
select throws_ok($$ select 1 from public.ayar $$, '42501', null, 'girişsiz ayar okuyamaz');
select throws_ok($$ select public.olcum_toplu_ekle('[]') $$, '42501', null, 'girişsiz RPC çağıramaz');

select test_yardim.oturum('yonetici');
select is(
  public.olcum_kaydet('30000000-0000-4000-8000-000000000001',
    '{"id": "60000000-0000-4000-8000-000000000001", "l": 50, "a": 1.5, "b": -2}'),
  '60000000-0000-4000-8000-000000000001'::uuid, 'ölçüm eklenir');
select results_eq(
  $$ select isik, gozlemci, mod, tekrar_sayisi, gecerli, arsivlendi from public.cihaz_olcum $$,
  $$ values ('D65', 10, 'sci', 3, true, false) $$, 'varsayılan koşullar; ilk ölçüm kendiliğinden geçerli');
select lives_ok($$ select public.olcum_kaydet('30000000-0000-4000-8000-000000000001',
  '{"id": "60000000-0000-4000-8000-000000000002", "l": 51, "a": 1, "b": -2, "mod": "sce",
    "reflektans_baslangic_nm": 400, "reflektans_adim_nm": 10,
    "reflektans": [0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.7, 0.7, 0.7, 0.7, 0.7, 0.7, 0.7, 0.7, 0.7, 0.7, 0.7, 0.7, 0.7, 0.7, 0.7, 0.7, 0.7, 0.7, 0.7, 0.7, 0.7, 0.7, 0.7, 0.7], "cihazin_l": 51.1, "cihazin_a": 1, "cihazin_b": -2}') $$,
  'dalga boyu verisiyle ikinci ölçüm');
select is((select id from public.cihaz_olcum where gecerli), '60000000-0000-4000-8000-000000000001'::uuid,
  'ikinci ölçüm geçerliyi değiştirmez');
select lives_ok($$ select public.olcum_gecerli_yap('60000000-0000-4000-8000-000000000002') $$, 'geçerli yapılır');
select results_eq($$ select id from public.cihaz_olcum where gecerli $$,
  $$ values ('60000000-0000-4000-8000-000000000002'::uuid) $$, 'tek geçerli ölçüm kalır');
select throws_ok($$ update public.cihaz_olcum set gecerli = true $$, '23505', null, 'iki geçerli ölçüm olamaz');
select lives_ok($$ select public.olcum_arsivle('60000000-0000-4000-8000-000000000002') $$, 'ölçüm arşivlenir');
select results_eq($$ select id from public.cihaz_olcum where gecerli $$,
  $$ values ('60000000-0000-4000-8000-000000000001'::uuid) $$, 'geçerli arşivlenince kalan geçerli olur');
select throws_ok($$ select public.olcum_gecerli_yap('60000000-0000-4000-8000-000000000002') $$, 'RR404', null,
  'arşivli ölçüm geçerli yapılamaz');
select throws_ok($$ delete from public.cihaz_olcum $$, '42501', null, 'ölçüm silinemez');
select throws_ok($$ update public.cihaz_olcum set recete_id = gen_random_uuid() $$, '42501', null, 'ölçümün reçetesi değişmez');
select throws_ok($$ select public.olcum_kaydet('30000000-0000-4000-8000-000000000001',
  '{"id": "60000000-0000-4000-8000-000000000001", "l": 1, "a": 1, "b": 1}', false, '2020-01-01Z') $$,
  'RR409', null, 'eski sürümle güncelleme çakışır');

-- Sınırlar
create function pg_temp.dene(p jsonb) returns text language sql as $$
  select split_part(test_yardim.hata(format(
    'select public.olcum_kaydet(''30000000-0000-4000-8000-000000000001'', %L)',
    '{"l": 50, "a": 0, "b": 0}'::jsonb || p)), '|', 1) $$;
select is(pg_temp.dene('{"l": 101}'), '23514', 'L* sınırı');
select is(pg_temp.dene('{"b": -129}'), '23514', 'b* sınırı');
select is(pg_temp.dene('{"l": null}'), '23502', 'L* zorunlu');
select is(pg_temp.dene('{"cihazin_l": 50}'), '23514', 'cihazın L*a*b* değeri birlikte girilir');
select is(pg_temp.dene('{"reflektans": [0.1]}'), '23514', 'reflektans adımsız olmaz');
select is(pg_temp.dene('{"reflektans": [1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,3], "reflektans_baslangic_nm": 400, "reflektans_adim_nm": 10}'),
  '23514', 'reflektans 0-2 dışında olamaz');
select is(pg_temp.dene('{"reflektans": [1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,null], "reflektans_baslangic_nm": 400, "reflektans_adim_nm": 10}'),
  '23514', 'reflektansta boş değer olamaz');
select is(pg_temp.dene('{"reflektans": [1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1], "reflektans_baslangic_nm": 500, "reflektans_adim_nm": 10}'),
  '23514', 'reflektans 400-700 nm arasını kapsamalı');
select is(pg_temp.dene('{"olcum_tarihi": "9999-01-01"}'), '23514', 'uç tarih olmaz');
select is(pg_temp.dene('{"cihaz_adi": "a\nb"}'), '23514', 'cihaz adında satır sonu olmaz');
select is(pg_temp.dene('{"isik": "LED"}'), '23514', 'bilinmeyen ışık');
select is(pg_temp.dene('{"gozlemci": 5}'), '23514', 'bilinmeyen gözlemci');
select is(pg_temp.dene('{"mod": "x"}'), '23514', 'bilinmeyen mod');
select is(pg_temp.dene('{"yogunluk": 0}'), '23514', 'yoğunluk sınırı');
select is(pg_temp.dene('{"yogunluk": 0.45, "zemin": "beyaz", "aciklik_mm": 8, "kalinlik_mm": 6}'), 'hata yok', 'geçerli ölçüm');

-- Reçeteyle tek işlem
select lives_ok($$ select public.recete_ekle(
  '{"id": "30000000-0000-4000-8000-000000000020", "kod": "R20", "renk_adi": "X", "renk_ailesi": "mavi",
    "baz_malzeme_id": "10000000-0000-4000-8000-000000000001"}', '[]', '{"l": 40, "a": 1, "b": 2}') $$,
  'reçete ölçümüyle eklenir');
select is((select l from public.cihaz_olcum where recete_id = '30000000-0000-4000-8000-000000000020' and gecerli),
  40::double precision, 'ölçüm geçerli');
select throws_ok($$ select public.recete_ekle(
  '{"kod": "R21", "renk_adi": "X", "renk_ailesi": "mavi",
    "baz_malzeme_id": "10000000-0000-4000-8000-000000000001"}', '[]', '{"l": 400, "a": 1, "b": 2}') $$,
  '23514', null, 'ölçüm geçersizse');
select is_empty($$ select 1 from public.recete where kod = 'R21' $$, 'reçete de eklenmez');
select throws_ok($$ select public.olcum_toplu_ekle((select jsonb_agg('{}'::jsonb) from generate_series(1, 501))) $$,
  '22023', null, 'tek çağrıda en çok 500 ölçüm');
select throws_ok($$ select public.olcum_toplu_ekle(null) $$, '22023', null, 'liste zorunlu');
select is(public.olcum_toplu_ekle('[
  {"id": "60000000-0000-4000-8000-000000000001", "recete_id": "30000000-0000-4000-8000-000000000001", "l": 9, "a": 9, "b": 9},
  {"id": "60000000-0000-4000-8000-000000000009", "recete_id": "30000000-0000-4000-8000-000000000020", "l": 9, "a": 9, "b": 9, "gecerli": true}]'),
  1, 'toplu ekleme var olan kimliği atlar');
select is((select l from public.cihaz_olcum where recete_id = '30000000-0000-4000-8000-000000000020' and gecerli),
  9::double precision, 'toplu eklenen geçerli olur');
select ok(exists (select 1 from public.gecmis where tablo = 'cihaz_olcum' and islem = 'ekleme'
  and recete_id = '30000000-0000-4000-8000-000000000020'), 'ölçüm geçmişe yazılır');
select lives_ok($$ insert into public.ayar values ('olcum_kosullari', '{"isik": "D65"}') $$, 'yönetici ayar yazar');

select test_yardim.oturum('yonetici_aal1');
select throws_ok($$ select public.olcum_toplu_ekle('[]') $$, '42501', null, 'ikinci adım olmadan toplu ekleme yok');
select throws_ok($$ insert into public.ayar values ('olcum_kosullari', '{}') $$, '42501', null, 'ikinci adım olmadan ayar yazılmaz');

select test_yardim.oturum('izleyici');
select isnt_empty($$ select 1 from public.cihaz_olcum $$, 'izleyici ölçümü okur');
select throws_ok($$ select public.olcum_kaydet('30000000-0000-4000-8000-000000000001', '{"l":1,"a":1,"b":1}') $$,
  '42501', null, 'izleyici ölçüm yazamaz');
select throws_ok($$ insert into public.ayar values ('olcum_kosullari', '{}') $$, '42501', null, 'izleyici ayar yazamaz');
select is_empty($$ update public.cihaz_olcum set l = 1 returning 1 $$, 'izleyici doğrudan da güncelleyemez');

select * from finish();
rollback;
