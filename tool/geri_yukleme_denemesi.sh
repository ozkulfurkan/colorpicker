#!/usr/bin/env bash
# Yedekten geri yükleme denemesi (docs/BULUT.md 8): yalnız YEREL Supabase.
# Uydurma veri oluşturur, yedek alır, yığını silip boş olarak yeniden kurar,
# geri yükler ve kayıtları, fotoğrafları (SHA-256) ve yetkileri karşılaştırır.
# DİKKAT: yerel yığındaki bütün veriyi siler.
set -euo pipefail
cd "$(dirname "$0")/.."
export SUPABASE_TELEMETRY_DISABLED=1
HARIC=realtime,imgproxy,mailpit,postgres-meta,studio,edge-runtime,logflare,vector,supavisor
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
export DB_URL=postgresql://postgres:postgres@127.0.0.1:54322/postgres
export YEDEK_PAROLASI=yalniz-yerel-deneme-parolasi-1
export YEDEK_HESABI_EPOSTA=yedek@ornek.test YEDEK_HESABI_PAROLA=yerel-test-parolasi-1

yigin() {
  supabase stop --no-backup > /dev/null 2>&1 || true
  supabase start -x "$HARIC" > "$T/start.log" 2>&1 || { grep -i error "$T/start.log"; exit 1; }
  eval "$(supabase status -o env 2>/dev/null | grep -E '^(API_URL|ANON_KEY|SERVICE_ROLE_KEY)=')"
  export SUPABASE_URL="$API_URL" SUPABASE_ANON_KEY="$ANON_KEY" SUPABASE_SERVIS_ANAHTARI="$SERVICE_ROLE_KEY"
}
sql() { psql "$DB_URL" -XAtq -v ON_ERROR_STOP=1 "$@"; }
kullanici() {
  curl -fsS -o /dev/null -X POST "$API_URL/auth/v1/admin/users" -H "apikey: $SERVICE_ROLE_KEY" \
    -H "Authorization: Bearer $SERVICE_ROLE_KEY" -H 'Content-Type: application/json' \
    -d "{\"email\":\"$1\",\"password\":\"$YEDEK_HESABI_PAROLA\",\"email_confirm\":true}"
}
ozetle() { (cd "$1" && find . -name '*.jpg' -type f -exec sha256sum {} + | sort -k2); }

echo "1. Uydurma veri"
yigin
kullanici "$YEDEK_HESABI_EPOSTA"
kullanici yonetici@ornek.test
python3 - "$T/ilk" "$T/foto.sql" <<'PY'
import os, random, sys, uuid
random.seed(7)
u = lambda: str(uuid.UUID(int=random.getrandbits(128), version=4))
kok, cikti = sys.argv[1:]
s = ["update public.profil set rol='yonetici' where kullanici_id=(select id from auth.users where email='yonetici@ornek.test');"]
pig = [u() for _ in range(12)]
for i, p in enumerate(pig):
    s.append(f"insert into public.pigment(id,kod,ad,renk_ailesi,tip,notlar) values('{p}','DP{i}','Deneme pigmenti {i}','mavi','toz',E'satır\\nşğüöçı');")
foto = []
for i in range(300):
    r = u()
    s.append(f"insert into public.recete(id,kod,renk_adi,renk_ailesi,baz_malzeme_id,parti_miktari_kg) select '{r}','DR{i}','Deneme {i}','mavi',id,100 from public.baz_malzeme where kod='TPR';")
    for n, p in enumerate(random.sample(pig, 4)):
        s.append(f"insert into public.recete_kalem(recete_id,pigment_id,oran_phr,sira,giris_miktari,giris_birimi) values('{r}','{p}',0.{n+1},{n},{(n+1)*100},'g');")
    if i % 2 == 0:
        f = u(); os.makedirs(f"{kok}/{r}", exist_ok=True)
        veri = b"\xff\xd8\xff\xe0" + random.randbytes(random.randint(2000, 60000)) + b"\xff\xd9"
        open(f"{kok}/{r}/{f}.jpg", "wb").write(veri)
        foto.append(f"insert into public.fotograf(id,recete_id,cekim_tarihi,bolge_x,bolge_y,bolge_gen,bolge_yuk,duzeltme_bilgisi,ham_r,ham_g,ham_b,foto_l,foto_a,foto_b,genislik,yukseklik,boyut_bayt) values('{f}','{r}',now(),0.2,0.2,0.5,0.5,'{{\"v\":1,\"yontem\":\"yok\"}}',0.5,0.5,0.5,50,1,1,800,600,{len(veri)});")
        foto.append(f"update public.recete set ana_fotograf_id='{f}' where id='{r}';")
h = u(); os.makedirs(f"{kok}/{h}")
veri = b"\xff\xd8\xff\xe0" + random.randbytes(5000) + b"\xff\xd9"
open(f"{kok}/{h}/{h}.jpg", "wb").write(veri)
s.append(f"insert into public.hedef(id,l,a,b) values('{h}',50,1,-2);")
foto.append(f"update public.hedef set foto_bayt={len(veri)} where id='{h}';")
open(cikti, "w").write("begin;\n" + "\n".join(foto) + "\ncommit;\n")
print("begin;", *s, "commit;", sep="\n", file=open(cikti + ".once", "w"))
PY
sql -f "$T/foto.sql.once"
python3 tool/yedek_fotograf.py yukle "$T/ilk"
sql -f "$T/foto.sql"
icerik() { sql -c "select md5(string_agg(t::text, '' order by t::text)) from public.$1 t"; }
for t in recete recete_kalem pigment fotograf gecmis baz_malzeme profil cihaz_olcum ayar hedef; do echo "$t $(icerik $t)"; done > "$T/once.txt"

echo "2. Yedek"
tool/yedek_al.sh "$T/yedek.tar.gpg" 2>&1 | grep -v -i 'dump\|hint\|circular\|warning'
ls -l "$T/yedek.tar.gpg" | awk '{print "Şifreli dosya:", $5, "bayt"}'
if grep -qa 'Deneme pigmenti' "$T/yedek.tar.gpg"; then echo "Yedek şifresiz!"; exit 1; fi

echo "3. Yığın silinir, boş kurulur, geri yüklenir"
yigin
[ "$(sql -c 'select count(*) from public.recete')" = 0 ]
tool/geri_yukle.sh "$T/yedek.tar.gpg"
[ "$(sql -c 'select count(*) from auth.sessions')" = 0 ] && echo "Yedekte açık oturum yok."
YALNIZ_FOTOGRAF=1 tool/geri_yukle.sh "$T/yedek.tar.gpg" > /dev/null && echo "Yalnız fotoğraf tekrarı çalışıyor."

echo "4. Karşılaştırma"
for t in recete recete_kalem pigment fotograf gecmis baz_malzeme profil cihaz_olcum ayar hedef; do echo "$t $(icerik $t)"; done > "$T/sonra.txt"
diff "$T/once.txt" "$T/sonra.txt" && echo "On tablonun içeriği birebir aynı."
# Yedek hesabı eski parolasıyla girip fotoğrafları okuyabiliyor.
python3 tool/yedek_fotograf.py indir "$T/son"
diff <(ozetle "$T/ilk") <(ozetle "$T/son") && echo "Fotoğraf dosyaları birebir aynı."
kullanici yeni@ornek.test
[ "$(sql -c "select rol from public.profil p join auth.users u on u.id=p.kullanici_id where u.email='yeni@ornek.test'")" = izleyici ] \
  && echo "Yeni hesap otomatik izleyici oldu."
if tool/geri_yukle.sh "$T/yedek.tar.gpg" > /dev/null 2>&1; then echo "Dolu projeye geri yükleme engellenmedi!"; exit 1; fi
echo "Dolu projeye geri yükleme reddedildi."
echo "GERİ YÜKLEME DENEMESİ BAŞARILI"
