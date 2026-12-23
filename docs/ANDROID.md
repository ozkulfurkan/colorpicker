# Android

Uygulama iOS ve web ile aynı koddan derlenir. Paket adı iOS ile aynıdır:
`com.ozkultermoplastik.renkRecetesi`. Play'e ilk yüklemeden sonra değişemez.

## 1. Telefonda ne kullanılır

| İş | Nasıl | İzin |
| --- | --- | --- |
| Fotoğraf çekme | Telefonun kendi kamera uygulaması | Yok |
| Galeri | Sistem fotoğraf seçicisi | Yok |
| Yedek, şablon, ölçüm dosyası | Sistem dosya seçicisi | Yok |
| Paylaşma | Sistem paylaşım sayfası | Yok |
| Bulut | HTTPS | `INTERNET` |

## 2. Güvenlik

- Oturum Android Keystore ile şifreli saklanır (`GuvenliOturumSaklama`).
- `allowBackup="false"` ve `veri_aktarim_kurallari.xml`: oturum, reçete ve
  tercih dosyaları Google yedeğine de yeni telefona aktarmaya da girmez.
- Şifresiz bağlantı kapalıdır (`usesCleartextTraffic="false"`).
- Seçilen fotoğraf ve dosyaların geçici kopyası okununca silinir; açılışta
  uygulamanın önbelleği boşaltılır (`lib/core/dosya/gecici_kopya_io.dart`).
- `tool/android_bildirim_denetimi.sh` her derlemede birleşik bildirimi denetler;
  bir eklenti yeni izin getirirse derleme kırmızı olur.

## 3. İmza anahtarı (bir kez, Furkan)

Anahtarı yalnız siz oluşturur ve saklarsınız. Depoya, sohbete ya da e-postaya
koymayın.

1. Bilgisayarda Java kurulu olsun (Android Studio ile gelir). Terminalde:
   ```
   keytool -genkeypair -v -keystore yukleme.jks -storetype PKCS12 -alias yukleme \
     -keyalg RSA -keysize 4096 -validity 10000
   ```
   Uzun, yalnız harf ve rakamdan oluşan bir parola verin. `yukleme` adını değiştirmeyin.
2. `yukleme.jks` dosyasını ve parolayı iki ayrı yerde saklayın (ör. parola
   yöneticisi ve kasadaki bir USB bellek).
3. Dosyayı metne çevirin. Mac: `base64 -i yukleme.jks | pbcopy`.
   Windows PowerShell: `[Convert]::ToBase64String([IO.File]::ReadAllBytes("yukleme.jks")) | Set-Clipboard`.
4. GitHub → Settings → Environments → New environment: `google_play`.
   "Deployment branches" kısmında yalnız `main` seçin.
5. Bu ortama iki gizli ekleyin: `ANDROID_IMZA_B64` (panodaki metin) ve
   `ANDROID_IMZA_PAROLASI`. `SUPABASE_URL` ve `SUPABASE_ANON_KEY` zaten depo
   gizlisidir.

Play App Signing açık olduğu için bu yalnız yükleme anahtarıdır. Kaybolursa
Play Console'dan yenisi tanımlanabilir; uygulama kaybolmaz.

## 4. Google Play kapalı test

1. [Play Console](https://play.google.com/console) hesabı açın. Bir kez ödenen
   kayıt ücreti vardır; tutarı kayıt ekranında görünür. **Kuruluş** hesabı seçin.
   Şirket doğrulaması için D-U-N-S numarası istenir. Kasım 2023'ten sonra açılan
   **kişisel** hesaplarda yayına çıkmadan önce en az 12 kişiyle 14 gün kesintisiz
   kapalı test zorunludur
   ([Google açıklaması](https://support.google.com/googleplay/android-developer/answer/14151465)).
2. "Uygulama oluştur": ad Renk Reçetesi, dil Türkçe, uygulama, ücretsiz.
3. GitHub → Actions → Android → Run workflow → dal `main`, "imzalı" işaretli.
   Bitince `renk-recetesi-android` dosyasını indirin; ZIP içinden
   `app-release.aab` çıkar (1 gün sonra silinir; depo herkese açıkken indirdikten sonra çalıştırma sayfasından elle de silin).
4. Play Console → Test → Kapalı test → yeni kanal → yeni sürüm: AAB dosyasını
   yükleyin, Play App Signing'i kabul edin.
5. Test kullanıcılarının Gmail adreslerini listeye ekleyin ve katılım
   bağlantısını gönderin. Uygulamaya giriş için ayrıca uygulama içi hesap gerekir.
6. "Uygulama içeriği" formlarını doldurun: gizlilik politikası adresi, veri
   güvenliği (e-posta ve fotoğraf toplanır, aktarımda şifrelidir, paylaşılmaz),
   inceleme için bir **izleyici** deneme hesabı.

Her yeni sürümde yalnız 3. ve 4. adım yinelenir; sürüm numarası kendiliğinden artar.

## 5. Denetim

`.github/workflows/android.yml`: imzasız sürüm derlemesi, birleşik bildirim
denetimi ve küçük ekranlı öykünücüde `integration_test/` (hedef → 1. deneme →
ölçüm → düzeltme → 2. deneme → onay; güvenli oturum; geçici dosyalar). Aynı akış
`ci.yml` içindeki elle başlatılan `ios` işinde iPhone SE simülatöründe çalışır.
