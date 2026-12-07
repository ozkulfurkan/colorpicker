-- CHECK sınırları (GirdiSinirlari ile birebir), NaN/±Infinity reddi (G-703),
-- benzersizlik ve yabancı anahtarlar (docs/BULUT.md 1). Kısıtlar rolden
-- bağımsız olduğu için postgres olarak, var olan satırları güncelleyerek.
begin;
select plan(83);
\ir _ortak.psql

select throws_like(
  $$ update public.pigment set kod = 'p1' where kod = 'P1' $$,
  '%"pigment_kod_gecerli"%', 'küçük harfli kod reddedilir');
select throws_like(
  $$ update public.pigment set kod = 'P 1' where kod = 'P1' $$,
  '%"pigment_kod_gecerli"%', 'boşluklu kod reddedilir');
select throws_like(
  $$ update public.pigment set kod = '' where kod = 'P1' $$,
  '%"pigment_kod_gecerli"%', 'boş kod reddedilir');
select throws_like(
  $$ update public.pigment set kod = repeat('A', 21) where kod = 'P1' $$,
  '%"pigment_kod_gecerli"%', '21 karakterlik kod reddedilir');
select throws_like(
  $$ update public.pigment set kod = 'ÇİĞ' where kod = 'P1' $$,
  '%"pigment_kod_gecerli"%', 'ASCII dışı kod reddedilir');
select throws_like(
  $$ update public.pigment set ad = '' where kod = 'P1' $$,
  '%"pigment_ad_gecerli"%', 'boş ad reddedilir');
select throws_like(
  $$ update public.pigment set ad = ' Kırmızı' where kod = 'P1' $$,
  '%"pigment_ad_gecerli"%', 'kırpılmamış ad reddedilir');
select throws_like(
  $$ update public.pigment set ad = repeat('a', 81) where kod = 'P1' $$,
  '%"pigment_ad_gecerli"%', '81 karakterlik ad reddedilir');
select throws_like(
  $$ update public.pigment set renk_ailesi = 'lacivert' where kod = 'P1' $$,
  '%"pigment_renk_ailesi_gecerli"%', 'bilinmeyen renk ailesi reddedilir');
select throws_like(
  $$ update public.pigment set tip = 'sivi' where kod = 'P1' $$,
  '%"pigment_tip_gecerli"%', 'bilinmeyen pigment tipi reddedilir');
select throws_like(
  $$ update public.pigment set tedarikci = '' where kod = 'P1' $$,
  '%"pigment_tedarikci_gecerli"%', 'boş tedarikçi reddedilir');
select throws_like(
  $$ update public.pigment set kg_fiyati = -0.01 where kod = 'P1' $$,
  '%"pigment_kg_fiyati_gecerli"%', 'eksi kg fiyatı reddedilir');
select throws_like(
  $$ update public.pigment set kg_fiyati = 1000000.01 where kod = 'P1' $$,
  '%"pigment_kg_fiyati_gecerli"%', '1 000 000 üstü kg fiyatı reddedilir');
select throws_like(
  $$ update public.pigment set kg_fiyati = 'NaN' where kod = 'P1' $$,
  '%"pigment_kg_fiyati_gecerli"%', 'NaN kg fiyatı reddedilir');
select throws_like(
  $$ update public.pigment set kg_fiyati = 'Infinity' where kod = 'P1' $$,
  '%"pigment_kg_fiyati_gecerli"%', 'sonsuz kg fiyatı reddedilir');
select throws_like(
  $$ update public.pigment set kg_fiyati = '-Infinity' where kod = 'P1' $$,
  '%"pigment_kg_fiyati_gecerli"%', 'eksi sonsuz kg fiyatı reddedilir');
select throws_like(
  $$ update public.pigment set isi_dayanimi_c = -1 where kod = 'P1' $$,
  '%"pigment_isi_gecerli"%', 'eksi ısı reddedilir');
select throws_like(
  $$ update public.pigment set isi_dayanimi_c = 501 where kod = 'P1' $$,
  '%"pigment_isi_gecerli"%', '500 üstü ısı reddedilir');
select throws_like(
  $$ update public.pigment set notlar = repeat('n', 2001) where kod = 'P1' $$,
  '%"pigment_notlar_gecerli"%', '2001 karakterlik not reddedilir');
select throws_like(
  $$ update public.pigment set notlar = 'not ' where kod = 'P1' $$,
  '%"pigment_notlar_gecerli"%', 'kırpılmamış not reddedilir');
select throws_like(
  $$ update public.baz_malzeme set kod = 'bz' where kod = 'BZ1' $$,
  '%"baz_malzeme_kod_gecerli"%', 'küçük harfli baz kodu reddedilir');
select throws_like(
  $$ update public.baz_malzeme set tip = 'eva' where kod = 'BZ1' $$,
  '%"baz_malzeme_tip_gecerli"%', 'bilinmeyen baz tipi reddedilir');
select throws_like(
  $$ update public.baz_malzeme set ad = repeat('a', 81) where kod = 'BZ1' $$,
  '%"baz_malzeme_ad_gecerli"%', '81 karakterlik baz adı reddedilir');
select throws_like(
  $$ update public.recete set kod = 'r-1' where kod = 'R1' $$,
  '%"recete_kod_gecerli"%', 'küçük harfli reçete kodu reddedilir');
select throws_like(
  $$ update public.recete set renk_adi = '' where kod = 'R1' $$,
  '%"recete_renk_adi_gecerli"%', 'boş renk adı reddedilir');
select throws_like(
  $$ update public.recete set durum = 'taslak' where kod = 'R1' $$,
  '%"recete_durum_gecerli"%', 'bilinmeyen durum reddedilir');
select throws_like(
  $$ update public.recete set musteri = 'A ' where kod = 'R1' $$,
  '%"recete_musteri_gecerli"%', 'kırpılmamış müşteri reddedilir');
select throws_like(
  $$ update public.recete set tarih = '1999-12-31' where kod = 'R1' $$,
  '%"recete_tarih_gecerli"%', '2000 öncesi tarih reddedilir');
select throws_like(
  $$ update public.recete set numune_kalinligi_mm = 0 where kod = 'R1' $$,
  '%"recete_numune_kalinligi_gecerli"%', 'sıfır kalınlık reddedilir');
select throws_like(
  $$ update public.recete set numune_kalinligi_mm = 50.01 where kod = 'R1' $$,
  '%"recete_numune_kalinligi_gecerli"%', '50 mm üstü kalınlık reddedilir');
select throws_like(
  $$ update public.recete set numune_kalinligi_mm = 'NaN' where kod = 'R1' $$,
  '%"recete_numune_kalinligi_gecerli"%', 'NaN kalınlık reddedilir');
select throws_like(
  $$ update public.recete set parti_miktari_kg = 0 where kod = 'R1' $$,
  '%"recete_parti_gecerli"%', 'sıfır parti reddedilir');
select throws_like(
  $$ update public.recete set parti_miktari_kg = 10000.001 where kod = 'R1' $$,
  '%"recete_parti_gecerli"%', '10 000 kg üstü parti reddedilir');
select throws_like(
  $$ update public.recete set parti_miktari_kg = 1.0005 where kod = 'R1' $$,
  '%"recete_parti_gecerli"%', '4 ondalıklı parti reddedilir');
select throws_like(
  $$ update public.recete set parti_miktari_kg = 'NaN' where kod = 'R1' $$,
  '%"recete_parti_gecerli"%', 'NaN parti reddedilir');
select throws_like(
  $$ update public.recete set parti_miktari_kg = 'Infinity' where kod = 'R1' $$,
  '%"recete_parti_gecerli"%', 'sonsuz parti reddedilir');
select throws_like(
  $$ update public.recete set cihaz_l = 100.1 where kod = 'R1' $$,
  '%"recete_cihaz_l_gecerli"%', '100 üstü cihaz L reddedilir');
select throws_like(
  $$ update public.recete set cihaz_l = 'NaN' where kod = 'R1' $$,
  '%"recete_cihaz_l_gecerli"%', 'NaN cihaz L reddedilir');
select throws_like(
  $$ update public.recete set cihaz_a = -128.1 where kod = 'R1' $$,
  '%"recete_cihaz_a_gecerli"%', '-128 altı cihaz a reddedilir');
select throws_like(
  $$ update public.recete set cihaz_b = 'Infinity' where kod = 'R1' $$,
  '%"recete_cihaz_b_gecerli"%', 'sonsuz cihaz b reddedilir');
select throws_like(
  $$ update public.recete_kalem set oran_phr = 0 where id = '40000000-0000-4000-8000-000000000001' $$,
  '%"recete_kalem_oran_gecerli"%', 'sıfır phr reddedilir');
select throws_like(
  $$ update public.recete_kalem set oran_phr = 1000.01 where id = '40000000-0000-4000-8000-000000000001' $$,
  '%"recete_kalem_oran_gecerli"%', '1000 üstü phr reddedilir');
select throws_like(
  $$ update public.recete_kalem set oran_phr = 'NaN' where id = '40000000-0000-4000-8000-000000000001' $$,
  '%"recete_kalem_oran_gecerli"%', 'NaN phr reddedilir');
select throws_like(
  $$ update public.recete_kalem set oran_phr = 'Infinity' where id = '40000000-0000-4000-8000-000000000001' $$,
  '%"recete_kalem_oran_gecerli"%', 'sonsuz phr reddedilir');
select throws_like(
  $$ update public.recete_kalem set sira = -1 where id = '40000000-0000-4000-8000-000000000001' $$,
  '%"recete_kalem_sira_gecerli"%', 'eksi sıra reddedilir');
select throws_like(
  $$ update public.recete_kalem set giris_miktari = 0, giris_birimi = 'g' where id = '40000000-0000-4000-8000-000000000001' $$,
  '%"recete_kalem_giris_miktari_gecerli"%', 'sıfır miktar reddedilir');
select throws_like(
  $$ update public.recete_kalem set giris_miktari = 100000000001, giris_birimi = 'g' where id = '40000000-0000-4000-8000-000000000001' $$,
  '%"recete_kalem_giris_miktari_gecerli"%', '1e11 üstü miktar reddedilir');
select throws_like(
  $$ update public.recete_kalem set giris_miktari = 'Infinity', giris_birimi = 'g' where id = '40000000-0000-4000-8000-000000000001' $$,
  '%"recete_kalem_giris_miktari_gecerli"%', 'sonsuz miktar (G-703) reddedilir');
select throws_like(
  $$ update public.recete_kalem set giris_miktari = 'NaN', giris_birimi = 'g' where id = '40000000-0000-4000-8000-000000000001' $$,
  '%"recete_kalem_giris_miktari_gecerli"%', 'NaN miktar reddedilir');
select throws_like(
  $$ update public.recete_kalem set giris_miktari = 5, giris_birimi = 'lb' where id = '40000000-0000-4000-8000-000000000001' $$,
  '%"recete_kalem_giris_birimi_gecerli"%', 'bilinmeyen birim reddedilir');
select throws_like(
  $$ update public.recete_kalem set giris_miktari = 5 where id = '40000000-0000-4000-8000-000000000001' $$,
  '%"recete_kalem_giris_birlikte"%', 'birimsiz miktar reddedilir');
select throws_like(
  $$ update public.recete_kalem set giris_birimi = 'g' where id = '40000000-0000-4000-8000-000000000001' $$,
  '%"recete_kalem_giris_birlikte"%', 'miktarsız birim reddedilir');
select throws_like(
  $$ update public.fotograf set bolge_x = 0.6 where id = '50000000-0000-4000-8000-000000000001' $$,
  '%"fotograf_bolge_gecerli"%', 'fotoğraftan taşan bölge reddedilir');
select throws_like(
  $$ update public.fotograf set bolge_gen = 0 where id = '50000000-0000-4000-8000-000000000001' $$,
  '%"fotograf_bolge_gecerli"%', 'sıfır genişlikli bölge reddedilir');
select throws_like(
  $$ update public.fotograf set bolge_y = 'NaN' where id = '50000000-0000-4000-8000-000000000001' $$,
  '%"fotograf_bolge_gecerli"%', 'NaN bölge reddedilir');
select throws_like(
  $$ update public.fotograf set duzeltme_bilgisi = '{"v": 2, "yontem": "yok"}' where id = '50000000-0000-4000-8000-000000000001' $$,
  '%"fotograf_duzeltme_gecerli"%', 'bilinmeyen düzeltme sürümü reddedilir');
select throws_like(
  $$ update public.fotograf set duzeltme_bilgisi = '{"v": 1, "yontem": "sihir"}' where id = '50000000-0000-4000-8000-000000000001' $$,
  '%"fotograf_duzeltme_gecerli"%', 'bilinmeyen düzeltme yöntemi reddedilir');
select throws_like(
  $$ update public.fotograf set duzeltme_bilgisi = '[1]' where id = '50000000-0000-4000-8000-000000000001' $$,
  '%"fotograf_duzeltme_gecerli"%', 'nesne olmayan düzeltme bilgisi reddedilir');
select throws_like(
  $$ update public.fotograf set ham_r = 1.1 where id = '50000000-0000-4000-8000-000000000001' $$,
  '%"fotograf_ham_gecerli"%', '1 üstü ham R reddedilir');
select throws_like(
  $$ update public.fotograf set ham_b = 'NaN' where id = '50000000-0000-4000-8000-000000000001' $$,
  '%"fotograf_ham_gecerli"%', 'NaN ham B reddedilir');
select throws_like(
  $$ update public.fotograf set foto_l = 101 where id = '50000000-0000-4000-8000-000000000001' $$,
  '%"fotograf_lab_gecerli"%', '100 üstü Foto L reddedilir');
select throws_like(
  $$ update public.fotograf set foto_a = 'NaN' where id = '50000000-0000-4000-8000-000000000001' $$,
  '%"fotograf_lab_gecerli"%', 'NaN Foto a reddedilir');
select throws_like(
  $$ update public.fotograf set foto_b = '-Infinity' where id = '50000000-0000-4000-8000-000000000001' $$,
  '%"fotograf_lab_gecerli"%', 'eksi sonsuz Foto b reddedilir');
select throws_like(
  $$ update public.fotograf set genislik = 0 where id = '50000000-0000-4000-8000-000000000001' $$,
  '%"fotograf_boyut_gecerli"%', 'sıfır genişlik reddedilir');
select throws_like(
  $$ update public.fotograf set yukseklik = 10001 where id = '50000000-0000-4000-8000-000000000001' $$,
  '%"fotograf_boyut_gecerli"%', '10 000 üstü yükseklik reddedilir');
select throws_like(
  $$ update public.fotograf set boyut_bayt = 5242881 where id = '50000000-0000-4000-8000-000000000001' $$,
  '%"fotograf_bayt_gecerli"%', '5 MB üstü dosya reddedilir');
select throws_like(
  $$ update public.fotograf set mime = 'image/png' where id = '50000000-0000-4000-8000-000000000001' $$,
  '%"fotograf_mime_gecerli"%', 'JPEG olmayan dosya reddedilir');
-- Sınır değerler kabul (geri alınır; sonraki testler örnek veriyi kullanır).
savepoint sinir;
select test_yardim.hata($$ update public.pigment set kod = 'A.B_C-9', ad = repeat('a', 80), kg_fiyati = 0, isi_dayanimi_c = 500, notlar = repeat('n', 2000) where kod = 'P1' $$) as s1 \gset
select test_yardim.hata($$ update public.pigment set kg_fiyati = 1000000, isi_dayanimi_c = 0, tedarikci = null, notlar = null where kod = 'P1' $$) as s2 \gset
select test_yardim.hata($$ update public.recete set kod = repeat('Z', 20), tarih = '2000-01-01', numune_kalinligi_mm = 50, cihaz_l = 100, cihaz_a = -128, cihaz_b = 127 where kod = 'R1' $$) as s3 \gset
select test_yardim.hata($$ update public.recete_kalem set oran_phr = 1000, sira = 0, giris_miktari = 100000000000, giris_birimi = 'mg' where id = '40000000-0000-4000-8000-000000000001' $$) as s4 \gset
select test_yardim.hata($$ update public.fotograf set bolge_x = 0, bolge_y = 0, bolge_gen = 1, bolge_yuk = 1, foto_l = 0, foto_a = 127, foto_b = -128, boyut_bayt = 5242880 where id = '50000000-0000-4000-8000-000000000001' $$) as s5 \gset

rollback to savepoint sinir;
select is(:'s1'::text, 'hata yok', 'sınır değerler kabul (pigment)');
select is(:'s2'::text, 'hata yok', 'üst kg fiyatı ve boş isteğe bağlılar kabul');
select is(:'s3'::text, 'hata yok', 'sınır değerler kabul (reçete)');
select is(:'s4'::text, 'hata yok', 'sınır değerler kabul (kalem)');
select is(:'s5'::text, 'hata yok', 'sınır değerler kabul (fotoğraf)');

-- Parti: 3 ondalık (350,125 kg) ve 10 000 kg kabul; kalem miktarları yok,
-- reçete partisiz kalsın diye işlem içinde geri alınır.
savepoint parti;
select test_yardim.hata($$ update public.recete set parti_miktari_kg = 350.125 where kod = 'R1' $$) as s6 \gset
select test_yardim.hata($$ update public.recete set parti_miktari_kg = 10000 where kod = 'R1' $$) as s7 \gset
rollback to savepoint parti;
select is(:'s6'::text, 'hata yok', '3 ondalıklı parti kabul');
select is(:'s7'::text, 'hata yok', '10 000 kg parti kabul');

-- Benzersizlik: kısıt adları sabit (istemci hatayı bu adla eşler).
select throws_ok(
  $$ insert into public.pigment (kod, ad, renk_ailesi, tip) values ('P2', 'Başka', 'mavi', 'toz') $$,
  '23505', 'duplicate key value violates unique constraint "pigment_kod_key"', 'aynı pigment kodu reddedilir');
update public.pigment set arsivlendi = true where kod = 'P2';
select throws_ok(
  $$ insert into public.pigment (kod, ad, renk_ailesi, tip) values ('P2', 'Başka', 'mavi', 'toz') $$,
  '23505', 'duplicate key value violates unique constraint "pigment_kod_key"', 'arşivli pigmentin kodu da kullanılamaz (B4)');
select throws_ok(
  $$ insert into public.baz_malzeme (kod, ad, tip) values ('TPR', 'Başka', 'tpr') $$,
  '23505', 'duplicate key value violates unique constraint "baz_malzeme_kod_key"', 'aynı baz kodu reddedilir');
select throws_ok(
  $$ insert into public.recete (kod, renk_adi, renk_ailesi, baz_malzeme_id)
     values ('R1', 'Başka', 'mavi', '10000000-0000-4000-8000-000000000001') $$,
  '23505', 'duplicate key value violates unique constraint "recete_kod_key"', 'aynı reçete kodu reddedilir');
select throws_ok(
  $$ insert into public.recete_kalem (recete_id, pigment_id, oran_phr, sira)
     values ('30000000-0000-4000-8000-000000000001', '20000000-0000-4000-8000-000000000001', 2, 1) $$,
  '23505', 'duplicate key value violates unique constraint "recete_kalem_pigment_key"', 'aynı pigment reçetede iki kez olamaz');

-- Yabancı anahtar: ON DELETE RESTRICT (B5) ve ana fotoğraf aynı reçeteden.
select throws_ok(
  $$ delete from public.baz_malzeme where kod = 'BZ1' $$,
  '23503', null, 'kullanılan baz silinemez');
select throws_ok(
  $$ delete from public.pigment where kod = 'P1' $$,
  '23503', null, 'kullanılan pigment silinemez');
insert into public.recete (id, kod, renk_adi, renk_ailesi, baz_malzeme_id) values
  ('30000000-0000-4000-8000-000000000002', 'R2', 'Mavi', 'mavi', '10000000-0000-4000-8000-000000000001');
select throws_like(
  $$ update public.recete set ana_fotograf_id = '50000000-0000-4000-8000-000000000001' where kod = 'R2' $$,
  '%"recete_ana_fotograf_fk"%', 'başka reçetenin fotoğrafı ana yapılamaz');
select throws_ok(
  $$ insert into public.recete (kod, renk_adi, renk_ailesi, baz_malzeme_id)
     values ('R3', 'Mavi', 'mavi', gen_random_uuid()) $$,
  '23503', null, 'olmayan baz seçilemez');

select * from finish();
rollback;
