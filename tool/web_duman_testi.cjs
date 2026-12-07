// Web derlemesi duman testi (B-212): build/web gerçek bir tarayıcıda açılır,
// Drift veritabanının worker (drift_worker.js + sqlite3.wasm) üzerinden
// açıldığı, yazıp okuduğu, sayfa yenilenince verinin kaldığı ve kod
// çakışmasının kullanıcıya doğru mesajla döndüğü denetlenir. Drift'in seçtiği
// depolama sharedIndexedDb olmalı (inMemory: yenilemede veri kaybolur) ve
// veritabanı IndexedDB'de bulunmalı (B-703).
//
// CI'da web derlemesinden sonra çalışır. Çalıştırma: tool/web_duman_testi.sh (README).
// Doğrudan: NODE_PATH="$(npm root -g)" node tool/web_duman_testi.cjs <adres>
//
// Ortam değişkenleri:
//   CHROME_YOLU  Playwright'ın kendi Chromium'u yoksa kullanılacak tarayıcı
//                (ör. /usr/bin/google-chrome).

'use strict';

// Önce tool/package.json ile sabitlenen playwright-core (CI: npm ci --prefix
// tool), yoksa genel kurulu playwright denenir.
let chromium;
for (const paket of ['playwright-core', 'playwright']) {
  try {
    ({ chromium } = require(paket));
    break;
  } catch (_) {
    // sıradakini dene
  }
}
if (!chromium) {
  console.error(
    'Playwright bulunamadı. Kurulum: npm ci --prefix tool (CHROME_YOLU ile) ' +
      'ya da npm i -g playwright && npx playwright install chromium.',
  );
  process.exit(2);
}

const adres = (process.argv[2] || 'http://127.0.0.1:8765/').replace(/\/?$/, '/');
const ZAMAN = 60000;

// Uygulamanın Türkçe metinleri (lib/core/l10n/metinler.dart).
const KOD_ZATEN_VAR = /kodu başka bir kayıtta .* kullanılıyor/;
const TOHUM_KODLARI = ['TPR', 'TPU', 'PVC-MIK', 'PVC-AIR', 'DIGER'];
// lib/core/veri/veritabani.dart → driftDatabase(name: ...).
const VERITABANI_ADI = 'renk_recetesi';
// Drift eksik tarayıcı özelliğinde seçimini konsola yazar:
// "Using WasmStorageImplementation.<tür> due to missing browser features".
const DEPOLAMA_DESENI = /WasmStorageImplementation\.(\w+)/;
const BEKLENEN_DEPOLAMA = 'sharedIndexedDb';

function adim(metin) {
  console.log(`• ${metin}`);
}

async function semantikAc(sayfa) {
  // Flutter web ekran okuyucu ağacını açar; metinler ve alanlar DOM'a gelir.
  await sayfa.waitForSelector('flt-semantics-placeholder', {
    state: 'attached',
    timeout: ZAMAN,
  });
  await sayfa.evaluate(() =>
    document.querySelector('flt-semantics-placeholder').click(),
  );
  await sayfa.waitForSelector('flt-semantics-host', {
    state: 'attached',
    timeout: ZAMAN,
  });
}

async function ekranMetni(sayfa) {
  return sayfa.evaluate(
    () => document.querySelector('flt-semantics-host')?.innerText || '',
  );
}

async function metniBekle(sayfa, desen, ad) {
  const bitis = Date.now() + ZAMAN;
  while (Date.now() < bitis) {
    const metin = await ekranMetni(sayfa);
    if (typeof desen === 'string' ? metin.includes(desen) : desen.test(metin)) {
      return metin;
    }
    await sayfa.waitForTimeout(250);
  }
  throw new Error(`${ad} görünmedi. Ekrandaki metin:\n${await ekranMetni(sayfa)}`);
}

/// Sayfayı baştan yükler (yenileme dahil).
async function ac(sayfa, yol) {
  await sayfa.goto(`${adres}#${yol}`);
  await sayfa.reload();
  await semantikAc(sayfa);
}

/// Aynı sayfada adres değiştirir (uygulama yeniden başlamaz).
async function git(sayfa, yol) {
  await sayfa.evaluate((y) => {
    window.location.hash = y;
  }, yol);
  await sayfa.waitForTimeout(500);
}

async function bazFormuDoldur(sayfa, kod, ad) {
  await git(sayfa, '/ayarlar/baz-malzemeler/yeni');
  const girdi = sayfa.locator('flt-semantics-host input');
  await girdi.nth(1).waitFor({ timeout: ZAMAN });
  // Odak alana geçmeden yazılan harfler kaybolmasın diye kısa bekleme.
  await girdi.nth(0).click();
  await sayfa.waitForTimeout(300);
  await sayfa.keyboard.type(kod);
  await girdi.nth(1).click();
  await sayfa.waitForTimeout(300);
  await sayfa.keyboard.type(ad);
  await sayfa.getByRole('button', { name: /^Tip/ }).click();
  await sayfa.getByRole('menuitem', { name: 'TPU' }).click();
  await sayfa.waitForTimeout(500);
  await sayfa.getByRole('button', { name: 'Kaydet' }).click();
}

(async () => {
  const secenek = { args: ['--no-sandbox'] };
  if (process.env.CHROME_YOLU) secenek.executablePath = process.env.CHROME_YOLU;
  const tarayici = await chromium.launch(secenek);
  // Yeni bağlam: boş IndexedDB, tohumlar ilk açılışta yazılır.
  const baglam = await tarayici.newContext();
  const sayfa = await baglam.newPage();

  const hatalar = [];
  const depolamalar = [];
  sayfa.on('pageerror', (e) => hatalar.push(`sayfa hatası: ${e.message}`));
  sayfa.on('console', (m) => {
    const secilen = DEPOLAMA_DESENI.exec(m.text());
    if (secilen) depolamalar.push(secilen[1]);
    if (m.type() === 'error' && !/Failed to load resource/.test(m.text())) {
      hatalar.push(`konsol: ${m.text()}`);
    }
  });
  const eksikler = [];
  sayfa.on('response', (y) => {
    // Simge/favicon dışındaki 4xx/5xx yanıtlar (worker ve wasm dahil) hata.
    if (y.status() >= 400 && !/favicon|\/icons\//.test(y.url())) {
      eksikler.push(`${y.status()} ${y.url()}`);
    }
  });

  let basarili = false;
  try {
    adim('Baz malzemeler açılıyor (Drift worker + tohumlar)');
    await ac(sayfa, '/ayarlar/baz-malzemeler');
    for (const kod of TOHUM_KODLARI) await metniBekle(sayfa, kod, `Tohum ${kod}`);

    adim('Depolama: Drift sharedIndexedDb seçmeli, veritabanı IndexedDB\'de');
    if (depolamalar.length === 0) {
      throw new Error('Drift depolama seçimini konsola yazmadı (WasmStorageImplementation).');
    }
    const yanlis = depolamalar.filter((d) => d !== BEKLENEN_DEPOLAMA);
    if (yanlis.length) {
      throw new Error(
        `Drift ${yanlis.join(', ')} seçti; beklenen ${BEKLENEN_DEPOLAMA} ` +
          '(inMemory ise yenilemede veri kaybolur).',
      );
    }
    const vtAdlari = await sayfa.evaluate(async () =>
      (await indexedDB.databases()).map((d) => d.name),
    );
    if (!vtAdlari.some((a) => a && a.includes(VERITABANI_ADI))) {
      throw new Error(
        `IndexedDB'de ${VERITABANI_ADI} yok. Bulunanlar: ${vtAdlari.join(', ') || '(boş)'}`,
      );
    }
    console.log(`  depolama: ${depolamalar[0]}, IndexedDB: ${vtAdlari.join(', ')}`);

    const kod = `DUMAN${Date.now() % 100000}`;
    adim(`Yeni baz malzeme ekleniyor (${kod})`);
    await bazFormuDoldur(sayfa, kod.toLowerCase(), 'Duman');
    // Kayıttan sonra listeye dönülür; kod büyük harfe çevrilmiş olmalı.
    await metniBekle(sayfa, `${kod}, Duman, TPU`, 'Listede yeni kayıt');

    adim('Sayfa yenileniyor: kayıt IndexedDB\'de kalmalı');
    await ac(sayfa, '/ayarlar/baz-malzemeler');
    await metniBekle(sayfa, kod, `Yenilemeden sonra ${kod}`);

    adim('Kod çakışması: aynı kodla ikinci kayıt reddedilmeli');
    await bazFormuDoldur(sayfa, kod, 'İkinci');
    await metniBekle(sayfa, KOD_ZATEN_VAR, 'Kod çakışması mesajı');

    if (eksikler.length) throw new Error(`Yüklenemeyen dosyalar:\n${eksikler.join('\n')}`);
    if (hatalar.length) throw new Error(`Tarayıcı hataları:\n${hatalar.join('\n')}`);
    basarili = true;
  } catch (e) {
    console.error(`\nDUMAN TESTİ BAŞARISIZ: ${e.message}`);
    await sayfa.screenshot({ path: 'build/web_duman_testi.png' }).catch(() => {});
    console.error('Ekran görüntüsü: build/web_duman_testi.png');
  } finally {
    await tarayici.close();
  }
  if (!basarili) process.exit(1);
  console.log('\nDuman testi geçti.');
})();
