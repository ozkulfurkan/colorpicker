import type { Metadata } from "next";
import Link from "next/link";
import { notFound } from "next/navigation";
import { z } from "zod";
import { requireUser, HttpError } from "@/server/auth/dal";
import { can } from "@/server/auth/permissions";
import { getColorDetail } from "@/server/services/colors";
import { listPigments } from "@/server/services/pigments";
import { WARNING_LABELS_TR, type EstimateWarning } from "@/modules/image-color";
import { PageHeader } from "@/components/layout/page-header";
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import { Badge } from "@/components/ui/badge";
import { Table, TBody, TD, TH, THead, TR } from "@/components/ui/table";
import { BatchScaler } from "@/components/formulation/batch-scaler";
import { formatDateTime, formatNumber } from "@/lib/utils";
import { AddVersion, ReplacePhoto } from "./color-actions";

export const metadata: Metadata = { title: "Renk Detayı" };

const APPROVAL: Record<string, { label: string; variant: "success" | "warning" | "muted" | "destructive" | "default" }> = {
  approved: { label: "Onaylı (üretim)", variant: "success" },
  draft: { label: "Taslak", variant: "muted" },
  experimental: { label: "Deneysel", variant: "warning" },
  pending_approval: { label: "Onay bekliyor", variant: "warning" },
  rejected: { label: "Reddedildi", variant: "destructive" },
  superseded: { label: "Eski versiyon", variant: "muted" },
};
const PROVENANCE: Record<string, string> = {
  historical_paper: "Kağıt kayıttan",
  historical_digital: "Dijital arşivden",
  manual: "Manuel giriş",
  candidate_engine: "Aday motoru",
  lab_trial: "Lab denemesi",
};

export default async function ColorDetailPage({ params }: PageProps<"/colors/[id]">) {
  const user = await requireUser();
  const id = z.string().uuid().safeParse((await params).id);
  if (!id.success) notFound();
  let detail;
  try {
    detail = await getColorDetail(user, id.data);
  } catch (e) {
    if (e instanceof HttpError && e.status === 404) notFound();
    throw e;
  }
  const { color, polymerCode, photoMeasurement, formulations } = detail;
  const pigments = (await listPigments(user)).filter((p) => p.isActive).map((p) => ({ id: p.id, code: p.code, name: p.name }));
  const raw = (photoMeasurement?.rawPayload ?? {}) as {
    sampleRoi?: { x: number; y: number; w: number; h: number };
    uniformityDeltaE00?: number;
    warnings?: EstimateWarning[];
    photoSetup?: string;
    algorithmVersion?: string;
  };
  const versions = formulations.flatMap((f) => f.versions.map((v) => ({ ...v, formulationCode: f.code })));
  const latest = versions[0];
  const writable = can(user.role, "data:write");

  return (
    <>
      <PageHeader
        title={`${color.code} · ${color.name}`}
        subtitle={[polymerCode, color.internalReference, color.customerReference].filter(Boolean).join(" · ")}
        actions={
          <Link href="/colors" className="text-sm text-primary underline-offset-4 hover:underline">
            ← Renk kütüphanesi
          </Link>
        }
      />
      <div className="grid gap-5 xl:grid-cols-[minmax(0,2fr)_minmax(0,3fr)]">
        <Card>
          <CardHeader>
            <CardTitle>Kartela fotoğrafı ve renk tahmini</CardTitle>
            <CardDescription>Fotoğraf tahmini spektrofotometre ölçümü değildir.</CardDescription>
          </CardHeader>
          <CardContent className="flex flex-col gap-4">
            {photoMeasurement?.mediaAssetId ? (
              <div className="relative overflow-hidden rounded-md border">
                {/* eslint-disable-next-line @next/next/no-img-element -- authenticated private media */}
                <img src={`/api/v1/media/${photoMeasurement.mediaAssetId}`} alt={`${color.code} kartela`} className="block h-auto w-full" />
                {raw.sampleRoi && (
                  <div
                    className="pointer-events-none absolute border-2 border-emerald-400"
                    style={{
                      left: `${raw.sampleRoi.x * 100}%`,
                      top: `${raw.sampleRoi.y * 100}%`,
                      width: `${raw.sampleRoi.w * 100}%`,
                      height: `${raw.sampleRoi.h * 100}%`,
                    }}
                  />
                )}
              </div>
            ) : (
              <p className="text-sm text-muted-foreground">Henüz fotoğraf yok.</p>
            )}
            {color.photoL !== null && (
              <div className="flex gap-4 rounded-md border bg-muted/40 p-3 text-sm">
                <div className="size-16 shrink-0 rounded-md border" style={{ background: color.swatchHex ?? undefined }} />
                <div className="flex flex-col gap-0.5">
                  <div className="font-medium">
                    Fotoğraf tahmini: L* {color.photoL.toFixed(1)} · a* {color.photoA!.toFixed(1)} · b* {color.photoB!.toFixed(1)}
                  </div>
                  <div className="text-muted-foreground">
                    Çekim düzeni: {color.photoSetup}
                    {raw.uniformityDeltaE00 !== undefined && ` · homojenlik ΔE00 ${raw.uniformityDeltaE00.toFixed(2)}`}
                  </div>
                  {raw.warnings?.map((w) => (
                    <div key={w} className="text-warning">⚠ {WARNING_LABELS_TR[w] ?? w}</div>
                  ))}
                  {photoMeasurement?.measuredAt && (
                    <div className="text-xs text-muted-foreground">
                      {formatDateTime(photoMeasurement.measuredAt)} · algoritma v{raw.algorithmVersion}
                    </div>
                  )}
                </div>
              </div>
            )}
            {color.refL !== null ? (
              <div className="text-sm">
                <Badge>Spektro</Badge> L* {color.refL.toFixed(2)} · a* {color.refA!.toFixed(2)} · b* {color.refB!.toFixed(2)}
              </div>
            ) : (
              <p className="text-xs text-muted-foreground">Spektrofotometre ölçümü yok.</p>
            )}
            {writable && <ReplacePhoto colorId={color.id} hasPhoto={color.photoL !== null} defaultPhotoSetup={color.photoSetup} />}
          </CardContent>
        </Card>

        <div className="flex flex-col gap-5">
          <Card>
            <CardHeader>
              <div className="flex flex-wrap items-center gap-2">
                <CardTitle>Formül</CardTitle>
                {latest && (
                  <>
                    <Badge variant="outline">
                      {latest.formulationCode} · v{latest.versionNumber}
                    </Badge>
                    <Badge variant={APPROVAL[latest.approvalStatus]?.variant ?? "muted"}>
                      {APPROVAL[latest.approvalStatus]?.label ?? latest.approvalStatus}
                    </Badge>
                    <Badge variant="muted">{PROVENANCE[latest.provenance] ?? latest.provenance}</Badge>
                  </>
                )}
              </div>
              {latest && (
                <CardDescription>
                  Kayıt: {formatNumber(latest.referenceBaseKg)} kg baz polimer için girildi · {latest.authorName ?? "—"} ·{" "}
                  {formatDateTime(latest.createdAt)}
                </CardDescription>
              )}
            </CardHeader>
            <CardContent className="flex flex-col gap-4">
              {latest ? (
                <>
                  <BatchScaler
                    initialKg={latest.referenceBaseKg}
                    ingredients={latest.ingredients.map((i) => ({
                      pigmentId: i.pigmentId,
                      pigmentCode: i.pigmentCode,
                      pigmentName: i.pigmentName,
                      dosageGPerKgBase: i.dosageGPerKgBase,
                    }))}
                  />
                  <CostLine snapshot={latest.costSnapshot} />
                  {latest.productionNotes && <p className="text-sm">{latest.productionNotes}</p>}
                </>
              ) : (
                <p className="text-sm text-muted-foreground">Bu renk için henüz formül girilmedi.</p>
              )}
              {writable && <AddVersion colorId={color.id} pigments={pigments} canApprove={can(user.role, "formulation:approve")} hasVersions={!!latest} />}
            </CardContent>
          </Card>

          {versions.length > 1 && (
            <Card>
              <CardHeader>
                <CardTitle>Versiyon geçmişi</CardTitle>
                <CardDescription>Eski versiyonlar hiçbir zaman silinmez veya değiştirilmez.</CardDescription>
              </CardHeader>
              <CardContent>
                <Table>
                  <THead>
                    <TR>
                      <TH>Versiyon</TH>
                      <TH>Durum</TH>
                      <TH>Pigmentler (g / kg baz)</TH>
                      <TH>Tarih</TH>
                    </TR>
                  </THead>
                  <TBody>
                    {versions.map((v) => (
                      <TR key={v.id}>
                        <TD className="font-mono">v{v.versionNumber}</TD>
                        <TD>
                          <Badge variant={APPROVAL[v.approvalStatus]?.variant ?? "muted"}>{APPROVAL[v.approvalStatus]?.label ?? v.approvalStatus}</Badge>
                        </TD>
                        <TD className="text-xs">
                          {v.ingredients.map((i) => `${i.pigmentCode}: ${formatNumber(i.dosageGPerKgBase, 3)}`).join(" · ")}
                        </TD>
                        <TD className="text-xs text-muted-foreground">{formatDateTime(v.createdAt)}</TD>
                      </TR>
                    ))}
                  </TBody>
                </Table>
              </CardContent>
            </Card>
          )}
        </div>
      </div>
    </>
  );
}

function CostLine({ snapshot }: { snapshot: { complete: boolean; totalPerKgBase: number | null; currency: string } | null }) {
  if (!snapshot) return null;
  if (!snapshot.complete || snapshot.totalPerKgBase === null) {
    return <p className="text-xs text-muted-foreground">Maliyet: bazı pigmentlerin fiyatı girilmemiş – hesaplanamadı.</p>;
  }
  return (
    <p className="text-sm">
      Pigment maliyeti: <b>{formatNumber(snapshot.totalPerKgBase, 4)} {snapshot.currency}</b> / kg baz polimer (kayıt anındaki fiyatlarla)
    </p>
  );
}
