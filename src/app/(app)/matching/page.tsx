import type { Metadata } from "next";
import { requireUser } from "@/server/auth/dal";
import { lastPhotoSetup, listPolymerTypes } from "@/server/services/colors";
import { PageHeader } from "@/components/layout/page-header";
import { PhotoMatch } from "./photo-match";

export const metadata: Metadata = { title: "Yeni Renk Eşleştirme" };

export default async function MatchingPage() {
  const user = await requireUser();
  const [polymers, setup] = await Promise.all([listPolymerTypes(user.companyId), lastPhotoSetup(user.companyId)]);
  return (
    <>
      <PageHeader
        title="Yeni Renk Eşleştirme"
        subtitle="Müşteri numunesinin fotoğrafından kütüphanedeki en yakın kartelaları ve formüllerini bulun."
      />
      <PhotoMatch polymers={polymers} defaultPhotoSetup={setup} />
    </>
  );
}
