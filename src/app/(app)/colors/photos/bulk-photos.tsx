"use client";

import { useEffect, useMemo, useRef, useState } from "react";
import Link from "next/link";
import { AlertTriangle, Check, Loader2, Save, Sparkles, Upload } from "lucide-react";
import { Button } from "@/components/ui/button";
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import { Input } from "@/components/ui/input";
import { Select } from "@/components/ui/select";
import { api } from "@/lib/api-client";
import { cn, formatNumber } from "@/lib/utils";
import { RoiPicker, type Roi } from "@/components/photo/roi-picker";
import { uploadPhoto } from "@/components/photo/upload";
import { PhotoGuide } from "@/components/photo/photo-guide";
import { conflictingCodes, matchFileToCode, normalizeCode } from "@/modules/catalog/code-match";
import { parseDecimal } from "@/modules/formulation/quick-entry";

interface ColorOpt {
  id: string;
  code: string;
  name: string;
  polymerTypeId: string | null;
  hasPhoto: boolean;
  hasFormula: boolean;
}

interface Analysis {
  lab: { L: number; a: number; b: number };
  hex: string;
  uniformityDeltaE00: number;
  warningMessages: string[];
}

type Status = "idle" | "working" | "analyzed" | "saved" | "error";

interface Item {
  id: string;
  file: File;
  url: string;
  colorId: string | null;
  how: "exact" | "prefix" | "manual" | null;
  /** Per-photo areas; null = use the common areas. */
  own: { sample: Roi | null; reference: Roi | null } | null;
  mediaAssetId: string | null;
  analysis: Analysis | null;
  status: Status;
  error: string | null;
}

const ACCEPT = ["image/jpeg", "image/png", "image/webp"];
let seq = 0;

/** Runs `fn` over items with limited parallelism. */
async function pool<T>(items: T[], size: number, fn: (t: T) => Promise<void>) {
  const queue = [...items];
  await Promise.all(
    Array.from({ length: Math.min(size, queue.length) }, async () => {
      for (let t = queue.shift(); t !== undefined; t = queue.shift()) await fn(t);
    }),
  );
}

export function BulkPhotos({
  polymers,
  colors,
  defaultPhotoSetup,
  canWrite,
}: {
  polymers: { id: string; code: string; name: string }[];
  colors: ColorOpt[];
  defaultPhotoSetup: string | null;
  canWrite: boolean;
}) {
  const [polymerId, setPolymerId] = useState(() => {
    const used = new Set(colors.map((c) => c.polymerTypeId));
    const withColors = polymers.filter((p) => used.has(p.id));
    return withColors.length === 1 ? withColors[0].id : "";
  });
  const [photoSetup, setPhotoSetup] = useState(defaultPhotoSetup || "Standart ışık kabini");
  const [refKind, setRefKind] = useState<"none" | "neutral" | "neutral_known_l">("neutral");
  const [refL, setRefL] = useState("");
  const [overwrite, setOverwrite] = useState(false);
  const [items, setItems] = useState<Item[]>([]);
  const [rejected, setRejected] = useState<string[]>([]);
  const [sample, setSample] = useState<Roi | null>(null);
  const [reference, setReference] = useState<Roi | null>(null);
  const [mode, setMode] = useState<"sample" | "reference">("sample");
  const [templateId, setTemplateId] = useState<string | null>(null);
  const [editingId, setEditingId] = useState<string | null>(null);
  const [editMode, setEditMode] = useState<"sample" | "reference">("sample");
  const [running, setRunning] = useState<null | "analyze" | "save">(null);
  const [message, setMessage] = useState<{ kind: "ok" | "error"; text: string } | null>(null);
  const urls = useRef<string[]>([]);

  useEffect(() => () => urls.current.forEach((u) => URL.revokeObjectURL(u)), []);

  const polymerColors = useMemo(() => colors.filter((c) => c.polymerTypeId === polymerId), [colors, polymerId]);
  const colorById = useMemo(() => new Map(colors.map((c) => [c.id, c])), [colors]);
  const conflicts = conflictingCodes(items.map((i) => (i.colorId ? colorById.get(i.colorId)?.code : null)));

  const hasRef = refKind !== "none";
  const refLValue = parseDecimal(refL);

  /** Why an item will not be processed, or null if it will. */
  const blocker = (it: Item): string | null => {
    if (!it.colorId) return "Renk kodu eşleşmedi – listeden seçin";
    const c = colorById.get(it.colorId);
    if (!c) return "Renk bulunamadı";
    if (conflicts.has(normalizeCode(c.code))) return "Aynı renge birden fazla fotoğraf";
    if (c.hasPhoto && !overwrite && it.status !== "saved") return "Rengin zaten fotoğrafı var";
    return null;
  };
  const areasOf = (it: Item) => it.own ?? { sample, reference };

  function rematch(list: Item[], pid: string): Item[] {
    const codes = colors.filter((c) => c.polymerTypeId === pid);
    const byCode = new Map(codes.map((c) => [c.code, c.id]));
    return list.map((it) => {
      if (it.how === "manual" || it.status === "saved") return it;
      const m = matchFileToCode(it.file.name, codes.map((c) => c.code));
      return { ...it, colorId: m ? (byCode.get(m.code) ?? null) : null, how: m?.how ?? null, analysis: null, status: "idle", error: null };
    });
  }

  function onFiles(list: FileList | null) {
    if (!list) return;
    const bad: string[] = [];
    const added: Item[] = [];
    for (const f of Array.from(list)) {
      if (!ACCEPT.includes(f.type)) {
        bad.push(`${f.name}${/heic|heif/i.test(f.type + f.name) ? " (HEIC – iPhone'da “En Uyumlu” formatı seçin)" : ""}`);
        continue;
      }
      const url = URL.createObjectURL(f);
      urls.current.push(url);
      added.push({ id: `f${++seq}`, file: f, url, colorId: null, how: null, own: null, mediaAssetId: null, analysis: null, status: "idle", error: null });
    }
    added.sort((a, b) => a.file.name.localeCompare(b.file.name, "tr", { numeric: true }));
    setRejected(bad);
    setItems([...items, ...rematch(added, polymerId)]);
    if (!templateId && added.length > 0) setTemplateId(added[0].id);
    setMessage(null);
  }

  const invalidate = (pred: (it: Item) => boolean) =>
    setItems((list) => list.map((it) => (pred(it) && it.status !== "saved" ? { ...it, analysis: null, status: "idle", error: null } : it)));

  const template = items.find((i) => i.id === templateId) ?? items[0] ?? null;
  const editing = items.find((i) => i.id === editingId) ?? null;
  const ready = items.filter((it) => !blocker(it) && it.status !== "saved");
  const analyzed = ready.filter((it) => it.status === "analyzed" && it.analysis);

  function referencePayload(r: Roi | null) {
    if (refKind === "none" || !r) return { kind: "none" as const };
    if (refKind === "neutral_known_l" && refLValue.ok && refLValue.value) return { kind: "neutral_known_l" as const, roi: r, referenceL: refLValue.value };
    return { kind: "neutral" as const, roi: r };
  }

  function preflight(): string | null {
    if (!polymerId) return "Önce polimeri seçin.";
    if (!photoSetup.trim()) return "Çekim düzeni adını girin.";
    if (!sample) return "Örnek fotoğraf üzerinde numune alanını işaretleyin.";
    if (hasRef && !reference) return "Referans kart alanını işaretleyin veya referans seçeneğini “Yok” yapın.";
    if (refKind === "neutral_known_l" && !(refLValue.ok && refLValue.value && refLValue.value > 0 && refLValue.value <= 100)) return "Referans kartın L* değerini girin.";
    return null;
  }

  const patch = (id: string, p: Partial<Item>) => setItems((list) => list.map((it) => (it.id === id ? { ...it, ...p } : it)));

  async function analyzeAll() {
    const err = preflight();
    if (err) return setMessage({ kind: "error", text: err });
    const todo = ready.filter((it) => it.status !== "analyzed");
    if (todo.length === 0) return setMessage({ kind: "ok", text: "Tahmin edilecek yeni fotoğraf yok." });
    setRunning("analyze");
    setMessage(null);
    let failed = 0;
    await pool(todo, 3, async (it) => {
      patch(it.id, { status: "working", error: null });
      try {
        const mediaAssetId = it.mediaAssetId ?? (await uploadPhoto(it.file, { photoSetup, bulk: true }));
        const a = areasOf(it);
        if (!a.sample) throw new Error("Numune alanı yok");
        const analysis = await api<Analysis>("/api/v1/photo-analysis", {
          body: { mediaAssetId, sampleRoi: a.sample, reference: referencePayload(a.reference) },
        });
        patch(it.id, { mediaAssetId, analysis, status: "analyzed" });
      } catch (e) {
        failed++;
        patch(it.id, { status: "error", error: (e as Error).message });
      }
    });
    setRunning(null);
    setMessage({
      kind: failed ? "error" : "ok",
      text: `${todo.length - failed} fotoğraf yüklendi ve tahmin edildi.${failed ? ` ${failed} fotoğrafta hata var.` : ""} Kontrol edip kaydedin.`,
    });
  }

  async function saveAll() {
    const err = preflight();
    if (err) return setMessage({ kind: "error", text: err });
    setRunning("save");
    setMessage(null);
    let ok = 0;
    let failed = 0;
    await pool(analyzed, 3, async (it) => {
      patch(it.id, { status: "working" });
      try {
        const a = areasOf(it);
        await api(`/api/v1/colors/${it.colorId}/photo`, {
          body: { mediaAssetId: it.mediaAssetId, sampleRoi: a.sample, reference: referencePayload(a.reference), photoSetup: photoSetup.trim() },
        });
        ok++;
        patch(it.id, { status: "saved" });
      } catch (e) {
        failed++;
        patch(it.id, { status: "error", error: (e as Error).message });
      }
    });
    setRunning(null);
    setMessage({ kind: failed ? "error" : "ok", text: `${ok} renge fotoğraf kaydedildi.${failed ? ` ${failed} kayıtta hata var.` : ""}` });
  }

  const counts = {
    total: items.length,
    matched: items.filter((i) => i.colorId).length,
    blocked: items.filter((i) => blocker(i) && i.status !== "saved").length,
    saved: items.filter((i) => i.status === "saved").length,
  };

  return (
    <div className="flex flex-col gap-6">
      <Card>
        <CardHeader>
          <CardTitle>1. Ayarlar</CardTitle>
          <CardDescription>Tüm fotoğraflar aynı ışık, telefon ve kamera konumuyla çekilmiş olmalı.</CardDescription>
        </CardHeader>
        <CardContent className="flex flex-col gap-4">
          <PhotoGuide />
          <div className="grid gap-3 sm:grid-cols-2 lg:grid-cols-4">
            <label className="flex flex-col gap-1 text-sm font-medium">
              Polimer
              <Select
                value={polymerId}
                onChange={(e) => {
                  setPolymerId(e.target.value);
                  setItems((list) => rematch(list.map((i) => (i.how === "manual" ? { ...i, how: null } : i)), e.target.value));
                }}
              >
                <option value="">Seçin…</option>
                {polymers.map((p) => (
                  <option key={p.id} value={p.id}>
                    {p.name}
                  </option>
                ))}
              </Select>
            </label>
            <label className="flex flex-col gap-1 text-sm font-medium">
              Çekim düzeni
              <Input value={photoSetup} onChange={(e) => setPhotoSetup(e.target.value)} />
            </label>
            <label className="flex flex-col gap-1 text-sm font-medium">
              Referans kart
              <Select
                value={refKind}
                onChange={(e) => {
                  setRefKind(e.target.value as typeof refKind);
                  invalidate(() => true);
                }}
              >
                <option value="neutral">Nötr beyaz/gri kart (renk düzeltme)</option>
                <option value="neutral_known_l">Nötr kart + bilinen L*</option>
                <option value="none">Yok</option>
              </Select>
            </label>
            {refKind === "neutral_known_l" && (
              <label className="flex flex-col gap-1 text-sm font-medium">
                Referans kart L*
                <Input
                  inputMode="decimal"
                  value={refL}
                  onChange={(e) => {
                    setRefL(e.target.value);
                    invalidate(() => true);
                  }}
                />
              </label>
            )}
          </div>
          <label className="flex items-center gap-2 text-sm">
            <input type="checkbox" checked={overwrite} onChange={(e) => setOverwrite(e.target.checked)} />
            Fotoğrafı olan renklere de yeni fotoğraf ekle (eski fotoğraf ve tahmini geçmişte kalır)
          </label>
        </CardContent>
      </Card>

      <Card>
        <CardHeader>
          <CardTitle>2. Fotoğrafları seçin</CardTitle>
          <CardDescription>
            Dosya adı renk koduyla başlamalı: <code>0139.jpg</code>, <code>0139 kahve.jpg</code> veya <code>0139_EVA.jpg</code>. Eşleşmeyenleri
            listeden elle seçebilirsiniz. JPEG/PNG/WebP.
          </CardDescription>
        </CardHeader>
        <CardContent className="flex flex-col gap-3">
          <label
            className={cn(
              "flex cursor-pointer flex-col items-center justify-center gap-2 rounded-md border-2 border-dashed p-6 text-sm text-muted-foreground hover:bg-muted/50",
              !polymerId && "pointer-events-none opacity-50",
            )}
          >
            <Upload className="size-6" />
            {polymerId ? "Fotoğrafları seçmek için tıklayın (birden fazla seçilebilir)" : "Önce polimeri seçin"}
            <input
              type="file"
              multiple
              accept={ACCEPT.join(",")}
              className="sr-only"
              disabled={!polymerId}
              onChange={(e) => {
                onFiles(e.target.files);
                e.target.value = "";
              }}
            />
          </label>
          {rejected.length > 0 && (
            <p className="text-sm text-destructive">Alınmayan dosyalar: {rejected.join(", ")}</p>
          )}
          {items.length > 0 && (
            <p className="text-sm text-muted-foreground">
              {counts.total} fotoğraf · {counts.matched} eşleşti · {counts.blocked} işlenmeyecek · {counts.saved} kaydedildi
            </p>
          )}
        </CardContent>
      </Card>

      {template && (
        <Card>
          <CardHeader>
            <CardTitle>3. Alanları bir kez işaretleyin</CardTitle>
            <CardDescription>
              Yeşil: kartelanın düz, parlamasız bölgesi. Mavi: referans kart. Bu alanlar tüm fotoğraflara uygulanır; aşağıdaki küçük
              resimlerde kutuların kartelanın üzerine düştüğünü kontrol edin. Kutusu kayan bir fotoğraf olursa küçük resmine tıklayıp o fotoğraf için ayrı işaretleyin.
            </CardDescription>
          </CardHeader>
          <CardContent className="flex flex-col gap-3">
            <div className="flex flex-wrap items-center gap-2 text-sm">
              <AreaButtons mode={mode} setMode={setMode} hasRef={hasRef} sample={!!sample} reference={!!reference} />
              <span className="text-muted-foreground">Örnek fotoğraf:</span>
              <Select className="w-56" value={template.id} onChange={(e) => setTemplateId(e.target.value)}>
                {items.map((i) => (
                  <option key={i.id} value={i.id}>
                    {i.file.name}
                  </option>
                ))}
              </Select>
            </div>
            <div className="max-w-2xl">
              <RoiPicker
                src={template.url}
                sample={sample}
                reference={hasRef ? reference : null}
                mode={mode}
                onChange={(m, roi) => {
                  if (m === "sample") setSample(roi);
                  else setReference(roi);
                  if (m === "sample" && hasRef && !reference) setMode("reference");
                  invalidate((it) => it.own === null);
                }}
              />
            </div>
          </CardContent>
        </Card>
      )}

      {items.length > 0 && (
        <Card>
          <CardHeader>
            <CardTitle>4. Kontrol et ve kaydet</CardTitle>
            <CardDescription>
              Önce “Yükle ve tahmin et”: fotoğraflar yüklenir, renk tahminleri gösterilir, henüz hiçbir renge kaydedilmez. Uyarıları kontrol
              edip “Renklere kaydet” deyin.
            </CardDescription>
          </CardHeader>
          <CardContent className="flex flex-col gap-4">
            <div className="flex flex-wrap items-center gap-3">
              <Button variant="outline" onClick={analyzeAll} disabled={!!running || !canWrite || ready.length === 0}>
                {running === "analyze" ? <Loader2 className="animate-spin" /> : <Sparkles />} Yükle ve tahmin et ({ready.filter((i) => i.status !== "analyzed").length})
              </Button>
              <Button onClick={saveAll} disabled={!!running || !canWrite || analyzed.length === 0}>
                {running === "save" ? <Loader2 className="animate-spin" /> : <Save />} Renklere kaydet ({analyzed.length})
              </Button>
              {message && <span className={cn("text-sm", message.kind === "error" ? "text-destructive" : "text-emerald-700")}>{message.text}</span>}
            </div>

            {editing && (
              <div className="rounded-md border p-3">
                <div className="mb-2 flex flex-wrap items-center gap-2 text-sm">
                  <span className="font-medium">{editing.file.name} – ayrı alanlar</span>
                  <AreaButtons mode={editMode} setMode={setEditMode} hasRef={hasRef} sample={!!editing.own?.sample} reference={!!editing.own?.reference} />
                  <Button size="sm" variant="ghost" onClick={() => patch(editing.id, { own: null, analysis: null, status: "idle" })}>
                    Ortak alanlara dön
                  </Button>
                  <Button size="sm" variant="outline" onClick={() => setEditingId(null)}>
                    Kapat
                  </Button>
                </div>
                <div className="max-w-2xl">
                  <RoiPicker
                    src={editing.url}
                    sample={areasOf(editing).sample}
                    reference={hasRef ? areasOf(editing).reference : null}
                    mode={editMode}
                    onChange={(m, roi) => {
                      const cur = areasOf(editing);
                      patch(editing.id, {
                        own: m === "sample" ? { sample: roi, reference: cur.reference } : { sample: cur.sample, reference: roi },
                        analysis: null,
                        status: "idle",
                        error: null,
                      });
                    }}
                  />
                </div>
              </div>
            )}

            <div className="grid gap-3 sm:grid-cols-2 xl:grid-cols-3">
              {items.map((it) => {
                const block = it.status === "saved" ? null : blocker(it);
                const color = it.colorId ? colorById.get(it.colorId) : null;
                const a = areasOf(it);
                return (
                  <div
                    key={it.id}
                    className={cn(
                      "flex gap-3 rounded-md border p-2",
                      it.status === "saved" && "border-emerald-300 bg-emerald-50/50",
                      it.status === "error" && "border-destructive/50 bg-destructive/5",
                      block && "opacity-80",
                    )}
                  >
                    <button
                      type="button"
                      className="relative w-32 shrink-0 self-start overflow-hidden rounded bg-muted"
                      title="Alanları bu fotoğraf için ayrı işaretle"
                      onClick={() => setEditingId(it.id)}
                    >
                      {/* eslint-disable-next-line @next/next/no-img-element -- local object URL preview */}
                      <img src={it.url} alt={it.file.name} loading="lazy" className="block h-auto w-full" />
                      {a.sample && <Box roi={a.sample} className="border-emerald-400" />}
                      {hasRef && a.reference && <Box roi={a.reference} className="border-sky-400" />}
                    </button>
                    <div className="flex min-w-0 flex-1 flex-col gap-1 text-xs">
                      <div className="truncate font-medium" title={it.file.name}>
                        {it.file.name}
                      </div>
                      <Select
                        className="h-7 text-xs"
                        value={it.colorId ?? ""}
                        disabled={it.status === "saved"}
                        onChange={(e) => patch(it.id, { colorId: e.target.value || null, how: e.target.value ? "manual" : null, analysis: null, status: "idle", error: null })}
                      >
                        <option value="">— renk seçin —</option>
                        {polymerColors.map((c) => (
                          <option key={c.id} value={c.id}>
                            {c.code} · {c.name}
                            {c.hasPhoto ? " (fotoğraflı)" : ""}
                          </option>
                        ))}
                      </Select>
                      {it.how === "prefix" && <span className="text-muted-foreground">Dosya adının başından eşleşti</span>}
                      {color && !color.hasFormula && <span className="text-amber-700">Formülü yok</span>}
                      {it.own && <span className="text-sky-700">Ayrı alanlar</span>}
                      {block && (
                        <span className="flex items-center gap-1 text-amber-700">
                          <AlertTriangle className="size-3" /> {block}
                        </span>
                      )}
                      {it.status === "working" && (
                        <span className="flex items-center gap-1 text-muted-foreground">
                          <Loader2 className="size-3 animate-spin" /> İşleniyor…
                        </span>
                      )}
                      {it.error && <span className="text-destructive">{it.error}</span>}
                      {it.analysis && (
                        <div className="flex items-center gap-2">
                          <span className="size-6 shrink-0 rounded border" style={{ background: it.analysis.hex }} />
                          <span className="tabular-nums">
                            L* {formatNumber(it.analysis.lab.L, 1)} · a* {formatNumber(it.analysis.lab.a, 1)} · b* {formatNumber(it.analysis.lab.b, 1)} · hom.{" "}
                            {formatNumber(it.analysis.uniformityDeltaE00, 2)}
                          </span>
                        </div>
                      )}
                      {it.analysis?.warningMessages.map((w) => (
                        <span key={w} className="text-amber-700">
                          ⚠ {w}
                        </span>
                      ))}
                      {it.status === "saved" && color && (
                        <Link href={`/colors/${color.id}`} className="flex items-center gap-1 text-emerald-700 underline">
                          <Check className="size-3" /> Kaydedildi – rengi aç
                        </Link>
                      )}
                    </div>
                  </div>
                );
              })}
            </div>
          </CardContent>
        </Card>
      )}
    </div>
  );
}

function AreaButtons({
  mode,
  setMode,
  hasRef,
  sample,
  reference,
}: {
  mode: "sample" | "reference";
  setMode: (m: "sample" | "reference") => void;
  hasRef: boolean;
  sample: boolean;
  reference: boolean;
}) {
  return (
    <>
      <Button size="sm" variant={mode === "sample" ? "default" : "outline"} onClick={() => setMode("sample")}>
        Numune alanı {sample && "✓"}
      </Button>
      {hasRef && (
        <Button size="sm" variant={mode === "reference" ? "default" : "outline"} onClick={() => setMode("reference")}>
          Referans kart {reference && "✓"}
        </Button>
      )}
    </>
  );
}

function Box({ roi, className }: { roi: Roi; className: string }) {
  return (
    <span
      className={cn("pointer-events-none absolute border-2", className)}
      style={{ left: `${roi.x * 100}%`, top: `${roi.y * 100}%`, width: `${roi.w * 100}%`, height: `${roi.h * 100}%` }}
    />
  );
}
