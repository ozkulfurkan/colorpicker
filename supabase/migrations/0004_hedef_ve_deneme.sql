-- Renk Reçetesi – hedef renk ve denemeler (K10, K11; docs/BULUT.md 13).
--
-- 1. `hedef`: müşterinin istediği, cihazla ölçülen renk. Reçetenin kendi
--    ölçümünden (cihaz_olcum) ayrıdır; hiç değişmez.
-- 2. recete.hedef_id / deneme_no: hedefe yapılan denemeler, sırayla.
-- 3. cihaz_olcum.modele_dahil: şüpheli ölçüm modele katılmaz.

-- ---------------------------------------------------------------------------
-- 1. Hedef
-- ---------------------------------------------------------------------------

create table public.hedef (
  id uuid primary key default gen_random_uuid(),
  l double precision not null,
  a double precision not null,
  b double precision not null,
  reflektans_baslangic_nm integer,
  reflektans_adim_nm integer,
  reflektans double precision[],
  isik text not null default 'D65',
  gozlemci integer not null default 10,
  mod text not null default 'sci',
  -- Numunenin fotoğrafı (yalnız görsel kayıt; renk ondan hesaplanmaz):
  -- `fotograflar` kovasında <id>/<id>.jpg; dosya yüklendikten sonra dolar.
  foto_bayt integer,
  olusturma_zamani timestamptz not null,  -- ozel.zaman_damgasi doldurur
  guncelleme_zamani timestamptz not null,
  constraint hedef_lab_gecerli check (l between 0 and 100 and a between -128 and 127 and b between -128 and 127),
  constraint hedef_reflektans_birlikte check (
    (reflektans is null) = (reflektans_baslangic_nm is null)
    and (reflektans is null) = (reflektans_adim_nm is null)),
  constraint hedef_reflektans_gecerli check (reflektans is null or (
    array_ndims(reflektans) = 1
    and cardinality(reflektans) between 16 and 401
    and array_position(reflektans, null) is null
    and 0 <= all (reflektans) and 2 >= all (reflektans)
    and reflektans_adim_nm between 1 and 20
    and reflektans_baslangic_nm between 300 and 400
    and reflektans_baslangic_nm + reflektans_adim_nm * (cardinality(reflektans) - 1) between 700 and 1100)),
  constraint hedef_isik_gecerli check (isik in ('D65', 'D50', 'A', 'C', 'TL84')),
  constraint hedef_gozlemci_gecerli check (gozlemci in (2, 10)),
  constraint hedef_mod_gecerli check (mod in ('sci', 'sce')),
  constraint hedef_foto_gecerli check (foto_bayt is null or foto_bayt between 1 and 5242880)
);

comment on table public.hedef is
  'İstenen renk (cihaz ölçümü). Reçetelerin ölçümü değildir, modele veri olmaz.';

create trigger hedef_zaman before insert or update on public.hedef
  for each row execute function ozel.zaman_damgasi();

-- Fotoğraf dosyası gerçekten yüklenmiş olmalı (ozel.fotograf_dosya_denetle
-- ile aynı kural).
create function ozel.hedef_foto_denetle()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if tg_op = 'UPDATE' and old.foto_bayt is not null and new.foto_bayt is distinct from old.foto_bayt then
    raise exception using errcode = 'RR422', message = 'Hedefin fotoğrafı değiştirilemez.';
  end if;
  if new.foto_bayt is not null and not exists (
    select 1 from storage.objects o
    where o.bucket_id = 'fotograflar' and o.name = new.id::text || '/' || new.id::text || '.jpg'
  ) then
    raise exception using errcode = 'RR422', message = 'Fotoğraf dosyası bulunamadı.',
      detail = 'dosya_yok';
  end if;
  return new;
end;
$$;

create trigger hedef_foto before insert or update of foto_bayt on public.hedef
  for each row execute function ozel.hedef_foto_denetle();

-- ---------------------------------------------------------------------------
-- 2. Denemeler ve modele katma
-- ---------------------------------------------------------------------------

alter table public.recete
  add column hedef_id uuid references public.hedef (id) on delete restrict,
  add column deneme_no integer,
  add constraint recete_deneme_gecerli check (
    (hedef_id is null) = (deneme_no is null) and (deneme_no is null or deneme_no between 1 and 1000)),
  add constraint recete_deneme_key unique (hedef_id, deneme_no);

alter table public.cihaz_olcum
  add column modele_dahil boolean not null default true;

-- Baz başına model kaydı (`model:<baz_id>`): hangi ölçümlerin modele
-- alındığı ve doğrulamayı kötüleştirdiği için bekletildiği (K11).
alter table public.ayar drop constraint ayar_anahtar_gecerli;
alter table public.ayar add constraint ayar_anahtar_gecerli check (
  anahtar = 'olcum_kosullari'
  or anahtar ~ '^model:[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$');

-- ---------------------------------------------------------------------------
-- 3. Yetki
-- ---------------------------------------------------------------------------

alter table public.hedef enable row level security;
revoke all on table public.hedef from anon, authenticated;
grant select on table public.hedef to authenticated;
grant insert (id, l, a, b, reflektans_baslangic_nm, reflektans_adim_nm, reflektans,
  isik, gozlemci, mod, olusturma_zamani, guncelleme_zamani) on table public.hedef to authenticated;
-- Hedef renk değişmez; yalnız fotoğrafı sonradan eklenir.
grant update (foto_bayt, guncelleme_zamani) on table public.hedef to authenticated;
-- Reçetenin hedefi ve sırası yalnız eklenirken yazılır.
grant insert (hedef_id, deneme_no) on table public.recete to authenticated;
grant update (modele_dahil) on table public.cihaz_olcum to authenticated;

create policy hedef_okuma on public.hedef for select to authenticated
  using ((select ozel.uye_mi()));
create policy hedef_ekleme on public.hedef for insert to authenticated
  with check ((select ozel.yonetici_mi()));
create policy hedef_guncelleme on public.hedef for update to authenticated
  using ((select ozel.yonetici_mi())) with check ((select ozel.yonetici_mi()));

create policy fotograflar_hedef_yukleme on storage.objects for insert to authenticated
  with check (
    bucket_id = 'fotograflar'
    and (select ozel.yonetici_mi())
    and exists (
      select 1 from public.hedef h where name = h.id::text || '/' || h.id::text || '.jpg'
    )
  );

-- Hedef de geçmişe yazılır.
alter table public.gecmis drop constraint gecmis_tablo_gecerli;
alter table public.gecmis add constraint gecmis_tablo_gecerli
  check (tablo in ('recete', 'recete_kalem', 'pigment', 'cihaz_olcum', 'hedef'));
create trigger hedef_gecmis after insert or update or delete on public.hedef
  for each row execute function ozel.gecmise_yaz();

-- ---------------------------------------------------------------------------
-- 4. Reçete ekleme: hedefiyle tek işlemde
-- ---------------------------------------------------------------------------

-- p_hedef verilirse hedef eklenir (aynı kimlik varsa o kullanılır) ve reçete
-- onun sıradaki denemesi olur. Sonraki denemelerde yalnız p_hedef.id yeterlidir.
drop function public.recete_ekle(jsonb, jsonb, jsonb);
create function public.recete_ekle(p_recete jsonb, p_kalemler jsonb,
  p_olcum jsonb default null, p_hedef jsonb default null)
returns uuid
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_id uuid;
  v_hedef uuid := (p_hedef ->> 'id')::uuid;
  v_no integer;
begin
  perform ozel.yonetici_olmali();
  if p_hedef is not null then
    if v_hedef is null then
      raise exception using errcode = '22023', message = 'Hedefin kimliği verilmeli.';
    end if;
    if p_hedef ? 'l' then
      insert into public.hedef (id, l, a, b, reflektans_baslangic_nm, reflektans_adim_nm,
        reflektans, isik, gozlemci, mod)
      select h.id, h.l, h.a, h.b, h.reflektans_baslangic_nm, h.reflektans_adim_nm,
        h.reflektans, coalesce(h.isik, 'D65'), coalesce(h.gozlemci, 10), coalesce(h.mod, 'sci')
      from jsonb_populate_record(null::public.hedef, p_hedef) h
      on conflict (id) do nothing;
    end if;
    -- Kilit: aynı anda eklenen iki deneme aynı sırayı almasın.
    perform 1 from public.hedef h where h.id = v_hedef for no key update;
    if not found then
      raise exception using errcode = 'RR404', message = 'Kayıt bulunamadı.';
    end if;
    select coalesce(max(r.deneme_no), 0) + 1 into v_no
    from public.recete r where r.hedef_id = v_hedef;
  end if;
  insert into public.recete (id, kod, renk_adi, renk_ailesi, baz_malzeme_id,
    numune_kalinligi_mm, durum, musteri, tarih, notlar, parti_miktari_kg, hedef_id, deneme_no)
  select coalesce(r.id, gen_random_uuid()), r.kod, r.renk_adi, r.renk_ailesi,
    r.baz_malzeme_id, r.numune_kalinligi_mm, coalesce(r.durum, 'deneme'),
    r.musteri, r.tarih, r.notlar, r.parti_miktari_kg, v_hedef, v_no
  from jsonb_populate_record(null::public.recete, p_recete) r
  returning id into v_id;
  perform ozel.kalemleri_esitle(v_id, p_kalemler);
  if p_olcum is not null then
    perform ozel.olcum_yaz(v_id, p_olcum, true, null);
  end if;
  return v_id;
end;
$$;

revoke all on function public.recete_ekle(jsonb, jsonb, jsonb, jsonb) from public, anon;
grant execute on function public.recete_ekle(jsonb, jsonb, jsonb, jsonb) to authenticated;
