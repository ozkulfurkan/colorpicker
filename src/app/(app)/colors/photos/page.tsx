import type { Metadata } from "next";
import { requireUser } from "@/server/auth/dal";
import { can } from "@/server/auth/permissions";
import { lastPhotoSetup, listColors, listPolymerTypes } from "@/server/services/colors";
import { PageHeader } from "@/components/layout/page-header";
import { BulkPhotos } from "./bulk-photos";

export const metadata: Metadata = { title: "Toplu Fotoğraf Yükleme" };

export default async function BulkPhotosPage() {
  const user = await requireUser();
  const [colors, polymers, setup] = await Promise.all([listColors(user), listPolymerTypes(user.companyId), lastPhotoSetup(user.companyId)]);
  return (
    <>
      <PageHeader
        title="Toplu Fotoğraf Yükleme"
        subtitle="Kartela fotoğraflarını dosya adındaki renk koduna göre (örn. 0139.jpg) renklere bağlayın. Kamera sabitse alanları bir kez işaretlemeniz yeterli."
      />
      <BulkPhotos
        polymers={polymers}
        colors={colors.map((c) => ({
          id: c.id,
          code: c.code,
          name: c.name,
          polymerTypeId: c.polymerTypeId,
          hasPhoto: c.photoL !== null,
          hasFormula: c.formulationCount > 0,
        }))}
        defaultPhotoSetup={setup}
        canWrite={can(user.role, "data:write")}
      />
    </>
  );
}
