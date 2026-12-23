#!/usr/bin/env bash
# Şifreli yedeği BOŞ bir Supabase projesine geri yükler (docs/BULUT.md 8).
#
#   DB_URL=… YEDEK_PAROLASI=… SUPABASE_URL=… SUPABASE_SERVIS_ANAHTARI=… \
#     tool/geri_yukle.sh <yedek.tar.gpg>
#
# Bazı fotoğraflar yüklenemezse aynı komut başına YALNIZ_FOTOGRAF=1 eklenerek
# yeniden çalıştırılır: kayıtlara dokunmaz, fotoğrafları yeniden yükler.
#
# Şema dökümden değil depodaki göçlerden kurulur: `supabase db dump`,
# auth.users tetikleyicisini ve Storage politikalarını içermez; dökümden kurulan
# projede yeni hesap rol almaz, fotoğraflar okunamaz. Hedefte reçete ya da
# pigment varsa hiçbir şey yapmadan durur.
set +x
set -euo pipefail
umask 077

YEDEK="$(realpath "${1:?yedek dosyası verilmedi}")"
: "${DB_URL:?}" "${YEDEK_PAROLASI:?}" "${SUPABASE_URL:?}" "${SUPABASE_SERVIS_ANAHTARI:?}"
ARAC="$(cd "$(dirname "$0")" && pwd)"
D="$(mktemp -d)"
trap 'rm -rf "$D"' EXIT

printf '%s' "$YEDEK_PAROLASI" | gpg --batch --quiet --no-symkey-cache \
  --pinentry-mode loopback --passphrase-fd 0 -d "$YEDEK" > "$D/yedek.tar"
mkdir "$D/dokum" && tar -C "$D/dokum" -xf "$D/yedek.tar"

sql() { psql "$DB_URL" -XAtq -v ON_ERROR_STOP=1 "$@"; }

# --- Kayıtlar (YALNIZ_FOTOGRAF=1 ise atlanır) ---
if [ -z "${YALNIZ_FOTOGRAF:-}" ]; then
(cd "$ARAC/.." && supabase db push --db-url "$DB_URL" --yes)

dolu="$(sql -c 'select (select count(*) from public.recete) + (select count(*) from public.pigment)')"
if [ "$dolu" != 0 ]; then
  echo "Hedef proje boş değil ($dolu kayıt); geri yükleme yapılmadı." >&2
  exit 1
fi

# Boş tabloların COPY blokları atılır: Supabase'in kendi tablolarının bir
# kısmına (ör. storage.buckets_vectors) postgres rolü yazamaz, boş blok bile
# yetki hatası verip bütün yüklemeyi durdurur. Bizim tablolarımız etkilenmez.
python3 - "$D/dokum/veri.sql" "$D/yuklenecek.sql" <<'PY'
import re, sys
kaynak = open(sys.argv[1], encoding="utf-8", newline="").read()
bos = re.compile(r'^COPY "[^\n]* FROM stdin;\n\\\.\n', re.M)
sira = re.compile(r'^SELECT pg_catalog\.setval\(\'"(?!public|auth)[^\n]*\n', re.M)
open(sys.argv[2], "w", encoding="utf-8", newline="").write(sira.sub("", bos.sub("", kaynak)))
PY

# Göçün eklediği başlangıç kayıtları (varsayılan bazlar, kova) yedektekilerle
# değişir. replica: tetikleyiciler (geçmiş, zaman damgası) çalışmaz, veri aynen gelir.
sql --single-transaction \
  -c 'set session_replication_role = replica' \
  -c "do \$\$ declare t text; begin
        select string_agg(format('public.%I', tablename), ', ') into t
          from pg_tables where schemaname = 'public';
        execute 'truncate ' || t;
        delete from storage.buckets where id = 'fotograflar';
      end \$\$" \
  -f "$D/yuklenecek.sql" > /dev/null
fi

foto=0
if [ -d "$D/dokum/fotograflar" ]; then
  python3 "$ARAC/yedek_fotograf.py" yukle "$D/dokum/fotograflar" || foto=$?
else
  echo "Bu yedekte fotoğraf dosyası yok."
fi

sql -f "$ARAC/yedek_sayim.sql" > "$D/yeni.txt"
# 0003 göçünün eklediği baz: eski yedekte yoksa yeniden konur (sayımdan sonra).
sql -c "insert into public.baz_malzeme (kod, ad, tip) values ('TR-LIGHT', 'TR Light', 'tr_light') on conflict (kod) do nothing" > /dev/null
echo "Kayıt sayıları (yedek → geri yüklenen):"
paste -d' ' "$D/dokum/ozet.txt" "$D/yeni.txt"
if [ "$foto" != 0 ]; then
  echo "Kayıtlar yüklendi ama bazı fotoğraflar yüklenemedi. Aynı komutu başına YALNIZ_FOTOGRAF=1 ekleyip yeniden çalıştırın." >&2
  exit 3
fi
# Yedekten sonra eklenen boş tablolar fark sayılmaz.
if ! grep -vxFf "$D/yeni.txt" "$D/dokum/ozet.txt"; then
  echo "Geri yükleme tamam: bütün sayılar aynı."
else
  echo "Yukarıdaki tablolarda sayı farkı var." >&2
  exit 1
fi
