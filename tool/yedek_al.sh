#!/usr/bin/env bash
# Şifreli yedek (docs/BULUT.md 8): veritabanı dökümü + fotoğraf dosyaları +
# kayıt sayıları, tek gpg dosyasında. .github/workflows/yedek.yml ve geri
# yükleme denemesi (tool/geri_yukleme_denemesi.sh) aynı betiği kullanır.
#
#   DB_URL=… YEDEK_PAROLASI=… tool/yedek_al.sh <çıktı.tar.gpg>
#
# Fotoğraflar için ayrıca SUPABASE_URL, SUPABASE_ANON_KEY,
# YEDEK_HESABI_EPOSTA, YEDEK_HESABI_PAROLA; hesap verilmezse fotoğrafsız yedek
# alınır. Çıkış kodu 3: yedek alındı ama bazı fotoğraflar eksik.
# DB_URL araçlara komut satırıyla geçer: aynı makinedeki süreç listesinde
# görünür, günlüğe yazılmaz. Yalnız size ait bir bilgisayarda çalıştırın.
set +x
set -euo pipefail
umask 077

CIKTI="${1:?çıktı dosyası verilmedi}"
: "${DB_URL:?}" "${YEDEK_PAROLASI:?}"
if [ "${#YEDEK_PAROLASI}" -lt 20 ]; then
  echo "YEDEK_PAROLASI en az 20 karakter olmalı; yedek alınmadı." >&2
  exit 1
fi
ARAC="$(cd "$(dirname "$0")" && pwd)"
D="$(mktemp -d)"
trap 'rm -rf "$D"' EXIT
mkdir "$D/dokum"

supabase db dump --db-url "$DB_URL" --role-only -f "$D/dokum/roller.sql"
supabase db dump --db-url "$DB_URL" -f "$D/dokum/sema.sql"
# Açık oturumlar ve tek kullanımlık kodlar yedeğe girmez (G-901): geri
# yüklemede gerekmez, yedek ele geçse bile canlı oturum açılamaz.
supabase db dump --db-url "$DB_URL" --data-only --use-copy \
  -x auth.sessions,auth.refresh_tokens,auth.mfa_amr_claims,auth.mfa_challenges,auth.one_time_tokens,auth.flow_state,auth.audit_log_entries \
  -f "$D/dokum/veri.sql"
psql "$DB_URL" -XAtq -v ON_ERROR_STOP=1 -f "$ARAC/yedek_sayim.sql" > "$D/dokum/ozet.txt"
for f in sema veri; do
  [ -s "$D/dokum/$f.sql" ] || { echo "$f.sql boş; yedek alınmadı." >&2; exit 1; }
done

sonuc=0
if [ -n "${YEDEK_HESABI_EPOSTA:-}" ] && [ -n "${YEDEK_HESABI_PAROLA:-}" ]; then
  python3 "$ARAC/yedek_fotograf.py" indir "$D/dokum/fotograflar" || sonuc=$?
  [ "$sonuc" = 0 ] || [ "$sonuc" = 3 ] || exit "$sonuc"
else
  echo "Yedek hesabı tanımlı değil: fotoğraflar yedeğe alınmadı."
fi

mkdir -p "$(dirname "$CIKTI")"
# Parola stdin'den verilir; komut satırına yazılmaz.
tar -C "$D/dokum" -cf "$D/yedek.tar" .
printf '%s' "$YEDEK_PAROLASI" | gpg --batch --yes --quiet --no-symkey-cache \
  --symmetric --cipher-algo AES256 --pinentry-mode loopback --passphrase-fd 0 \
  -o "$CIKTI" "$D/yedek.tar"
exit "$sonuc"
