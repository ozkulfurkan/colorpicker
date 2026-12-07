-- Tetikleyici kuralları: zaman damgaları (B3, B-207), iyimser eşzamanlılık
-- (B-211, RR409), arşiv kuralları (B5), fotoğraf dosyası ve parti/miktar
-- tutarlılığı (docs/BULUT.md 1, 3). Hata sözleşmesi 'SQLSTATE|detail|hint'.
begin;
select plan(26);
\ir _ortak.psql

-- Zaman damgaları.
select test_yardim.oturum('yonetici');
insert into public.pigment (id, kod, ad, renk_ailesi, tip, olusturma_zamani)
  values ('20000000-0000-4000-8000-000000000009', 'P9', 'Pigment 9', 'sari', 'toz',
          '2025-01-02T03:04:05.678901Z');
select is(
  (select olusturma_zamani from public.pigment where kod = 'P9'),
  '2025-01-02T03:04:05.678Z'::timestamptz, 'verilen oluşturma zamanı korunur, milisaniyeye kırpılır');
select is(
  (select guncelleme_zamani from public.pigment where kod = 'P9'),
  '2025-01-02T03:04:05.678Z'::timestamptz, 'güncelleme zamanı verilmezse oluşturma zamanı');
insert into public.pigment (kod, ad, renk_ailesi, tip) values ('P8', 'Pigment 8', 'sari', 'toz');
select is(
  (select olusturma_zamani from public.pigment where kod = 'P8'),
  date_trunc('milliseconds', now()), 'zaman verilmezse şimdi (milisaniye)');

create temp table eski on commit drop as
  select guncelleme_zamani as g from public.pigment where kod = 'P9';
grant select on eski to authenticated;
update public.pigment set ad = 'Pigment 9b' where kod = 'P9';
select ok(
  (select guncelleme_zamani from public.pigment where kod = 'P9') > (select g from eski),
  'güncellemede zaman artar');
update public.pigment set stokta = false where kod = 'P9';
update public.pigment set stokta = true where kod = 'P9';
select is(
  (select guncelleme_zamani from public.pigment where kod = 'P9'),
  greatest(date_trunc('milliseconds', now()), (select g from eski) + interval '1 millisecond')
    + interval '2 milliseconds',
  'aynı işlemdeki ardışık güncellemelerde de zaman kesin artar');
select is(
  (select olusturma_zamani from public.pigment where kod = 'P9'),
  '2025-01-02T03:04:05.678Z'::timestamptz, 'oluşturma zamanı güncellemede değişmez');
select test_yardim.oturum('postgres');
update public.pigment set olusturma_zamani = '2001-01-01Z' where kod = 'P9';
select is(
  (select olusturma_zamani from public.pigment where kod = 'P9'),
  '2025-01-02T03:04:05.678Z'::timestamptz, 'oluşturma zamanı yetkili rolle de değiştirilemez');

-- B-211: beklenen güncelleme zamanı tutmazsa RR409.
select test_yardim.oturum('yonetici');
select throws_ok(
  $$ update public.pigment set ad = 'Eski form', guncelleme_zamani = '2025-01-02T03:04:05.678Z'
     where kod = 'P9' $$,
  'RR409', 'Bu kayıt siz düzenlerken değiştirildi. Sayfayı yenileyip yeniden deneyin.',
  'eski zamanla kaydetme çakışma verir');
select is((select ad from public.pigment where kod = 'P9'), 'Pigment 9b', 'çakışmada kayıt değişmez');
select is(
  test_yardim.hata($$ update public.pigment set ad = 'Güncel form',
    guncelleme_zamani = (select guncelleme_zamani from public.pigment where kod = 'P9')
    where kod = 'P9' $$),
  'hata yok', 'güncel zamanla kaydetme başarılı');
select is((select ad from public.pigment where kod = 'P9'), 'Güncel form', 'güncel formun değeri yazıldı');

-- Arşivli pigment yeni kalem olamaz; reçetede olan kalır.
update public.pigment set arsivlendi = true where kod in ('P1', 'P2');
select is(
  test_yardim.hata($$ insert into public.recete_kalem (recete_id, pigment_id, oran_phr, sira)
    values ('30000000-0000-4000-8000-000000000001', '20000000-0000-4000-8000-000000000002', 1, 1) $$),
  'RR422|arsivli_pigment|P2', 'arşivli pigment yeni kalem olamaz');
select lives_ok(
  $$ update public.recete_kalem set oran_phr = 2.5 where id = '40000000-0000-4000-8000-000000000001' $$,
  'arşivli pigmentin var olan kalemi değişebilir');

-- Arşivli baz yeni seçilemez; seçili olan kalır.
update public.baz_malzeme set arsivlendi = true where kod = 'BZ1';
select is(
  test_yardim.hata($$ insert into public.recete (kod, renk_adi, renk_ailesi, baz_malzeme_id)
    values ('R7', 'Mavi', 'mavi', '10000000-0000-4000-8000-000000000001') $$),
  'RR422|arsivli_baz|BZ1', 'arşivli baz yeni reçetede seçilemez');
select lives_ok(
  $$ update public.recete set renk_adi = 'Koyu kırmızı' where kod = 'R1' $$,
  'arşivli bazlı var olan reçete düzenlenebilir');
select lives_ok(
  $$ update public.recete set baz_malzeme_id = (select id from public.baz_malzeme where kod = 'TPR')
     where kod = 'R1' $$,
  'reçete etkin baza geçebilir');
select is(
  test_yardim.hata($$ update public.recete set baz_malzeme_id = '10000000-0000-4000-8000-000000000001'
    where kod = 'R1' $$),
  'RR422|arsivli_baz|BZ1', 'reçete sonradan arşivli baza geçemez');

-- Fotoğraf: ana arşivlenemez, arşivli ana olamaz, dosyasız satır eklenemez.
select is(
  test_yardim.hata($$ update public.fotograf set arsivlendi = true
    where id = '50000000-0000-4000-8000-000000000001' $$),
  'RR422|ana_arsivlenemez|', 'ana fotoğraf arşivlenemez');
select test_yardim.oturum('postgres');
insert into storage.objects (bucket_id, name) values
  ('fotograflar', '30000000-0000-4000-8000-000000000001/50000000-0000-4000-8000-000000000002.jpg');
select test_yardim.oturum('yonetici');
insert into public.fotograf (id, recete_id, cekim_tarihi, bolge_x, bolge_y, bolge_gen,
  bolge_yuk, duzeltme_bilgisi, ham_r, ham_g, ham_b, foto_l, foto_a, foto_b,
  genislik, yukseklik, boyut_bayt)
  select '50000000-0000-4000-8000-000000000002', recete_id, cekim_tarihi, bolge_x, bolge_y,
    bolge_gen, bolge_yuk, duzeltme_bilgisi, ham_r, ham_g, ham_b, foto_l, foto_a, foto_b,
    genislik, yukseklik, boyut_bayt
  from public.fotograf where id = '50000000-0000-4000-8000-000000000001';
select is(
  (select dosya_yolu from public.fotograf where id = '50000000-0000-4000-8000-000000000002'),
  '30000000-0000-4000-8000-000000000001/50000000-0000-4000-8000-000000000002.jpg',
  'dosya yolu <recete_id>/<fotograf_id>.jpg');
select lives_ok(
  $$ update public.fotograf set arsivlendi = true where id = '50000000-0000-4000-8000-000000000002' $$,
  'ana olmayan fotoğraf arşivlenir');
select is(
  test_yardim.hata($$ update public.recete set ana_fotograf_id = '50000000-0000-4000-8000-000000000002'
    where kod = 'R1' $$),
  'RR422|arsivli_fotograf|', 'arşivli fotoğraf ana yapılamaz');
select is(
  test_yardim.hata($$ insert into public.fotograf (id, recete_id, cekim_tarihi, bolge_x, bolge_y,
    bolge_gen, bolge_yuk, duzeltme_bilgisi, ham_r, ham_g, ham_b, foto_l, foto_a, foto_b,
    genislik, yukseklik, boyut_bayt)
    values ('50000000-0000-4000-8000-000000000003', '30000000-0000-4000-8000-000000000001',
      now(), 0, 0, 1, 1, '{"v": 1, "yontem": "beyaz_zemin"}', 0.5, 0.5, 0.5, 50, 0, 0, 10, 10, 100) $$),
  'RR422|dosya_yok|', 'dosyası yüklenmemiş fotoğraf eklenemez');

-- Parti / miktar tutarlılığı işlem sonunda (DEFERRABLE) denetlenir.
savepoint parti;
update public.recete set parti_miktari_kg = 350 where kod = 'R1';
select test_yardim.hata('set constraints all immediate') as s1 \gset
rollback to savepoint parti;
select is(:'s1'::text, 'RR422|miktar_tutarsiz|', 'partili reçetede miktarsız kalem reddedilir');
set constraints all deferred;
savepoint parti;
update public.recete_kalem set giris_miktari = 5, giris_birimi = 'g'
  where id = '40000000-0000-4000-8000-000000000001';
select test_yardim.hata('set constraints all immediate') as s2 \gset
rollback to savepoint parti;
select is(:'s2'::text, 'RR422|miktar_tutarsiz|', 'partisiz reçetede miktarlı kalem reddedilir');
set constraints all deferred;
savepoint parti;
update public.recete set parti_miktari_kg = 350 where kod = 'R1';
update public.recete_kalem set giris_miktari = 8750, giris_birimi = 'g'
  where id = '40000000-0000-4000-8000-000000000001';
select test_yardim.hata('set constraints all immediate') as s3 \gset
rollback to savepoint parti;
select is(:'s3'::text, 'hata yok', 'parti ve miktarlar birlikte değişince geçerli');
set constraints all deferred;
savepoint parti;
update public.recete set parti_miktari_kg = 350 where kod = 'R1';
delete from public.recete_kalem where id = '40000000-0000-4000-8000-000000000001';
select test_yardim.hata('set constraints all immediate') as s4 \gset
rollback to savepoint parti;
select is(:'s4'::text, 'hata yok', 'kalemsiz partili reçete geçerli');
set constraints all deferred;

select * from finish();
rollback;
