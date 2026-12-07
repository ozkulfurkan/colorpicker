# Renk Reçetesi

Özkul Termoplastik için pigment renk reçetesi uygulaması (iOS + Web, Flutter).

- Proje kuralları ve ekip: [CLAUDE.md](CLAUDE.md)
- Şartname: [docs/SARTNAME.md](docs/SARTNAME.md)
- Yol haritası: [docs/YOL_HARITASI.md](docs/YOL_HARITASI.md)
- Güncel durum: [docs/DURUM.md](docs/DURUM.md)

Geliştirme `develop` dalında, Claude Code ekibi tarafından zamanlanmış oturumlarla yürütülür.

## Web duman testi (elle, CI'da değil)

`build/web` gerçek bir tarayıcıda açılır: Drift veritabanı worker (`drift_worker.js` + `sqlite3.wasm`) ile açılıyor mu,
baz malzeme tohumları listeleniyor mu, yeni kayıt yazılıp sayfa yenilenince (IndexedDB) kalıyor mu, aynı kodla ikinci
kayıt "kodu başka bir kayıtta … kullanılıyor" mesajıyla reddediliyor mu denetlenir.

```bash
npm i -g playwright && npx playwright install chromium   # bir kez (ya da CHROME_YOLU=/usr/bin/google-chrome)
tool/web_duman_testi.sh --derle                          # flutter build web + worker/wasm (SHA-256) + test
tool/web_duman_testi.sh                                  # mevcut build/web ile
```

Başarısızlıkta ekran görüntüsü `build/web_duman_testi.png`'ye yazılır.
