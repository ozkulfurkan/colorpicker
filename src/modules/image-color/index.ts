/**
 * Image Colour Estimation – pure and deterministic.
 *
 * Estimates the colour of a region of an sRGB photograph. The result is a
 * SUPPLEMENTARY VISUAL ESTIMATE: it depends on lighting, camera processing and
 * surface texture and is never equivalent to a spectrophotometer measurement.
 * It is reliable mainly for RELATIVE comparison between photos taken with the
 * same setup (same light, phone, settings, distance).
 */
import { labToHex, xyzToLab } from "../color-science/conversions";
import { deltaE2000 } from "../color-science/delta-e";
import type { Lab } from "../color-science/types";
import { whitePoint } from "../color-science/whitepoints";

export const IMAGE_COLOR_ENGINE_VERSION = "1.0.0";

export interface RgbImage {
  /** Interleaved 8-bit sRGB pixels, `channels` per pixel (3 or 4; alpha ignored). */
  data: Uint8Array;
  width: number;
  height: number;
  channels: number;
}

/** Region of interest in normalised coordinates (0..1 of width/height). */
export interface Roi {
  x: number;
  y: number;
  w: number;
  h: number;
}

export type ReferenceMode =
  /** No correction – rely on a fixed photo setup. */
  | { kind: "none" }
  /** A neutral (white/grey) card in the frame: removes colour casts, keeps exposure. */
  | { kind: "neutral"; roi: Roi }
  /** A neutral card with known L*: removes colour cast AND normalises exposure. */
  | { kind: "neutral_known_l"; roi: Roi; referenceL: number };

export interface EstimateOptions {
  reference?: ReferenceMode;
  /** Pixels with any channel ≥ this are treated as clipped/specular glare. */
  clipThreshold?: number;
  /** Pixels with all channels ≤ this are treated as crushed shadow. */
  shadowThreshold?: number;
  /** Fraction trimmed at each end of the luminance distribution (texture shadows/highlights). */
  trimFraction?: number;
  /** Max pixels examined per region (uniform stride sampling). */
  maxPixels?: number;
}

export type EstimateWarning =
  | "roi_too_small"
  | "high_glare"
  | "non_uniform"
  | "overexposed"
  | "underexposed"
  | "reference_glare"
  | "reference_not_neutral_enough"
  | "out_of_srgb_gamut";

export interface RegionStats {
  pixelsSampled: number;
  pixelsUsed: number;
  /** Fraction rejected as glare/clipped or crushed shadow (luminance trimming not included). */
  excludedFraction: number;
  /** Mean linear sRGB (0..1) of used pixels, before correction. */
  meanLinear: [number, number, number];
}

export interface ColorEstimate {
  lab: Lab;
  hex: string;
  /** Mean CIEDE2000 of individual pixels from the estimate (texture / uniformity indicator). */
  uniformityDeltaE00: number;
  sample: RegionStats;
  reference: (RegionStats & { gains: [number, number, number] }) | null;
  warnings: EstimateWarning[];
  algorithmVersion: string;
  /** Assumption used to convert RGB to Lab. */
  assumption: "sRGB/D65/2deg";
}

const LIN = new Float64Array(256);
for (let i = 0; i < 256; i++) {
  const c = i / 255;
  LIN[i] = c <= 0.04045 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4);
}

// Linear sRGB → XYZ (D65), ×100
const M = [
  [0.4124564, 0.3575761, 0.1804375],
  [0.2126729, 0.7151522, 0.072175],
  [0.0193339, 0.119192, 0.9503041],
];

function linearToLab(r: number, g: number, b: number): Lab {
  const X = (M[0][0] * r + M[0][1] * g + M[0][2] * b) * 100;
  const Y = (M[1][0] * r + M[1][1] * g + M[1][2] * b) * 100;
  const Z = (M[2][0] * r + M[2][1] * g + M[2][2] * b) * 100;
  return xyzToLab({ X, Y, Z }, whitePoint("D65", "2"));
}

const luminance = (r: number, g: number, b: number) => M[1][0] * r + M[1][1] * g + M[1][2] * b;

export function validateRoi(roi: Roi): string | null {
  const vals = [roi.x, roi.y, roi.w, roi.h];
  if (vals.some((v) => !Number.isFinite(v))) return "ROI değerleri sayı olmalı";
  if (roi.w <= 0 || roi.h <= 0) return "ROI genişlik/yükseklik sıfırdan büyük olmalı";
  if (roi.x < 0 || roi.y < 0 || roi.x + roi.w > 1 + 1e-9 || roi.y + roi.h > 1 + 1e-9) {
    return "ROI görüntü sınırları içinde olmalı";
  }
  return null;
}

interface CollectedRegion {
  pixels: Float64Array; // linear rgb triplets of used pixels
  used: number;
  sampled: number;
  /** Pixels rejected as clipped glare or crushed shadow (before luminance trimming). */
  rejected: number;
}

function collectRegion(img: RgbImage, roi: Roi, o: Required<Omit<EstimateOptions, "reference">>): CollectedRegion {
  const err = validateRoi(roi);
  if (err) throw new Error(err);
  if (img.channels < 3) throw new Error("Image must have at least 3 channels");
  const x0 = Math.floor(roi.x * img.width);
  const y0 = Math.floor(roi.y * img.height);
  const x1 = Math.min(img.width, Math.ceil((roi.x + roi.w) * img.width));
  const y1 = Math.min(img.height, Math.ceil((roi.y + roi.h) * img.height));
  const total = Math.max(0, (x1 - x0) * (y1 - y0));
  const stride = Math.max(1, Math.ceil(Math.sqrt(total / o.maxPixels)));

  const kept: number[] = [];
  let sampled = 0;
  for (let y = y0; y < y1; y += stride) {
    for (let x = x0; x < x1; x += stride) {
      sampled++;
      const i = (y * img.width + x) * img.channels;
      const r8 = img.data[i];
      const g8 = img.data[i + 1];
      const b8 = img.data[i + 2];
      if (r8 >= o.clipThreshold || g8 >= o.clipThreshold || b8 >= o.clipThreshold) continue;
      if (r8 <= o.shadowThreshold && g8 <= o.shadowThreshold && b8 <= o.shadowThreshold) continue;
      kept.push(LIN[r8], LIN[g8], LIN[b8]);
    }
  }

  // Trim luminance tails (texture shadows / micro-highlights).
  const n = kept.length / 3;
  let indices = Array.from({ length: n }, (_, k) => k);
  if (n >= 20 && o.trimFraction > 0) {
    const lum = indices.map((k) => luminance(kept[3 * k], kept[3 * k + 1], kept[3 * k + 2]));
    indices.sort((p, q) => lum[p] - lum[q] || p - q);
    const cut = Math.floor(n * o.trimFraction);
    indices = indices.slice(cut, n - cut);
  }
  const pixels = new Float64Array(indices.length * 3);
  indices.forEach((k, j) => {
    pixels[3 * j] = kept[3 * k];
    pixels[3 * j + 1] = kept[3 * k + 1];
    pixels[3 * j + 2] = kept[3 * k + 2];
  });
  return { pixels, used: indices.length, sampled, rejected: sampled - n };
}

function meanOf(region: CollectedRegion): [number, number, number] {
  if (region.used === 0) return [0, 0, 0];
  let r = 0;
  let g = 0;
  let b = 0;
  for (let j = 0; j < region.used; j++) {
    r += region.pixels[3 * j];
    g += region.pixels[3 * j + 1];
    b += region.pixels[3 * j + 2];
  }
  return [r / region.used, g / region.used, b / region.used];
}

/** L* → relative luminance Y (0..1). */
function lToY(L: number): number {
  const fy = (L + 16) / 116;
  return L > 8 ? fy * fy * fy : L / (24389 / 27);
}

export function estimateRegionColor(img: RgbImage, sampleRoi: Roi, options: EstimateOptions = {}): ColorEstimate {
  const o = {
    clipThreshold: options.clipThreshold ?? 250,
    shadowThreshold: options.shadowThreshold ?? 3,
    trimFraction: options.trimFraction ?? 0.05,
    maxPixels: options.maxPixels ?? 40_000,
  };
  const reference = options.reference ?? { kind: "none" };
  const warnings: EstimateWarning[] = [];

  const sample = collectRegion(img, sampleRoi, o);
  if (sample.used < 50) {
    throw new Error("Seçilen bölgede yeterli kullanılabilir piksel yok (parlama/aşırı karanlık veya bölge çok küçük).");
  }
  if (sample.sampled < 400) warnings.push("roi_too_small");
  const sampleExcluded = sample.rejected / sample.sampled;
  if (sampleExcluded > 0.3) warnings.push("high_glare");
  const sMean = meanOf(sample);

  let gains: [number, number, number] = [1, 1, 1];
  let refStats: ColorEstimate["reference"] = null;
  if (reference.kind !== "none") {
    const ref = collectRegion(img, reference.roi, o);
    if (ref.used < 50) throw new Error("Referans kart bölgesinde yeterli kullanılabilir piksel yok.");
    const rMean = meanOf(ref);
    const refExcluded = ref.rejected / ref.sampled;
    if (refExcluded > 0.3) warnings.push("reference_glare");
    // A neutral card photographed under a strong cast is still correctable, but
    // an extreme cast suggests the wrong region was selected.
    const maxC = Math.max(...rMean);
    const minC = Math.min(...rMean);
    if (minC <= 0 || maxC / minC > 2) warnings.push("reference_not_neutral_enough");
    const targetY = reference.kind === "neutral_known_l" ? lToY(reference.referenceL) : luminance(rMean[0], rMean[1], rMean[2]);
    gains = rMean.map((c) => (c > 0 ? targetY / c : 1)) as [number, number, number];
    refStats = {
      pixelsSampled: ref.sampled,
      pixelsUsed: ref.used,
      excludedFraction: refExcluded,
      meanLinear: rMean,
      gains,
    };
  }

  const corr = sMean.map((c, i) => c * gains[i]) as [number, number, number];
  if (corr.some((c) => c > 1)) warnings.push("out_of_srgb_gamut");
  const lab = linearToLab(corr[0], corr[1], corr[2]);
  if (lab.L > 95) warnings.push("overexposed");
  if (lab.L < 5) warnings.push("underexposed");

  // Uniformity: mean ΔE00 of (up to 2000) corrected pixels from the mean colour.
  const step = Math.max(1, Math.floor(sample.used / 2000));
  let sum = 0;
  let cnt = 0;
  for (let j = 0; j < sample.used; j += step) {
    const p = linearToLab(
      sample.pixels[3 * j] * gains[0],
      sample.pixels[3 * j + 1] * gains[1],
      sample.pixels[3 * j + 2] * gains[2],
    );
    sum += deltaE2000(p, lab);
    cnt++;
  }
  const uniformity = sum / cnt;
  if (uniformity > 3) warnings.push("non_uniform");

  return {
    lab,
    hex: labToHex(lab),
    uniformityDeltaE00: uniformity,
    sample: { pixelsSampled: sample.sampled, pixelsUsed: sample.used, excludedFraction: sampleExcluded, meanLinear: sMean },
    reference: refStats,
    warnings,
    algorithmVersion: IMAGE_COLOR_ENGINE_VERSION,
    assumption: "sRGB/D65/2deg",
  };
}

export const WARNING_LABELS_TR: Record<EstimateWarning, string> = {
  roi_too_small: "Seçilen bölge küçük; daha geniş düz bir alan seçin.",
  high_glare: "Bölgenin büyük kısmında parlama/yansıma var; ışık açısını değiştirin.",
  non_uniform: "Bölge renk olarak düzgün değil (doku, gölge veya desen). Sonuç daha belirsiz.",
  overexposed: "Fotoğraf çok açık (aşırı pozlama) olabilir.",
  underexposed: "Fotoğraf çok karanlık olabilir.",
  reference_glare: "Referans kartta parlama var.",
  reference_not_neutral_enough: "Referans bölgesi nötr (beyaz/gri) görünmüyor; doğru alanı seçtiğinizi kontrol edin.",
  out_of_srgb_gamut: "Düzeltilmiş renk sRGB aralığının dışında; referans/pozlama ayarlarını kontrol edin.",
};
