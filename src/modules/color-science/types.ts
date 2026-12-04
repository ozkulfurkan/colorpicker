/** CIE 1976 L*a*b* colour. */
export interface Lab {
  L: number;
  a: number;
  b: number;
}

/** CIE XYZ tristimulus values, scaled so that Y of the white point = 100. */
export interface XYZ {
  X: number;
  Y: number;
  Z: number;
}

export interface LCh {
  L: number;
  C: number;
  h: number; // hue angle, degrees [0, 360)
}

export type Observer = "2" | "10";
export type Illuminant = "A" | "C" | "D50" | "D55" | "D65" | "D75" | "F2" | "F7" | "F11";

export interface MeasurementConditions {
  illuminant: string;
  observer: string;
  geometry?: string | null;
  specularMode?: string | null;
}
