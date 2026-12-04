/**
 * Formulation batch arithmetic – pure and deterministic.
 *
 * Canonical basis: dosage in grams of pigment per kg of BASE POLYMER.
 *   pigment grams for a batch = dosage × base kg
 *   % on base polymer          = dosage / 10
 *   total batch weight         = base polymer + Σ pigments
 */

export interface IngredientDosage {
  pigmentId: string;
  dosageGPerKgBase: number;
}

export type BatchSpec =
  /** Base polymer weight is given; total grows with pigment additions. */
  | { mode: "base"; baseKg: number }
  /** Total batch weight is given; base polymer is solved for. */
  | { mode: "total"; totalKg: number };

export interface ScaledLine {
  pigmentId: string;
  dosageGPerKgBase: number;
  grams: number;
  pctOfBase: number;
  pctOfTotal: number;
}

export interface ScaledBatch {
  baseKg: number;
  pigmentsKg: number;
  totalKg: number;
  lines: ScaledLine[];
}

function assertDosages(ingredients: IngredientDosage[]) {
  const seen = new Set<string>();
  for (const i of ingredients) {
    if (!Number.isFinite(i.dosageGPerKgBase) || i.dosageGPerKgBase < 0) {
      throw new Error(`Invalid dosage for pigment ${i.pigmentId}: ${i.dosageGPerKgBase}`);
    }
    if (seen.has(i.pigmentId)) throw new Error(`Duplicate pigment ${i.pigmentId}`);
    seen.add(i.pigmentId);
  }
}

export function scaleBatch(ingredients: IngredientDosage[], spec: BatchSpec): ScaledBatch {
  assertDosages(ingredients);
  const sumDosageKgPerKg = ingredients.reduce((s, i) => s + i.dosageGPerKgBase, 0) / 1000;
  let baseKg: number;
  if (spec.mode === "base") {
    if (!(spec.baseKg > 0)) throw new Error("baseKg must be > 0");
    baseKg = spec.baseKg;
  } else {
    if (!(spec.totalKg > 0)) throw new Error("totalKg must be > 0");
    baseKg = spec.totalKg / (1 + sumDosageKgPerKg);
  }
  const pigmentsKg = baseKg * sumDosageKgPerKg;
  const totalKg = baseKg + pigmentsKg;
  return {
    baseKg,
    pigmentsKg,
    totalKg,
    lines: ingredients.map((i) => {
      const grams = i.dosageGPerKgBase * baseKg;
      return {
        pigmentId: i.pigmentId,
        dosageGPerKgBase: i.dosageGPerKgBase,
        grams,
        pctOfBase: i.dosageGPerKgBase / 10,
        pctOfTotal: (grams / 1000 / totalKg) * 100,
      };
    }),
  };
}

/** Convert quantities recorded for a reference batch (grams per `referenceBaseKg`) to canonical dosage. */
export function toCanonicalDosage(enteredGrams: number, referenceBaseKg: number): number {
  if (!(referenceBaseKg > 0)) throw new Error("referenceBaseKg must be > 0");
  if (!Number.isFinite(enteredGrams) || enteredGrams < 0) throw new Error("grams must be ≥ 0");
  return enteredGrams / referenceBaseKg;
}

export interface PricedLine {
  pigmentId: string;
  dosageGPerKgBase: number;
  pricePerKg: number | null;
}

/**
 * Pigment cost per kg of base polymer. Returns `complete: false` and a null
 * total when any price is missing – never silently treats missing prices as 0.
 */
export function pigmentCostPerKgBase(lines: PricedLine[]) {
  const perLine = lines.map((l) => ({
    pigmentId: l.pigmentId,
    cost: l.pricePerKg === null ? null : (l.dosageGPerKgBase / 1000) * l.pricePerKg,
  }));
  const complete = perLine.every((l) => l.cost !== null);
  return {
    lines: perLine,
    complete,
    total: complete ? perLine.reduce((s, l) => s + (l.cost as number), 0) : null,
    missingPrices: perLine.filter((l) => l.cost === null).map((l) => l.pigmentId),
  };
}

/** Standard batch presets offered in the UI (kg of base polymer). */
export const BATCH_PRESETS_KG = [1, 5, 10, 25, 100, 500] as const;
