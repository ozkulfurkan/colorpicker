import { ModulePlaceholder } from "@/components/layout/module-placeholder";
export const metadata = { title: "Pigment Veritabanı" };
export default function Page() {
  return (
    <ModulePlaceholder
      title="Pigment Veritabanı"
      subtitle="Pigmentler, üretici bilgileri, maliyetler ve teknik dokümanlar."
      phase="Faz 2"
      features={[
        "Pigment listesi ve detayları",
        "Polimer uyumluluğu ve ısı dayanımı",
        "Fiyat geçmişi (eski formül maliyetleri değişmez)",
        "Teknik doküman yükleme",
        "Min/maks dozaj üretim kısıtları",
        "Masterbatch sistemlerine hazır yapı",
      ]}
    />
  );
}
