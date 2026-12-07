-- Çok tablolu işlemler (docs/BULUT.md 4): recete_ekle, recete_guncelle,
-- fotograf_ekle, toplu_ekle. Yönetici oturumuyla (RLS geçerli).
begin;
select plan(35);
\ir _ortak.psql

insert into public.pigment (id, kod, ad, renk_ailesi, tip) values
  ('20000000-0000-4000-8000-000000000003', 'P3', 'Pigment 3', 'sari', 'pasta'),
  ('20000000-0000-4000-8000-000000000004', 'P4', 'Pigment 4', 'siyah', 'toz');
update public.pigment set arsivlendi = true where kod = 'P4';
insert into storage.objects (bucket_id, name) values
  ('fotograflar', '30000000-0000-4000-8000-000000000010/50000000-0000-4000-8000-000000000010.jpg'),
  ('fotograflar', '30000000-0000-4000-8000-000000000010/50000000-0000-4000-8000-000000000011.jpg'),
  ('fotograflar', '30000000-0000-4000-8000-000000000010/50000000-0000-4000-8000-000000000012.jpg'),
  ('fotograflar', '30000000-0000-4000-8000-000000000020/50000000-0000-4000-8000-000000000020.jpg'),
  ('fotograflar', '30000000-0000-4000-8000-000000000020/50000000-0000-4000-8000-000000000021.jpg');

create function test_yardim.foto(p_id text) returns jsonb language sql as $$
  select jsonb_build_object('id', p_id, 'recete_id', '30000000-0000-4000-8000-000000000010',
    'cekim_tarihi', '2026-12-07T10:00:00Z', 'bolge_x', 0.1, 'bolge_y', 0.1, 'bolge_gen', 0.2,
    'bolge_yuk', 0.2, 'duzeltme_bilgisi', '{"v": 1, "yontem": "gri_zemin"}'::jsonb,
    'ham_r', 0.1, 'ham_g', 0.1, 'ham_b', 0.5, 'foto_l', 20.5, 'foto_a', 5, 'foto_b', -30,
    'genislik', 2048, 'yukseklik', 1536, 'boyut_bayt', 400000)
$$;
grant execute on function test_yardim.foto(text) to authenticated;

select test_yardim.oturum('yonetici');

-- recete_ekle
select is(
  public.recete_ekle(
    '{"id": "30000000-0000-4000-8000-000000000010", "kod": "R10", "renk_adi": "Lacivert",
      "renk_ailesi": "mavi", "baz_malzeme_id": "10000000-0000-4000-8000-000000000001",
      "tarih": "2026-12-07", "cihaz_l": 50, "ana_fotograf_id": "50000000-0000-4000-8000-000000000001"}',
    '[{"pigment_id": "20000000-0000-4000-8000-000000000002", "oran_phr": 2},
      {"pigment_id": "20000000-0000-4000-8000-000000000001", "oran_phr": 0.125}]'),
  '30000000-0000-4000-8000-000000000010'::uuid, 'recete_ekle verilen kimliği döndürür');
select results_eq(
  $$ select p.kod, k.sira, k.oran_phr from public.recete_kalem k
     join public.pigment p on p.id = k.pigment_id
     where k.recete_id = '30000000-0000-4000-8000-000000000010' order by k.sira $$,
  $$ values ('P2', 0, 2::double precision), ('P1', 1, 0.125::double precision) $$,
  'kalemler liste sırasıyla eklenir');
select results_eq(
  $$ select durum, tarih, cihaz_l, ana_fotograf_id from public.recete where kod = 'R10' $$,
  $$ values ('deneme', '2026-12-07'::date, null::double precision, null::uuid) $$,
  'durum varsayılan deneme; cihaz_l ve ana fotoğraf yok sayılır');
select isnt(
  public.recete_ekle(
    '{"kod": "R11", "renk_adi": "Gri", "renk_ailesi": "gri",
      "baz_malzeme_id": "10000000-0000-4000-8000-000000000001", "durum": "onayli"}', '[]'),
  null, 'kimlik verilmezse üretilir');
select is(
  test_yardim.hata($$ select public.recete_ekle(
    '{"kod": "R12", "renk_adi": "Gri", "renk_ailesi": "gri",
      "baz_malzeme_id": "10000000-0000-4000-8000-000000000001"}',
    '[{"pigment_id": "20000000-0000-4000-8000-000000000001", "oran_phr": 1},
      {"pigment_id": "20000000-0000-4000-8000-000000000001", "oran_phr": 2}]') $$),
  'RR422|kalem_tekrari|P1', 'aynı pigment iki kez verilirse kalem_tekrari');
select is(
  test_yardim.hata($$ select public.recete_ekle(
    '{"kod": "R12", "renk_adi": "Gri", "renk_ailesi": "gri",
      "baz_malzeme_id": "10000000-0000-4000-8000-000000000001"}',
    '[{"pigment_id": "20000000-0000-4000-8000-000000000004", "oran_phr": 1}]') $$),
  'RR422|arsivli_pigment|P4', 'arşivli pigmentle yeni reçete eklenemez');
select throws_ok(
  $$ select public.recete_ekle(
    '{"kod": "R1", "renk_adi": "Gri", "renk_ailesi": "gri",
      "baz_malzeme_id": "10000000-0000-4000-8000-000000000001"}', '[]') $$,
  '23505', 'duplicate key value violates unique constraint "recete_kod_key"',
  'aynı reçete kodu 23505 + kısıt adı');
select throws_ok(
  $$ select public.recete_ekle(
    '{"kod": "R12", "renk_adi": "Gri", "renk_ailesi": "gri",
      "baz_malzeme_id": "10000000-0000-4000-8000-000000000001", "numune_kalinligi_mm": "NaN"}', '[]') $$,
  '23514', null, 'geçersiz değer 23514');
savepoint parti;
select test_yardim.hata($$ select public.recete_ekle(
    '{"kod": "R13", "renk_adi": "Gri", "renk_ailesi": "gri", "parti_miktari_kg": 350,
      "baz_malzeme_id": "10000000-0000-4000-8000-000000000001"}',
    '[{"pigment_id": "20000000-0000-4000-8000-000000000001", "oran_phr": 1}]') $$) as s1 \gset
select test_yardim.hata('set constraints all immediate') as s2 \gset
rollback to savepoint parti;
select is(:'s1'::text, 'hata yok', 'partili reçete miktarsız kalemle çağrılır');
select is(:'s2'::text, 'RR422|miktar_tutarsiz|', 'işlem sonunda miktar_tutarsiz');
set constraints all deferred;
savepoint parti;
select test_yardim.hata($$ select public.recete_ekle(
    '{"kod": "R13", "renk_adi": "Gri", "renk_ailesi": "gri", "parti_miktari_kg": 350,
      "baz_malzeme_id": "10000000-0000-4000-8000-000000000001"}',
    '[{"pigment_id": "20000000-0000-4000-8000-000000000001", "oran_phr": 1,
       "giris_miktari": 3.5, "giris_birimi": "kg"}]') $$) as s3 \gset
select test_yardim.hata('set constraints all immediate') as s4 \gset
rollback to savepoint parti;
select is(:'s3'::text, 'hata yok', 'partili reçete miktarlı kalemle eklenir');
select is(:'s4'::text, 'hata yok', 'tutarlı partili reçete geçerli');
set constraints all deferred;

-- recete_guncelle
create temp table onceki on commit drop as
  select r.guncelleme_zamani as recete_zamani,
         (select k.id from public.recete_kalem k
          where k.recete_id = r.id and k.pigment_id = '20000000-0000-4000-8000-000000000001') as p1_kalem
  from public.recete r where r.kod = 'R10';
select throws_ok(
  $$ select public.recete_guncelle('30000000-0000-4000-8000-000000000010', '2020-01-01Z',
    '{"kod": "R10", "renk_adi": "Eski", "renk_ailesi": "mavi",
      "baz_malzeme_id": "10000000-0000-4000-8000-000000000001"}', '[]') $$,
  'RR409', null, 'eski beklenen zamanla çakışma');
select throws_ok(
  $$ select public.recete_guncelle(gen_random_uuid(), now(),
    '{"kod": "R99", "renk_adi": "Yok", "renk_ailesi": "mavi",
      "baz_malzeme_id": "10000000-0000-4000-8000-000000000001"}', '[]') $$,
  'RR404', 'Kayıt bulunamadı.', 'olmayan reçete RR404');
select lives_ok(
  $$ select public.recete_guncelle('30000000-0000-4000-8000-000000000010',
    (select recete_zamani from onceki),
    '{"kod": "R10", "renk_adi": "Koyu lacivert", "renk_ailesi": "mavi", "durum": "onayli",
      "baz_malzeme_id": "10000000-0000-4000-8000-000000000001", "cihaz_l": 99}',
    '[{"pigment_id": "20000000-0000-4000-8000-000000000001", "oran_phr": 3},
      {"pigment_id": "20000000-0000-4000-8000-000000000003", "oran_phr": 0.5}]') $$,
  'güncel beklenen zamanla güncellenir');
select results_eq(
  $$ select p.kod, k.sira, k.oran_phr from public.recete_kalem k
     join public.pigment p on p.id = k.pigment_id
     where k.recete_id = '30000000-0000-4000-8000-000000000010' order by k.sira $$,
  $$ values ('P1', 0, 3::double precision), ('P3', 1, 0.5::double precision) $$,
  'kalemler eşitlenir: çıkan silinir, yeni eklenir, sıra yenilenir');
select is(
  (select k.id from public.recete_kalem k where k.recete_id = '30000000-0000-4000-8000-000000000010'
     and k.pigment_id = '20000000-0000-4000-8000-000000000001'),
  (select p1_kalem from onceki), 'kalan kalem kimliğini korur');
select results_eq(
  $$ select renk_adi, durum, cihaz_l from public.recete where kod = 'R10' $$,
  $$ values ('Koyu lacivert', 'onayli', null::double precision) $$,
  'reçete alanları güncellenir, cihaz_l yazılmaz');
select ok(
  (select guncelleme_zamani from public.recete where kod = 'R10') > (select recete_zamani from onceki),
  'güncelleme zamanı artar');
create temp table kalem_zamani on commit drop as
  select id, guncelleme_zamani from public.recete_kalem
  where recete_id = '30000000-0000-4000-8000-000000000010';
update public.pigment set arsivlendi = true where kod = 'P3';
select lives_ok(
  $$ select public.recete_guncelle('30000000-0000-4000-8000-000000000010',
    (select guncelleme_zamani from public.recete where kod = 'R10'),
    '{"kod": "R10", "renk_adi": "Koyu lacivert", "renk_ailesi": "mavi", "durum": "onayli",
      "baz_malzeme_id": "10000000-0000-4000-8000-000000000001"}',
    '[{"pigment_id": "20000000-0000-4000-8000-000000000001", "oran_phr": 3},
      {"pigment_id": "20000000-0000-4000-8000-000000000003", "oran_phr": 0.5}]') $$,
  'arşivlenen pigmentin var olan kalemi korunarak kaydedilir');
select results_eq(
  $$ select id, guncelleme_zamani from public.recete_kalem
     where recete_id = '30000000-0000-4000-8000-000000000010' order by id $$,
  $$ select id, guncelleme_zamani from kalem_zamani order by id $$,
  'değişmeyen kalemlere dokunulmaz');

-- fotograf_ekle
select is(
  test_yardim.hata($$ select public.fotograf_ekle(
    '{"id": "50000000-0000-4000-8000-000000000019", "recete_id": "30000000-0000-4000-8000-000000000010",
      "cekim_tarihi": "2026-12-07T10:00:00Z", "bolge_x": 0, "bolge_y": 0, "bolge_gen": 1, "bolge_yuk": 1,
      "duzeltme_bilgisi": {"v": 1, "yontem": "yok"}, "ham_r": 0.1, "ham_g": 0.1, "ham_b": 0.5,
      "foto_l": 20, "foto_a": 5, "foto_b": -30, "genislik": 100, "yukseklik": 100, "boyut_bayt": 1000}') $$),
  'RR422|dosya_yok|', 'dosyası olmayan fotoğraf eklenemez');
select is(
  public.fotograf_ekle(test_yardim.foto('50000000-0000-4000-8000-000000000010')),
  '50000000-0000-4000-8000-000000000010'::uuid, 'fotograf_ekle kimliği döndürür');
select is(
  (select ana_fotograf_id from public.recete where kod = 'R10'),
  '50000000-0000-4000-8000-000000000010'::uuid, 'ana fotoğraf yoksa ilk fotoğraf ana olur');
select lives_ok(
  $$ select public.fotograf_ekle(test_yardim.foto('50000000-0000-4000-8000-000000000011'), false) $$,
  'ikinci fotoğraf eklenir');
select is(
  (select ana_fotograf_id from public.recete where kod = 'R10'),
  '50000000-0000-4000-8000-000000000010'::uuid, 'p_ana_yap false ise ana değişmez');
select lives_ok(
  $$ select public.fotograf_ekle(test_yardim.foto('50000000-0000-4000-8000-000000000012'), true) $$,
  'üçüncü fotoğraf ana yapılarak eklenir');
select results_eq(
  $$ select r.ana_fotograf_id, f.foto_l, f.mime from public.recete r
     join public.fotograf f on f.id = r.ana_fotograf_id where r.kod = 'R10' $$,
  $$ values ('50000000-0000-4000-8000-000000000012'::uuid, 20.5::double precision, 'image/jpeg') $$,
  'p_ana_yap true ise ana olur; Foto L*a*b* saklanır');

-- toplu_ekle
create temp table yuk on commit drop as select $j${
  "bazlar": [{"id": "10000000-0000-4000-8000-000000000020", "kod": "BZ20", "ad": "Eski baz",
              "tip": "pvc_airblow", "olusturma_zamani": "2025-03-01T08:00:00.123Z",
              "guncelleme_zamani": "2025-04-01T08:00:00.456Z"}],
  "pigmentler": [{"id": "20000000-0000-4000-8000-000000000020", "kod": "P20", "ad": "Eski pigment",
                  "renk_ailesi": "yesil", "tip": "toz", "stokta": false, "kg_fiyati": 12.5}],
  "receteler": [{"id": "30000000-0000-4000-8000-000000000020", "kod": "R20", "renk_adi": "Çimen",
                 "renk_ailesi": "yesil", "baz_malzeme_id": "10000000-0000-4000-8000-000000000020",
                 "durum": "onayli", "parti_miktari_kg": 100,
                 "olusturma_zamani": "2025-05-01T08:00:00Z", "guncelleme_zamani": "2025-06-01T08:00:00Z"}],
  "kalemler": [{"id": "40000000-0000-4000-8000-000000000020", "recete_id": "30000000-0000-4000-8000-000000000020",
                "pigment_id": "20000000-0000-4000-8000-000000000020", "oran_phr": 1.25, "sira": 0,
                "giris_miktari": 1250, "giris_birimi": "g"}],
  "fotograflar": [
    {"id": "50000000-0000-4000-8000-000000000020", "recete_id": "30000000-0000-4000-8000-000000000020",
     "cekim_tarihi": "2025-05-01T08:00:00Z", "bolge_x": 0, "bolge_y": 0, "bolge_gen": 1, "bolge_yuk": 1,
     "duzeltme_bilgisi": {"v": 1, "yontem": "referans", "ref": [1, 2, 3]}, "ham_r": 0.2, "ham_g": 0.6, "ham_b": 0.2,
     "foto_l": 55, "foto_a": -40, "foto_b": 30, "genislik": 800, "yukseklik": 600, "boyut_bayt": 90000},
    {"id": "50000000-0000-4000-8000-000000000021", "recete_id": "30000000-0000-4000-8000-000000000020",
     "cekim_tarihi": "2025-05-02T08:00:00Z", "bolge_x": 0, "bolge_y": 0, "bolge_gen": 1, "bolge_yuk": 1,
     "duzeltme_bilgisi": {"v": 1, "yontem": "yok"}, "ham_r": 0.2, "ham_g": 0.6, "ham_b": 0.2,
     "foto_l": 54, "foto_a": -41, "foto_b": 31, "genislik": 800, "yukseklik": 600, "boyut_bayt": 90000}],
  "ana_fotograflar": [{"recete_id": "30000000-0000-4000-8000-000000000020",
                       "fotograf_id": "50000000-0000-4000-8000-000000000020"}],
  "arsiv": {"baz": ["10000000-0000-4000-8000-000000000020"],
            "pigment": ["20000000-0000-4000-8000-000000000020"],
            "recete": ["30000000-0000-4000-8000-000000000020"],
            "fotograf": ["50000000-0000-4000-8000-000000000021"]}
}$j$::jsonb as p;
select is(
  public.toplu_ekle((select p from yuk)),
  '{"baz": 1, "pigment": 1, "recete": 1, "kalem": 1, "fotograf": 2}'::jsonb,
  'toplu_ekle eklenen sayıları döndürür');
select results_eq(
  $$ select (select arsivlendi from public.baz_malzeme where kod = 'BZ20'),
            (select arsivlendi from public.pigment where kod = 'P20'),
            (select arsivlendi from public.recete where kod = 'R20'),
            (select arsivlendi from public.fotograf where id = '50000000-0000-4000-8000-000000000021') $$,
  $$ values (true, true, true, true) $$,
  'arşiv bayrakları en son uygulanır (arşivli pigmentin kalemi eklenir)');
select results_eq(
  $$ select r.olusturma_zamani, r.guncelleme_zamani > '2025-06-01T08:00:00Z', r.ana_fotograf_id,
            b.olusturma_zamani, b.guncelleme_zamani > '2025-04-01T08:00:00.456Z'
     from public.recete r join public.baz_malzeme b on b.id = r.baz_malzeme_id where r.kod = 'R20' $$,
  $$ values ('2025-05-01T08:00:00Z'::timestamptz, true,
             '50000000-0000-4000-8000-000000000020'::uuid,
             '2025-03-01T08:00:00.123Z'::timestamptz, true) $$,
  'oluşturma zamanları korunur, ana fotoğraf atanır (arşivleme güncelleme zamanını ilerletir)');
select is(
  public.toplu_ekle((select p from yuk)),
  '{"baz": 0, "pigment": 0, "recete": 0, "kalem": 0, "fotograf": 0}'::jsonb,
  'aynı yük yeniden çalıştırılabilir (arşivli baz/pigment ile de)');
select throws_ok(
  $$ select public.toplu_ekle('{"pigmentler": [{"id": "20000000-0000-4000-8000-000000000099",
       "kod": "P20", "ad": "Kopya", "renk_ailesi": "yesil", "tip": "toz"}]}') $$,
  '23505', 'duplicate key value violates unique constraint "pigment_kod_key"',
  'aynı kod başka kimlikle 23505');
select is(
  public.toplu_ekle('{}'),
  '{"baz": 0, "pigment": 0, "recete": 0, "kalem": 0, "fotograf": 0}'::jsonb, 'boş yük');
select test_yardim.oturum('izleyici');
select throws_ok($$ select public.toplu_ekle((select p from yuk)) $$, '42501', null,
  'izleyici toplu_ekle çağıramaz');

select * from finish();
rollback;
