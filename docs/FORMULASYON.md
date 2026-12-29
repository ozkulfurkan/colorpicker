# Formülasyon: hesap nasıl yapılıyor?

Bu belge "Renk formüle et" hesabını sade dille anlatır: neye dayanır, nasıl sınanır, nerede yanılır.

## Kısaca

1. Uygulama, cihazla ölçülmüş reçetelerinizden her pigmentin o bazda ışığı ne kadar **yuttuğunu** ve ne kadar **saçtığını** öğrenir.
2. İstenen renk için stoktaki pigmentlerin karışımlarını dener, rengi istenene en yakın olanları gram olarak yazar.
3. Ne kadar yanılabileceğini de kendi reçetelerinizle sınayıp yanına yazar.

Hesap telefonda ya da tarayıcıda yapılır. Reçeteler dış bir servise gönderilmez, gramları bir yapay zekâ sohbeti tahmin etmez.

## Neye dayanır

- Yalnız **geçerli cihaz ölçümü** olan reçetelere. Fotoğraftan çıkan renk bu hesaba hiç girmez.
- **Her bazın modeli ayrıdır.** TPR'den öğrenilen, PVC'de kullanılmaz.
- Hesap Ayarlar'daki varsayılan koşulda (ör. D65, 10°, SCI) yapılır. Dalga boyu verisi olan ölçüm başka ışığa çevrilebilir; yalnız L\*a\*b\*'i
  olan ve koşulu farklı ölçümler ile SCI/SCE'si farklı olanlar dışarıda kalır, kaç tane olduğu yazılır.
- "Modele katma" denilen ölçümler ve arşivlenmiş reçeteler girmez.

## Yöntem

- **İki sabitli Kubelka-Munk.** Her dalga boyunda her pigmentin bir yutma (K) ve bir saçma (S) sayısı vardır. Karışımınki, miktarlarla orantılı
  toplamdır; bazın kendisi de bir bileşendir. Sayılar eksi olamaz ve az veriyle abartılı çıkmasın diye yumuşatılır.
- **Yüzey düzeltmesi (Saunderson).** Işığın bir bölümü yüzeyden yansır. Birkaç düzeltme değeri denenir, sınamada en iyi sonucu veren kullanılır.
- **Tek pigmentli ve yalnız beyazla açılmış numuneler** daha ağır sayılır, çünkü pigmentin etkisini en açık onlar gösterir.
- **Dalga boyu yoksa** üç kanallı (L\*a\*b\*) kaba bir model kurulur ve ekranda "Düşük hassasiyet" yazar.
- **Yerel düzeltme.** Benzer reçetelerde modelin hep aynı yöne saptığı görülürse tahmin o kadar düzeltilir; yalnız sınamayı iyileştiriyorsa açılır.
- **Reçete arama.** Birden beşe kadar pigmentli karışımlar denenir. Yeni bir pigment ancak farkı en az 0,3 ΔE azaltıyorsa eklenir. Eşit
  sonuçlarda ucuz olan öne geçer. Stokta olmayan ve o bazda en az 2 reçetede görülmemiş pigment kullanılmaz.
- **Bilinen bölgede kalma.** Arama, renge en yakın ölçülmüş reçetelerin bileşimlerinden de başlar. Ölçülmüş reçetelere benzeyen bileşimler öne
  alınır; bir pigment (ör. beyaz) yalnız renge etkisi az diye atılmaz. Benzerlik azaldıkça beklenen fark büyütülür; çok azsa öneri verilmez.
- **Yuvarlama.** 1 g altı 0,01 g; 100 g altı 0,1 g; üstü 1 g. Fark yuvarlanmış gramlarla yeniden hesaplanır.

Aynı veri ve aynı istek her zaman aynı reçeteyi verir.

## Dürüst sınama

Her reçete sırayla dışarıda bırakılır, rengi yalnız kalanlardan tahmin edilir ve cihaz ölçümüyle karşılaştırılır. "Model durumu" ekranı baz başına
ortanca farkı, 10 reçetenin 9'unda en çok farkı ve ΔE 2 ve altı oranını, eski yaklaşık yöntemle yan yana gösterir.

Birbirinin neredeyse aynısı olan reçeteler (miktarları %10'dan az farklı) ve aynı hedefin denemeleri **bir reçete sayılır** ve birlikte dışarıda
bırakılır. Yoksa ikizi eğitimde kalan reçete olduğundan iyi görünürdü.

Seçeneğin yanındaki "Basınca beklenen fark" bu sınamadan gelir. "Tahmini fark" ise modelin kendi hesabıdır ve hep daha iyimserdir; karar verirken
beklenen farka bakın.

**Öneri verilmeyen durumlar:** bazda sınanabilen 12'den az farklı reçete varsa, ortanca fark 5 ΔE'den büyükse ya da bulunan bileşimler ölçülmüş
reçetelerinize çok uzaksa (beklenen fark 5'i geçiyorsa). O zaman en yakın ölçülmüş reçeteler gösterilir.

### Uydurma veriyle sonuçlar (otomatik testlerde)

| Veri | Yeni: ortanca / 10'da 9 / ΔE ≤ 2 | Eski yöntem |
| --- | --- | --- |
| 120 reçete, gürültüsüz | 0,10 / 0,30 / %100 | 1,92 / 5,32 / %53 |
| 300 reçete, tartım ve ölçüm hatalı | 0,29 / 0,53 / %100 | 1,51 / 3,87 / %65 |
| 150 reçete, yalnız L\*a\*b\* | 1,65 / 4,95 / %57 | 2,94 / 7,41 / %29 |

Önerinin kendisi de sınandı: uydurma dünyada 60 yeni renk için önerilen reçete "basılıp" yazılan üst sınırla karşılaştırıldı. Dalga boyu verisiyle
(60 reçete) 60 önerinin 59'u, yalnız L\*a\*b\* ile (150 reçete) 51 önerinin 50'si sınırın içinde kaldı; yalnız L\*a\*b\* ile 9 renkte öneri verilmedi.
Yalnız L\*a\*b\* ile sınırı aşan bir öneri çok aşabilir (ΔE 10'un üstü görüldü). Bu yüzden dalga boyu verisi önemlidir.

Ayrı bir programla, modelin fiziğine uymayan etkiler (yüksek dozda güç kaybı, %4 parti farkı, tartım ve cihaz hatası) eklenerek de sınandı
(2026-12-29, dalga boyu verisi, ayarda kullanılmayan 5 arşiv × 60 renk): ilk basımda ΔE 2 ve altı oranı 60 reçetelik arşivde %62'den %89'a, 120
reçetelikte %72'den %96'ya çıktı. Önceki sürüm açık renklerde beyazsız, birkaç gramlık reçete önerebiliyordu.

**Bu sayılar sizin için söz değildir.** Uydurma veri modelin varsaydığı fiziğe uyar; gerçek üretim uymaz. Gerçek başarı, kendi ölçümlerinizle dolan
"Model durumu" ekranında görülür. 300 reçetede model 1 saniyenin altında kurulur, arama saniyenin küçük bir bölümüdür (bilgisayarda ölçüldü).

## Tutmayan deneme nasıl düzeltilir

1. Model, denemenin gerçekten tartılan gramlarıyla ne beklediğini hesaplar.
2. Ölçülen renkle beklenen arasındaki sapma (dalga boyu başına, dönüştürülmüş
   ölçekte) o denemenin sapmasıdır ve düzeltme hesabına aynen eklenir. Böylece
   o günkü pigment gücü ve makine etkisi de hesaba girer.
3. **Aynı şarja ekleme:** her pigmentin miktarı eldekinden az olamaz. Tutmuyorsa
   şarj ham bazla seyreltilir (en çok 3 katına kadar); o da yetmezse "kurtarılamaz"
   denir. Bir pigment, geçmişteki en yüksek kullanımının üstüne çıkarılmaz.
4. **Yeni şarj:** tam reçete yeniden hesaplanır. Sapma, denemeyle
   ortak pigmentler ölçüsünde kullanılır. Stoktaki pigmentlerle denemeden iyisi
   bulunamazsa reçete önerilmez, bu söylenir.

Uydurma veride (pigment gücü sapmalı deneme): ilk deneme ΔE 4,6; yeni şarj 0,3; ekleme 0,3.
40 rastgele denemede ekleme 40'ında, yeni şarj 39'unda ΔE 2'nin altına indi. Yalnız
L\*a\*b\* ölçülmüş arşivde bu oranlar düşüktür (yaklaşık onda dokuz ve onda yedi). Gerçek
numunelerde sonuç ölçüm ve tartım hatasına bağlıdır; bu sayılar söz değildir.

## Yeni ölçümler modele nasıl girer

Her yeni ölçüm önce sınanır: eski ölçümlerdeki doğrulama hatası yüzde 10'dan ve
0,1'den fazla kötüleşirse uyumsuz ölçümler ayıklanıp "bekletilir", uyanlar alınır ve Model
durumu ekranı ile denemenin kendisinde haber verilir. Yönetici ölçümü düzeltir,
"modele katma" der (o zaman kalanlar yeniden denenir) ya da "yine de kat" ile kabul eder. Karar bulutta
`ayar` tablosunda `model:<baz>` anahtarıyla saklanır; bütün cihazlar aynı modeli kurar.

## Sınırlar

- Numunenin ışık geçirmediği varsayılır. İnce ya da yarı saydam numunede kalınlık ve zemin rengi etkiler; hesap bunu bilmez.
- Köpüklü bazlarda (Airblow, TR Light) yoğunluk rengi değiştirir. Yoğunluk kaydedilir ama hesaba katılmaz; numuneleri aynı yoğunlukta basın.
- Pişme süresi, sıcaklık ve pigment dağılımı hesapta yoktur. Partiden partiye oynama "beklenen fark"ın içinde görünür.
- Floresan, metalik ve sedefli pigmentlerde bu yöntem çalışmaz.
- Bugüne kadar kullanılmış miktarların çok dışına çıkılırsa tahmin zayıflar; ekranda uyarılır.
- Yüzey düzeltmesi ve yumuşatma aynı reçetelerle seçilir. Bu yüzden az veride sınama sonucu biraz iyimser olabilir.
- "Eski yaklaşık yöntem" sütunu: dışarıda bırakılan rengin yerine o yöntemin (en yakın 4 reçetenin karışımı) önereceği reçete ile gerçek reçetenin
  model üzerinden renk farkıdır; ikisi de basılıp ölçülmüş değildir.

## Doğruluğu artırmak için

1. Dalga boyu verisini (400–700 nm) girin; en büyük fark buradadır.
2. "Model durumu"nun saydığı pigmentlerden tek başına ya da yalnız beyazla birer numune basın.
3. Aynı pigmenti hep aynı miktarda değil, farklı miktarlarda kullanın.
4. Bütün ölçümleri aynı koşulda (ör. D65, 10°, SCI) ve kalın, opak numunede yapın.
