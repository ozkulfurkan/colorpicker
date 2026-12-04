"use client";

import Link from "next/link";
import { useState } from "react";
import { Loader2, Search } from "lucide-react";
import { Button } from "@/components/ui/button";
import { Badge } from "@/components/ui/badge";
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import { Field } from "@/components/ui/field";
import { Select } from "@/components/ui/select";
import { PhotoAnalyzer, type PhotoSelection } from "@/components/photo/photo-analyzer";
import { PhotoGuide } from "@/components/photo/photo-guide";
import { api } from "@/lib/api-client";
import { describeDeltaE00 } from "@/modules/color-science/search";
import { formatNumber } from "@/lib/utils";

interface Result {
  target: { lab: { L: number; a: number; b: number }; hex: string; uniformityDeltaE00: number; warnings: string[] };
  results: {
    colorId: string;
    code: string;
    name: string;
    polymerCode: string | null;
    swatchHex: string | null;
    deltaE00: number;
    components: { dL: number; dC: number; dH: number };
    sameCategory: boolean;
    samePhotoSetup: boolean | null;
    latestFormulation: {
      versionNumber: number;
      approvalStatus: string;
      ingredients: { pigmentCode: string; pigmentName: string; dosageGPerKgBase: number }[];
    } | null;
  }[];
  searchedCount: number;
  disclaimer: string;
}

function direction(c: { dL: number; dC: number; dH: number }) {
  // Components are reference − target; describe what the reference card looks like relative to the sample.
  const parts: string[] = [];
  if (Math.abs(c.dL) >= 0.5) parts.push(c.dL > 0 ? "daha açık" : "daha koyu");
  if (Math.abs(c.dC) >= 0.5) parts.push(c.dC > 0 ? "daha canlı" : "daha mat");
  if (Math.abs(c.dH) >= 0.5) parts.push("ton farkı var");
  return parts.length ? `Kartela numuneye göre ${parts.join(", ")}` : "Çok yakın";
}

export function PhotoMatch({ polymers, defaultPhotoSetup }: { polymers: { id: string; code: string; name: string }[]; defaultPhotoSetup: string | null }) {
  const [sel, setSel] = useState<PhotoSelection | null>(null);
  const [polymerTypeId, setPolymer] = useState(polymers[0]?.id ?? "");
  const [includeOthers, setIncludeOthers] = useState(false);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [res, setRes] = useState<Result | null>(null);

  async function search() {
    if (!sel) return;
    setBusy(true);
    setError(null);
    try {
      setRes(
        await api<Result>("/api/v1/matching/photo-similar", {
          body: {
            mediaAssetId: sel.mediaAssetId,
            sampleRoi: sel.sampleRoi,
            reference: sel.reference,
            photoSetup: sel.photoSetup,
            polymerTypeId,
            includeOtherPolymers: includeOthers,
          },
        }),
      );
    } catch (e) {
      setError((e as Error).message);
    } finally {
      setBusy(false);
    }
  }

  return (
    <div className="flex flex-col gap-5">
      <Card className="max-w-4xl">
        <CardHeader>
          <CardTitle>1. Müşteri numunesi fotoğrafı</CardTitle>
          <CardDescription>Kartelalarınızla aynı çekim düzeninde çekin.</CardDescription>
        </CardHeader>
        <CardContent className="flex flex-col gap-4">
          <PhotoGuide />
          <PhotoAnalyzer onChange={(s) => { setSel(s); setRes(null); }} submitLabel="Numune rengini tahmin et" defaultPhotoSetup={defaultPhotoSetup} />
        </CardContent>
      </Card>

      <Card className="max-w-4xl">
        <CardHeader>
          <CardTitle>2. Benzer kartelaları bul</CardTitle>
        </CardHeader>
        <CardContent className="flex flex-col gap-4">
          <div className="grid gap-3 sm:grid-cols-2">
            <Field label="Üretilecek polimer">
              <Select value={polymerTypeId} onChange={(e) => setPolymer(e.target.value)}>
                {polymers.map((p) => (
                  <option key={p.id} value={p.id}>{p.name}</option>
                ))}
              </Select>
            </Field>
            <label className="flex items-center gap-2 self-end pb-2 text-sm">
              <input type="checkbox" checked={includeOthers} onChange={(e) => setIncludeOthers(e.target.checked)} />
              Diğer polimerleri de göster (yalnızca görsel karşılaştırma)
            </label>
          </div>
          {error && <p className="text-sm text-destructive">{error}</p>}
          <div>
            <Button disabled={!sel || busy} onClick={search}>
              {busy ? <Loader2 className="animate-spin" /> : <Search />} En yakın 5 kartelayı bul
            </Button>
          </div>
        </CardContent>
      </Card>

      {res && (
        <Card>
          <CardHeader>
            <CardTitle>Sonuçlar</CardTitle>
            <CardDescription>
              {res.searchedCount} fotoğraflı kartela arasında arandı. {res.disclaimer}
            </CardDescription>
          </CardHeader>
          <CardContent className="flex flex-col gap-3">
            {res.results.length === 0 && (
              <p className="text-sm text-muted-foreground">Bu polimerde fotoğrafı olan kartela bulunamadı.</p>
            )}
            {res.results.map((r, i) => {
              const d = describeDeltaE00(r.deltaE00);
              return (
                <div key={r.colorId} className="flex flex-col gap-3 rounded-md border p-3 md:flex-row md:items-start">
                  <div className="flex shrink-0 overflow-hidden rounded-md border" title="Sol: numune · Sağ: kartela">
                    <div className="h-16 w-16" style={{ background: res.target.hex }} />
                    <div className="h-16 w-16" style={{ background: r.swatchHex ?? "#ccc" }} />
                  </div>
                  <div className="flex min-w-0 flex-1 flex-col gap-1 text-sm">
                    <div className="flex flex-wrap items-center gap-2">
                      <span className="text-muted-foreground">#{i + 1}</span>
                      <Link href={`/colors/${r.colorId}`} className="font-mono font-semibold text-primary hover:underline">{r.code}</Link>
                      <span>{r.name}</span>
                      {r.polymerCode && <Badge variant="outline">{r.polymerCode}</Badge>}
                      {!r.sameCategory && <Badge variant="warning">Farklı polimer – formül aktarılmaz</Badge>}
                      {r.samePhotoSetup === false && <Badge variant="warning">Farklı çekim düzeni</Badge>}
                    </div>
                    <div>
                      ΔE00 (fotoğraf) <b>{r.deltaE00.toFixed(2)}</b> · {d.labelTr} · {direction(r.components)}
                    </div>
                    {r.latestFormulation ? (
                      <div className="text-xs text-muted-foreground">
                        Formül v{r.latestFormulation.versionNumber} (g/kg baz):{" "}
                        {r.latestFormulation.ingredients.map((x) => `${x.pigmentCode} ${formatNumber(x.dosageGPerKgBase, 3)}`).join(" · ")}
                      </div>
                    ) : r.sameCategory ? (
                      <div className="text-xs text-muted-foreground">Formül kaydı yok.</div>
                    ) : null}
                  </div>
                </div>
              );
            })}
          </CardContent>
        </Card>
      )}
    </div>
  );
}
