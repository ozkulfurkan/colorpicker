#!/usr/bin/env bash
# Sürüm derlemesinin birleşik AndroidManifest'ini denetler: eklentiler fazladan
# izin, yedekleme ya da hata ayıklama açmamış olmalı (docs/ANDROID.md 2).
set -euo pipefail
kok="$(cd "$(dirname "$0")/.." && pwd)"
b="$(find "$kok/build/app/intermediates/merged_manifests/release" -name AndroidManifest.xml | head -1)"
[ -n "$b" ] || { echo "::error::Birleşik bildirim bulunamadı."; exit 1; }
hata=0
bekle() { grep -q "$1" "$b" || { echo "::error::Bildirimde yok: $1"; hata=1; }; }
bekle 'package="com.ozkultermoplastik.renkRecetesi"'
bekle 'android:allowBackup="false"'
bekle 'android:usesCleartextTraffic="false"'
bekle 'android:dataExtractionRules='
if grep -q 'android:debuggable="true"' "$b"; then echo "::error::debuggable açık."; hata=1; fi
izinler="$(grep -o '<uses-permission[^>]*android:name="[^"]*"' "$b" | sed 's/.*android:name="//; s/"$//' | sort -u)"
[ -n "$izinler" ] || izinler="$(tr '\n' ' ' < "$b" | grep -o '<uses-permission[^>]*' | grep -o 'name="[^"]*"' | cut -d'"' -f2 | sort -u)"
echo "İzinler:"; echo "$izinler"
fazla="$(echo "$izinler" | grep -vxE 'android\.permission\.(INTERNET|ACCESS_NETWORK_STATE|USE_BIOMETRIC|USE_FINGERPRINT)|com\.ozkultermoplastik\.renkRecetesi\.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION' || true)"
[ -z "$fazla" ] || { echo "::error::Beklenmeyen izin: $fazla"; hata=1; }
exit "$hata"
