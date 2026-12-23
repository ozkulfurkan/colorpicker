# Renk Reçetesi – Proje Kuralları

Bu depo, Özkul Termoplastik (Termoland) için geliştirilen **renk reçetesi uygulamasının** kodudur.
Uygulama; ayakkabı tabanı hammaddeleri (TPR, PVC mikrolayt, PVC airblow, TPU) için pigment
reçetelerini arşivler ve ileride hedef renge gram bazında reçete hesaplar.

- Ürün sahibi: Furkan (şirket sahibi). Günlük kararları **proje müdürü ajanı** onun yerine verir.
- Platformlar: **iOS ve Web**, tek kod tabanı: **Flutter**.
- Arayüz dili: **Türkçe**. Arayüz **çok basit** olacak (bkz. `docs/TASARIM.md`).
- Şartname: `docs/SARTNAME.md` · Yol haritası: `docs/YOL_HARITASI.md` · Durum: `docs/DURUM.md` · Kararlar: `docs/KARARLAR.md`

## Ekip (alt ajanlar: `.claude/agents/`)

| Rol | Ajan | Görevi |
| --- | --- | --- |
| Proje müdürü | `proje-muduru` | Sıradaki işi seçer, karar verir, işi dağıtır, kilometre taşını kapatır |
| Yazılımcı | `yazilimci` | Flutter uygulama kodu, veri katmanı, testler |
| Grafiker | `grafiker` | Ekran tasarımı, renk/tipografi, ikonlar, `docs/TASARIM.md` |
| UI tester | `ui-tester` | Ekran akışları, widget testleri, erişilebilirlik, sadelik kontrolü |
| Backend tester | `backend-tester` | Veri modeli, depolama, senkronizasyon, hesaplamaların doğruluğu |
| Siber tester | `siber-tester` | Güvenlik: gizli anahtarlar, yetki, girdi doğrulama, bağımlılıklar |

## Her çalışma oturumunun akışı

Bu proje zamanlanmış görevlerle arka planda ilerler. Her oturum bağımsızdır ve hafızası yoktur;
**tek hafıza bu depodaki dosyalardır.** Kullanım hakkı bitince oturum yarıda kesilebilir;
bir sonraki oturum `docs/DURUM.md` dosyasından kaldığı yerden devam eder.

1. `develop` dalına geç ve güncelle: `git fetch origin develop && git checkout develop && git pull`.
2. `docs/DURUM.md`, `docs/YOL_HARITASI.md` ve `docs/KARARLAR.md` dosyalarını oku.
3. Ortamı kontrol et (aşağıdaki "Ortam" bölümü).
4. **Proje müdürü** rolüyle sıradaki görevi seç. Yarım kalmış görev varsa önce onu bitir.
5. Görevi ilgili ajana ver (Agent aracı, `subagent_type` = ajan adı). Tipik sıra:
   grafiker (ekran ise) → yazılımcı → ilgili tester(lar).
6. Her görev bittiğinde, **hemen**:
   - Yol haritasında görevi işaretle, `docs/DURUM.md` dosyasını güncelle.
   - Küçük ve anlamlı bir commit at, `develop` dalına push et.
   Böylece oturum kesilse bile iş kaybolmaz.
7. Kilometre taşı bitince: üç tester tam tur yapar, bulgular düzeltilir, CI yeşil olur;
   proje müdürü `develop` → `main` PR'ı açar ve birleştirir.
8. Oturumun sonunda `docs/DURUM.md` içine kısa bir "son oturum" özeti yaz ve push et.

## Ortam

- Bu bulut ortamında Flutter kurulu olmayabilir ve `pub.dev` / `storage.googleapis.com` engelli olabilir.
  Önce `flutter --version` dene. Yoksa bir kez kurmayı dene (`git clone --depth 1 -b stable https://github.com/flutter/flutter ~/flutter`).
  Başarısız olursa vakit kaybetme: kodu yaz, **derleme ve testleri GitHub Actions'a bırak**
  (`.github/workflows/ci.yml`). Push sonrası `gh run list` / `gh run view` ile sonucu kontrol et;
  kırmızıysa düzelt.
- iOS derlemesi Mac ister: CI'daki `ios` işi elle tetiklenir (`gh workflow run ci.yml -f ios=true`),
  sadece kilometre taşı sonlarında çalıştır (macOS dakikaları pahalıdır).
- Ortamdaki engeller ve Furkan'dan gereken şeyler `docs/DURUM.md` içindeki "Furkan'dan beklenenler" listesine yazılır.

## Değişmez kurallar

- **Sadelik:** Her ekranda tek ana iş. Gereksiz menü, ayar, animasyon yok. Şüphedeysen daha basitini seç.
- **Kapsam:** Sadece `docs/YOL_HARITASI.md` içindeki aktif faz. Yapay zekâ asistanı ileride; şimdi yapılmaz.
- **Veri ayrımı:** Fotoğraftan çıkan renk değerleri ile cihazla ölçülen değerler ayrı alanlarda tutulur, asla karıştırılmaz.
- **Gizli bilgi yok:** API anahtarı, parola, Supabase anahtarı koda veya depoya girmez. `--dart-define` / ortam değişkeni kullanılır.
- **Ticari sır:** Gerçek reçete, pigment kodu, müşteri adı veya fotoğraf depoya, teste, günlüğe girmez. Testlerde uydurma veri kullanılır.
- **Servis rolü anahtarı** uygulamaya veya web çıktısına girmez.
- **Fotoğraf kovası özel kalır;** fotoğraf ya kimlikli indirilir ya da kısa süreli imzalı adresle açılır.
- **Oturum bilgisi** mobilde güvenli depoda (Keychain / Keystore) tutulur.
- **Dal:** Çalışma `develop` dalında. `main` dalına doğrudan push yok; sadece proje müdürünün PR birleştirmesi.
- **Commit mesajları Türkçe**, kısa ve açıklayıcı.
- **Testsiz kod birleşmez:** Her yeni ekran veya veri işlevi en az bir test ile gelir.
- **Furkan'a soru:** Sadece geri alınamaz veya para/hesap gerektiren konular (ör. ücretli servis açmak, App Store'a göndermek).
  Bunlar `docs/DURUM.md` → "Furkan'dan beklenenler" listesine yazılır; iş onları beklemeden başka görevle devam eder.
  Diğer bütün kararları proje müdürü verir ve `docs/KARARLAR.md` dosyasına tek satırla kaydeder.
