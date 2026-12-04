import { ModulePlaceholder } from "@/components/layout/module-placeholder";
export const metadata = { title: "Formülasyonlar" };
export default function Page() {
  return (
    <ModulePlaceholder
      title="Formülasyonlar"
      subtitle="Versiyonlu pigment reçeteleri ve parti ölçekleme."
      phase="Faz 2"
      features={[
        "Formülasyon oluşturma (her değişiklik yeni versiyon)",
        "Versiyon geçmişi – eski kayıtlar asla silinmez",
        "1 / 5 / 10 / 25 / 100 / 500 kg ve özel parti ölçekleme",
        "Baz polimer ve toplam parti ağırlığı ayrımı",
        "Formülasyon karşılaştırma",
        "Maliyet hesabı (fiyat anlık görüntüsü ile)",
      ]}
    />
  );
}
