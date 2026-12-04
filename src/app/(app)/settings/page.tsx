import type { Metadata } from "next";
import { asc, eq } from "drizzle-orm";
import { requireUser } from "@/server/auth/dal";
import { can } from "@/server/auth/permissions";
import { db, schema } from "@/server/db/client";
import { env, isAiConfigured, isStorageConfigured } from "@/lib/env";
import { monthlyTokenUsage } from "@/server/ai/ai-service";
import { PageHeader } from "@/components/layout/page-header";
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import { Badge } from "@/components/ui/badge";
import { Table, TBody, TD, TH, THead, TR } from "@/components/ui/table";
import { formatNumber } from "@/lib/utils";
import { AiTestButton } from "./ai-test-button";

export const metadata: Metadata = { title: "Ayarlar" };

export default async function SettingsPage() {
  const user = await requireUser();
  const [polymers, tokens] = await Promise.all([
    db()
      .select()
      .from(schema.polymerTypes)
      .where(eq(schema.polymerTypes.companyId, user.companyId))
      .orderBy(asc(schema.polymerTypes.code)),
    monthlyTokenUsage(user.companyId),
  ]);
  const aiOk = isAiConfigured();
  const storageOk = isStorageConfigured();
  const limit = env().AI_MONTHLY_TOKEN_LIMIT;

  return (
    <>
      <PageHeader title="Ayarlar" subtitle="Sistem durumu, ürün tipleri ve uygulama yapılandırması." />
      <div className="grid gap-4 lg:grid-cols-2">
        <Card>
          <CardHeader>
            <CardTitle>Sistem Durumu</CardTitle>
            <CardDescription>API anahtarları yalnızca sunucuda tutulur ve tarayıcıya gönderilmez.</CardDescription>
          </CardHeader>
          <CardContent className="flex flex-col gap-3 text-sm">
            <StatusRow label="Veritabanı (PostgreSQL)" ok detail="Bağlı" />
            <StatusRow
              label="AI Sağlayıcı (Anthropic Claude)"
              ok={aiOk}
              detail={aiOk ? `Model: ${env().AI_MODEL}` : "ANTHROPIC_API_KEY tanımlı değil"}
            />
            <StatusRow
              label="Dosya Depolama (S3 uyumlu)"
              ok={storageOk}
              detail={storageOk ? `Bucket: ${env().S3_BUCKET}` : "Faz 2 için gerekli (fotoğraf/doküman)"}
            />
            <div className="flex items-center justify-between border-t pt-3">
              <span className="text-muted-foreground">Bu ay kullanılan AI token</span>
              <span className="font-medium">
                {formatNumber(tokens)}
                {limit ? ` / ${formatNumber(limit)}` : ""}
              </span>
            </div>
            {aiOk && can(user.role, "settings:write") && <AiTestButton />}
          </CardContent>
        </Card>

        <Card>
          <CardHeader>
            <CardTitle>Ürün Tipleri (Polimerler)</CardTitle>
            <CardDescription>
              Formülasyonlar polimer kategorileri arasında otomatik olarak aktarılmaz.
            </CardDescription>
          </CardHeader>
          <CardContent>
            <Table>
              <THead>
                <TR>
                  <TH>Kod</TH>
                  <TH>Ad</TH>
                  <TH>Durum</TH>
                </TR>
              </THead>
              <TBody>
                {polymers.map((p) => (
                  <TR key={p.id}>
                    <TD className="font-mono font-medium">{p.code}</TD>
                    <TD>{p.name}</TD>
                    <TD>{p.isActive ? <Badge variant="success">Aktif</Badge> : <Badge variant="muted">Pasif</Badge>}</TD>
                  </TR>
                ))}
              </TBody>
            </Table>
          </CardContent>
        </Card>
      </div>
    </>
  );
}

function StatusRow({ label, ok, detail }: { label: string; ok: boolean; detail: string }) {
  return (
    <div className="flex items-center justify-between gap-3">
      <div>
        <div className="font-medium">{label}</div>
        <div className="text-xs text-muted-foreground">{detail}</div>
      </div>
      {ok ? <Badge variant="success">Hazır</Badge> : <Badge variant="warning">Yapılandırılmadı</Badge>}
    </div>
  );
}
