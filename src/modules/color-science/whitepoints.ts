import type { Illuminant, Observer, XYZ } from "./types";

/**
 * Reference white tristimulus values (Y = 100) from ASTM E308 / CIE 15.
 * Values are the commonly tabulated ASTM E308 white points.
 */
const WHITE_POINTS: Record<Observer, Record<Illuminant, XYZ>> = {
  "2": {
    A: { X: 109.85, Y: 100, Z: 35.585 },
    C: { X: 98.074, Y: 100, Z: 118.232 },
    D50: { X: 96.422, Y: 100, Z: 82.521 },
    D55: { X: 95.682, Y: 100, Z: 92.149 },
    D65: { X: 95.047, Y: 100, Z: 108.883 },
    D75: { X: 94.972, Y: 100, Z: 122.638 },
    F2: { X: 99.187, Y: 100, Z: 67.395 },
    F7: { X: 95.044, Y: 100, Z: 108.755 },
    F11: { X: 100.966, Y: 100, Z: 64.37 },
  },
  "10": {
    A: { X: 111.144, Y: 100, Z: 35.2 },
    C: { X: 97.285, Y: 100, Z: 116.145 },
    D50: { X: 96.72, Y: 100, Z: 81.427 },
    D55: { X: 95.799, Y: 100, Z: 90.926 },
    D65: { X: 94.811, Y: 100, Z: 107.304 },
    D75: { X: 94.416, Y: 100, Z: 120.641 },
    F2: { X: 103.28, Y: 100, Z: 69.026 },
    F7: { X: 95.792, Y: 100, Z: 107.687 },
    F11: { X: 103.866, Y: 100, Z: 65.627 },
  },
};

export function whitePoint(illuminant: Illuminant, observer: Observer): XYZ {
  const wp = WHITE_POINTS[observer]?.[illuminant];
  if (!wp) throw new Error(`Unsupported illuminant/observer: ${illuminant}/${observer}`);
  return wp;
}

export function isSupportedIlluminant(v: string): v is Illuminant {
  return v in WHITE_POINTS["2"];
}

export function isSupportedObserver(v: string): v is Observer {
  return v === "2" || v === "10";
}
