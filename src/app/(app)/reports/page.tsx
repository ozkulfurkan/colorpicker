import { ModulePlaceholder } from "@/components/layout/module-placeholder";
export const metadata = { title: "Raporlar" };
export default function Page() {
  return (
    <ModulePlaceholder
      title="Raporlar"
      subtitle="Eşleştirme, formülasyon, maliyet ve deneme raporları."
      phase="Faz 6–8"
      features={[
        "Renk eşleştirme raporları",
        "Formülasyon raporları",
        "Pigment maliyet raporları",
        "Laboratuvar deneme raporları",
        "Tarihsel performans analizi",
      ]}
    />
  );
}
