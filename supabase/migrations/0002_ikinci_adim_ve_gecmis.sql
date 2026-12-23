-- Renk Reçetesi – iki adımlı doğrulama ve değişiklik geçmişi (K8,
-- docs/BULUT.md 2 ve 11).
--
-- 1. Yazma yetkisi yalnız ikinci adımı (TOTP) geçmiş yönetici oturumunda.
--    Bütün yazma politikaları ve RPC'ler ozel.yonetici_mi() işlevine bağlı
--    olduğu için kural tek yerde değişir.
-- 2. Değiştirilemez `gecmis` tablosu: reçete, kalem ve pigment
--    değişikliklerini kim, ne zaman, eski değer, yeni değer olarak tutar.

-- ---------------------------------------------------------------------------
-- 1. İkinci adım
-- ---------------------------------------------------------------------------

-- Oturum ikinci adımı geçti mi? (JWT `aal` iddiası; imzalı, istemci değiştiremez)
create function ozel.ikinci_adim_tamam()
returns boolean
language sql
stable
set search_path = ''
as $$
  select coalesce(auth.jwt() ->> 'aal', 'aal1') = 'aal2';
$$;

revoke all on function ozel.ikinci_adim_tamam() from public;
grant execute on function ozel.ikinci_adim_tamam() to authenticated;

-- Erişim belirteci sunucudan silinmiş bir oturuma ait olmasın: çıkıştan,
-- parola değişiminden ya da oturum silmeden sonra eski belirteç süresi dolana
-- kadar (en çok 1 saat) geçerli kalırdı (G-903).
create function ozel.oturum_acik()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from auth.sessions s
    where s.id = nullif(auth.jwt() ->> 'session_id', '')::uuid
      and s.user_id = auth.uid()
  );
$$;

revoke all on function ozel.oturum_acik() from public;
grant execute on function ozel.oturum_acik() to authenticated;

-- Okuma: profili olan oturum. Kullanıcı ikinci adım kurduysa okumak için de
-- kod gerekir: parolası çalınan yöneticinin reçeteleri yalnız parolayla okunamaz.
create or replace function ozel.uye_mi()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.profil p where p.kullanici_id = auth.uid()
  ) and ozel.oturum_acik() and (
    ozel.ikinci_adim_tamam()
    or not exists (
      select 1 from auth.mfa_factors f
      where f.user_id = auth.uid() and f.status = 'verified'
    )
  );
$$;

-- Yazma: yönetici ve ikinci adımı geçmiş oturum.
create or replace function ozel.yonetici_mi()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select ozel.ikinci_adim_tamam() and ozel.oturum_acik() and exists (
    select 1 from public.profil p
    where p.kullanici_id = auth.uid() and p.rol = 'yonetici'
  );
$$;

-- ---------------------------------------------------------------------------
-- 2. Geçmiş
-- ---------------------------------------------------------------------------

create table public.gecmis (
  id bigint generated always as identity primary key,
  zaman timestamptz not null default now(),
  -- Aynı kaydetmede değişen satırlar aynı işlem numarasını taşır (ekranda
  -- tek olay olarak gösterilir).
  islem_no bigint not null default txid_current(),
  -- Kullanıcı silinse de geçmiş kalır: yabancı anahtar yok, e-posta kopyalanır.
  kullanici_id uuid,
  kullanici_eposta text,
  tablo text not null
    constraint gecmis_tablo_gecerli check (tablo in ('recete', 'recete_kalem', 'pigment')),
  kayit_id uuid not null,
  -- Reçete ve kalem değişikliklerinde reçetenin kimliği; pigmentte boş.
  recete_id uuid,
  islem text not null
    constraint gecmis_islem_gecerli check (islem in ('ekleme', 'degisiklik', 'silme')),
  -- Reçete ve pigmentte yalnız değişen alanlar, kalemde satırın tamamı
  -- (eklemede yalnız yeni, silmede yalnız eski değerler).
  eski jsonb,
  yeni jsonb
);

comment on table public.gecmis is
  'Değiştirilemez değişiklik geçmişi. Yalnız tetikleyici yazar; güncellenemez, silinemez.';

create index gecmis_recete_id_idx on public.gecmis (recete_id, id desc);
create index gecmis_kayit_id_idx on public.gecmis (kayit_id, id desc);

-- Satırı geçmişe yazılacak biçime çevirir: zaman damgaları ve kimlik çıkar,
-- pigment / baz kimliğinin yanına okunur kod eklenir (kod sonra değişse de
-- geçmişte o günkü hâli kalır).
create function ozel.gecmis_satiri(p_tablo text, p_satir jsonb)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v jsonb := p_satir - array['id', 'olusturma_zamani', 'guncelleme_zamani'];
begin
  if p_tablo = 'recete_kalem' then
    v := (v - array['recete_id', 'sira']) || jsonb_build_object('pigment_kod',
      (select p.kod from public.pigment p where p.id = (p_satir ->> 'pigment_id')::uuid));
  elsif p_tablo = 'recete' then
    v := v || jsonb_build_object('baz_kod',
      (select b.kod from public.baz_malzeme b where b.id = (p_satir ->> 'baz_malzeme_id')::uuid));
  end if;
  return v;
end;
$$;

create function ozel.gecmise_yaz()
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
    end,
    case tg_op when 'INSERT' then 'ekleme' when 'UPDATE' then 'degisiklik' else 'silme' end,
    v_eski,
    v_yeni
  );
  return null;
end;
$$;

revoke all on function ozel.gecmis_satiri(text, jsonb) from public;
revoke all on function ozel.gecmise_yaz() from public;

create trigger recete_gecmis after insert or update or delete on public.recete
  for each row execute function ozel.gecmise_yaz();
create trigger recete_kalem_gecmis after insert or update or delete on public.recete_kalem
  for each row execute function ozel.gecmise_yaz();
create trigger pigment_gecmis after insert or update or delete on public.pigment
  for each row execute function ozel.gecmise_yaz();

-- Değiştirilemezlik: yetki verilmez; ayrıca servis rolü ve tablo sahibi de
-- yanlışlıkla değiştiremesin / silemesin.
create function ozel.gecmis_degismez()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  raise exception using
    errcode = '42501', message = 'Geçmiş kayıtları değiştirilemez ve silinemez.';
end;
$$;

revoke all on function ozel.gecmis_degismez() from public;

create trigger gecmis_degismez before update or delete on public.gecmis
  for each row execute function ozel.gecmis_degismez();
create trigger gecmis_bosaltilamaz before truncate on public.gecmis
  for each statement execute function ozel.gecmis_degismez();

alter table public.gecmis enable row level security;
revoke all on table public.gecmis from anon, authenticated, service_role;
grant select on table public.gecmis to authenticated, service_role;

create policy gecmis_okuma on public.gecmis for select to authenticated
  using ((select ozel.uye_mi()));

-- ---------------------------------------------------------------------------
-- 3. Taşıma: arşivli pigment ve bazlı eski reçeteler (B-801)
-- ---------------------------------------------------------------------------

-- Cihazdaki eski reçete, bulutta (ya da cihazda) arşivlenmiş bir pigmenti
-- kullanıyor olabilir; bu geçerli bir kayıttır, taşıma durmamalı. Kural
-- yalnız tasima_ekle'nin işlemi içinde gevşer.
create or replace function ozel.kalem_pigment_denetle()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  v_kod text;
begin
  if coalesce(current_setting('renk.tasima', true), '') = 'evet' then
    return new;  -- yalnız tasima_ekle içinde
  end if;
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

create or replace function ozel.recete_baz_denetle()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  v_kod text;
begin
  if coalesce(current_setting('renk.tasima', true), '') = 'evet' then
    return new;  -- yalnız tasima_ekle içinde
  end if;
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

create function public.tasima_ekle(p jsonb)
returns jsonb
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_sonuc jsonb;
begin
  perform set_config('renk.tasima', 'evet', true);
  v_sonuc := public.toplu_ekle(p);
  perform set_config('renk.tasima', '', true);
  return v_sonuc;
end;
$$;

revoke all on function public.tasima_ekle(jsonb) from public, anon;
grant execute on function public.tasima_ekle(jsonb) to authenticated;
