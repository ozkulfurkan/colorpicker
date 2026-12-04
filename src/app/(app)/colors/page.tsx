import { ModulePlaceholder } from "@/components/layout/module-placeholder";
export const metadata = { title: "Renk Kütüphanesi" };
export default function Page() {
  return (
    <ModulePlaceholder
      title="Renk Kütüphanesi"
      subtitle="Mevcut renk kartlarınız, ölçümleri ve formülasyon geçmişi."
      phase="Faz 2"
      features={[
        "Renk ızgarası ve tablo görünümü",
        "Arama ve filtreler (polimer, durum, müşteri)",
        "Taslak / eksik kayıt desteği",
        "Renk detayı ve formülasyon geçmişi",
        "Fotoğraf ve renk örneği yükleme",
        "Excel içe/dışa aktarma",
      ]}
    />
  );
}
