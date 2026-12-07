-- Renk Reçetesi – ilk bulut şeması (K8, docs/BULUT.md).
--
-- Yerel Drift şeması v5'in Postgres karşılığı: aynı tablolar, aynı CHECK'ler
-- (GirdiSinirlari ile birebir), FK + ON DELETE RESTRICT, satır düzeyi
-- güvenlik (yönetici yazar, izleyici okur), Storage kovası ve politikaları,
-- zaman damgası / iyimser eşzamanlılık tetikleyicileri ve çok tablolu
-- işlemler için RPC'ler.
--
-- Bu dosyada gizli bilgi, e-posta ya da proje kimliği YOKTUR. Furkan'ın
-- kendini yönetici yapması ilk kurulumda SQL editöründe elle yapılır
-- (docs/BULUT.md, "Furkan'ın yapacakları").
--
-- Hata kodları (istemci Türkçe metne eşler, docs/BULUT.md 3 ve 5):
--   RR409  iyimser eşzamanlılık çakışması (B-211)
--   RR404  kayıt bulunamadı
--   RR422  iş kuralı (arşivli pigment/baz, ana fotoğraf, kalem tekrarı,
--          parti/miktar tutarsızlığı, fotoğraf dosyası yok)
--   23505  benzersizlik (kod zaten var; kısıt adı hangi tablo olduğunu söyler)
--   23503  yabancı anahtar (bağlı kayıt yok / silinemez)
--   23514  CHECK ihlali (geçersiz veri)
--   42501  yetki yok (RLS ya da izleyici)

-- ---------------------------------------------------------------------------
-- 0. Özel şema: API'ye açılmayan yardımcı işlevler
-- ---------------------------------------------------------------------------

create schema if not exists ozel;
revoke all on schema ozel from public;
grant usage on schema ozel to authenticated;

-- ---------------------------------------------------------------------------
-- 1. Profil ve rol
-- ---------------------------------------------------------------------------

create table public.profil (
  kullanici_id uuid primary key references auth.users (id) on delete cascade,
  rol text not null default 'izleyici'
    constraint profil_rol_gecerli check (rol in ('yonetici', 'izleyici')),
  olusturma_zamani timestamptz not null default now()
);

comment on table public.profil is
  'Kullanıcı rolü. Yalnız SQL editörü / servis rolü değiştirir; uygulama yalnız kendi satırını okur.';

-- Oturumdaki kullanıcının profili var mı (hesabı Furkan açtı mı)?
create function ozel.uye_mi()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.profil p where p.kullanici_id = auth.uid()
  );
$$;

-- Oturumdaki kullanıcı yönetici mi?
create function ozel.yonetici_mi()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.profil p
    where p.kullanici_id = auth.uid() and p.rol = 'yonetici'
  );
$$;

revoke all on function ozel.uye_mi() from public;
revoke all on function ozel.yonetici_mi() from public;
grant execute on function ozel.uye_mi() to authenticated;
grant execute on function ozel.yonetici_mi() to authenticated;

-- Furkan'ın panelden açtığı her hesap izleyici olarak başlar.
create function ozel.yeni_kullanici_profili()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profil (kullanici_id) values (new.id)
  on conflict (kullanici_id) do nothing;
  return new;
end;
$$;

revoke all on function ozel.yeni_kullanici_profili() from public;

create trigger profil_olustur
  after insert on auth.users
  for each row execute function ozel.yeni_kullanici_profili();

-- ---------------------------------------------------------------------------
-- 2. Ortak tetikleyiciler
-- ---------------------------------------------------------------------------

-- Zaman damgaları (B3, B-207) ve iyimser eşzamanlılık (B-211).
--
-- INSERT: verilen zamanlar korunur (taşıma), yoksa now(); güncelleme zamanı
-- verilmezse oluşturma zamanı. Milisaniyeye kırpılır (web'de Dart DateTime
-- milisaniyelidir, karşılaştırma şaşmasın). Sütunlarda varsayılan değer
-- bilerek yok: doğrudan ekleme ile toplu_ekle aynı sonucu versin.
-- UPDATE: güncelleyen `guncelleme_zamani` gönderdiyse bu BEKLENEN değerdir;
-- kayıttakiyle aynı değilse RR409. Göndermediyse denetim yapılmaz (arşivle,
-- stok gibi tek alanlı değişiklikler). Sonra zaman kesin artacak biçimde
-- yenilenir; `olusturma_zamani` değiştirilemez.
create function ozel.zaman_damgasi()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if tg_op = 'INSERT' then
    new.olusturma_zamani :=
      date_trunc('milliseconds', coalesce(new.olusturma_zamani, now()));
    new.guncelleme_zamani :=
      date_trunc('milliseconds', coalesce(new.guncelleme_zamani, new.olusturma_zamani));
    return new;
  end if;

  if new.guncelleme_zamani is distinct from old.guncelleme_zamani then
    raise exception using
      errcode = 'RR409',
      message = 'Bu kayıt siz düzenlerken değiştirildi. Sayfayı yenileyip yeniden deneyin.';
  end if;
  new.olusturma_zamani := old.olusturma_zamani;
  new.guncelleme_zamani := greatest(
    date_trunc('milliseconds', now()),
    old.guncelleme_zamani + interval '1 millisecond'
  );
  return new;
end;
$$;

-- ---------------------------------------------------------------------------
-- 3. Tablolar (Drift şema v5 ile birebir; GirdiSinirlari değerleri)
-- ---------------------------------------------------------------------------
-- Metin kuralları SQLite'takiyle aynı: char_length = SQLite length (karakter),
-- btrim = SQLite trim (yalnız boşluk). Kod: 1–20 karakter, yalnız A-Z 0-9 . _ -
-- Sayılar double precision: NaN ve ±Infinity her aralık CHECK'inde reddedilir
-- (NaN > her sayı, Infinity > üst sınır); yalnız alt sınırlı alanlara açık üst
-- sınır yazıldı (G-703).

create table public.baz_malzeme (
  id uuid primary key default gen_random_uuid(),
  kod text not null constraint baz_malzeme_kod_key unique,
  ad text not null,
  tip text not null,
  notlar text,
  arsivlendi boolean not null default false,
  olusturma_zamani timestamptz not null,  -- ozel.zaman_damgasi doldurur
  guncelleme_zamani timestamptz not null,
  constraint baz_malzeme_kod_gecerli check (kod ~ '^[A-Z0-9._-]{1,20}$'),
  constraint baz_malzeme_ad_gecerli check (char_length(ad) between 1 and 80 and ad = btrim(ad)),
  constraint baz_malzeme_tip_gecerli check (tip in ('tpr', 'pvc_mikrolayt', 'pvc_airblow', 'tpu', 'diger')),
  constraint baz_malzeme_notlar_gecerli check (notlar is null or (char_length(notlar) between 1 and 2000 and notlar = btrim(notlar)))
);

create table public.pigment (
  id uuid primary key default gen_random_uuid(),
  kod text not null constraint pigment_kod_key unique,
  ad text not null,
  renk_ailesi text not null,
  tip text not null,
  tedarikci text,
  kg_fiyati double precision,
  stokta boolean not null default true,
  isi_dayanimi_c integer,
  notlar text,
  arsivlendi boolean not null default false,
  olusturma_zamani timestamptz not null,  -- ozel.zaman_damgasi doldurur
  guncelleme_zamani timestamptz not null,
  constraint pigment_kod_gecerli check (kod ~ '^[A-Z0-9._-]{1,20}$'),
  constraint pigment_ad_gecerli check (char_length(ad) between 1 and 80 and ad = btrim(ad)),
  constraint pigment_renk_ailesi_gecerli check (renk_ailesi in (
    'beyaz', 'siyah', 'gri', 'kirmizi', 'turuncu', 'sari', 'yesil', 'mavi',
    'mor', 'pembe', 'kahverengi', 'bej', 'seffaf', 'diger')),
  constraint pigment_tip_gecerli check (tip in ('toz', 'masterbatch', 'pasta', 'boya')),
  constraint pigment_tedarikci_gecerli check (tedarikci is null or (char_length(tedarikci) between 1 and 80 and tedarikci = btrim(tedarikci))),
  constraint pigment_kg_fiyati_gecerli check (kg_fiyati is null or kg_fiyati between 0 and 1000000),
  constraint pigment_isi_gecerli check (isi_dayanimi_c is null or isi_dayanimi_c between 0 and 500),
  constraint pigment_notlar_gecerli check (notlar is null or (char_length(notlar) between 1 and 2000 and notlar = btrim(notlar)))
);

create table public.recete (
  id uuid primary key default gen_random_uuid(),
  kod text not null constraint recete_kod_key unique,
  renk_adi text not null,
  renk_ailesi text not null,
  baz_malzeme_id uuid not null references public.baz_malzeme (id) on delete restrict,
  numune_kalinligi_mm double precision,
  durum text not null default 'deneme',
  musteri text,
  -- Reçete günü (Dart: UTC gece yarısı → 'YYYY-AA-GG'). Üst sınır (bu yıl + 5)
  -- değişken olduğu için uygulamada (G-303).
  tarih date,
  notlar text,
  arsivlendi boolean not null default false,
  -- Ana fotoğraf; FK aşağıda (fotoğraf aynı reçeteye ait olmalı).
  ana_fotograf_id uuid,
  -- Cihaz L*a*b* (Faz 1). Uygulama bu sütunlara YAZAMAZ: authenticated'a
  -- sütun yetkisi verilmez (bölüm 6). foto_* değerleri fotograf tablosunda.
  cihaz_l double precision,
  cihaz_a double precision,
  cihaz_b double precision,
  parti_miktari_kg double precision,
  olusturma_zamani timestamptz not null,  -- ozel.zaman_damgasi doldurur
  guncelleme_zamani timestamptz not null,
  constraint recete_kod_gecerli check (kod ~ '^[A-Z0-9._-]{1,20}$'),
  constraint recete_renk_adi_gecerli check (char_length(renk_adi) between 1 and 80 and renk_adi = btrim(renk_adi)),
  constraint recete_renk_ailesi_gecerli check (renk_ailesi in (
    'beyaz', 'siyah', 'gri', 'kirmizi', 'turuncu', 'sari', 'yesil', 'mavi',
    'mor', 'pembe', 'kahverengi', 'bej', 'seffaf', 'diger')),
  constraint recete_numune_kalinligi_gecerli check (numune_kalinligi_mm is null or (numune_kalinligi_mm > 0 and numune_kalinligi_mm <= 50)),
  constraint recete_durum_gecerli check (durum in ('onayli', 'deneme', 'iptal')),
  constraint recete_musteri_gecerli check (musteri is null or (char_length(musteri) between 1 and 80 and musteri = btrim(musteri))),
  constraint recete_tarih_gecerli check (tarih is null or tarih >= date '2000-01-01'),
  constraint recete_notlar_gecerli check (notlar is null or (char_length(notlar) between 1 and 2000 and notlar = btrim(notlar))),
  constraint recete_cihaz_l_gecerli check (cihaz_l is null or cihaz_l between 0 and 100),
  constraint recete_cihaz_a_gecerli check (cihaz_a is null or cihaz_a between -128 and 127),
  constraint recete_cihaz_b_gecerli check (cihaz_b is null or cihaz_b between -128 and 127),
  constraint recete_parti_gecerli check (parti_miktari_kg is null or (
    parti_miktari_kg > 0 and parti_miktari_kg <= 10000
    and abs(parti_miktari_kg * 1000 - round(parti_miktari_kg * 1000)) < 0.000001))
);

create index recete_baz_malzeme_id_idx on public.recete (baz_malzeme_id);

create table public.recete_kalem (
  id uuid primary key default gen_random_uuid(),
  recete_id uuid not null references public.recete (id) on delete restrict,
  pigment_id uuid not null references public.pigment (id) on delete restrict,
  oran_phr double precision not null,
  sira integer not null,
  giris_miktari double precision,
  giris_birimi text,
  olusturma_zamani timestamptz not null,  -- ozel.zaman_damgasi doldurur
  guncelleme_zamani timestamptz not null,
  constraint recete_kalem_pigment_key unique (recete_id, pigment_id),
  constraint recete_kalem_oran_gecerli check (oran_phr > 0 and oran_phr <= 1000),
  constraint recete_kalem_sira_gecerli check (sira >= 0),
  -- G-703: üst sınır 1e11 (CSV `miktar` biçimsel sınırıyla aynı; asıl sınır
  -- partiye göre uygulamada). Infinity / NaN burada reddedilir.
  constraint recete_kalem_giris_miktari_gecerli check (giris_miktari is null or (giris_miktari > 0 and giris_miktari <= 100000000000)),
  constraint recete_kalem_giris_birimi_gecerli check (giris_birimi is null or giris_birimi in ('g', 'kg', 'mg')),
  constraint recete_kalem_giris_birlikte check ((giris_miktari is null) = (giris_birimi is null))
);

create index recete_kalem_pigment_id_idx on public.recete_kalem (pigment_id);

-- Fotoğraf ve Foto L*a*b* (B2, B12, B13). Baytlar Storage'da:
-- kova `fotograflar`, yol `<recete_id>/<id>.jpg` (dosya_yolu).
-- Yerel `fotograf_dosya` tablosunun karşılığı: genislik, yukseklik,
-- boyut_bayt, mime sütunları + Storage nesnesi.
create table public.fotograf (
  id uuid primary key default gen_random_uuid(),
  recete_id uuid not null references public.recete (id) on delete restrict,
  cekim_tarihi timestamptz not null,
  bolge_x double precision not null,
  bolge_y double precision not null,
  bolge_gen double precision not null,
  bolge_yuk double precision not null,
  duzeltme_bilgisi jsonb not null,
  ham_r double precision not null,
  ham_g double precision not null,
  ham_b double precision not null,
  foto_l double precision not null,
  foto_a double precision not null,
  foto_b double precision not null,
  arsivlendi boolean not null default false,
  genislik integer not null,
  yukseklik integer not null,
  boyut_bayt integer not null,
  mime text not null default 'image/jpeg',
  dosya_yolu text generated always as (recete_id::text || '/' || id::text || '.jpg') stored,
  olusturma_zamani timestamptz not null,  -- ozel.zaman_damgasi doldurur
  guncelleme_zamani timestamptz not null,
  -- recete.ana_fotograf_id FK'si için: ana fotoğraf aynı reçeteye ait olmalı.
  constraint fotograf_id_recete_key unique (id, recete_id),
  constraint fotograf_bolge_gecerli check (
    bolge_x between 0 and 1 and bolge_y between 0 and 1
    and bolge_gen > 0 and bolge_gen <= 1 and bolge_yuk > 0 and bolge_yuk <= 1
    and bolge_x + bolge_gen <= 1.000001 and bolge_y + bolge_yuk <= 1.000001),
  constraint fotograf_duzeltme_gecerli check (
    jsonb_typeof(duzeltme_bilgisi) = 'object'
    and duzeltme_bilgisi ->> 'v' = '1'
    and duzeltme_bilgisi ->> 'yontem' in ('yok', 'beyaz_zemin', 'gri_zemin', 'referans')
    and pg_column_size(duzeltme_bilgisi) <= 4096),
  constraint fotograf_ham_gecerli check (ham_r between 0 and 1 and ham_g between 0 and 1 and ham_b between 0 and 1),
  constraint fotograf_lab_gecerli check (foto_l between 0 and 100 and foto_a between -128 and 127 and foto_b between -128 and 127),
  constraint fotograf_boyut_gecerli check (genislik between 1 and 10000 and yukseklik between 1 and 10000),
  constraint fotograf_bayt_gecerli check (boyut_bayt between 1 and 5242880),
  constraint fotograf_mime_gecerli check (mime = 'image/jpeg')
);

create index fotograf_recete_id_idx on public.fotograf (recete_id);

alter table public.recete
  add constraint recete_ana_fotograf_fk
  foreign key (ana_fotograf_id, id) references public.fotograf (id, recete_id)
  on delete restrict;

-- ---------------------------------------------------------------------------
-- 4. Kural tetikleyicileri (B5 arşiv kuralları veritabanında da)
-- ---------------------------------------------------------------------------

create trigger baz_malzeme_zaman before insert or update on public.baz_malzeme
  for each row execute function ozel.zaman_damgasi();
create trigger pigment_zaman before insert or update on public.pigment
  for each row execute function ozel.zaman_damgasi();
create trigger recete_zaman before insert or update on public.recete
  for each row execute function ozel.zaman_damgasi();
create trigger recete_kalem_zaman before insert or update on public.recete_kalem
  for each row execute function ozel.zaman_damgasi();
create trigger fotograf_zaman before insert or update on public.fotograf
  for each row execute function ozel.zaman_damgasi();

-- Arşivli pigment yeni kalem olarak eklenemez; reçetede zaten olan kalır.
-- Not: INSERT ... ON CONFLICT DO UPDATE'te BEFORE INSERT önce çalışır; aynı
-- (recete, pigment) kalemi varsa bu bir güncellemedir, engellenmez.
create function ozel.kalem_pigment_denetle()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  v_kod text;
begin
  if tg_op = 'UPDATE' and new.pigment_id = old.pigment_id then
    return new;
  end if;
  if tg_op = 'INSERT' and exists (
    select 1 from public.recete_kalem k
    where k.recete_id = new.recete_id and k.pigment_id = new.pigment_id
  ) then
    return new;
  end if;
  select p.kod into v_kod from public.pigment p
  where p.id = new.pigment_id and p.arsivlendi;
  if found then
    raise exception using
      errcode = 'RR422',
      message = format('Arşivlenmiş pigment reçeteye eklenemez: %s', v_kod),
      detail = 'arsivli_pigment',
      hint = v_kod;
  end if;
  return new;
end;
$$;

create trigger recete_kalem_pigment before insert or update of pigment_id on public.recete_kalem
  for each row execute function ozel.kalem_pigment_denetle();

-- Arşivli baz yalnız reçetede zaten seçiliyse kalabilir.
create function ozel.recete_baz_denetle()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  v_kod text;
begin
  if tg_op = 'UPDATE' and new.baz_malzeme_id = old.baz_malzeme_id then
    return new;
  end if;
  select b.kod into v_kod from public.baz_malzeme b
  where b.id = new.baz_malzeme_id and b.arsivlendi;
  if found then
    raise exception using
      errcode = 'RR422',
      message = format('Arşivlenmiş baz malzeme seçilemez: %s', v_kod),
      detail = 'arsivli_baz',
      hint = v_kod;
  end if;
  return new;
end;
$$;

create trigger recete_baz before insert or update of baz_malzeme_id on public.recete
  for each row execute function ozel.recete_baz_denetle();

-- Arşivli fotoğraf ana yapılamaz.
create function ozel.recete_ana_denetle()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.ana_fotograf_id is null then
    return new;
  end if;
  if tg_op = 'UPDATE' and new.ana_fotograf_id is not distinct from old.ana_fotograf_id then
    return new;
  end if;
  if exists (
    select 1 from public.fotograf f
    where f.id = new.ana_fotograf_id and f.arsivlendi
  ) then
    raise exception using
      errcode = 'RR422',
      message = 'Arşivlenmiş fotoğraf ana fotoğraf yapılamaz.',
      detail = 'arsivli_fotograf';
  end if;
  return new;
end;
$$;

create trigger recete_ana before insert or update of ana_fotograf_id on public.recete
  for each row execute function ozel.recete_ana_denetle();

-- Ana fotoğraf arşivlenemez.
create function ozel.fotograf_arsiv_denetle()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.arsivlendi and not old.arsivlendi and exists (
    select 1 from public.recete r where r.ana_fotograf_id = new.id
  ) then
    raise exception using
      errcode = 'RR422',
      message = 'Ana fotoğraf arşivlenemez.',
      detail = 'ana_arsivlenemez';
  end if;
  return new;
end;
$$;

create trigger fotograf_arsiv before update of arsivlendi on public.fotograf
  for each row execute function ozel.fotograf_arsiv_denetle();

-- Fotoğraf satırı yalnız dosyası Storage'a yüklendikten sonra eklenir.
create function ozel.fotograf_dosya_denetle()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if not exists (
    select 1 from storage.objects o
    where o.bucket_id = 'fotograflar' and o.name = new.dosya_yolu
  ) then
    raise exception using
      errcode = 'RR422',
      message = 'Fotoğraf dosyası yüklenmemiş.',
      detail = 'dosya_yok';
  end if;
  return new;
end;
$$;

-- AFTER: dosya_yolu üretilmiş sütun, BEFORE'da henüz hesaplanmamış olur.
create trigger fotograf_dosya after insert on public.fotograf
  for each row execute function ozel.fotograf_dosya_denetle();

-- Parti / miktar tutarlılığı (TASARIM 14.1, K6): partili reçetenin her
-- kaleminde giriş miktarı dolu, partisizde hiçbirinde. Çok tablolu olduğu
-- için işlem sonunda (DEFERRABLE) denetlenir.
create function ozel.parti_tutarliligi_denetle()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  v_recete uuid;
begin
  if tg_table_name = 'recete' then
    v_recete := new.id;
  elsif tg_op = 'DELETE' then
    return null;  -- kalem silmek tutarlılığı bozamaz
  else
    v_recete := new.recete_id;
  end if;
  if exists (
    select 1
    from public.recete r
    join public.recete_kalem k on k.recete_id = r.id
    where r.id = v_recete
      and (r.parti_miktari_kg is null) <> (k.giris_miktari is null)
  ) then
    raise exception using
      errcode = 'RR422',
      message = 'Parti miktarı ile pigment miktarları uyumsuz.',
      detail = 'miktar_tutarsiz';
  end if;
  return null;
end;
$$;

create constraint trigger recete_parti_tutarliligi
  after insert or update of parti_miktari_kg on public.recete
  deferrable initially deferred
  for each row execute function ozel.parti_tutarliligi_denetle();

create constraint trigger recete_kalem_parti_tutarliligi
  after insert or update on public.recete_kalem
  deferrable initially deferred
  for each row execute function ozel.parti_tutarliligi_denetle();

-- ---------------------------------------------------------------------------
-- 5. Satır düzeyi güvenlik (RLS)
-- ---------------------------------------------------------------------------
-- Okuma: profili olan her oturum (yönetici + izleyici).
-- Yazma: yalnız yönetici. Silme: yalnız reçete kalemi (düzenlemede kalem
-- çıkarmak, B5); diğer tablolarda silme yok (yetki de verilmez).

alter table public.profil enable row level security;
alter table public.baz_malzeme enable row level security;
alter table public.pigment enable row level security;
alter table public.recete enable row level security;
alter table public.recete_kalem enable row level security;
alter table public.fotograf enable row level security;

create policy profil_kendi_satiri on public.profil
  for select to authenticated
  using (kullanici_id = (select auth.uid()));

create policy baz_malzeme_okuma on public.baz_malzeme for select to authenticated
  using ((select ozel.uye_mi()));
create policy baz_malzeme_ekleme on public.baz_malzeme for insert to authenticated
  with check ((select ozel.yonetici_mi()));
create policy baz_malzeme_guncelleme on public.baz_malzeme for update to authenticated
  using ((select ozel.yonetici_mi())) with check ((select ozel.yonetici_mi()));

create policy pigment_okuma on public.pigment for select to authenticated
  using ((select ozel.uye_mi()));
create policy pigment_ekleme on public.pigment for insert to authenticated
  with check ((select ozel.yonetici_mi()));
create policy pigment_guncelleme on public.pigment for update to authenticated
  using ((select ozel.yonetici_mi())) with check ((select ozel.yonetici_mi()));

create policy recete_okuma on public.recete for select to authenticated
  using ((select ozel.uye_mi()));
create policy recete_ekleme on public.recete for insert to authenticated
  with check ((select ozel.yonetici_mi()));
create policy recete_guncelleme on public.recete for update to authenticated
  using ((select ozel.yonetici_mi())) with check ((select ozel.yonetici_mi()));

create policy recete_kalem_okuma on public.recete_kalem for select to authenticated
  using ((select ozel.uye_mi()));
create policy recete_kalem_ekleme on public.recete_kalem for insert to authenticated
  with check ((select ozel.yonetici_mi()));
create policy recete_kalem_guncelleme on public.recete_kalem for update to authenticated
  using ((select ozel.yonetici_mi())) with check ((select ozel.yonetici_mi()));
create policy recete_kalem_silme on public.recete_kalem for delete to authenticated
  using ((select ozel.yonetici_mi()));

create policy fotograf_okuma on public.fotograf for select to authenticated
  using ((select ozel.uye_mi()));
create policy fotograf_ekleme on public.fotograf for insert to authenticated
  with check ((select ozel.yonetici_mi()));
create policy fotograf_guncelleme on public.fotograf for update to authenticated
  using ((select ozel.yonetici_mi())) with check ((select ozel.yonetici_mi()));

-- ---------------------------------------------------------------------------
-- 6. Tablo ve sütun yetkileri (RLS'nin altındaki ikinci kat)
-- ---------------------------------------------------------------------------
-- anon hiçbir şeye erişemez. authenticated: okuma + yalnız izinli sütunlara
-- yazma. cihaz_* ve dosya_yolu hiçbir istemci tarafından yazılamaz; fotoğraf
-- değerleri eklendikten sonra değişmez (yalnız arşiv bayrağı).

revoke all on table public.profil, public.baz_malzeme, public.pigment,
  public.recete, public.recete_kalem, public.fotograf from anon, authenticated;

grant select on table public.profil, public.baz_malzeme, public.pigment,
  public.recete, public.recete_kalem, public.fotograf to authenticated;

grant insert (id, kod, ad, tip, notlar, arsivlendi, olusturma_zamani, guncelleme_zamani)
  on public.baz_malzeme to authenticated;
grant update (kod, ad, tip, notlar, arsivlendi, guncelleme_zamani)
  on public.baz_malzeme to authenticated;

grant insert (id, kod, ad, renk_ailesi, tip, tedarikci, kg_fiyati, stokta,
  isi_dayanimi_c, notlar, arsivlendi, olusturma_zamani, guncelleme_zamani)
  on public.pigment to authenticated;
grant update (kod, ad, renk_ailesi, tip, tedarikci, kg_fiyati, stokta,
  isi_dayanimi_c, notlar, arsivlendi, guncelleme_zamani)
  on public.pigment to authenticated;

grant insert (id, kod, renk_adi, renk_ailesi, baz_malzeme_id, numune_kalinligi_mm,
  durum, musteri, tarih, notlar, arsivlendi, ana_fotograf_id, parti_miktari_kg,
  olusturma_zamani, guncelleme_zamani)
  on public.recete to authenticated;
grant update (kod, renk_adi, renk_ailesi, baz_malzeme_id, numune_kalinligi_mm,
  durum, musteri, tarih, notlar, arsivlendi, ana_fotograf_id, parti_miktari_kg,
  guncelleme_zamani)
  on public.recete to authenticated;

grant insert (id, recete_id, pigment_id, oran_phr, sira, giris_miktari,
  giris_birimi, olusturma_zamani, guncelleme_zamani)
  on public.recete_kalem to authenticated;
grant update (oran_phr, sira, giris_miktari, giris_birimi, guncelleme_zamani)
  on public.recete_kalem to authenticated;
grant delete on public.recete_kalem to authenticated;

grant insert (id, recete_id, cekim_tarihi, bolge_x, bolge_y, bolge_gen, bolge_yuk,
  duzeltme_bilgisi, ham_r, ham_g, ham_b, foto_l, foto_a, foto_b, arsivlendi,
  genislik, yukseklik, boyut_bayt, mime, olusturma_zamani, guncelleme_zamani)
  on public.fotograf to authenticated;
grant update (arsivlendi, guncelleme_zamani)
  on public.fotograf to authenticated;

-- ---------------------------------------------------------------------------
-- 7. Storage: özel kova `fotograflar`
-- ---------------------------------------------------------------------------
-- Herkese açık değil; 5 MB; yalnız JPEG. Okuma üyeler, yükleme yönetici.
-- Güncelleme ve silme politikası YOK (fotoğraf değişmez/silinmez, B5).
-- Yol `<recete_id>/<fotograf_id>.jpg`, reçete var olmalı.

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('fotograflar', 'fotograflar', false, 5242880, array['image/jpeg'])
on conflict (id) do nothing;

create policy fotograflar_okuma on storage.objects for select to authenticated
  using (bucket_id = 'fotograflar' and (select ozel.uye_mi()));

create policy fotograflar_yukleme on storage.objects for insert to authenticated
  with check (
    bucket_id = 'fotograflar'
    and (select ozel.yonetici_mi())
    and name ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\.jpg$'
    and exists (
      select 1 from public.recete r where r.id::text = split_part(name, '/', 1)
    )
  );

-- ---------------------------------------------------------------------------
-- 8. Çok tablolu işlemler (RPC, security invoker → RLS geçerli)
-- ---------------------------------------------------------------------------
-- Her RPC tek işlemdir (Postgres işlevi bölünmez). İzleyici çağırırsa 42501.

create function ozel.yonetici_olmali()
returns void
language plpgsql
stable
set search_path = ''
as $$
begin
  if not ozel.yonetici_mi() then
    raise exception using errcode = '42501', message = 'Bu işlem için yetkiniz yok.';
  end if;
end;
$$;

-- Kalemleri verilen listeyle eşitler (Drift `_kalemleriYaz` ile aynı):
-- listede olmayan silinir, aynı pigmentin kalemi kimliğini korur (yalnız
-- değiştiyse güncellenir), yeni pigment eklenir. Sıra = listedeki konum.
-- p_kalemler: [{"pigment_id", "oran_phr", "giris_miktari", "giris_birimi"}]
create function ozel.kalemleri_esitle(p_recete_id uuid, p_kalemler jsonb)
returns void
language plpgsql
set search_path = ''
as $$
declare
  v_tekrar text;
begin
  if p_kalemler is null or jsonb_typeof(p_kalemler) <> 'array' then
    raise exception using errcode = '22023', message = 'Kalem listesi geçersiz.';
  end if;

  select p.kod into v_tekrar
  from jsonb_array_elements(p_kalemler) e
  left join public.pigment p on p.id = (e ->> 'pigment_id')::uuid
  group by e ->> 'pigment_id', p.kod
  having count(*) > 1
  limit 1;
  if found then
    raise exception using
      errcode = 'RR422',
      message = format('Aynı pigment reçetede iki kez olamaz: %s', coalesce(v_tekrar, '')),
      detail = 'kalem_tekrari',
      hint = coalesce(v_tekrar, '');
  end if;

  delete from public.recete_kalem k
  where k.recete_id = p_recete_id
    and not exists (
      select 1 from jsonb_array_elements(p_kalemler) e
      where (e ->> 'pigment_id')::uuid = k.pigment_id
    );

  insert into public.recete_kalem as k
    (recete_id, pigment_id, oran_phr, sira, giris_miktari, giris_birimi)
  select p_recete_id,
         (e.deger ->> 'pigment_id')::uuid,
         (e.deger ->> 'oran_phr')::double precision,
         (e.sira - 1)::integer,
         (e.deger ->> 'giris_miktari')::double precision,
         e.deger ->> 'giris_birimi'
  from jsonb_array_elements(p_kalemler) with ordinality as e(deger, sira)
  on conflict (recete_id, pigment_id) do update
    set oran_phr = excluded.oran_phr,
        sira = excluded.sira,
        giris_miktari = excluded.giris_miktari,
        giris_birimi = excluded.giris_birimi
    where (k.oran_phr, k.sira, k.giris_miktari, k.giris_birimi)
      is distinct from
      (excluded.oran_phr, excluded.sira, excluded.giris_miktari, excluded.giris_birimi);
end;
$$;

-- Yeni reçete + kalemleri. p_recete: recete sütun adlarıyla JSON (id
-- isteğe bağlı; cihaz_*, ana_fotograf_id, zamanlar yok sayılır).
create function public.recete_ekle(p_recete jsonb, p_kalemler jsonb)
returns uuid
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_id uuid;
begin
  perform ozel.yonetici_olmali();
  insert into public.recete (id, kod, renk_adi, renk_ailesi, baz_malzeme_id,
    numune_kalinligi_mm, durum, musteri, tarih, notlar, parti_miktari_kg)
  select coalesce(r.id, gen_random_uuid()), r.kod, r.renk_adi, r.renk_ailesi,
    r.baz_malzeme_id, r.numune_kalinligi_mm, coalesce(r.durum, 'deneme'),
    r.musteri, r.tarih, r.notlar, r.parti_miktari_kg
  from jsonb_populate_record(null::public.recete, p_recete) r
  returning id into v_id;
  perform ozel.kalemleri_esitle(v_id, p_kalemler);
  return v_id;
end;
$$;

-- Reçete + kalemleri günceller. p_beklenen: formun açıldığı andaki
-- guncelleme_zamani (B-211); farklıysa RR409.
create function public.recete_guncelle(
  p_id uuid, p_beklenen timestamptz, p_recete jsonb, p_kalemler jsonb)
returns void
language plpgsql
security invoker
set search_path = ''
as $$
begin
  perform ozel.yonetici_olmali();
  update public.recete t
  set kod = r.kod,
      renk_adi = r.renk_adi,
      renk_ailesi = r.renk_ailesi,
      baz_malzeme_id = r.baz_malzeme_id,
      numune_kalinligi_mm = r.numune_kalinligi_mm,
      durum = coalesce(r.durum, 'deneme'),
      musteri = r.musteri,
      tarih = r.tarih,
      notlar = r.notlar,
      parti_miktari_kg = r.parti_miktari_kg,
      guncelleme_zamani = p_beklenen
  from jsonb_populate_record(null::public.recete, p_recete) r
  where t.id = p_id;
  if not found then
    raise exception using errcode = 'RR404', message = 'Kayıt bulunamadı.';
  end if;
  perform ozel.kalemleri_esitle(p_id, p_kalemler);
end;
$$;

-- Fotoğraf satırı (dosya önce Storage'a yüklenmiş olmalı) ve gerekirse ana
-- fotoğraf. Reçetenin ana fotoğrafı yoksa ya da p_ana_yap ise ana yapılır.
create function public.fotograf_ekle(p_fotograf jsonb, p_ana_yap boolean default false)
returns uuid
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_id uuid;
  v_recete uuid;
begin
  perform ozel.yonetici_olmali();
  insert into public.fotograf (id, recete_id, cekim_tarihi, bolge_x, bolge_y,
    bolge_gen, bolge_yuk, duzeltme_bilgisi, ham_r, ham_g, ham_b,
    foto_l, foto_a, foto_b, genislik, yukseklik, boyut_bayt, mime)
  select coalesce(f.id, gen_random_uuid()), f.recete_id, f.cekim_tarihi,
    f.bolge_x, f.bolge_y, f.bolge_gen, f.bolge_yuk, f.duzeltme_bilgisi,
    f.ham_r, f.ham_g, f.ham_b, f.foto_l, f.foto_a, f.foto_b,
    f.genislik, f.yukseklik, f.boyut_bayt, coalesce(f.mime, 'image/jpeg')
  from jsonb_populate_record(null::public.fotograf, p_fotograf) f
  returning id, recete_id into v_id, v_recete;

  update public.recete r
  set ana_fotograf_id = v_id
  where r.id = v_recete and (r.ana_fotograf_id is null or p_ana_yap);
  return v_id;
end;
$$;

-- Toplu ekleme: CSV/ZIP içe aktarma (K5) ve yerelden buluta taşıma (K8).
-- Tek işlem; ya hepsi ya hiçbiri. Kimlikler istemcide üretilir; aynı
-- kimlik zaten varsa satır atlanır (taşıma yarıda kesilirse yeniden
-- çalıştırılabilir). Aynı KOD başka kimlikle varsa 23505 (istemci aynı kodu
-- önceden "Atlandı" sayar; arada biri eklediyse kullanıcı yeniden dener).
-- Zaman damgaları verilirse korunur. Arşiv bayrakları ve ana fotoğraflar
-- en son uygulanır (B5: arşivli pigmentin kalemi önce eklenir).
-- Var olan kimlikler INSERT'ten ÖNCE elenir: BEFORE tetikleyicileri ON
-- CONFLICT'ten önce çalıştığı için, yoksa yeniden çalıştırmada önceki
-- çalıştırmanın arşivlediği baz/pigment RR422 verirdi. Not: arşiv listesi
-- parçalı çağrılarda yalnız SON parçada gönderilmeli (sonraki parçadaki
-- reçete arşivlenmiş baza bağlanamaz).
-- p: {"bazlar": [...], "pigmentler": [...], "receteler": [...],
--     "kalemler": [...], "fotograflar": [...],
--     "ana_fotograflar": [{"recete_id", "fotograf_id"}],
--     "arsiv": {"baz": [id], "pigment": [id], "recete": [id], "fotograf": [id]}}
create function public.toplu_ekle(p jsonb)
returns jsonb
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_baz integer;
  v_pigment integer;
  v_recete integer;
  v_kalem integer;
  v_fotograf integer;
begin
  perform ozel.yonetici_olmali();

  insert into public.baz_malzeme (id, kod, ad, tip, notlar, olusturma_zamani, guncelleme_zamani)
  select b.id, b.kod, b.ad, b.tip, b.notlar, b.olusturma_zamani, b.guncelleme_zamani
  from jsonb_populate_recordset(null::public.baz_malzeme, coalesce(p -> 'bazlar', '[]')) b
  where not exists (select 1 from public.baz_malzeme t where t.id = b.id)
  on conflict (id) do nothing;
  get diagnostics v_baz = row_count;

  insert into public.pigment (id, kod, ad, renk_ailesi, tip, tedarikci, kg_fiyati,
    stokta, isi_dayanimi_c, notlar, olusturma_zamani, guncelleme_zamani)
  select x.id, x.kod, x.ad, x.renk_ailesi, x.tip, x.tedarikci, x.kg_fiyati,
    coalesce(x.stokta, true), x.isi_dayanimi_c, x.notlar, x.olusturma_zamani, x.guncelleme_zamani
  from jsonb_populate_recordset(null::public.pigment, coalesce(p -> 'pigmentler', '[]')) x
  where not exists (select 1 from public.pigment t where t.id = x.id)
  on conflict (id) do nothing;
  get diagnostics v_pigment = row_count;

  insert into public.recete (id, kod, renk_adi, renk_ailesi, baz_malzeme_id,
    numune_kalinligi_mm, durum, musteri, tarih, notlar, parti_miktari_kg,
    olusturma_zamani, guncelleme_zamani)
  select r.id, r.kod, r.renk_adi, r.renk_ailesi, r.baz_malzeme_id,
    r.numune_kalinligi_mm, coalesce(r.durum, 'deneme'), r.musteri, r.tarih,
    r.notlar, r.parti_miktari_kg, r.olusturma_zamani, r.guncelleme_zamani
  from jsonb_populate_recordset(null::public.recete, coalesce(p -> 'receteler', '[]')) r
  where not exists (select 1 from public.recete t where t.id = r.id)
  on conflict (id) do nothing;
  get diagnostics v_recete = row_count;

  insert into public.recete_kalem (id, recete_id, pigment_id, oran_phr, sira,
    giris_miktari, giris_birimi, olusturma_zamani, guncelleme_zamani)
  select k.id, k.recete_id, k.pigment_id, k.oran_phr, k.sira,
    k.giris_miktari, k.giris_birimi, k.olusturma_zamani, k.guncelleme_zamani
  from jsonb_populate_recordset(null::public.recete_kalem, coalesce(p -> 'kalemler', '[]')) k
  where not exists (select 1 from public.recete_kalem t where t.id = k.id)
  on conflict (id) do nothing;
  get diagnostics v_kalem = row_count;

  insert into public.fotograf (id, recete_id, cekim_tarihi, bolge_x, bolge_y,
    bolge_gen, bolge_yuk, duzeltme_bilgisi, ham_r, ham_g, ham_b,
    foto_l, foto_a, foto_b, genislik, yukseklik, boyut_bayt, mime,
    olusturma_zamani, guncelleme_zamani)
  select f.id, f.recete_id, f.cekim_tarihi, f.bolge_x, f.bolge_y,
    f.bolge_gen, f.bolge_yuk, f.duzeltme_bilgisi, f.ham_r, f.ham_g, f.ham_b,
    f.foto_l, f.foto_a, f.foto_b, f.genislik, f.yukseklik, f.boyut_bayt,
    coalesce(f.mime, 'image/jpeg'), f.olusturma_zamani, f.guncelleme_zamani
  from jsonb_populate_recordset(null::public.fotograf, coalesce(p -> 'fotograflar', '[]')) f
  where not exists (select 1 from public.fotograf t where t.id = f.id)
  on conflict (id) do nothing;
  get diagnostics v_fotograf = row_count;

  update public.recete r
  set ana_fotograf_id = (a ->> 'fotograf_id')::uuid
  from jsonb_array_elements(coalesce(p -> 'ana_fotograflar', '[]')) a
  where r.id = (a ->> 'recete_id')::uuid
    and r.ana_fotograf_id is distinct from (a ->> 'fotograf_id')::uuid;

  update public.baz_malzeme t set arsivlendi = true
  where not t.arsivlendi and t.id in (
    select jsonb_array_elements_text(coalesce(p -> 'arsiv' -> 'baz', '[]'))::uuid);
  update public.pigment t set arsivlendi = true
  where not t.arsivlendi and t.id in (
    select jsonb_array_elements_text(coalesce(p -> 'arsiv' -> 'pigment', '[]'))::uuid);
  update public.recete t set arsivlendi = true
  where not t.arsivlendi and t.id in (
    select jsonb_array_elements_text(coalesce(p -> 'arsiv' -> 'recete', '[]'))::uuid);
  update public.fotograf t set arsivlendi = true
  where not t.arsivlendi and t.id in (
    select jsonb_array_elements_text(coalesce(p -> 'arsiv' -> 'fotograf', '[]'))::uuid);

  return jsonb_build_object(
    'baz', v_baz, 'pigment', v_pigment, 'recete', v_recete,
    'kalem', v_kalem, 'fotograf', v_fotograf);
end;
$$;

revoke all on function ozel.yonetici_olmali() from public;
revoke all on function ozel.kalemleri_esitle(uuid, jsonb) from public;
grant execute on function ozel.yonetici_olmali() to authenticated;
grant execute on function ozel.kalemleri_esitle(uuid, jsonb) to authenticated;

revoke all on function public.recete_ekle(jsonb, jsonb) from public, anon;
revoke all on function public.recete_guncelle(uuid, timestamptz, jsonb, jsonb) from public, anon;
revoke all on function public.fotograf_ekle(jsonb, boolean) from public, anon;
revoke all on function public.toplu_ekle(jsonb) from public, anon;
grant execute on function public.recete_ekle(jsonb, jsonb) to authenticated;
grant execute on function public.recete_guncelle(uuid, timestamptz, jsonb, jsonb) to authenticated;
grant execute on function public.fotograf_ekle(jsonb, boolean) to authenticated;
grant execute on function public.toplu_ekle(jsonb) to authenticated;

-- ---------------------------------------------------------------------------
-- 9. Tohum: varsayılan baz malzemeler (B9)
-- ---------------------------------------------------------------------------

insert into public.baz_malzeme (kod, ad, tip) values
  ('TPR', 'TPR', 'tpr'),
  ('PVC-MIK', 'PVC Mikrolayt', 'pvc_mikrolayt'),
  ('PVC-AIR', 'PVC Airblow', 'pvc_airblow'),
  ('TPU', 'TPU', 'tpu'),
  ('DIGER', 'Diğer', 'diger')
on conflict (kod) do nothing;
