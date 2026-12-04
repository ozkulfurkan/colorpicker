import type { Metadata } from "next";
import { requireUser } from "@/server/auth/dal";
import { can } from "@/server/auth/permissions";
import { listPigments } from "@/server/services/pigments";
import { PageHeader } from "@/components/layout/page-header";
import { Card, CardContent } from "@/components/ui/card";
import { Badge } from "@/components/ui/badge";
import { Table, TBody, TD, TH, THead, TR } from "@/components/ui/table";
import { formatNumber } from "@/lib/utils";
import { NewPigment, PriceButton } from "./pigment-forms";

export const metadata: Metadata = { title: "Pigment Veritabanı" };

const TYPE_LABEL: Record<string, string> = {
  organic: "Organik",
  inorganic: "İnorganik",
  carbon_black: "Karbon siyahı",
  titanium_dioxide: "Titanyum dioksit",
  effect: "Efekt",
  dye: "Boyarmadde",
  other: "Diğer",
};

export default async function PigmentsPage() {
  const user = await requireUser();
  const pigments = await listPigments(user);
  return (
    <>
      <PageHeader title="Pigment Veritabanı" subtitle={`${pigments.length} pigment · fiyatlar geçmişiyle saklanır`} />
      {can(user.role, "data:write") && <NewPigment />}
      <Card className="mt-5">
        <CardContent className="p-0">
          {pigments.length === 0 ? (
            <p className="p-6 text-sm text-muted-foreground">Henüz pigment yok. Formül girerken de “+ Yeni pigment ekle” ile oluşturabilirsiniz.</p>
          ) : (
            <Table>
              <THead>
                <TR>
                  <TH>Kod</TH>
                  <TH>Ad</TH>
                  <TH>Tip</TH>
                  <TH>Colour Index</TH>
                  <TH>Üretici / Tedarikçi</TH>
                  <TH className="text-right">Güncel fiyat / kg</TH>
                  <TH />
                </TR>
              </THead>
              <TBody>
                {pigments.map((p) => (
                  <TR key={p.id}>
                    <TD className="font-mono font-medium">{p.code}</TD>
                    <TD>
                      {p.name} {!p.isActive && <Badge variant="muted">Pasif</Badge>}
                    </TD>
                    <TD>{TYPE_LABEL[p.type] ?? p.type}</TD>
                    <TD>{p.colourIndexName ?? "—"}</TD>
                    <TD className="text-muted-foreground">{[p.manufacturer, p.supplier].filter(Boolean).join(" / ") || "—"}</TD>
                    <TD className="text-right">
                      {p.latestPrice ? `${formatNumber(p.latestPrice.pricePerKg, 2)} ${p.latestPrice.currency}` : <span className="text-muted-foreground">—</span>}
                    </TD>
                    <TD className="text-right">{can(user.role, "pigment:price:write") && <PriceButton pigmentId={p.id} />}</TD>
                  </TR>
                ))}
              </TBody>
            </Table>
          )}
        </CardContent>
      </Card>
    </>
  );
}
