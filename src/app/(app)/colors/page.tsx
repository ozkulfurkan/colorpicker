import type { Metadata } from "next";
import Link from "next/link";
import { Plus, Images } from "lucide-react";
import { requireUser } from "@/server/auth/dal";
import { listColors, listPolymerTypes } from "@/server/services/colors";
import { PageHeader } from "@/components/layout/page-header";
import { Button } from "@/components/ui/button";
import { Badge } from "@/components/ui/badge";
import { Input } from "@/components/ui/input";
import { Select } from "@/components/ui/select";
import { Card } from "@/components/ui/card";

export const metadata: Metadata = { title: "Renk Kütüphanesi" };

export default async function ColorsPage({ searchParams }: PageProps<"/colors">) {
  const user = await requireUser();
  const sp = await searchParams;
  const q = typeof sp.q === "string" ? sp.q : undefined;
  const polymerTypeId = typeof sp.polymer === "string" && sp.polymer ? sp.polymer : undefined;
  const [colors, polymers] = await Promise.all([listColors(user, { q, polymerTypeId }), listPolymerTypes(user.companyId)]);

  return (
    <>
      <PageHeader
        title="Renk Kütüphanesi"
        subtitle={`${colors.length} renk`}
        actions={
          <div className="flex gap-2">
            <Button asChild variant="outline">
              <Link href="/colors/photos">
                <Images /> Toplu fotoğraf yükle
              </Link>
            </Button>
            <Button asChild>
              <Link href="/colors/new">
                <Plus /> Yeni renk
              </Link>
            </Button>
          </div>
        }
      />
      <form className="mb-5 flex flex-wrap gap-2">
        <Input name="q" defaultValue={q} placeholder="Kod, ad veya müşteri ara…" className="max-w-xs" />
        <Select name="polymer" defaultValue={polymerTypeId ?? ""} className="w-40">
          <option value="">Tüm polimerler</option>
          {polymers.map((p) => (
            <option key={p.id} value={p.id}>
              {p.code}
            </option>
          ))}
        </Select>
        <Button type="submit" variant="outline">
          Filtrele
        </Button>
      </form>

      {colors.length === 0 ? (
        <Card className="p-8 text-center text-sm text-muted-foreground">
          Henüz renk yok. <Link href="/colors/new" className="text-primary underline">İlk kartelayı ekleyin</Link> – fotoğrafı ve formülü ile birlikte.
        </Card>
      ) : (
        <div className="grid grid-cols-2 gap-3 sm:grid-cols-3 lg:grid-cols-4 xl:grid-cols-6">
          {colors.map((c) => (
            <Link key={c.id} href={`/colors/${c.id}`} className="group overflow-hidden rounded-lg border bg-card transition-shadow hover:shadow-md">
              <div
                className="flex h-24 items-end justify-end p-1.5"
                style={{ background: c.swatchHex ?? "repeating-linear-gradient(45deg,#eef0f3,#eef0f3 8px,#e4e7eb 8px,#e4e7eb 16px)" }}
              >
                {!c.swatchHex && <span className="rounded bg-white/80 px-1 text-[10px] text-muted-foreground">renk verisi yok</span>}
              </div>
              <div className="flex flex-col gap-1 p-3">
                <div className="flex items-center justify-between gap-2">
                  <span className="font-mono text-sm font-semibold">{c.code}</span>
                  {c.polymerCode && <Badge variant="outline">{c.polymerCode}</Badge>}
                </div>
                <div className="truncate text-sm">{c.name}</div>
                <div className="flex flex-wrap gap-1">
                  {c.formulationCount > 0 ? <Badge variant="success">Formül</Badge> : <Badge variant="warning">Formül yok</Badge>}
                  {c.photoL !== null && <Badge variant="muted">Foto</Badge>}
                  {c.refL !== null && <Badge variant="default">Spektro</Badge>}
                  {c.dataOrigin === "demo" && <Badge variant="destructive">Demo</Badge>}
                </div>
              </div>
            </Link>
          ))}
        </div>
      )}
    </>
  );
}
