import { ModulePlaceholder } from "@/components/layout/module-placeholder";
export const metadata = { title: "Yeni Renk Eşleştirme" };
export default function Page() {
  return (
    <ModulePlaceholder
      title="Yeni Renk Eşleştirme"
      subtitle="Müşteri numunesinden aday formülasyonlara."
      phase="Faz 3–5"
      features={[
        "Müşteri talebi ve numune kaydı",
        "Hedef L*a*b* / spektral ölçüm girişi",
        "Aynı polimerde en yakın 5 renk (ΔE2000)",
        "Aday A / B / C ve ekonomik aday",
        "Doğrulama durumu ve belirsizlik bilgisi",
        "AI destekli açıklama",
      ]}
    />
  );
}
