import { deltaE2000Breakdown } from "./delta-e";
import type { Lab } from "./types";

export interface ColorCandidate<T = unknown> {
  id: string;
  lab: Lab;
  /** Polymer / product category of the reference. */
  category: string | null;
  /** Measurement conditions key – references measured differently are flagged. */
  conditionsKey?: string | null;
  data?: T;
}

export interface RankedColor<T = unknown> extends ColorCandidate<T> {
  deltaE00: number;
  dL: number;
  dC: number;
  dH: number;
  sameCategory: boolean;
  sameConditions: boolean | null;
}

export interface NearestOptions {
  k?: number;
  /** Required category. Formulations are only transferable within one polymer category. */
  category?: string | null;
  /** When true, other categories are included (for visual comparison only). */
  includeOtherCategories?: boolean;
  targetConditionsKey?: string | null;
  maxDeltaE00?: number;
}

/**
 * Brute-force k-nearest-neighbour search ranked by CIEDE2000. CIEDE2000 is not
 * a metric, so spatial indexes cannot be used safely; with a few thousand
 * references brute force is well under a millisecond per query.
 */
export function nearestColors<T>(
  target: Lab,
  candidates: ColorCandidate<T>[],
  { k = 5, category = null, includeOtherCategories = false, targetConditionsKey = null, maxDeltaE00 }: NearestOptions = {},
): RankedColor<T>[] {
  const ranked: RankedColor<T>[] = [];
  for (const c of candidates) {
    const sameCategory = category === null || c.category === category;
    if (!sameCategory && !includeOtherCategories) continue;
    const { dE, dL, dC, dH } = deltaE2000Breakdown(target, c.lab);
    if (maxDeltaE00 !== undefined && dE > maxDeltaE00) continue;
    ranked.push({
      ...c,
      deltaE00: dE,
      dL,
      dC,
      dH,
      sameCategory,
      sameConditions:
        targetConditionsKey && c.conditionsKey ? targetConditionsKey === c.conditionsKey : null,
    });
  }
  ranked.sort((x, y) => x.deltaE00 - y.deltaE00 || x.id.localeCompare(y.id));
  return ranked.slice(0, k);
}

/**
 * Qualitative interpretation of a CIEDE2000 value for operators. These bands
 * are common industry rules of thumb, NOT acceptance criteria – the acceptance
 * tolerance is configured per customer/request.
 */
export function describeDeltaE00(dE: number): { level: "excellent" | "good" | "noticeable" | "large"; labelTr: string } {
  if (dE < 0.5) return { level: "excellent", labelTr: "Çok iyi (fark algılanmaz)" };
  if (dE < 1.0) return { level: "good", labelTr: "İyi (yakından bakınca zor algılanır)" };
  if (dE < 2.0) return { level: "noticeable", labelTr: "Algılanabilir fark" };
  return { level: "large", labelTr: "Belirgin fark" };
}
