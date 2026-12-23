-- Yedek özeti: public şemasındaki her tablonun ve kullanıcıların kayıt
-- sayısı ("tablo|sayı"). Yedek alırken ve geri yükledikten sonra aynı sorgu.
select t.tablename || '|' || (xpath('/row/n/text()',
  query_to_xml(format('select count(*) as n from public.%I', t.tablename), false, true, '')))[1]::text
from pg_tables t where t.schemaname = 'public'
union all
select 'auth.users|' || count(*) from auth.users
order by 1;
