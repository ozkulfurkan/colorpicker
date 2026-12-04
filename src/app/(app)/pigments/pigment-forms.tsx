"use client";

import { useRouter } from "next/navigation";
import { useState } from "react";
import { Plus } from "lucide-react";
import { Button } from "@/components/ui/button";
import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card";
import { Field } from "@/components/ui/field";
import { Input } from "@/components/ui/input";
import { Select } from "@/components/ui/select";
import { api } from "@/lib/api-client";

const num = (s: string) => (s.trim() === "" ? null : Number(s.replace(",", ".")));

export function NewPigment() {
  const router = useRouter();
  const [open, setOpen] = useState(false);
  const [f, setF] = useState({ code: "", name: "", type: "other", colourIndexName: "", manufacturer: "", supplier: "", price: "", currency: "TRY" });
  const [error, setError] = useState<string | null>(null);
  const set = (k: keyof typeof f) => (e: React.ChangeEvent<HTMLInputElement | HTMLSelectElement>) => setF({ ...f, [k]: e.target.value });

  if (!open) {
    return (
      <Button onClick={() => setOpen(true)}>
        <Plus /> Yeni pigment
      </Button>
    );
  }
  return (
    <Card className="max-w-4xl">
      <CardHeader>
        <CardTitle>Yeni pigment</CardTitle>
      </CardHeader>
      <CardContent className="flex flex-col gap-4">
        <div className="grid gap-3 sm:grid-cols-3">
          <Field label="Kod *"><Input value={f.code} onChange={set("code")} /></Field>
          <Field label="Ad *"><Input value={f.name} onChange={set("name")} /></Field>
          <Field label="Tip">
            <Select value={f.type} onChange={set("type")}>
              <option value="other">Diğer</option>
              <option value="organic">Organik</option>
              <option value="inorganic">İnorganik</option>
              <option value="carbon_black">Karbon siyahı</option>
              <option value="titanium_dioxide">Titanyum dioksit</option>
              <option value="effect">Efekt</option>
              <option value="dye">Boyarmadde</option>
            </Select>
          </Field>
          <Field label="Colour Index" hint="ör. PR 101"><Input value={f.colourIndexName} onChange={set("colourIndexName")} /></Field>
          <Field label="Üretici"><Input value={f.manufacturer} onChange={set("manufacturer")} /></Field>
          <Field label="Tedarikçi"><Input value={f.supplier} onChange={set("supplier")} /></Field>
          <Field label="Fiyat / kg (opsiyonel)"><Input inputMode="decimal" value={f.price} onChange={set("price")} /></Field>
          <Field label="Para birimi">
            <Select value={f.currency} onChange={set("currency")}>
              <option>TRY</option>
              <option>USD</option>
              <option>EUR</option>
            </Select>
          </Field>
        </div>
        {error && <p className="text-sm text-destructive">{error}</p>}
        <div className="flex gap-2">
          <Button
            disabled={!f.code.trim() || !f.name.trim()}
            onClick={async () => {
              setError(null);
              try {
                await api("/api/v1/pigments", {
                  body: {
                    code: f.code,
                    name: f.name,
                    type: f.type,
                    colourIndexName: f.colourIndexName || null,
                    manufacturer: f.manufacturer || null,
                    supplier: f.supplier || null,
                    pricePerKg: num(f.price),
                    currency: f.currency,
                  },
                });
                setOpen(false);
                setF({ ...f, code: "", name: "", colourIndexName: "", price: "" });
                router.refresh();
              } catch (e) {
                setError((e as Error).message);
              }
            }}
          >
            Kaydet
          </Button>
          <Button variant="ghost" onClick={() => setOpen(false)}>Vazgeç</Button>
        </div>
      </CardContent>
    </Card>
  );
}

export function PriceButton({ pigmentId }: { pigmentId: string }) {
  const router = useRouter();
  const [open, setOpen] = useState(false);
  const [price, setPrice] = useState("");
  const [currency, setCurrency] = useState("TRY");
  const [error, setError] = useState<string | null>(null);
  if (!open) return <Button size="sm" variant="ghost" onClick={() => setOpen(true)}>Fiyat gir</Button>;
  return (
    <div className="flex items-center justify-end gap-1">
      <Input className="h-8 w-24" inputMode="decimal" value={price} onChange={(e) => setPrice(e.target.value)} placeholder="Fiyat" />
      <Select className="h-8 w-20" value={currency} onChange={(e) => setCurrency(e.target.value)}>
        <option>TRY</option>
        <option>USD</option>
        <option>EUR</option>
      </Select>
      <Button
        size="sm"
        onClick={async () => {
          try {
            await api(`/api/v1/pigments/${pigmentId}/prices`, { body: { pricePerKg: num(price), currency } });
            setOpen(false);
            router.refresh();
          } catch (e) {
            setError((e as Error).message);
          }
        }}
      >
        Ekle
      </Button>
      {error && <span className="text-xs text-destructive">{error}</span>}
    </div>
  );
}
