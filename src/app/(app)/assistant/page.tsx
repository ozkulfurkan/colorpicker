import { ModulePlaceholder } from "@/components/layout/module-placeholder";
export const metadata = { title: "AI Renk Asistanı" };
export default function Page() {
  return (
    <ModulePlaceholder
      title="AI Renk Asistanı"
      subtitle="Claude tabanlı, Türkçe konuşan renk uzmanı asistan."
      phase="Faz 4"
      features={[
        "Doğal dil ile renk ve formülasyon sorguları",
        "Yalnızca kontrollü backend araçları üzerinden veri erişimi",
        "Miktarlar yalnızca deterministik hesaplardan gelir",
        "Tarihsel veri / hesap / tahmin / deney ayrımı",
        "Laboratuvar denemesi özetleri",
        "Kullanım takibi ve limitler",
      ]}
    />
  );
}
