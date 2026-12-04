export interface SpectralCurve {
  startNm: number;
  intervalNm: number;
  /** Reflectance factor, 0..1. */
  values: number[];
}

export function wavelengths(c: SpectralCurve): number[] {
  return c.values.map((_, i) => c.startNm + i * c.intervalNm);
}

/** Validates a curve: positive interval, finite values, plausible reflectance range. */
export function validateSpectralCurve(c: SpectralCurve): string[] {
  const errors: string[] = [];
  if (!(c.intervalNm > 0)) errors.push("intervalNm must be > 0");
  if (!Number.isFinite(c.startNm)) errors.push("startNm must be a number");
  if (c.values.length < 3) errors.push("at least 3 spectral values are required");
  c.values.forEach((v, i) => {
    if (!Number.isFinite(v)) errors.push(`value[${i}] is not a number`);
    // Fluorescent samples can exceed 1.0 slightly; values far outside are almost certainly % units.
    else if (v < -0.05 || v > 1.5) errors.push(`value[${i}]=${v} is outside 0..1.5 (percent values must be divided by 100)`);
  });
  return errors;
}

/**
 * Resample to a common grid by linear interpolation. Returns null outside the
 * measured range (no extrapolation).
 */
export function sampleAt(c: SpectralCurve, nm: number): number | null {
  const pos = (nm - c.startNm) / c.intervalNm;
  if (pos < 0 || pos > c.values.length - 1) return null;
  const i = Math.floor(pos);
  const t = pos - i;
  if (t === 0) return c.values[i];
  return c.values[i] * (1 - t) + c.values[i + 1] * t;
}

export interface SpectralComparison {
  /** Root-mean-square reflectance difference over the overlapping range (0..1 units). */
  rms: number;
  /** Largest absolute difference and where it occurs. */
  maxAbsDiff: number;
  maxAbsDiffNm: number;
  overlapStartNm: number;
  overlapEndNm: number;
  points: number;
}

/**
 * Compare two reflectance curves on their overlapping range at `stepNm`.
 * Useful for metamerism screening: two samples can have a low ΔE under one
 * illuminant but very different curves.
 */
export function compareSpectra(x: SpectralCurve, y: SpectralCurve, stepNm = 10): SpectralComparison | null {
  const xEnd = x.startNm + (x.values.length - 1) * x.intervalNm;
  const yEnd = y.startNm + (y.values.length - 1) * y.intervalNm;
  const start = Math.max(x.startNm, y.startNm);
  const end = Math.min(xEnd, yEnd);
  if (end <= start) return null;
  let sumSq = 0;
  let n = 0;
  let maxAbs = -1;
  let maxNm = start;
  for (let nm = start; nm <= end + 1e-9; nm += stepNm) {
    const vx = sampleAt(x, nm);
    const vy = sampleAt(y, nm);
    if (vx === null || vy === null) continue;
    const d = vx - vy;
    sumSq += d * d;
    n++;
    if (Math.abs(d) > maxAbs) {
      maxAbs = Math.abs(d);
      maxNm = nm;
    }
  }
  if (n === 0) return null;
  return {
    rms: Math.sqrt(sumSq / n),
    maxAbsDiff: maxAbs,
    maxAbsDiffNm: maxNm,
    overlapStartNm: start,
    overlapEndNm: end,
    points: n,
  };
}
