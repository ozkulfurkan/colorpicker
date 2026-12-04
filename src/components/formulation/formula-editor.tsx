"use client";

import { useState } from "react";
import { Plus, Trash2 } from "lucide-react";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Select } from "@/components/ui/select";
import { Field } from "@/components/ui/field";
import { api } from "@/lib/api-client";

export interface PigmentOption {
  id: string;
  code: string;
  name: string;
}

export interface FormulaLine {
  pigmentId: string;
  quantity: string;
}

export interface FormulaState {
  referenceBaseKg: string;
  lines: FormulaLine[];
}

export const emptyFormula = (): FormulaState => ({ referenceBaseKg: "", lines: [{ pigmentId: "", quantity: "" }] });

const num = (s: string) => Number(s.replace(",", "."));

/** Converts the editor state to the API payload, or returns a Turkish error message. */
export function formulaPayload(f: FormulaState): { referenceBaseKg: number; lines: { pigmentId: string; quantityG: number }[] } | string {
  const filled = f.lines.filter((l) => l.pigmentId || l.quantity);
  if (filled.length === 0) return "En az bir pigment satırı girin.";
  const base = num(f.referenceBaseKg);
  if (!(base > 0)) return "Reçetenin ait olduğu baz polimer miktarını (kg) girin.";
  const lines = [];
  for (const l of filled) {
    if (!l.pigmentId) return "Her satırda pigment seçin.";
    const q = num(l.quantity);
    if (!(q >= 0) || l.quantity.trim() === "") return "Her satır için gram miktarı girin.";
    lines.push({ pigmentId: l.pigmentId, quantityG: q });
  }
  if (new Set(lines.map((l) => l.pigmentId)).size !== lines.length) return "Aynı pigment iki kez seçilmiş.";
  return { referenceBaseKg: base, lines };
}

export function FormulaEditor({
  value,
  onChange,
  pigments: initialPigments,
}: {
  value: FormulaState;
  onChange: (v: FormulaState) => void;
  pigments: PigmentOption[];
}) {
  const [pigments, setPigments] = useState(initialPigments);
  const [quick, setQuick] = useState<{ code: string; name: string; forLine: number } | null>(null);
  const [quickError, setQuickError] = useState<string | null>(null);

  const setLine = (i: number, patch: Partial<FormulaLine>) =>
    onChange({ ...value, lines: value.lines.map((l, j) => (j === i ? { ...l, ...patch } : l)) });

  async function createPigment() {
    if (!quick) return;
    setQuickError(null);
    try {
      const p = await api<PigmentOption>("/api/v1/pigments", { body: { code: quick.code, name: quick.name } });
      setPigments((ps) => [...ps, p].sort((a, b) => a.code.localeCompare(b.code)));
      setLine(quick.forLine, { pigmentId: p.id });
      setQuick(null);
    } catch (e) {
      setQuickError((e as Error).message);
    }
  }

  return (
    <div className="flex flex-col gap-4">
      <div className="max-w-xs">
        <Field label="Reçetenin baz polimer miktarı (kg)" hint="Kağıttaki gramajlar kaç kg polimer içindi? (ör. 25)">
          <Input inputMode="decimal" value={value.referenceBaseKg} onChange={(e) => onChange({ ...value, referenceBaseKg: e.target.value })} />
        </Field>
      </div>
      <div className="flex flex-col gap-2">
        <div className="grid grid-cols-[1fr_9rem_2.25rem] gap-2 text-xs font-medium text-muted-foreground">
          <span>Pigment</span>
          <span>Miktar (g)</span>
          <span />
        </div>
        {value.lines.map((l, i) => (
          <div key={i} className="grid grid-cols-[1fr_9rem_2.25rem] gap-2">
            <Select
              value={l.pigmentId}
              onChange={(e) => {
                if (e.target.value === "__new") setQuick({ code: "", name: "", forLine: i });
                else setLine(i, { pigmentId: e.target.value });
              }}
            >
              <option value="">Pigment seçin…</option>
              {pigments.map((p) => (
                <option key={p.id} value={p.id}>
                  {p.code} – {p.name}
                </option>
              ))}
              <option value="__new">+ Yeni pigment ekle…</option>
            </Select>
            <Input inputMode="decimal" placeholder="0,0" value={l.quantity} onChange={(e) => setLine(i, { quantity: e.target.value })} />
            <Button
              type="button"
              variant="ghost"
              size="icon"
              aria-label="Satırı sil"
              disabled={value.lines.length === 1}
              onClick={() => onChange({ ...value, lines: value.lines.filter((_, j) => j !== i) })}
            >
              <Trash2 />
            </Button>
          </div>
        ))}
        <Button
          type="button"
          variant="outline"
          size="sm"
          className="self-start"
          onClick={() => onChange({ ...value, lines: [...value.lines, { pigmentId: "", quantity: "" }] })}
        >
          <Plus /> Pigment satırı ekle
        </Button>
      </div>

      {quick && (
        <div className="flex flex-col gap-3 rounded-md border bg-muted/40 p-3">
          <div className="text-sm font-medium">Yeni pigment (detaylar Pigment Veritabanı’ndan tamamlanabilir)</div>
          <div className="grid gap-2 sm:grid-cols-[10rem_1fr]">
            <Input placeholder="Kod" value={quick.code} onChange={(e) => setQuick({ ...quick, code: e.target.value })} />
            <Input placeholder="Ad (ör. Kırmızı demir oksit)" value={quick.name} onChange={(e) => setQuick({ ...quick, name: e.target.value })} />
          </div>
          {quickError && <p className="text-sm text-destructive">{quickError}</p>}
          <div className="flex gap-2">
            <Button type="button" size="sm" onClick={createPigment} disabled={!quick.code.trim() || !quick.name.trim()}>
              Kaydet ve seç
            </Button>
            <Button type="button" size="sm" variant="ghost" onClick={() => setQuick(null)}>
              Vazgeç
            </Button>
          </div>
        </div>
      )}
    </div>
  );
}
