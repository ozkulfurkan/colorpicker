"use client";

import { useRouter } from "next/navigation";
import { useState } from "react";
import { Button } from "@/components/ui/button";
import { Field } from "@/components/ui/field";
import { Input } from "@/components/ui/input";
import { Select } from "@/components/ui/select";
import { PhotoAnalyzer, type PhotoSelection } from "@/components/photo/photo-analyzer";
import { PhotoGuide } from "@/components/photo/photo-guide";
import { emptyFormula, FormulaEditor, formulaPayload, type PigmentOption } from "@/components/formulation/formula-editor";
import { api } from "@/lib/api-client";

export function ReplacePhoto({ colorId, hasPhoto, defaultPhotoSetup }: { colorId: string; hasPhoto: boolean; defaultPhotoSetup: string | null }) {
  const router = useRouter();
  const [open, setOpen] = useState(false);
  const [sel, setSel] = useState<PhotoSelection | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  if (!open) {
    return (
      <Button variant="outline" size="sm" className="self-start" onClick={() => setOpen(true)}>
        {hasPhoto ? "Yeni fotoğraf ekle" : "Fotoğraf ekle"}
      </Button>
    );
  }
  return (
    <div className="flex flex-col gap-3 border-t pt-4">
      <PhotoGuide />
      <PhotoAnalyzer onChange={setSel} defaultPhotoSetup={defaultPhotoSetup} />
      {error && <p className="text-sm text-destructive">{error}</p>}
      <div className="flex gap-2">
        <Button
          size="sm"
          disabled={!sel || busy}
          onClick={async () => {
            if (!sel) return;
            setBusy(true);
            setError(null);
            try {
              await api(`/api/v1/colors/${colorId}/photo`, {
                body: { mediaAssetId: sel.mediaAssetId, sampleRoi: sel.sampleRoi, reference: sel.reference, photoSetup: sel.photoSetup },
              });
              setOpen(false);
              router.refresh();
            } catch (e) {
              setError((e as Error).message);
            } finally {
              setBusy(false);
            }
          }}
        >
          Fotoğrafı kaydet
        </Button>
        <Button size="sm" variant="ghost" onClick={() => setOpen(false)}>
          Vazgeç
        </Button>
      </div>
    </div>
  );
}

export function AddVersion({
  colorId,
  pigments,
  canApprove,
  hasVersions,
}: {
  colorId: string;
  pigments: PigmentOption[];
  canApprove: boolean;
  hasVersions: boolean;
}) {
  const router = useRouter();
  const [open, setOpen] = useState(false);
  const [formula, setFormula] = useState(emptyFormula());
  const [approval, setApproval] = useState<"draft" | "experimental" | "approved">("draft");
  const [changeNote, setChangeNote] = useState("");
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);

  if (!open) {
    return (
      <Button variant="outline" size="sm" className="self-start" onClick={() => setOpen(true)}>
        {hasVersions ? "Yeni versiyon oluştur" : "Formül gir"}
      </Button>
    );
  }
  return (
    <div className="flex flex-col gap-4 border-t pt-4">
      <FormulaEditor value={formula} onChange={setFormula} pigments={pigments} />
      <div className="grid gap-3 sm:grid-cols-2">
        <Field label="Durum">
          <Select value={approval} onChange={(e) => setApproval(e.target.value as typeof approval)}>
            <option value="draft">Taslak</option>
            <option value="experimental">Deneysel</option>
            {canApprove && <option value="approved">Üretimde kullanılan – onaylı</option>}
          </Select>
        </Field>
        <Field label="Değişiklik notu">
          <Input value={changeNote} onChange={(e) => setChangeNote(e.target.value)} placeholder="ör. sarı azaltıldı" />
        </Field>
      </div>
      {error && <p className="text-sm text-destructive">{error}</p>}
      <div className="flex gap-2">
        <Button
          size="sm"
          disabled={busy}
          onClick={async () => {
            const p = formulaPayload(formula);
            if (typeof p === "string") return setError(p);
            setBusy(true);
            setError(null);
            try {
              await api(`/api/v1/colors/${colorId}/formulations`, {
                body: { ...p, approvalStatus: approval, changeNote: changeNote || null, provenance: "manual" },
              });
              setOpen(false);
              setFormula(emptyFormula());
              router.refresh();
            } catch (e) {
              setError((e as Error).message);
            } finally {
              setBusy(false);
            }
          }}
        >
          Versiyonu kaydet
        </Button>
        <Button size="sm" variant="ghost" onClick={() => setOpen(false)}>
          Vazgeç
        </Button>
      </div>
    </div>
  );
}
