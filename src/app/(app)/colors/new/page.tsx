import type { Metadata } from "next";
import { requireUser } from "@/server/auth/dal";
import { can } from "@/server/auth/permissions";
import { lastPhotoSetup, listPolymerTypes } from "@/server/services/colors";
import { listPigments } from "@/server/services/pigments";
import { PageHeader } from "@/components/layout/page-header";
import { NewColorForm } from "./new-color-form";

export const metadata: Metadata = { title: "Yeni Renk" };

export default async function NewColorPage() {
  const user = await requireUser();
  const [polymers, pigments, setup] = await Promise.all([listPolymerTypes(user.companyId), listPigments(user), lastPhotoSetup(user.companyId)]);
  return (
    <>
      <PageHeader title="Yeni Renk / Kartela" subtitle="Kartela fotoğrafı ve pigment formülü ile birlikte kaydedin. Eksik bilgiler daha sonra tamamlanabilir." />
      <NewColorForm
        polymers={polymers}
        pigments={pigments.filter((p) => p.isActive).map((p) => ({ id: p.id, code: p.code, name: p.name }))}
        canApprove={can(user.role, "formulation:approve")}
        defaultPhotoSetup={setup}
      />
    </>
  );
}
