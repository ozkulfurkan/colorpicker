"use client";

import { useEffect, useMemo, useRef, useState } from "react";
import Link from "next/link";
import { Check, Eye, EyeOff, Plus, Save, Trash2 } from "lucide-react";
import { Button } from "@/components/ui/button";
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import { Input } from "@/components/ui/input";
import { Select } from "@/components/ui/select";
import { api } from "@/lib/api-client";
import { cn, formatNumber } from "@/lib/utils";
import {
  applyPaste,
  duplicateCodes,
  isBlankRow,
  isMultiCellPaste,
  parseClipboardGrid,
  parseDecimal,
  rowToPayload,
  type GridRow,
  type QuickRowPayload,
} from "@/modules/formulation/quick-entry";

interface Pigment {
  id: string;
  code: string;
  name: string;
  price: number | null;
}

interface Row {
  key: string;
  /** column id ("code" | "name" | pigmentId) → raw text */
  values: Record<string, string>;
  error?: string;
}

type Outcome = { index: number; ok: true; id: string; code: string } | { index: number; ok: false; code: string; error: string };

let keySeq = 0;
const newKey = () => `r${++keySeq}`;
const emptyRows = (n: number): Row[] => Array.from({ length: n }, () => ({ key: newKey(), values: {} }));

const toGrid = (rows: Row[], cols: string[]): GridRow[] => rows.map((r) => ({ key: r.key, cells: cols.map((c) => r.values[c] ?? "") }));

export function QuickEntry({
  polymers,
  pigments: initialPigments,
  canWrite,
  canApprove,
  canPrice,
}: {
  polymers: { id: string; code: string; name: string }[];
  pigments: Pigment[];
  canWrite: boolean;
  canApprove: boolean;
  canPrice: boolean;
}) {
  const [pigments, setPigments] = useState(initialPigments);
  const [hidden, setHidden] = useState<Set<string>>(new Set());
  const [polymerId, setPolymerId] = useState(polymers.length === 1 ? polymers[0].id : "");
  const [origin, setOrigin] = useState<"historical" | "new_production">("historical");
  const [baseKg, setBaseKg] = useState("");
  const [approval, setApproval] = useState<"approved" | "draft">(canApprove ? "approved" : "draft");
  const [rows, setRows] = useState<Row[]>(() => emptyRows(8));
  const [saving, setSaving] = useState(false);
  const [message, setMessage] = useState<{ kind: "ok" | "error"; text: string } | null>(null);
  const [saved, setSaved] = useState<{ id: string; code: string }[]>([]);
  const tableRef = useRef<HTMLDivElement>(null);

  const visiblePigments = pigments.filter((p) => !hidden.has(p.id));
  const visibleCols = ["code", "name", ...visiblePigments.map((p) => p.id)];
  const allCols = useMemo(() => ["code", "name", ...pigments.map((p) => p.id)], [pigments]);
  const dups = useMemo(() => duplicateCodes(toGrid(rows, ["code"])), [rows]);
  const filledRows = rows.filter((r) => !isBlankRow(toGrid([r], allCols)[0]));

  const dirty = filledRows.length > 0;
  useEffect(() => {
    if (!dirty) return;
    const onLeave = (e: BeforeUnloadEvent) => e.preventDefault();
    window.addEventListener("beforeunload", onLeave);
    return () => window.removeEventListener("beforeunload", onLeave);
  }, [dirty]);

  const setCell = (rowIdx: number, col: string, value: string) =>
    setRows((rs) => rs.map((r, i) => (i === rowIdx ? { ...r, values: { ...r.values, [col]: value }, error: undefined } : r)));

  const focusCell = (r: number, c: number) => {
    requestAnimationFrame(() => {
      const el = tableRef.current?.querySelector<HTMLInputElement>(`input[data-r="${r}"][data-c="${c}"]`);
      el?.focus();
      el?.select();
    });
  };

  const onKeyDown = (e: React.KeyboardEvent<HTMLInputElement>, r: number, c: number) => {
    if (e.key === "Enter" || e.key === "ArrowDown") {
      e.preventDefault();
      if (r === rows.length - 1) setRows((rs) => [...rs, ...emptyRows(1)]);
      focusCell(r + 1, c);
    } else if (e.key === "ArrowUp" && r > 0) {
      e.preventDefault();
      focusCell(r - 1, c);
    } else if (e.key === "ArrowRight" && e.currentTarget.selectionStart === e.currentTarget.value.length && c < visibleCols.length - 1) {
      e.preventDefault();
      focusCell(r, c + 1);
    } else if (e.key === "ArrowLeft" && e.currentTarget.selectionEnd === 0 && c > 0) {
      e.preventDefault();
      focusCell(r, c - 1);
    }
  };

  const onPaste = (e: React.ClipboardEvent<HTMLInputElement>, r: number, c: number) => {
    const text = e.clipboardData.getData("text/plain");
    if (!isMultiCellPaste(text)) return;
    e.preventDefault();
    const matrix = parseClipboardGrid(text);
    const { rows: grid, droppedCells } = applyPaste(toGrid(rows, visibleCols), visibleCols.length, r, c, matrix, newKey);
    setRows((prev) => {
      const byKey = new Map(prev.map((p) => [p.key, p]));
      return grid.map((g) => {
        const old = byKey.get(g.key);
        const values = { ...(old?.values ?? {}) };
        visibleCols.forEach((col, i) => (values[col] = g.cells[i]));
        return { key: g.key, values };
      });
    });
    setMessage({
      kind: droppedCells > 0 ? "error" : "ok",
      text:
        `${matrix.length} satır yapıştırıldı.` +
        (droppedCells > 0 ? ` ${droppedCells} hücre tablonun sağına taştığı için alınmadı – önce pigment sütunlarını ekleyin.` : ""),
    });
  };

  async function save() {
    setMessage(null);
    if (!polymerId) return setMessage({ kind: "error", text: "Önce polimer tipini seçin." });
    const pigmentIds = pigments.map((p) => p.id);
    const toSend: { rowKey: string; payload: QuickRowPayload }[] = [];
    const clientErrors = new Map<string, string>();
    for (const r of filledRows) {
      const res = rowToPayload(toGrid([r], allCols)[0], pigmentIds);
      const code = (r.values.code ?? "").trim().toLocaleLowerCase("tr");
      if (!res.ok) clientErrors.set(r.key, res.errors.join(" · "));
      else if (dups.has(code)) clientErrors.set(r.key, "Bu kod tabloda birden fazla kez var");
      else toSend.push({ rowKey: r.key, payload: res.payload });
    }
    const base = parseDecimal(baseKg);
    const needsBase = toSend.some((t) => t.payload.lines.length > 0);
    if (needsBase && !(base.ok && base.value && base.value > 0)) {
      return setMessage({ kind: "error", text: "Gramların hangi baz polimer miktarı (kg) için olduğunu girin." });
    }
    if (toSend.length === 0) {
      setRows((rs) => rs.map((r) => ({ ...r, error: clientErrors.get(r.key) })));
      return setMessage({ kind: "error", text: clientErrors.size > 0 ? "Kaydedilecek geçerli satır yok – kırmızı satırları düzeltin." : "Tablo boş." });
    }

    setSaving(true);
    try {
      const outcomes = await api<Outcome[]>("/api/v1/colors/quick", {
        body: {
          polymerTypeId: polymerId,
          origin,
          referenceBaseKg: base.ok && base.value ? base.value : 1,
          approvalStatus: approval,
          rows: toSend.map((t) => t.payload),
        },
      });
      const serverErrors = new Map<string, string>();
      const okKeys = new Set<string>();
      const newlySaved: { id: string; code: string }[] = [];
      for (const o of outcomes) {
        const key = toSend[o.index].rowKey;
        if (o.ok) {
          okKeys.add(key);
          newlySaved.push({ id: o.id, code: o.code });
        } else serverErrors.set(key, o.error);
      }
      setRows((rs) => {
        const remaining = rs
          .filter((r) => !okKeys.has(r.key))
          .map((r) => ({ ...r, error: clientErrors.get(r.key) ?? serverErrors.get(r.key) }));
        const blanks = remaining.filter((r) => isBlankRow(toGrid([r], allCols)[0])).length;
        return blanks < 3 ? [...remaining, ...emptyRows(3 - blanks)] : remaining;
      });
      setSaved((s) => [...newlySaved, ...s]);
      const failed = clientErrors.size + serverErrors.size;
      setMessage({
        kind: failed > 0 ? "error" : "ok",
        text: `${newlySaved.length} renk kaydedildi.` + (failed > 0 ? ` ${failed} satır kaydedilmedi – hataları tabloda görebilirsiniz.` : ""),
      });
    } catch (e) {
      setMessage({ kind: "error", text: (e as Error).message });
    } finally {
      setSaving(false);
    }
  }

  const rowTotal = (r: Row) => {
    let t = 0;
    for (const p of pigments) {
      const v = parseDecimal(r.values[p.id] ?? "");
      if (v.ok && v.value) t += v.value;
    }
    return t;
  };

  return (
    <div className="flex flex-col gap-6">
      <PigmentPanel
        pigments={pigments}
        hidden={hidden}
        canWrite={canWrite}
        canPrice={canPrice}
        onToggle={(id) =>
          setHidden((h) => {
            const n = new Set(h);
            if (n.has(id)) n.delete(id);
            else n.add(id);
            return n;
          })
        }
        onShowAll={() => setHidden(new Set())}
        onAdded={(p) => setPigments((ps) => [...ps, ...p])}
      />

      <Card>
        <CardHeader>
          <CardTitle>2. Renkler ve formülleri</CardTitle>
          <CardDescription>
            Hücrelere gram yazın; boş hücre = o pigment kullanılmıyor. Enter/↓ alt satıra geçer, Tab sağa. Excel&apos;den birden çok hücre
            kopyalayıp herhangi bir hücreye yapıştırabilirsiniz (sütun sırası: Kod, Ad, sonra tablodaki pigment sırası).
          </CardDescription>
        </CardHeader>
        <CardContent className="flex flex-col gap-4">
          <div className="grid gap-3 sm:grid-cols-2 lg:grid-cols-4">
            <label className="flex flex-col gap-1 text-sm font-medium">
              Polimer
              <Select value={polymerId} onChange={(e) => setPolymerId(e.target.value)}>
                <option value="">Seçin…</option>
                {polymers.map((p) => (
                  <option key={p.id} value={p.id}>
                    {p.name}
                  </option>
                ))}
              </Select>
            </label>
            <label className="flex flex-col gap-1 text-sm font-medium">
              Gramlar kaç kg baz polimer için?
              <Input inputMode="decimal" placeholder="örn. 25" value={baseKg} onChange={(e) => setBaseKg(e.target.value)} />
            </label>
            <label className="flex flex-col gap-1 text-sm font-medium">
              Kaynak
              <Select value={origin} onChange={(e) => setOrigin(e.target.value as typeof origin)}>
                <option value="historical">Tarihsel kartela</option>
                <option value="new_production">Yeni üretim</option>
              </Select>
            </label>
            <label className="flex flex-col gap-1 text-sm font-medium">
              Formül durumu
              <Select value={approval} onChange={(e) => setApproval(e.target.value as typeof approval)}>
                {canApprove && <option value="approved">Onaylı (üretimde kullanılan)</option>}
                <option value="draft">Taslak</option>
              </Select>
            </label>
          </div>

          <div ref={tableRef} className="overflow-x-auto rounded-md border">
            <table className="w-max min-w-full border-collapse text-sm">
              <thead className="bg-muted/60 text-xs text-muted-foreground">
                <tr>
                  <th className="sticky left-0 z-10 w-8 bg-muted px-2 py-2 text-left">#</th>
                  <th className="sticky left-8 z-10 bg-muted px-2 py-2 text-left">Renk kodu</th>
                  <th className="px-2 py-2 text-left">Renk adı</th>
                  {visiblePigments.map((p) => (
                    <th key={p.id} className="px-1 py-2 text-right font-mono" title={p.name}>
                      {p.code}
                      <div className="max-w-20 truncate font-sans font-normal">{p.name}</div>
                    </th>
                  ))}
                  <th className="px-2 py-2 text-right">Toplam g</th>
                  <th className="w-8" />
                </tr>
              </thead>
              <tbody>
                {rows.map((r, ri) => {
                  const codeKey = (r.values.code ?? "").trim().toLocaleLowerCase("tr");
                  const total = rowTotal(r);
                  return (
                    <tr key={r.key} className={cn("border-t", r.error && "bg-destructive/5")}>
                      <td className="sticky left-0 z-10 bg-card px-2 text-xs text-muted-foreground">{ri + 1}</td>
                      {visibleCols.map((col, ci) => {
                        const isPig = ci >= 2;
                        const v = r.values[col] ?? "";
                        const parsed = isPig ? parseDecimal(v) : null;
                        const bad = (parsed && !parsed.ok) || (col === "code" && codeKey !== "" && dups.has(codeKey));
                        return (
                          <td key={col} className={cn("p-0.5", col === "code" && "sticky left-8 z-10 bg-card")}>
                            <input
                              data-r={ri}
                              data-c={ci}
                              value={v}
                              title={parsed && !parsed.ok ? parsed.error : col === "code" && bad ? "Bu kod tabloda birden fazla kez var" : undefined}
                              inputMode={isPig ? "decimal" : undefined}
                              aria-label={`Satır ${ri + 1} ${col === "code" ? "kod" : col === "name" ? "ad" : pigments.find((p) => p.id === col)?.code}`}
                              onChange={(e) => setCell(ri, col, e.target.value)}
                              onKeyDown={(e) => onKeyDown(e, ri, ci)}
                              onPaste={(e) => onPaste(e, ri, ci)}
                              onFocus={(e) => e.currentTarget.select()}
                              className={cn(
                                "h-8 rounded border border-transparent bg-transparent px-2 outline-none hover:border-input focus:border-ring focus:bg-card focus:ring-1 focus:ring-ring",
                                isPig ? "w-20 text-right tabular-nums" : col === "code" ? "w-24 font-mono" : "w-44",
                                v && isPig && "bg-accent/40",
                                bad && "border-destructive bg-destructive/10",
                              )}
                            />
                          </td>
                        );
                      })}
                      <td className="px-2 text-right tabular-nums text-muted-foreground">{total > 0 ? formatNumber(total, 2) : ""}</td>
                      <td className="px-1">
                        <button
                          type="button"
                          aria-label="Satırı sil"
                          className="rounded p-1 text-muted-foreground hover:bg-muted hover:text-destructive"
                          onClick={() => setRows((rs) => (rs.length > 1 ? rs.filter((x) => x.key !== r.key) : emptyRows(1)))}
                        >
                          <Trash2 className="size-3.5" />
                        </button>
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
          {rows.some((r) => r.error) && (
            <ul className="flex flex-col gap-1 text-sm text-destructive">
              {rows.map((r, i) => (r.error ? <li key={r.key}>Satır {i + 1}{r.values.code ? ` (${r.values.code})` : ""}: {r.error}</li> : null))}
            </ul>
          )}

          <div className="flex flex-wrap items-center gap-3">
            <Button variant="outline" size="sm" onClick={() => setRows((rs) => [...rs, ...emptyRows(5)])}>
              <Plus /> 5 satır ekle
            </Button>
            <Button onClick={save} disabled={saving || !canWrite || filledRows.length === 0}>
              <Save /> {saving ? "Kaydediliyor…" : `Kaydet (${filledRows.length} renk)`}
            </Button>
            {message && <span className={cn("text-sm", message.kind === "error" ? "text-destructive" : "text-emerald-700")}>{message.text}</span>}
          </div>
          <p className="text-xs text-muted-foreground">
            Kaydedilen her satır ayrı bir renk ve formülün ilk versiyonu olur. Fotoğrafı olmayan renkler “eksik” görünür; fotoğrafları{" "}
            <Link href="/colors/photos" className="underline">Toplu fotoğraf yükleme</Link> ekranından dosya adına göre ekleyebilirsiniz. Aynı polimerde var olan kodlar kaydedilmez (mevcut formülü değiştirmek için renk sayfasından yeni
            versiyon oluşturun).
          </p>
        </CardContent>
      </Card>

      {saved.length > 0 && (
        <Card>
          <CardHeader>
            <CardTitle>Bu oturumda kaydedilenler ({saved.length})</CardTitle>
          </CardHeader>
          <CardContent className="flex flex-wrap gap-2">
            {saved.map((s) => (
              <Link key={s.id} href={`/colors/${s.id}`} className="inline-flex items-center gap-1 rounded-md border px-2 py-1 font-mono text-sm hover:bg-muted">
                <Check className="size-3.5 text-emerald-600" /> {s.code}
              </Link>
            ))}
          </CardContent>
        </Card>
      )}
    </div>
  );
}

function PigmentPanel({
  pigments,
  hidden,
  canWrite,
  canPrice,
  onToggle,
  onShowAll,
  onAdded,
}: {
  pigments: Pigment[];
  hidden: Set<string>;
  canWrite: boolean;
  canPrice: boolean;
  onToggle: (id: string) => void;
  onShowAll: () => void;
  onAdded: (p: Pigment[]) => void;
}) {
  const [code, setCode] = useState("");
  const [name, setName] = useState("");
  const [price, setPrice] = useState("");
  const [busy, setBusy] = useState(false);
  const [msg, setMsg] = useState<{ kind: "ok" | "error"; text: string } | null>(null);
  const codeRef = useRef<HTMLInputElement>(null);

  async function create(items: { code: string; name: string; price: string }[]) {
    setBusy(true);
    setMsg(null);
    const added: Pigment[] = [];
    const errors: string[] = [];
    for (const it of items) {
      if (!it.code) continue;
      const pr = parseDecimal(it.price);
      if (!pr.ok) {
        errors.push(`${it.code}: fiyat ${pr.error}`);
        continue;
      }
      try {
        const p = await api<{ id: string; code: string; name: string }>("/api/v1/pigments", {
          body: { code: it.code, name: it.name || it.code, pricePerKg: canPrice && pr.value ? pr.value : null },
        });
        added.push({ id: p.id, code: p.code, name: p.name, price: canPrice ? pr.value : null });
      } catch (e) {
        errors.push(`${it.code}: ${(e as Error).message}`);
      }
    }
    if (added.length) onAdded(added);
    setBusy(false);
    setMsg(
      errors.length
        ? { kind: "error", text: (added.length ? `${added.length} pigment eklendi. ` : "") + errors.join(" · ") }
        : { kind: "ok", text: `${added.map((a) => a.code).join(", ")} eklendi – tabloda sütun olarak göründü.` },
    );
    return errors.length === 0;
  }

  async function submitOne(e?: React.FormEvent) {
    e?.preventDefault();
    if (!code.trim()) return;
    if (await create([{ code: code.trim(), name: name.trim(), price }])) {
      setCode("");
      setName("");
      setPrice("");
    }
    codeRef.current?.focus();
  }

  function onCodePaste(e: React.ClipboardEvent<HTMLInputElement>) {
    const text = e.clipboardData.getData("text/plain");
    if (!isMultiCellPaste(text)) return;
    e.preventDefault();
    const items = parseClipboardGrid(text).map((r) => ({ code: r[0] ?? "", name: r[1] ?? "", price: r[2] ?? "" }));
    void create(items);
  }

  return (
    <Card>
      <CardHeader>
        <CardTitle>1. Pigmentler</CardTitle>
        <CardDescription>
          Her pigment aşağıdaki tabloda bir sütundur. Tıklayarak sütunu gizleyip gösterebilirsiniz. Excel&apos;den “Kod – Ad – Fiyat”
          sütunlarını kopyalayıp Kod kutusuna yapıştırırsanız hepsi birden eklenir.
        </CardDescription>
      </CardHeader>
      <CardContent className="flex flex-col gap-4">
        <div className="flex flex-wrap gap-1.5">
          {pigments.length === 0 && <span className="text-sm text-muted-foreground">Henüz pigment yok – aşağıdan ekleyin.</span>}
          {pigments.map((p) => {
            const off = hidden.has(p.id);
            return (
              <button
                key={p.id}
                type="button"
                onClick={() => onToggle(p.id)}
                title={`${p.name}${p.price ? ` · ${formatNumber(p.price, 2)} /kg` : " · fiyat yok"}`}
                className={cn(
                  "inline-flex items-center gap-1 rounded-md border px-2 py-1 font-mono text-xs",
                  off ? "border-dashed text-muted-foreground line-through" : "bg-accent/50",
                )}
              >
                {off ? <EyeOff className="size-3" /> : <Eye className="size-3" />}
                {p.code}
              </button>
            );
          })}
          {hidden.size > 0 && (
            <button type="button" className="text-xs text-primary underline" onClick={onShowAll}>
              Tümünü göster
            </button>
          )}
        </div>
        {canWrite && (
          <form onSubmit={submitOne} className="flex flex-wrap items-end gap-2">
            <label className="flex flex-col gap-1 text-xs font-medium">
              Kod
              <Input ref={codeRef} className="w-32 font-mono" value={code} onChange={(e) => setCode(e.target.value)} onPaste={onCodePaste} placeholder="örn. R-101" />
            </label>
            <label className="flex flex-col gap-1 text-xs font-medium">
              Ad (opsiyonel)
              <Input className="w-56" value={name} onChange={(e) => setName(e.target.value)} placeholder="örn. Demir oksit kırmızı" />
            </label>
            {canPrice && (
              <label className="flex flex-col gap-1 text-xs font-medium">
                Fiyat ₺/kg (opsiyonel)
                <Input className="w-32" inputMode="decimal" value={price} onChange={(e) => setPrice(e.target.value)} />
              </label>
            )}
            <Button type="submit" size="sm" className="mb-0.5" disabled={busy || !code.trim()}>
              <Plus /> Pigment ekle
            </Button>
            {msg && <span className={cn("mb-2 text-sm", msg.kind === "error" ? "text-destructive" : "text-emerald-700")}>{msg.text}</span>}
          </form>
        )}
      </CardContent>
    </Card>
  );
}
