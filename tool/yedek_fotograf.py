#!/usr/bin/env python3
"""Fotoğraf dosyalarının yedeği ve geri yüklenmesi (docs/BULUT.md 8).

  yedek_fotograf.py indir <klasör>   veritabanındaki her fotoğrafı indirir
  yedek_fotograf.py yukle <klasör>   klasördeki dosyaları boş projeye yükler

İndirme salt okunur bir izleyici hesabıyla yapılır (en az yetki):
  SUPABASE_URL, SUPABASE_ANON_KEY, YEDEK_HESABI_EPOSTA, YEDEK_HESABI_PAROLA
Yükleme yalnız geri yüklemede, elle: SUPABASE_URL, SUPABASE_SERVIS_ANAHTARI

Değerler yalnız ortamdan okunur; hata mesajlarına adres ayrıntısı, anahtar ya
da dosya yolu yazılmaz. Çıkış kodu: 0 tamam, 3 bazı dosyalar eksik, 1 hata.
"""

import http.client
import json
import os
import re
import sys
import time
import urllib.error
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

KOVA = "fotograflar"
SAYFA = 1000
UUID = r"[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}"
# URLError ve TimeoutError de OSError'dur; HTTPException yarım kalan yanıttır.
AG_HATASI = (OSError, http.client.HTTPException)
YOL = re.compile(rf"{UUID}/{UUID}\.jpg")


def ortam(ad):
    deger = os.environ.get(ad, "").strip()
    if not deger:
        sys.exit(f"{ad} tanımlı değil.")
    return deger


def istek(yontem, adres, basliklar, govde=None):
    """Yanıtın gövdesi; geçici hatalarda (ağ, 429, 5xx) üç kez dener."""
    for deneme in range(3):
        try:
            r = urllib.request.Request(
                adres, data=govde, method=yontem, headers=basliklar
            )
            with urllib.request.urlopen(r, timeout=60) as yanit:
                return yanit.read()
        except urllib.error.HTTPError as hata:
            if deneme == 2 or (hata.code != 429 and hata.code < 500):
                raise
        except AG_HATASI:
            if deneme == 2:
                raise
        time.sleep(2**deneme)


def indir(klasor):
    url, anon = ortam("SUPABASE_URL").rstrip("/"), ortam("SUPABASE_ANON_KEY")
    giris = json.dumps(
        {
            "email": ortam("YEDEK_HESABI_EPOSTA"),
            "password": ortam("YEDEK_HESABI_PAROLA"),
        }
    ).encode()
    try:
        yanit = istek(
            "POST",
            f"{url}/auth/v1/token?grant_type=password",
            {"apikey": anon, "Content-Type": "application/json"},
            giris,
        )
    except urllib.error.HTTPError as hata:
        sys.exit(f"Yedek hesabıyla giriş yapılamadı (HTTP {hata.code}).")
    basliklar = {
        "apikey": anon,
        "Authorization": f"Bearer {json.loads(yanit)['access_token']}",
    }

    def oku(sorgu):
        satirlar = []
        while True:
            sayfa = json.loads(
                istek(
                    "GET",
                    f"{url}/rest/v1/{sorgu}"
                    f"&order=id&limit={SAYFA}&offset={len(satirlar)}",
                    basliklar,
                )
            )
            satirlar += sayfa
            if len(sayfa) < SAYFA:
                return satirlar

    satirlar = oku("fotograf?select=dosya_yolu,boyut_bayt") + [
        {"dosya_yolu": f"{h['id']}/{h['id']}.jpg", "boyut_bayt": h["foto_bayt"]}
        for h in oku("hedef?select=id,foto_bayt&foto_bayt=not.is.null")
    ]

    def tek(satir):
        yol = satir["dosya_yolu"]
        if not YOL.fullmatch(yol):
            return False
        try:
            veri = istek(
                "GET",
                f"{url}/storage/v1/object/authenticated/{KOVA}/{yol}",
                basliklar,
            )
        except AG_HATASI:
            return False
        hedef = klasor / yol
        hedef.parent.mkdir(parents=True, exist_ok=True)
        hedef.write_bytes(veri)
        return len(veri) == satir["boyut_bayt"]

    with ThreadPoolExecutor(8) as havuz:
        tamam = sum(havuz.map(tek, satirlar))
    print(f"Fotoğraf: {tamam} / {len(satirlar)}")
    return 0 if tamam == len(satirlar) else 3


def yukle(klasor):
    url, servis = ortam("SUPABASE_URL").rstrip("/"), ortam("SUPABASE_SERVIS_ANAHTARI")
    basliklar = {
        "apikey": servis,
        "Authorization": f"Bearer {servis}",
        "Content-Type": "image/jpeg",
        "x-upsert": "true",
    }
    dosyalar = [
        d for d in klasor.glob("*/*.jpg")
        if YOL.fullmatch(d.relative_to(klasor).as_posix())
    ]

    def tek(dosya):
        yol = dosya.relative_to(klasor).as_posix()
        try:
            istek(
                "POST",
                f"{url}/storage/v1/object/{KOVA}/{yol}",
                basliklar,
                dosya.read_bytes(),
            )
            return True
        except AG_HATASI:
            return False

    with ThreadPoolExecutor(8) as havuz:
        tamam = sum(havuz.map(tek, dosyalar))
    print(f"Yüklenen fotoğraf: {tamam} / {len(dosyalar)}")
    return 0 if tamam == len(dosyalar) else 3


if __name__ == "__main__":
    if len(sys.argv) != 3 or sys.argv[1] not in ("indir", "yukle"):
        sys.exit(__doc__)
    hedef = Path(sys.argv[2])
    hedef.mkdir(parents=True, exist_ok=True)
    sys.exit((indir if sys.argv[1] == "indir" else yukle)(hedef))
