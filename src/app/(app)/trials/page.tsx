import { ModulePlaceholder } from "@/components/layout/module-placeholder";
export const metadata = { title: "Laboratuvar Denemeleri" };
export default function Page() {
  return (
    <ModulePlaceholder
      title="Laboratuvar Denemeleri"
      subtitle="Deneme üretimi, ölçüm ve onay akışı."
      phase="Faz 6"
      features={[
        "Talep ve aday formülasyondan deneme oluşturma",
        "Gerçek pigment miktarları ve proses koşulları",
        "Sonuç fotoğrafı ve spektrofotometre ölçümü",
        "Hedefe göre ΔE2000",
        "Başarılı / başarısız işaretleme",
        "Üretim onayı yalnızca açık operatör onayı ile",
      ]}
    />
  );
}
