-- Hedef renk, denemeler ve modele katma (göç 0004).
begin;
select plan(32);
\ir _ortak.psql

select test_yardim.oturum('anon');
select throws_ok($$ select 1 from public.hedef $$, '42501', null, 'girişsiz okuyamaz');

select test_yardim.oturum('yonetici');
create function pg_temp.ekle(p_no int, p_hedef jsonb) returns uuid language sql as $$
  select public.recete_ekle(jsonb_build_object(
      'id', ('31000000-0000-4000-8000-' || lpad(p_no::text, 12, '0')),
      'kod', 'HD-' || p_no, 'renk_adi', 'Uydurma', 'renk_ailesi', 'mavi',
      'baz_malzeme_id', (select id from public.baz_malzeme where kod = 'TPR')),
    '[]', null, p_hedef) $$;
select is(pg_temp.ekle(1, '{"id": "70000000-0000-4000-8000-000000000001", "l": 50, "a": 1, "b": -2}'),
  '31000000-0000-4000-8000-000000000001'::uuid, 'hedefiyle birlikte ilk deneme eklenir');
select lives_ok($$ select pg_temp.ekle(2, '{"id": "70000000-0000-4000-8000-000000000001"}') $$,
  'ikinci deneme yalnız hedef kimliğiyle eklenir');
select lives_ok($$ select pg_temp.ekle(3, '{"id": "70000000-0000-4000-8000-000000000001", "l": 99, "a": 0, "b": 0}') $$,
  'aynı kimlikli hedef yeniden gönderilebilir');
select results_eq(
  $$ select kod, deneme_no from public.recete where hedef_id is not null order by deneme_no $$,
  $$ values ('HD-1', 1), ('HD-2', 2), ('HD-3', 3) $$, 'denemeler sırayla numaralanır');
select results_eq($$ select l, isik, gozlemci, mod from public.hedef $$,
  $$ values (50::double precision, 'D65', 10, 'sci') $$, 'hedefin rengi değişmez');
select lives_ok($$ select pg_temp.ekle(4, null) $$, 'hedefsiz reçete eskisi gibi eklenir');
select is((select hedef_id from public.recete where kod = 'HD-4'), null, 'hedefsiz reçetenin hedefi yok');
select throws_ok($$ select pg_temp.ekle(5, '{"id": "70000000-0000-4000-8000-000000000009"}') $$,
  'RR404', null, 'olmayan hedefe deneme eklenemez');
select throws_ok($$ select pg_temp.ekle(5, '{"l": 50, "a": 0, "b": 0}') $$, '22023', null, 'kimliksiz hedef olmaz');
select throws_ok($$ select pg_temp.ekle(5, '{"id": "70000000-0000-4000-8000-000000000005", "l": 101, "a": 0, "b": 0}') $$,
  '23514', null, 'L* sınırı');
select is((select count(*) from public.hedef), 1::bigint, 'hatalı kayıtta hedef de geri alınır');
select throws_ok($$ select pg_temp.ekle(5, '{"id": "70000000-0000-4000-8000-000000000005", "l": 50, "a": 0, "b": 0, "reflektans": [1]}') $$,
  '23514', null, 'reflektans adımsız olmaz');
select throws_ok($$ update public.hedef set l = 1 $$, '42501', null, 'hedefin rengi güncellenemez');
select throws_ok($$ update public.recete set hedef_id = null, deneme_no = null $$, '42501', null, 'reçetenin hedefi değişmez');
select throws_ok($$ delete from public.hedef $$, '42501', null, 'hedef silinemez');
select throws_ok($$ update public.hedef set foto_bayt = 10 $$, 'RR422', null, 'dosyası olmayan fotoğraf yazılamaz');

-- Fotoğraf dosyası
select throws_ok($$ insert into storage.objects (bucket_id, name) values ('fotograflar',
  '70000000-0000-4000-8000-000000000001/70000000-0000-4000-8000-000000000002.jpg') $$, '42501', null,
  'hedefe yalnız kendi adıyla dosya yüklenir');
select lives_ok($$ insert into storage.objects (bucket_id, name) values ('fotograflar',
  '70000000-0000-4000-8000-000000000001/70000000-0000-4000-8000-000000000001.jpg') $$, 'hedef fotoğrafı yüklenir');
select lives_ok($$ update public.hedef set foto_bayt = 10 $$, 'yüklenen fotoğraf yazılır');
select throws_ok($$ update public.hedef set foto_bayt = null $$, 'RR422', null, 'fotoğraf bilgisi geri alınamaz');
select lives_ok($$ update public.hedef set foto_bayt = 10 $$, 'aynı fotoğraf yeniden yazılabilir');
select results_eq($$ select islem, yeni ->> 'foto_bayt' from public.gecmis where tablo = 'hedef' order by id $$,
  $$ values ('ekleme', null), ('degisiklik', '10') $$, 'hedefin değişikliği geçmişe yazılır');

-- Modele katma
select lives_ok($$ select public.olcum_kaydet('31000000-0000-4000-8000-000000000001', '{"l": 50, "a": 1, "b": -2}') $$, 'ölçüm eklenir');
select is((select modele_dahil from public.cihaz_olcum), true, 'ölçüm varsayılan olarak modele katılır');
select lives_ok($$ update public.cihaz_olcum set modele_dahil = false $$, 'yönetici modele katmayabilir');

-- Model kaydı
select lives_ok($$ insert into public.ayar (anahtar, deger) values
  ('model:70000000-0000-4000-8000-000000000001', '{"bilinen": "2026-01-01T00:00:00Z", "disarida": []}') $$, 'model kaydı yazılır');
select throws_ok($$ insert into public.ayar (anahtar, deger) values ('model:x', '{}') $$, '23514', null, 'model kaydının anahtarı baz kimliğidir');

select test_yardim.oturum('izleyici');
select is_empty($$ update public.ayar set deger = '{}' where anahtar like 'model:%' returning anahtar $$, 'izleyici model kaydını değiştiremez');
select is((select count(*) from public.hedef), 1::bigint, 'izleyici hedefi görür');
select throws_ok($$ select pg_temp.ekle(6, '{"id": "70000000-0000-4000-8000-000000000001"}') $$, '42501', null,
  'izleyici deneme ekleyemez');
select is_empty($$ update public.cihaz_olcum set modele_dahil = true returning id $$, 'izleyici modele katamaz');

select * from finish();
rollback;
