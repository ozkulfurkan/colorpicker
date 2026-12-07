-- Satır düzeyi güvenlik: yönetici / izleyici / profilsiz (docs/BULUT.md 2)
-- ve cihaz_* / değişmez sütunlara yazma reddi (bölüm 1).
begin;
select plan(41);
\ir _ortak.psql

-- Okuma: profili olan her oturum; profilsiz hiçbir şey görmez.
select test_yardim.oturum('yonetici');
select is((select count(*)::int from public.baz_malzeme), 6, 'yönetici bazları görür (5 tohum + 1)');
select is((select count(*)::int from public.recete_kalem), 1, 'yönetici kalemleri görür');
select test_yardim.oturum('izleyici');
select is((select count(*)::int from public.baz_malzeme), 6, 'izleyici bazları görür');
select is((select count(*)::int from public.pigment), 2, 'izleyici pigmentleri görür');
select is((select count(*)::int from public.recete), 1, 'izleyici reçeteleri görür');
select is((select count(*)::int from public.recete_kalem), 1, 'izleyici kalemleri görür');
select is((select count(*)::int from public.fotograf), 1, 'izleyici fotoğrafları görür');
select test_yardim.oturum('profilsiz');
select is_empty($$ select 1 from public.baz_malzeme $$, 'profilsiz baz görmez');
select is_empty($$ select 1 from public.pigment $$, 'profilsiz pigment görmez');
select is_empty($$ select 1 from public.recete $$, 'profilsiz reçete görmez');
select is_empty($$ select 1 from public.recete_kalem $$, 'profilsiz kalem görmez');
select is_empty($$ select 1 from public.fotograf $$, 'profilsiz fotoğraf görmez');

-- Yazma: yalnız yönetici.
select test_yardim.oturum('yonetici');
select lives_ok(
  $$ insert into public.pigment (kod, ad, renk_ailesi, tip) values ('P3', 'Pigment 3', 'sari', 'toz') $$,
  'yönetici pigment ekler');
select lives_ok(
  $$ update public.pigment set stokta = false where kod = 'P1' $$,
  'yönetici pigment günceller');
select lives_ok(
  $$ insert into public.baz_malzeme (kod, ad, tip) values ('BZ2', 'Baz 2', 'tpu') $$,
  'yönetici baz ekler');

select test_yardim.oturum('izleyici');
select throws_ok(
  $$ insert into public.pigment (kod, ad, renk_ailesi, tip) values ('P4', 'Pigment 4', 'sari', 'toz') $$,
  '42501', null, 'izleyici pigment ekleyemez');
select throws_ok(
  $$ insert into public.baz_malzeme (kod, ad, tip) values ('BZ3', 'Baz 3', 'tpu') $$,
  '42501', null, 'izleyici baz ekleyemez');
select throws_ok(
  $$ insert into public.recete (kod, renk_adi, renk_ailesi, baz_malzeme_id)
     values ('R9', 'Mavi', 'mavi', '10000000-0000-4000-8000-000000000001') $$,
  '42501', null, 'izleyici reçete ekleyemez');
select throws_ok(
  $$ insert into public.recete_kalem (recete_id, pigment_id, oran_phr, sira)
     values ('30000000-0000-4000-8000-000000000001', '20000000-0000-4000-8000-000000000002', 1, 1) $$,
  '42501', null, 'izleyici kalem ekleyemez');
-- RLS USING güncellemeyi sessizce 0 satıra indirir.
update public.pigment set ad = 'Değişti' where kod = 'P2';
update public.recete set renk_adi = 'Değişti';
update public.fotograf set arsivlendi = true;
delete from public.recete_kalem;
select test_yardim.oturum('postgres');
select is((select ad from public.pigment where kod = 'P2'), 'Pigment 2', 'izleyici pigment güncelleyemez');
select is((select renk_adi from public.recete where kod = 'R1'), 'Kırmızı', 'izleyici reçete güncelleyemez');
select is((select count(*)::int from public.fotograf where arsivlendi), 0, 'izleyici fotoğraf arşivleyemez');
select is((select count(*)::int from public.recete_kalem), 1, 'izleyici kalem silemez');

select test_yardim.oturum('profilsiz');
select throws_ok(
  $$ insert into public.pigment (kod, ad, renk_ailesi, tip) values ('P5', 'Pigment 5', 'sari', 'toz') $$,
  '42501', null, 'profilsiz pigment ekleyemez');

-- Silme yok (B5): yalnız reçete kalemi.
select test_yardim.oturum('yonetici');
select lives_ok(
  $$ delete from public.recete_kalem where id = '40000000-0000-4000-8000-000000000001' $$,
  'yönetici kalem siler');
select throws_ok($$ delete from public.pigment where kod = 'P2' $$, '42501', null, 'pigment silinemez');
select throws_ok($$ delete from public.baz_malzeme where kod = 'BZ2' $$, '42501', null, 'baz silinemez');
select throws_ok($$ delete from public.recete $$, '42501', null, 'reçete silinemez');
select throws_ok($$ delete from public.fotograf $$, '42501', null, 'fotoğraf silinemez');

-- cihaz_* (Faz 1) ve değişmez sütunlar istemciden yazılamaz.
select throws_ok(
  $$ update public.recete set cihaz_l = 50 where kod = 'R1' $$,
  '42501', null, 'cihaz_l güncellenemez');
select throws_ok(
  $$ update public.recete set cihaz_a = 1, cihaz_b = 1 where kod = 'R1' $$,
  '42501', null, 'cihaz_a / cihaz_b güncellenemez');
select throws_ok(
  $$ insert into public.recete (kod, renk_adi, renk_ailesi, baz_malzeme_id, cihaz_l)
     values ('R8', 'Mavi', 'mavi', '10000000-0000-4000-8000-000000000001', 50) $$,
  '42501', null, 'cihaz_l ile reçete eklenemez');
select throws_ok(
  $$ update public.fotograf set foto_l = 10 $$,
  '42501', null, 'foto_* değerleri eklendikten sonra değişmez');
select throws_ok(
  $$ update public.fotograf set recete_id = '30000000-0000-4000-8000-000000000001' $$,
  '42501', null, 'fotoğrafın reçetesi değişmez');
select throws_ok(
  $$ update public.recete_kalem set pigment_id = '20000000-0000-4000-8000-000000000002' $$,
  '42501', null, 'kalemin pigmenti değişmez');
select throws_ok(
  $$ update public.pigment set olusturma_zamani = now() $$,
  '42501', null, 'oluşturma zamanı istemciden değişmez');
select throws_ok(
  $$ update public.pigment set id = gen_random_uuid() where kod = 'P2' $$,
  '42501', null, 'kimlik değişmez');
select lives_ok(
  $$ update public.fotograf set arsivlendi = arsivlendi $$,
  'fotoğrafta yalnız arşiv bayrağı değişebilir');

-- RPC'ler izleyiciye ve profilsize kapalı.
select test_yardim.oturum('izleyici');
select throws_ok($$ select public.toplu_ekle('{}') $$, '42501', 'Bu işlem için yetkiniz yok.',
  'izleyici toplu_ekle çağıramaz');
select throws_ok(
  $$ select public.fotograf_ekle('{}', false) $$, '42501', null, 'izleyici fotograf_ekle çağıramaz');
select test_yardim.oturum('profilsiz');
select throws_ok(
  $$ select public.recete_ekle('{}', '[]') $$, '42501', null, 'profilsiz recete_ekle çağıramaz');

select * from finish();
rollback;
