"use client";

import { useMemo, useState } from "react";
import { BATCH_PRESETS_KG, scaleBatch } from "@/modules/formulation/batch";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Table, TBody, TD, TH, THead, TR } from "@/components/ui/table";
import { formatNumber } from "@/lib/utils";

export interface ScalerIngredient {
  pigmentId: string;
  pigmentCode: string;
  pigmentName: string;
  dosageGPerKgBase: number;
}

/** Interactive batch scaling using the pure, tested formulation module. */
export function BatchScaler({ ingredients, initialKg }: { ingredients: ScalerIngredient[]; initialKg: number }) {
  const [mode, setMode] = useState<"base" | "total">("base");
  const [kg, setKg] = useState(String(initialKg));
  const value = Number(kg.replace(",", "."));

  const scaled = useMemo(() => {
    if (!(value > 0)) return null;
    return scaleBatch(
      ingredients.map((i) => ({ pigmentId: i.pigmentId, dosageGPerKgBase: i.dosageGPerKgBase })),
      mode === "base" ? { mode: "base", baseKg: value } : { mode: "total", totalKg: value },
    );
  }, [ingredients, mode, value]);

  return (
    <div className="flex flex-col gap-3">
      <div className="flex flex-wrap items-center gap-2">
        {BATCH_PRESETS_KG.map((p) => (
          <Button key={p} type="button" size="sm" variant={value === p ? "default" : "outline"} onClick={() => setKg(String(p))}>
            {p} kg
          </Button>
        ))}
        <Input className="w-24" inputMode="decimal" value={kg} onChange={(e) => setKg(e.target.value)} aria-label="Özel parti (kg)" />
        <div className="ml-2 flex overflow-hidden rounded-md border text-xs">
          <button type="button" className={`px-2 py-1.5 ${mode === "base" ? "bg-primary text-white" : ""}`} onClick={() => setMode("base")}>
            Baz polimer
          </button>
          <button type="button" className={`px-2 py-1.5 ${mode === "total" ? "bg-primary text-white" : ""}`} onClick={() => setMode("total")}>
            Toplam parti
          </button>
        </div>
      </div>
      {scaled && (
        <>
          <Table>
            <THead>
              <TR>
                <TH>Pigment</TH>
                <TH className="text-right">Miktar (g)</TH>
                <TH className="text-right">Baz polimere göre %</TH>
                <TH className="text-right">g / kg baz</TH>
              </TR>
            </THead>
            <TBody>
              {scaled.lines.map((l, i) => (
                <TR key={l.pigmentId}>
                  <TD>
                    <span className="font-mono font-medium">{ingredients[i].pigmentCode}</span>{" "}
                    <span className="text-muted-foreground">{ingredients[i].pigmentName}</span>
                  </TD>
                  <TD className="text-right font-medium">{formatNumber(l.grams, 2)}</TD>
                  <TD className="text-right">{formatNumber(l.pctOfBase, 4)}</TD>
                  <TD className="text-right text-muted-foreground">{formatNumber(l.dosageGPerKgBase, 4)}</TD>
                </TR>
              ))}
            </TBody>
          </Table>
          <p className="text-xs text-muted-foreground">
            Baz polimer {formatNumber(scaled.baseKg, 3)} kg + pigmentler {formatNumber(scaled.pigmentsKg * 1000, 2)} g = toplam{" "}
            {formatNumber(scaled.totalKg, 3)} kg
          </p>
        </>
      )}
    </div>
  );
}
