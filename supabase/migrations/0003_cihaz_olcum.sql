-- Renk Reçetesi – cihaz (spektrofotometre) ölçümü (K9, docs/BULUT.md 12).
--
-- 1. `cihaz_olcum`: bir reçetenin bir ya da daha çok ölçümü; biri geçerli.
-- 2. `ayar`: bütün cihazlarda ortak ayarlar (varsayılan ölçüm koşulları).
-- 3. TR Light baz malzemesi.
--
-- recete.cihaz_l/a/b sütunları BOŞ kalır ve kullanılmaz: tek kaynak
-- cihaz_olcum'dur. Silinmezler, çünkü eski yedeklerin veri dökümü bu
-- sütunları içerir ve silinirse geri yüklenemez (KARARLAR 2026-12-23).

-- ---------------------------------------------------------------------------
-- 1. Baz malzeme: TR Light
-- ---------------------------------------------------------------------------

alter table public.baz_malzeme drop constraint baz_malzeme_tip_gecerli;
alter table public.baz_malzeme add constraint baz_malzeme_tip_gecerli
  check (tip in ('tpr', 'tr_light', 'pvc_mikrolayt', 'pvc_airblow', 'tpu', 'diger'));

insert into public.baz_malzeme (kod, ad, tip) values ('TR-LIGHT', 'TR Light', 'tr_light')
on conflict (kod) do nothing;

-- ---------------------------------------------------------------------------
-- 2. Cihaz ölçümü
-- ---------------------------------------------------------------------------

create table public.cihaz_olcum (
  id uuid primary key default gen_random_uuid(),
  recete_id uuid not null references public.recete (id) on delete restrict,
  -- Kullanılan değer: reflektans varsa ondan hesaplanan, yoksa cihazın verdiği.
  l double precision not null,
  a double precision not null,
  b double precision not null,
  -- Reflektansla birlikte cihazın ekranındaki L*a*b* de girildiyse (denetim).
  cihazin_l double precision,
  cihazin_a double precision,
  cihazin_b double precision,
  -- Dalga boyu verisi: 0-1 arası oran, eşit adımlı.
  reflektans_baslangic_nm integer,
  reflektans_adim_nm integer,
  reflektans double precision[],
  isik text not null default 'D65',
  gozlemci integer not null default 10,
  mod text not null default 'sci',
  tekrar_sayisi integer not null default 3,
  aciklik_mm double precision,
  cihaz_adi text,
  kalinlik_mm double precision,
  yogunluk double precision,  -- g/cm³
  zemin text,
  olcum_tarihi date,
  gecerli boolean not null default false,
  arsivlendi boolean not null default false,
  olusturma_zamani timestamptz not null,  -- ozel.zaman_damgasi doldurur
  guncelleme_zamani timestamptz not null,
  constraint cihaz_olcum_lab_gecerli check (l between 0 and 100 and a between -128 and 127 and b between -128 and 127),
  constraint cihaz_olcum_cihazin_birlikte check (
    (cihazin_l is null) = (cihazin_a is null) and (cihazin_l is null) = (cihazin_b is null)),
  constraint cihaz_olcum_cihazin_gecerli check (
    (cihazin_l is null or cihazin_l between 0 and 100)
    and (cihazin_a is null or cihazin_a between -128 and 127)
    and (cihazin_b is null or cihazin_b between -128 and 127)),
  constraint cihaz_olcum_reflektans_birlikte check (
    (reflektans is null) = (reflektans_baslangic_nm is null)
    and (reflektans is null) = (reflektans_adim_nm is null)),
  constraint cihaz_olcum_reflektans_gecerli check (reflektans is null or (
    array_ndims(reflektans) = 1
    and cardinality(reflektans) between 16 and 401
    and array_position(reflektans, null) is null
    and 0 <= all (reflektans) and 2 >= all (reflektans)
    -- Görünür bölgenin tamamı: 400-700 nm.
    and reflektans_adim_nm between 1 and 20
    and reflektans_baslangic_nm between 300 and 400
    and reflektans_baslangic_nm + reflektans_adim_nm * (cardinality(reflektans) - 1) between 700 and 1100)),
  constraint cihaz_olcum_isik_gecerli check (isik in ('D65', 'D50', 'A', 'C', 'TL84')),
  constraint cihaz_olcum_gozlemci_gecerli check (gozlemci in (2, 10)),
  constraint cihaz_olcum_mod_gecerli check (mod in ('sci', 'sce')),
  constraint cihaz_olcum_tekrar_gecerli check (tekrar_sayisi between 1 and 100),
  constraint cihaz_olcum_aciklik_gecerli check (aciklik_mm is null or (aciklik_mm > 0 and aciklik_mm <= 100)),
  constraint cihaz_olcum_cihaz_adi_gecerli check (cihaz_adi is null or (char_length(cihaz_adi) between 1 and 80 and cihaz_adi = btrim(cihaz_adi) and cihaz_adi !~ '[[:cntrl:]\u202a-\u202e\u2066-\u2069]')),
  constraint cihaz_olcum_kalinlik_gecerli check (kalinlik_mm is null or (kalinlik_mm > 0 and kalinlik_mm <= 50)),
  constraint cihaz_olcum_yogunluk_gecerli check (yogunluk is null or (yogunluk >= 0.05 and yogunluk <= 5)),
  constraint cihaz_olcum_zemin_gecerli check (zemin is null or zemin in ('beyaz', 'gri', 'siyah', 'diger')),
  constraint cihaz_olcum_tarih_gecerli check (olcum_tarihi is null or olcum_tarihi between date '2000-01-01' and date '2100-01-01'),
  constraint cihaz_olcum_arsivli_gecerli_olamaz check (not (gecerli and arsivlendi))
);

comment on table public.cihaz_olcum is
  'Spektrofotometre ölçümleri. Fotoğraftan çıkan renk (fotograf.foto_*) buraya asla yazılmaz.';

create index cihaz_olcum_recete_id_idx on public.cihaz_olcum (recete_id);
-- Reçete başına en çok bir geçerli ölçüm.
create unique index cihaz_olcum_tek_gecerli on public.cihaz_olcum (recete_id) where gecerli;

create trigger cihaz_olcum_zaman before insert or update on public.cihaz_olcum
  for each row execute function ozel.zaman_damgasi();

-- ---------------------------------------------------------------------------
-- 3. Ortak ayarlar
-- ---------------------------------------------------------------------------

create table public.ayar (
  anahtar text primary key
    constraint ayar_anahtar_gecerli check (anahtar in ('olcum_kosullari')),
  deger jsonb not null
    constraint ayar_deger_gecerli check (jsonb_typeof(deger) = 'object' and pg_column_size(deger) <= 4096)
);

-- ---------------------------------------------------------------------------
-- 4. Yetki ve satır düzeyi güvenlik (0001 bölüm 5-6 ile aynı kural)
-- ---------------------------------------------------------------------------

alter table public.cihaz_olcum enable row level security;
alter table public.ayar enable row level security;
revoke all on table public.cihaz_olcum, public.ayar from anon, authenticated;
grant select on table public.cihaz_olcum, public.ayar to authenticated;
-- reçetesi ve oluşturma zamanı sonradan değişmez.
grant insert on table public.cihaz_olcum to authenticated;
grant update (l, a, b, cihazin_l, cihazin_a, cihazin_b, reflektans_baslangic_nm,
  reflektans_adim_nm, reflektans, isik, gozlemci, mod, tekrar_sayisi, aciklik_mm,
  cihaz_adi, kalinlik_mm, yogunluk, zemin, olcum_tarihi, gecerli, arsivlendi,
  guncelleme_zamani) on table public.cihaz_olcum to authenticated;
grant insert (anahtar, deger), update (anahtar, deger) on table public.ayar to authenticated;

create policy cihaz_olcum_okuma on public.cihaz_olcum for select to authenticated
  using ((select ozel.uye_mi()));
create policy cihaz_olcum_ekleme on public.cihaz_olcum for insert to authenticated
  with check ((select ozel.yonetici_mi()));
create policy cihaz_olcum_guncelleme on public.cihaz_olcum for update to authenticated
  using ((select ozel.yonetici_mi())) with check ((select ozel.yonetici_mi()));

create policy ayar_okuma on public.ayar for select to authenticated
  using ((select ozel.uye_mi()));
create policy ayar_ekleme on public.ayar for insert to authenticated
  with check ((select ozel.yonetici_mi()));
create policy ayar_guncelleme on public.ayar for update to authenticated
  using ((select ozel.yonetici_mi())) with check ((select ozel.yonetici_mi()));

-- ---------------------------------------------------------------------------
-- 5. Geçmiş
-- ---------------------------------------------------------------------------

alter table public.gecmis drop constraint gecmis_tablo_gecerli;
alter table public.gecmis add constraint gecmis_tablo_gecerli
  check (tablo in ('recete', 'recete_kalem', 'pigment', 'cihaz_olcum'));

create or replace function ozel.gecmise_yaz()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_eski jsonb;
  v_yeni jsonb;
  v_eski_fark jsonb;
  v_yeni_fark jsonb;
  v_satir jsonb;
begin
  if tg_op <> 'INSERT' then
    v_eski := ozel.gecmis_satiri(tg_table_name, to_jsonb(old));
    v_satir := to_jsonb(old);
  end if;
  if tg_op <> 'DELETE' then
    v_yeni := ozel.gecmis_satiri(tg_table_name, to_jsonb(new));
    v_satir := to_jsonb(new);
  end if;

  if tg_op = 'UPDATE' then
    select jsonb_object_agg(e.key, e.value), jsonb_object_agg(e.key, v_yeni -> e.key)
    into v_eski_fark, v_yeni_fark
    from jsonb_each(v_eski) e
    where e.value is distinct from v_yeni -> e.key;
    if v_eski_fark is null then
      return null;  -- yalnız zaman ya da sıra değişti
    end if;
    -- Kalemde satırın tamamı kalır: miktar birimsiz ve pigmentsiz okunamaz.
    if tg_table_name <> 'recete_kalem' then
      v_eski := v_eski_fark;
      v_yeni := v_yeni_fark;
    end if;
  end if;

  insert into public.gecmis
    (kullanici_id, kullanici_eposta, tablo, kayit_id, recete_id, islem, eski, yeni)
  values (
    auth.uid(),
    (select u.email from auth.users u where u.id = auth.uid()),
    tg_table_name,
    (v_satir ->> 'id')::uuid,
    case tg_table_name
      when 'recete' then (v_satir ->> 'id')::uuid
      when 'recete_kalem' then (v_satir ->> 'recete_id')::uuid
      when 'cihaz_olcum' then (v_satir ->> 'recete_id')::uuid
    end,
    case tg_op when 'INSERT' then 'ekleme' when 'UPDATE' then 'degisiklik' else 'silme' end,
    v_eski,
    v_yeni
  );
  return null;
end;
$$;

create trigger cihaz_olcum_gecmis after insert or update or delete on public.cihaz_olcum
  for each row execute function ozel.gecmise_yaz();

-- ---------------------------------------------------------------------------
-- 6. İşlemler
-- ---------------------------------------------------------------------------

-- Reçetenin geçerli ölçümünü değiştirir (önce eskisi bırakılır: tek geçerli).
create function ozel.olcum_gecerli_yap(p_recete_id uuid, p_id uuid)
returns void
language plpgsql
set search_path = ''
as $$
begin
  update public.cihaz_olcum set gecerli = false
  where recete_id = p_recete_id and gecerli and id is distinct from p_id;
  update public.cihaz_olcum set gecerli = true
  where recete_id = p_recete_id and id = p_id and not gecerli;
end;
$$;

-- Ölçümü ekler ya da (aynı kimlik varsa) günceller. Reçetenin ilk ölçümü
-- kendiliğinden geçerli olur. p_beklenen ya da p'deki guncelleme_zamani: B-211
-- (verilmezse denetlenmez).
create function ozel.olcum_yaz(p_recete_id uuid, p jsonb, p_gecerli boolean, p_beklenen timestamptz)
returns uuid
language plpgsql
set search_path = ''
as $$
declare
  o public.cihaz_olcum;
  v_id uuid;
begin
  o := jsonb_populate_record(null::public.cihaz_olcum, p);
  v_id := coalesce(o.id, gen_random_uuid());
  update public.cihaz_olcum t
  set l = o.l, a = o.a, b = o.b,
      cihazin_l = o.cihazin_l, cihazin_a = o.cihazin_a, cihazin_b = o.cihazin_b,
      reflektans_baslangic_nm = o.reflektans_baslangic_nm,
      reflektans_adim_nm = o.reflektans_adim_nm,
      reflektans = o.reflektans,
      isik = coalesce(o.isik, 'D65'), gozlemci = coalesce(o.gozlemci, 10),
      mod = coalesce(o.mod, 'sci'), tekrar_sayisi = coalesce(o.tekrar_sayisi, 3),
      aciklik_mm = o.aciklik_mm, cihaz_adi = o.cihaz_adi,
      kalinlik_mm = o.kalinlik_mm, yogunluk = o.yogunluk, zemin = o.zemin,
      olcum_tarihi = o.olcum_tarihi,
      guncelleme_zamani = coalesce(p_beklenen, o.guncelleme_zamani, t.guncelleme_zamani)
  where t.id = v_id and t.recete_id = p_recete_id;
  if not found then
    insert into public.cihaz_olcum (id, recete_id, l, a, b, cihazin_l, cihazin_a, cihazin_b,
      reflektans_baslangic_nm, reflektans_adim_nm, reflektans, isik, gozlemci, mod,
      tekrar_sayisi, aciklik_mm, cihaz_adi, kalinlik_mm, yogunluk, zemin, olcum_tarihi)
    values (v_id, p_recete_id, o.l, o.a, o.b, o.cihazin_l, o.cihazin_a, o.cihazin_b,
      o.reflektans_baslangic_nm, o.reflektans_adim_nm, o.reflektans,
      coalesce(o.isik, 'D65'), coalesce(o.gozlemci, 10), coalesce(o.mod, 'sci'),
      coalesce(o.tekrar_sayisi, 3), o.aciklik_mm, o.cihaz_adi, o.kalinlik_mm,
      o.yogunluk, o.zemin, o.olcum_tarihi);
  end if;
  if p_gecerli or not exists (
    select 1 from public.cihaz_olcum where recete_id = p_recete_id and gecerli
  ) then
    perform ozel.olcum_gecerli_yap(p_recete_id, v_id);
  end if;
  return v_id;
end;
$$;

revoke all on function ozel.olcum_gecerli_yap(uuid, uuid) from public;
revoke all on function ozel.olcum_yaz(uuid, jsonb, boolean, timestamptz) from public;
grant execute on function ozel.olcum_gecerli_yap(uuid, uuid) to authenticated;
grant execute on function ozel.olcum_yaz(uuid, jsonb, boolean, timestamptz) to authenticated;

create function public.olcum_kaydet(p_recete_id uuid, p_olcum jsonb,
  p_gecerli boolean default false, p_beklenen timestamptz default null)
returns uuid
language plpgsql
security invoker
set search_path = ''
as $$
begin
  perform ozel.yonetici_olmali();
  return ozel.olcum_yaz(p_recete_id, p_olcum, p_gecerli, p_beklenen);
end;
$$;

create function public.olcum_gecerli_yap(p_id uuid)
returns void
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_recete uuid;
begin
  perform ozel.yonetici_olmali();
  select o.recete_id into v_recete from public.cihaz_olcum o where o.id = p_id and not o.arsivlendi;
  if not found then
    raise exception using errcode = 'RR404', message = 'Kayıt bulunamadı.';
  end if;
  perform ozel.olcum_gecerli_yap(v_recete, p_id);
end;
$$;

-- Arşivler; geçerli ölçümse yerine en yeni kalan ölçüm geçer.
create function public.olcum_arsivle(p_id uuid)
returns void
language plpgsql
security invoker
set search_path = ''
as $$
declare
  o public.cihaz_olcum;
  v_yeni uuid;
begin
  perform ozel.yonetici_olmali();
  select * into o from public.cihaz_olcum t where t.id = p_id;
  if not found then
    raise exception using errcode = 'RR404', message = 'Kayıt bulunamadı.';
  end if;
  update public.cihaz_olcum set gecerli = false, arsivlendi = true where id = p_id;
  if o.gecerli then
    select t.id into v_yeni from public.cihaz_olcum t
    where t.recete_id = o.recete_id and not t.arsivlendi
    order by t.olcum_tarihi desc nulls last, t.olusturma_zamani desc, t.id limit 1;
    if v_yeni is not null then
      perform ozel.olcum_gecerli_yap(o.recete_id, v_yeni);
    end if;
  end if;
end;
$$;

-- Toplu ekleme (CSV): p = [{ölçüm sütunları, "recete_id", "gecerli"}]. Aynı
-- kimlik varsa atlanır (yarıda kesilirse yeniden çalıştırılabilir).
create function public.olcum_toplu_ekle(p jsonb)
returns integer
language plpgsql
security invoker
set search_path = ''
as $$
declare
  e jsonb;
  n integer := 0;
begin
  perform ozel.yonetici_olmali();
  if jsonb_typeof(p) is distinct from 'array' or jsonb_array_length(p) > 500 then
    raise exception using errcode = '22023', message = 'En çok 500 ölçümlük liste verilmeli.';
  end if;
  for e in select * from jsonb_array_elements(p) loop
    if not exists (select 1 from public.cihaz_olcum t where t.id = (e ->> 'id')::uuid) then
      perform ozel.olcum_yaz((e ->> 'recete_id')::uuid, e, coalesce((e ->> 'gecerli')::boolean, false), null);
      n := n + 1;
    end if;
  end loop;
  return n;
end;
$$;

-- Reçete ve ölçümü tek işlemde kaydedilir (yarım kayıt kalmaz).
drop function public.recete_ekle(jsonb, jsonb);
create function public.recete_ekle(p_recete jsonb, p_kalemler jsonb, p_olcum jsonb default null)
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
  if p_olcum is not null then
    perform ozel.olcum_yaz(v_id, p_olcum, true, null);
  end if;
  return v_id;
end;
$$;

drop function public.recete_guncelle(uuid, timestamptz, jsonb, jsonb);
create function public.recete_guncelle(
  p_id uuid, p_beklenen timestamptz, p_recete jsonb, p_kalemler jsonb,
  p_olcum jsonb default null)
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
  if p_olcum is not null then
    perform ozel.olcum_yaz(p_id, p_olcum, true, null);
  end if;
end;
$$;

revoke all on function public.olcum_kaydet(uuid, jsonb, boolean, timestamptz) from public, anon;
revoke all on function public.olcum_gecerli_yap(uuid) from public, anon;
revoke all on function public.olcum_arsivle(uuid) from public, anon;
revoke all on function public.olcum_toplu_ekle(jsonb) from public, anon;
revoke all on function public.recete_ekle(jsonb, jsonb, jsonb) from public, anon;
revoke all on function public.recete_guncelle(uuid, timestamptz, jsonb, jsonb, jsonb) from public, anon;
grant execute on function public.olcum_kaydet(uuid, jsonb, boolean, timestamptz) to authenticated;
grant execute on function public.olcum_gecerli_yap(uuid) to authenticated;
grant execute on function public.olcum_arsivle(uuid) to authenticated;
grant execute on function public.olcum_toplu_ekle(jsonb) to authenticated;
grant execute on function public.recete_ekle(jsonb, jsonb, jsonb) to authenticated;
grant execute on function public.recete_guncelle(uuid, timestamptz, jsonb, jsonb, jsonb) to authenticated;
