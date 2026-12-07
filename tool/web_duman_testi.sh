#!/usr/bin/env bash
# Web derlemesi duman testi (B-212, K8: ilk ekran CSP ihlalsiz). CI'da web derlemesinden sonra çalışır; elle de çalıştırılabilir.
#
#   tool/web_duman_testi.sh            # mevcut build/web ile
#   tool/web_duman_testi.sh --derle    # önce flutter build web (CI ile aynı bayraklar)
#
# Gerekenler: Flutter (yalnız --derle için), Node 18+, python3 (yerel sunucu),
# curl, sha256sum ve Playwright: npm ci --prefix tool (sabit playwright-core,
# tarayıcı indirmez) + CHROME_YOLU=/usr/bin/google-chrome; ya da
# npm i -g playwright && npx playwright install chromium.
set -euo pipefail

kok="$(cd "$(dirname "$0")/.." && pwd)"
cd "$kok"

if [ "${1:-}" = "--derle" ]; then
  flutter build web --release --no-web-resources-cdn --csp
fi
[ -f build/web/index.html ] || { echo "build/web yok; --derle ile çalıştırın." >&2; exit 2; }

# Drift web dosyaları: sürümler ve özetler .github/workflows/ci.yml ile aynı
# (drift 2.35.4, sqlite3 3.9.2). Yoksa indirilir; özet tutmazsa durulur.
indir() {
  local hedef="$1" adres="$2"
  [ -f "$hedef" ] || curl -fsSL --retry 3 --retry-delay 2 -o "$hedef" "$adres"
}
indir build/web/drift_worker.js \
  https://github.com/simolus3/drift/releases/download/drift-2.35.4/drift_worker.js
indir build/web/sqlite3.wasm \
  https://github.com/simolus3/sqlite3.dart/releases/download/sqlite3-3.9.2/sqlite3.wasm
echo "48c950cd8e3bc3cddb34816c860e228be8832bef07a297c27e9907c057ff8162  build/web/drift_worker.js
e7451780e78c56ff864fe9317a0fbcd6aeb2e8de3beba7f5efd963202f7ec3d9  build/web/sqlite3.wasm" | sha256sum -c -

port="${PORT:-8765}"
python3 -m http.server "$port" --bind 127.0.0.1 --directory build/web >/dev/null 2>&1 &
sunucu=$!
trap 'kill "$sunucu" 2>/dev/null || true' EXIT
sleep 1

if [ -d tool/node_modules ]; then
  varsayilan="$kok/tool/node_modules"
else
  varsayilan="$(npm root -g)"
fi
NODE_PATH="${NODE_PATH:-$varsayilan}" node tool/web_duman_testi.cjs "http://127.0.0.1:$port/"
