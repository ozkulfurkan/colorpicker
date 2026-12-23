#!/usr/bin/env bash
# Sürüm derlemesinin birleşik AndroidManifest'ini denetler: eklentiler fazladan
# izin, dışa açık bileşen, yedekleme ya da hata ayıklama açmamış olmalı
# (docs/ANDROID.md 2). Dosya yolu verilirse o denetlenir.
set -euo pipefail
kok="$(cd "$(dirname "$0")/.." && pwd)"
b="${1:-$(find "$kok/build/app/intermediates/merged_manifests/release" -name AndroidManifest.xml | head -1)}"
[ -f "$b" ] || { echo "::error::Birleşik bildirim bulunamadı."; exit 1; }
python3 -I - "$b" <<'PY'
import sys
import xml.etree.ElementTree as ET

A = "{http://schemas.android.com/apk/res/android}"
PAKET = "com.ozkultermoplastik.renkRecetesi"
kok = ET.parse(sys.argv[1]).getroot()
uyg = kok.find("application")
hatalar = []
if kok.get("package") != PAKET:
    hatalar.append("paket adı " + str(kok.get("package")))
for ad in ("allowBackup", "usesCleartextTraffic"):
    if uyg.get(A + ad) != "false":
        hatalar.append(ad + " kapalı değil")
if not uyg.get(A + "dataExtractionRules"):
    hatalar.append("dataExtractionRules yok")
if uyg.get(A + "debuggable") == "true":
    hatalar.append("debuggable açık")
izinli = {
    "android.permission.INTERNET",
    "android.permission.ACCESS_NETWORK_STATE",
    "android.permission.USE_BIOMETRIC",
    "android.permission.USE_FINGERPRINT",
    PAKET + ".DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION",
}
izinler = sorted(e.get(A + "name") for e in kok if e.tag.startswith("uses-permission"))
print("İzinler:", *izinler, sep="\n  ")
hatalar += ["beklenmeyen izin " + i for i in izinler if i not in izinli]
# Sistem izni isteyen bileşeni (ör. profil kurucu) başka uygulama açamaz.
acik = [
    e.get(A + "name")
    for e in uyg
    if e.get(A + "exported") == "true" and not e.get(A + "permission")
]
print("Dışa açık:", *acik, sep="\n  ")
hatalar += ["dışa açık bileşen " + a for a in acik if a != PAKET + ".MainActivity"]
for h in hatalar:
    print("::error::" + h)
sys.exit(1 if hatalar else 0)
PY
