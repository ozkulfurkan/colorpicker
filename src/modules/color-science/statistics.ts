import { deltaE2000 } from "./delta-e";
import type { Lab, MeasurementConditions } from "./types";

/** Canonical key so only readings taken under identical conditions are averaged together. */
export function conditionsKey(c: MeasurementConditions): string {
  const norm = (v: string | null | undefined) => (v ?? "?").trim().toUpperCase();
  return `${norm(c.illuminant)}/${norm(c.observer)}|${norm(c.geometry)}|${norm(c.specularMode)}`;
}

export interface LabAverage {
  mean: Lab;
  count: number;
  /** Sample standard deviation per channel (0 when count < 2). */
  sd: Lab;
  /** Mean CIEDE2000 of each reading from the mean – a repeatability indicator. */
  meanDeltaE00FromMean: number;
  maxDeltaE00FromMean: number;
}

/**
 * Average repeated readings of the SAME sample under the SAME conditions.
 * Averaging in L*a*b* is acceptable for small spreads (repeat readings of one
 * sample); callers must not average readings from different conditions – see
 * `averageByConditions`.
 */
export function averageLab(readings: Lab[]): LabAverage {
  if (readings.length === 0) throw new Error("Cannot average zero readings");
  const n = readings.length;
  const mean = {
    L: readings.reduce((s, r) => s + r.L, 0) / n,
    a: readings.reduce((s, r) => s + r.a, 0) / n,
    b: readings.reduce((s, r) => s + r.b, 0) / n,
  };
  const sdOf = (k: keyof Lab) =>
    n < 2 ? 0 : Math.sqrt(readings.reduce((s, r) => s + (r[k] - mean[k]) ** 2, 0) / (n - 1));
  const des = readings.map((r) => deltaE2000(r, mean));
  return {
    mean,
    count: n,
    sd: { L: sdOf("L"), a: sdOf("a"), b: sdOf("b") },
    meanDeltaE00FromMean: des.reduce((s, d) => s + d, 0) / n,
    maxDeltaE00FromMean: Math.max(...des),
  };
}

export interface ConditionedReading extends Lab, MeasurementConditions {}

/** Groups readings by measurement conditions and averages each group separately. */
export function averageByConditions(readings: ConditionedReading[]): Map<string, LabAverage> {
  const groups = new Map<string, Lab[]>();
  for (const r of readings) {
    const key = conditionsKey(r);
    const list = groups.get(key) ?? [];
    list.push({ L: r.L, a: r.a, b: r.b });
    groups.set(key, list);
  }
  const out = new Map<string, LabAverage>();
  for (const [key, list] of groups) out.set(key, averageLab(list));
  return out;
}
