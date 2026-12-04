import type { Lab, LCh, XYZ } from "./types";
import { whitePoint } from "./whitepoints";

const EPSILON = 216 / 24389; // (6/29)^3
const KAPPA = 24389 / 27; // (29/3)^3

/** CIE XYZ → CIELAB relative to the given reference white. */
export function xyzToLab(xyz: XYZ, white: XYZ = whitePoint("D65", "2")): Lab {
  const f = (t: number) => (t > EPSILON ? Math.cbrt(t) : (KAPPA * t + 16) / 116);
  const fx = f(xyz.X / white.X);
  const fy = f(xyz.Y / white.Y);
  const fz = f(xyz.Z / white.Z);
  return { L: 116 * fy - 16, a: 500 * (fx - fy), b: 200 * (fy - fz) };
}

/** CIELAB → CIE XYZ relative to the given reference white. */
export function labToXyz(lab: Lab, white: XYZ = whitePoint("D65", "2")): XYZ {
  const fy = (lab.L + 16) / 116;
  const fx = fy + lab.a / 500;
  const fz = fy - lab.b / 200;
  const inv = (f: number) => {
    const f3 = f * f * f;
    return f3 > EPSILON ? f3 : (116 * f - 16) / KAPPA;
  };
  const yr = lab.L > KAPPA * EPSILON ? fy * fy * fy : lab.L / KAPPA;
  return { X: inv(fx) * white.X, Y: yr * white.Y, Z: inv(fz) * white.Z };
}

export function labToLch(lab: Lab): LCh {
  const C = Math.hypot(lab.a, lab.b);
  let h = (Math.atan2(lab.b, lab.a) * 180) / Math.PI;
  if (h < 0) h += 360;
  return { L: lab.L, C, h };
}

export function lchToLab(lch: LCh): Lab {
  const r = (lch.h * Math.PI) / 180;
  return { L: lch.L, a: lch.C * Math.cos(r), b: lch.C * Math.sin(r) };
}

// ---------------------------------------------------------------------------
// sRGB (IEC 61966-2-1, D65). FOR DISPLAY SWATCHES ONLY – screen colours are not
// measurements and are never used for colour-difference calculations.
// ---------------------------------------------------------------------------

const M_XYZ_TO_SRGB = [
  [3.2404542, -1.5371385, -0.4985314],
  [-0.969266, 1.8760108, 0.041556],
  [0.0556434, -0.2040259, 1.0572252],
];
const M_SRGB_TO_XYZ = [
  [0.4124564, 0.3575761, 0.1804375],
  [0.2126729, 0.7151522, 0.072175],
  [0.0193339, 0.119192, 0.9503041],
];

const compand = (c: number) => (c <= 0.0031308 ? 12.92 * c : 1.055 * Math.pow(c, 1 / 2.4) - 0.055);
const linearize = (c: number) => (c <= 0.04045 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4));

export interface Rgb {
  r: number; // 0..255
  g: number;
  b: number;
  /** True when the colour was outside the sRGB gamut and had to be clipped. */
  clipped: boolean;
}

/** Lab (D65/2°) → sRGB for on-screen preview. */
export function labToSrgb(lab: Lab): Rgb {
  const { X, Y, Z } = labToXyz(lab, whitePoint("D65", "2"));
  const v = [X / 100, Y / 100, Z / 100];
  let clipped = false;
  const out = M_XYZ_TO_SRGB.map((row) => {
    const lin = row[0] * v[0] + row[1] * v[1] + row[2] * v[2];
    let c = compand(lin) * 255;
    if (c < -0.5 || c > 255.5) clipped = true;
    c = Math.min(255, Math.max(0, c));
    return Math.round(c);
  });
  return { r: out[0], g: out[1], b: out[2], clipped };
}

/** sRGB → Lab (D65/2°). Used only for supplementary photo estimates. */
export function srgbToLab(r: number, g: number, b: number): Lab {
  const lin = [r, g, b].map((c) => linearize(c / 255));
  const [X, Y, Z] = M_SRGB_TO_XYZ.map(
    (row) => (row[0] * lin[0] + row[1] * lin[1] + row[2] * lin[2]) * 100,
  );
  return xyzToLab({ X, Y, Z }, whitePoint("D65", "2"));
}

export function rgbToHex({ r, g, b }: { r: number; g: number; b: number }): string {
  return "#" + [r, g, b].map((c) => c.toString(16).padStart(2, "0")).join("");
}

export function labToHex(lab: Lab): string {
  return rgbToHex(labToSrgb(lab));
}
