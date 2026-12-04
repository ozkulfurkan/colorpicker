"use client";

import { useRouter } from "next/navigation";
import { useState } from "react";
import { Loader2, Save } from "lucide-react";
import { Button } from "@/components/ui/button";
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import { Field } from "@/components/ui/field";
import { Input } from "@/components/ui/input";
import { Select } from "@/components/ui/select";
import { Textarea } from "@/components/ui/textarea";
import { PhotoAnalyzer, type PhotoSelection } from "@/components/photo/photo-analyzer";
import { PhotoGuide } from "@/components/photo/photo-guide";
import { emptyFormula, FormulaEditor, formulaPayload, type PigmentOption } from "@/components/formulation/formula-editor";
import { api } from "@/lib/api-client";

export function NewColorForm({
  polymers,
  pigments,
  canApprove,
  defaultPhotoSetup,
}: {
  defaultPhotoSetup: string | null;
  polymers: { id: string; code: string; name: string }[];
  pigments: PigmentOption[];
  canApprove: boolean;
}) {
  const router = useRouter();
  const [f, setF] = useState({
    code: "",
    name: "",
    polymerTypeId: polymers[0]?.id ?? "",
    origin: "historical" as "historical" | "new_production",
    customerReference: "",
    productionNotes: "",
    legacyFormulationRef: "",
  });
  const [photo, setPhoto] = useState<PhotoSelection | null>(null);
  const [withFormula, setWithFormula] = useState(true);
  const [formula, setFormula] = useState(emptyFormula());
  const [approval, setApproval] = useState<"draft" | "approved">(canApprove ? "approved" : "draft");
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const set = (k: keyof typeof f) => (e: React.ChangeEvent<HTMLInputElement | HTMLSelectElement | HTMLTextAreaElement>) =>
    setF({ ...f, [k]: e.target.value });

  async function submit(e: React.FormEvent) {
    e.preventDefault();
    setError(null);
    let formulationBody = null;
    if (withFormula) {
      const p = formulaPayload(formula);
      if (typeof p === "string") return setError(p);
      formulationBody = { ...p, approvalStatus: approval, provenance: f.origin === "historical" ? "historical_paper" : "manual" };
    }
    setSaving(true);
    try {
      const res = await api<{ id: string }>("/api/v1/colors", {
        body: {
          code: f.code,
          name: f.name,
          polymerTypeId: f.polymerTypeId,
          origin: f.origin,
          customerReference: f.customerReference || null,
          productionNotes: f.productionNotes || null,
          legacyFormulationRef: f.legacyFormulationRef || null,
          photo: photo
            ? { mediaAssetId: photo.mediaAssetId, sampleRoi: photo.sampleRoi, reference: photo.reference, photoSetup: photo.photoSetup }
            : null,
          formulation: formulationBody,
        },
      });
      router.push(`/colors/${res.id}`);
      router.refresh();
    } catch (err) {
      setError((err as Error).message);
      setSaving(false);
    }
  }

  return (
    <form onSubmit={submit} className="flex max-w-4xl flex-col gap-5">
      <Card>
        <CardHeader>
          <CardTitle>1. Renk bilgileri</CardTitle>
        </CardHeader>
        <CardContent className="grid gap-4 sm:grid-cols-2">
          <Field label="Renk kodu *" htmlFor="code">
            <Input id="code" required value={f.code} onChange={set("code")} placeholder="ör. 0139" />
          </Field>
          <Field label="Renk adı *" htmlFor="name">
            <Input id="name" required value={f.name} onChange={set("name")} placeholder="ör. Kahve 0139" />
          </Field>
          <Field label="Polimer *">
            <Select value={f.polymerTypeId} onChange={set("polymerTypeId")} required>
              {polymers.map((p) => (
                <option key={p.id} value={p.id}>
                  {p.name}
                </option>
              ))}
            </Select>
          </Field>
          <Field label="Kaynak">
            <Select value={f.origin} onChange={set("origin")}>
              <option value="historical">Mevcut/tarihsel kartela</option>
              <option value="new_production">Yeni üretilen renk</option>
            </Select>
          </Field>
          <Field label="Müşteri / referans">
            <Input value={f.customerReference} onChange={set("customerReference")} />
          </Field>
          <Field label="Kağıt kayıt referansı" hint="ör. defter/sayfa no">
            <Input value={f.legacyFormulationRef} onChange={set("legacyFormulationRef")} />
          </Field>
          <div className="sm:col-span-2">
            <Field label="Üretim notları">
              <Textarea value={f.productionNotes} onChange={set("productionNotes")} />
            </Field>
          </div>
        </CardContent>
      </Card>

      <Card>
        <CardHeader>
          <CardTitle>2. Kartela fotoğrafı</CardTitle>
          <CardDescription>Opsiyonel ama önerilir: fotoğrafla benzer renk aramasında kullanılır.</CardDescription>
        </CardHeader>
        <CardContent className="flex flex-col gap-4">
          <PhotoGuide />
          <PhotoAnalyzer onChange={setPhoto} defaultPhotoSetup={defaultPhotoSetup} />
        </CardContent>
      </Card>

      <Card>
        <CardHeader>
          <div className="flex items-center justify-between gap-3">
            <CardTitle>3. Pigment formülü</CardTitle>
            <label className="flex items-center gap-2 text-sm">
              <input type="checkbox" checked={withFormula} onChange={(e) => setWithFormula(e.target.checked)} />
              Formülü şimdi gir
            </label>
          </div>
          <CardDescription>Gramajları kağıttaki gibi girin; sistem her parti büyüklüğüne kendisi ölçekler.</CardDescription>
        </CardHeader>
        {withFormula && (
          <CardContent className="flex flex-col gap-4">
            <FormulaEditor value={formula} onChange={setFormula} pigments={pigments} />
            <div className="max-w-sm">
              <Field label="Formül durumu">
                <Select value={approval} onChange={(e) => setApproval(e.target.value as typeof approval)}>
                  {canApprove && <option value="approved">Üretimde kullanılan – onaylı</option>}
                  <option value="draft">Taslak / doğrulanmadı</option>
                </Select>
              </Field>
            </div>
          </CardContent>
        )}
      </Card>

      {error && <p className="rounded-md bg-destructive/10 px-3 py-2 text-sm text-destructive">{error}</p>}
      <div>
        <Button type="submit" size="lg" disabled={saving}>
          {saving ? <Loader2 className="animate-spin" /> : <Save />} Kaydet
        </Button>
      </div>
    </form>
  );
}
