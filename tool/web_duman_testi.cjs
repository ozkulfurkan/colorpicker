// Web derlemesi duman testi (B-212, K8): build/web gerçek bir tarayıcıda
// açılır ve ilk ekranın İçerik Güvenlik Politikası (CSP) ihlali, sayfa
// hatası ya da eksik dosya olmadan açıldığı denetlenir.
//
// K8'den sonra uygulama veriye ancak oturumla ulaşır; bu yüzden test veri
// yazmaz. Beklenen ilk ekran:
//   DUMAN_BEKLENEN=giris  → giriş ekranı (derlemede Supabase ayarları var)
//   DUMAN_BEKLENEN=eksik  → "Yapılandırma eksik" (ayar yok: PR, fork, develop)
//   boş                   → ikisinden biri
// Drift web dosyaları (drift_worker.js, sqlite3.wasm) taşıma bitene kadar
// derlemede kalır; sunulabildikleri (200) ayrıca denetlenir.
//
// CI'da web derlemesinden sonra çalışır. Çalıştırma: tool/web_duman_testi.sh (README).
// Doğrudan: NODE_PATH="$(npm root -g)" node tool/web_duman_testi.cjs <adres>
//
// Ortam değişkenleri:
//   CHROME_YOLU     Playwright'ın kendi Chromium'u yoksa kullanılacak tarayıcı
//                   (ör. /usr/bin/google-chrome).
//   DUMAN_BEKLENEN  giris | eksik (yukarıda).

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
const EKRANLAR = {
  giris: { ad: 'Giriş ekranı', metin: 'Giriş yap' },
  eksik: { ad: '"Yapılandırma eksik" ekranı', metin: 'Yapılandırma eksik' },
};
const beklenen = (process.env.DUMAN_BEKLENEN || '').trim();
if (beklenen && !EKRANLAR[beklenen]) {
  console.error(`DUMAN_BEKLENEN geçersiz: ${beklenen} (giris | eksik)`);
  process.exit(2);
}
const adaylar = beklenen ? [EKRANLAR[beklenen]] : Object.values(EKRANLAR);

function adim(metin) {
  console.log(`• ${metin}`);
}

async function semantikAc(sayfa) {
  // Flutter web ekran okuyucu ağacını açar; metinler DOM'a gelir.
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

/// Adaylardan biri görünene kadar bekler; görüneni döndürür.
async function ekraniBekle(sayfa) {
  const bitis = Date.now() + ZAMAN;
  while (Date.now() < bitis) {
    const metin = await ekranMetni(sayfa);
    const bulunan = adaylar.find((e) => metin.includes(e.metin));
    if (bulunan) return bulunan;
    await sayfa.waitForTimeout(250);
  }
  throw new Error(
    `${adaylar.map((e) => e.ad).join(' ya da ')} görünmedi. Ekrandaki metin:\n` +
      (await ekranMetni(sayfa)),
  );
}

(async () => {
  const secenek = { args: ['--no-sandbox'] };
  if (process.env.CHROME_YOLU) secenek.executablePath = process.env.CHROME_YOLU;
  const tarayici = await chromium.launch(secenek);
  const baglam = await tarayici.newContext();
  // CSP ihlalleri hem konsola düşer hem bu olayla yakalanır.
  await baglam.addInitScript(() => {
    window.__cspIhlalleri = [];
    document.addEventListener('securitypolicyviolation', (o) => {
      window.__cspIhlalleri.push(`${o.violatedDirective} → ${o.blockedURI}`);
    });
  });
  const sayfa = await baglam.newPage();

  const hatalar = [];
  sayfa.on('pageerror', (e) => hatalar.push(`sayfa hatası: ${e.message}`));
  sayfa.on('console', (m) => {
    const metin = m.text();
    if (/Content Security Policy/i.test(metin)) {
      hatalar.push(`CSP: ${metin}`);
    } else if (m.type() === 'error' && !/Failed to load resource/.test(metin)) {
      hatalar.push(`konsol: ${metin}`);
    }
  });
  const eksikler = [];
  sayfa.on('response', (y) => {
    // Simge/favicon dışındaki 4xx/5xx yanıtlar hata.
    if (y.status() >= 400 && !/favicon|\/icons\//.test(y.url())) {
      eksikler.push(`${y.status()} ${y.url()}`);
    }
  });

  let basarili = false;
  try {
    adim('Uygulama açılıyor');
    await sayfa.goto(adres);
    await semantikAc(sayfa);
    const ekran = await ekraniBekle(sayfa);
    console.log(`  ilk ekran: ${ekran.ad}`);
    // Geç gelen ihlaller (ör. yazı tipi, worker) için kısa bekleme.
    await sayfa.waitForTimeout(1500);

    adim('CSP ihlali olmamalı');
    const ihlaller = await sayfa.evaluate(() => window.__cspIhlalleri || []);
    if (ihlaller.length) throw new Error(`CSP ihlalleri:\n${ihlaller.join('\n')}`);

    adim('Drift web dosyaları sunuluyor (taşıma için)');
    for (const dosya of ['drift_worker.js', 'sqlite3.wasm']) {
      const yanit = await fetch(`${adres}${dosya}`);
      if (yanit.status !== 200) throw new Error(`${dosya}: ${yanit.status}`);
    }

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
