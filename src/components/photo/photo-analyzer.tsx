"use client";

import { useState } from "react";
import { Camera, Loader2 } from "lucide-react";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Select } from "@/components/ui/select";
import { Field } from "@/components/ui/field";
import { api } from "@/lib/api-client";
import { RoiPicker, type Roi } from "./roi-picker";
import { uploadPhoto } from "./upload";

export type ReferenceInput =
  | { kind: "none" }
  | { kind: "neutral"; roi: Roi }
  | { kind: "neutral_known_l"; roi: Roi; referenceL: number };

export interface PhotoAnalysisResult {
  lab: { L: number; a: number; b: number };
  hex: string;
  uniformityDeltaE00: number;
  warningMessages: string[];
  disclaimer: string;
}

export interface PhotoSelection {
  mediaAssetId: string;
  sampleRoi: Roi;
  reference: ReferenceInput;
  photoSetup: string;
  analysis: PhotoAnalysisResult;
}

export function PhotoAnalyzer({
  onChange,
  submitLabel = "Rengi tahmin et",
  analyze = true,
  defaultPhotoSetup,
}: {
  onChange: (sel: PhotoSelection | null) => void;
  /** Last setup name used in the company, so every operator/device keeps the same name. */
  defaultPhotoSetup?: string | null;
  submitLabel?: string;
  /** When false, only the selection is reported (caller runs its own analysis). */
  analyze?: boolean;
}) {
  const [preview, setPreview] = useState<string | null>(null);
  const [mediaAssetId, setMediaAssetId] = useState<string | null>(null);
  const [uploading, setUploading] = useState(false);
  const [mode, setMode] = useState<"sample" | "reference">("sample");
  const [sample, setSample] = useState<Roi | null>(null);
  const [refRoi, setRefRoi] = useState<Roi | null>(null);
  const [refKind, setRefKind] = useState<"none" | "neutral" | "neutral_known_l">("none");
  const [refL, setRefL] = useState("");
  const [photoSetup, setPhotoSetup] = useState(defaultPhotoSetup || "Standart ışık kabini");
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [result, setResult] = useState<PhotoAnalysisResult | null>(null);

  function reset() {
    setResult(null);
    onChange(null);
  }

  async function onFile(file: File | undefined) {
    if (!file) return;
    setError(null);
    reset();
    setSample(null);
    setRefRoi(null);
    setMediaAssetId(null);
    if (preview) URL.revokeObjectURL(preview);
    setPreview(URL.createObjectURL(file));
    setUploading(true);
    try {
      setMediaAssetId(await uploadPhoto(file, { photoSetup }));
    } catch (e) {
      setError((e as Error).message);
      setPreview(null);
    } finally {
      setUploading(false);
    }
  }

  function buildReference(): ReferenceInput | string {
    if (refKind === "none") return { kind: "none" };
    if (!refRoi) return "Referans kart alanını fotoğraf üzerinde işaretleyin.";
    if (refKind === "neutral") return { kind: "neutral", roi: refRoi };
    const L = Number(refL.replace(",", "."));
    if (!(L > 0 && L <= 100)) return "Referans kartın L* değerini girin (1–100).";
    return { kind: "neutral_known_l", roi: refRoi, referenceL: L };
  }

  async function run() {
    setError(null);
    if (!mediaAssetId || !sample) return setError("Önce fotoğraf yükleyip numune alanını işaretleyin.");
    if (!photoSetup.trim()) return setError("Çekim düzeni adını girin.");
    const reference = buildReference();
    if (typeof reference === "string") return setError(reference);
    setBusy(true);
    try {
      const body = { mediaAssetId, sampleRoi: sample, reference, photoSetup: photoSetup.trim() };
      const analysis = analyze
        ? await api<PhotoAnalysisResult>("/api/v1/photo-analysis", { body })
        : ({} as PhotoAnalysisResult);
      setResult(analyze ? analysis : null);
      onChange({ ...body, analysis });
    } catch (e) {
      setError((e as Error).message);
      onChange(null);
    } finally {
      setBusy(false);
    }
  }

  return (
    <div className="flex flex-col gap-4">
      <div className="grid gap-4 sm:grid-cols-2">
        <Field label="Fotoğraf" hint="JPEG/PNG/WebP. Telefonla doğrudan çekebilirsiniz.">
          <Input type="file" accept="image/jpeg,image/png,image/webp" capture="environment" onChange={(e) => onFile(e.target.files?.[0])} />
        </Field>
        <Field label="Çekim düzeni" hint="Aynı ışık + telefon + ayar = aynı ad. Yalnızca aynı düzendeki fotoğraflar karşılaştırılır.">
          <Input value={photoSetup} onChange={(e) => { setPhotoSetup(e.target.value); reset(); }} maxLength={100} />
        </Field>
      </div>

      {uploading && (
        <p className="flex items-center gap-2 text-sm text-muted-foreground">
          <Loader2 className="size-4 animate-spin" /> Fotoğraf yükleniyor…
        </p>
      )}

      {preview && (
        <>
          <div className="flex flex-wrap items-center gap-2 text-sm">
            <span className="text-muted-foreground">İşaretlenecek alan:</span>
            <Button type="button" size="sm" variant={mode === "sample" ? "default" : "outline"} onClick={() => setMode("sample")}>
              Numune alanı {sample ? "✓" : ""}
            </Button>
            {refKind !== "none" && (
              <Button type="button" size="sm" variant={mode === "reference" ? "default" : "outline"} onClick={() => setMode("reference")}>
                Referans kart {refRoi ? "✓" : ""}
              </Button>
            )}
            <span className="text-xs text-muted-foreground">Fotoğraf üzerinde sürükleyerek dikdörtgen çizin.</span>
          </div>
          <div className="max-w-2xl">
            <RoiPicker
              src={preview}
              sample={sample}
              reference={refKind === "none" ? null : refRoi}
              mode={refKind === "none" ? "sample" : mode}
              onChange={(m, roi) => {
                reset();
                if (m === "sample") setSample(roi);
                else setRefRoi(roi);
              }}
            />
          </div>
        </>
      )}

      <div className="grid gap-4 sm:grid-cols-2">
        <Field label="Referans kart (opsiyonel)" hint="Karede beyaz/gri kart varsa ışık rengi farkları düzeltilir.">
          <Select value={refKind} onChange={(e) => { setRefKind(e.target.value as typeof refKind); reset(); }}>
            <option value="none">Yok – sabit çekim düzenine güven</option>
            <option value="neutral">Nötr beyaz/gri kart (renk düzeltme)</option>
            <option value="neutral_known_l">Nötr kart + bilinen L* (renk + parlaklık düzeltme)</option>
          </Select>
        </Field>
        {refKind === "neutral_known_l" && (
          <Field label="Referans kart L*" hint="Kartın üretici veya ölçüm değeri (ör. %18 gri kart ≈ 50).">
            <Input inputMode="decimal" value={refL} onChange={(e) => { setRefL(e.target.value); reset(); }} />
          </Field>
        )}
      </div>

      {error && <p className="rounded-md bg-destructive/10 px-3 py-2 text-sm text-destructive">{error}</p>}

      <div>
        <Button type="button" variant="secondary" disabled={!mediaAssetId || !sample || busy} onClick={run}>
          {busy ? <Loader2 className="animate-spin" /> : <Camera />}
          {submitLabel}
        </Button>
      </div>

      {result && <EstimateCard result={result} photoSetup={photoSetup} />}
    </div>
  );
}

export function EstimateCard({ result, photoSetup }: { result: PhotoAnalysisResult; photoSetup?: string | null }) {
  return (
    <div className="flex flex-col gap-3 rounded-md border bg-muted/40 p-4 sm:flex-row">
      <div className="size-20 shrink-0 rounded-md border" style={{ background: result.hex }} title={result.hex} />
      <div className="flex flex-col gap-1 text-sm">
        <div className="font-medium">
          Fotoğraf tahmini: L* {result.lab.L.toFixed(1)} · a* {result.lab.a.toFixed(1)} · b* {result.lab.b.toFixed(1)}
        </div>
        <div className="text-muted-foreground">
          Bölge homojenliği (ort. ΔE00): {result.uniformityDeltaE00.toFixed(2)}
          {photoSetup ? ` · Çekim düzeni: ${photoSetup}` : ""}
        </div>
        {result.warningMessages?.map((w) => (
          <div key={w} className="text-warning">⚠ {w}</div>
        ))}
        <div className="text-xs text-muted-foreground">{result.disclaimer}</div>
      </div>
    </div>
  );
}
