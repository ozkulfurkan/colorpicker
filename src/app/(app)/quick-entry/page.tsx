import type { Metadata } from "next";
import { requireUser } from "@/server/auth/dal";
import { can } from "@/server/auth/permissions";
import { listPolymerTypes } from "@/server/services/colors";
import { listPigments } from "@/server/services/pigments";
import { PageHeader } from "@/components/layout/page-header";
import { QuickEntry } from "./quick-entry";

export const metadata: Metadata = { title: "Hızlı Veri Girişi" };

export default async function QuickEntryPage() {
  const user = await requireUser();
  const [polymers, pigments] = await Promise.all([listPolymerTypes(user.companyId), listPigments(user)]);
  return (
    <>
      <PageHeader
        title="Hızlı Veri Girişi"
        subtitle="Pigmentleri tanımlayın, renkleri tablo gibi yazın: her satır bir renk, her sütun bir pigmentin gramı. Excel'den kopyala-yapıştır desteklenir."
      />
      <QuickEntry
        polymers={polymers}
        pigments={pigments.filter((p) => p.isActive).map((p) => ({ id: p.id, code: p.code, name: p.name, price: p.latestPrice?.pricePerKg ?? null }))}
        canWrite={can(user.role, "data:write")}
        canApprove={can(user.role, "formulation:approve")}
        canPrice={can(user.role, "pigment:price:write")}
      />
    </>
  );
}
