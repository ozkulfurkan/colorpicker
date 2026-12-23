#!/usr/bin/env python3
"""Web derlemesinin CSP'sine Supabase adresini ekler (docs/BULUT.md 5).

Kullanım (CI, web derlemesinden sonra):
    SUPABASE_URL=... python3 tool/csp_supabase.py build/web/index.html

- SUPABASE_URL boşsa dosyaya dokunulmaz (uygulama "Yapılandırma eksik"
  gösterir; connect-src yalnız 'self' kalır).
- Doluysa adresten kaynak (https://<proje>.supabase.co) türetilir ve
  `connect-src 'self'` tam olarak bir kez `connect-src 'self' <kaynak>`
  olur. Joker (*.supabase.co) kullanılmaz.
- Adres lib/core/bulut/bulut_ayarlari.dart ile aynı kurallarla denetlenir;
  geçersizse kırmızı (uygulama da açılmazdı).
- Adres yazdırılmaz (GitHub zaten gizler; yerelde de günlüğe girmesin).
Çıktı: beklenen ilk ekran (giris | eksik) $GITHUB_ENV'e DUMAN_BEKLENEN.
"""
import os
import sys
from urllib.parse import urlsplit

YEREL = {"localhost", "127.0.0.1"}
ESKI = "connect-src 'self';"


def kaynak(adres: str):
    adres = adres.strip()
    try:
        p = urlsplit(adres)
        port = p.port
    except ValueError:
        return None
    if not p.hostname:
        return None
    if not (p.scheme == "https" or (p.scheme == "http" and p.hostname in YEREL)):
        return None
    if p.username or p.password or p.query or p.fragment:
        return None
    if p.path not in ("", "/"):
        return None
    sonuc = f"{p.scheme}://{p.hostname}"
    if port is not None:
        sonuc += f":{port}"
    return sonuc


def ortama_yaz(beklenen: str) -> None:
    hedef = os.environ.get("GITHUB_ENV")
    if hedef:
        with open(hedef, "a", encoding="utf-8") as f:
            f.write(f"DUMAN_BEKLENEN={beklenen}\n")


def main() -> int:
    if len(sys.argv) != 2:
        print("kullanım: csp_supabase.py build/web/index.html", file=sys.stderr)
        return 2
    yol = sys.argv[1]
    adres = os.environ.get("SUPABASE_URL", "")
    if not adres.strip():
        print("SUPABASE_URL yok: CSP değişmedi, ilk ekran 'Yapılandırma eksik'.")
        ortama_yaz("eksik")
        return 0
    k = kaynak(adres)
    if k is None:
        print("::error::SUPABASE_URL geçersiz (https://<proje>.supabase.co bekleniyor).")
        return 1
    with open(yol, encoding="utf-8") as f:
        metin = f.read()
    if metin.count(ESKI) != 1:
        print(f"::error::{yol} içinde tam bir kez \"{ESKI}\" bekleniyor.")
        return 1
    metin = metin.replace(ESKI, f"connect-src 'self' {k};")
    with open(yol, "w", encoding="utf-8") as f:
        f.write(metin)
    print("CSP connect-src'ye Supabase kaynağı eklendi.")
    ortama_yaz("giris")
    return 0


if __name__ == "__main__":
    sys.exit(main())
