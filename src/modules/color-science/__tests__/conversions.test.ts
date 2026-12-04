import { describe, expect, it } from "vitest";
import {
  labToHex,
  labToLch,
  labToSrgb,
  labToXyz,
  lchToLab,
  srgbToLab,
  xyzToLab,
} from "../conversions";
import { whitePoint } from "../whitepoints";

describe("XYZ ↔ Lab", () => {
  it("maps the reference white to L*=100, a*=b*=0", () => {
    const wp = whitePoint("D65", "10");
    const lab = xyzToLab(wp, wp);
    expect(lab.L).toBeCloseTo(100, 10);
    expect(lab.a).toBeCloseTo(0, 10);
    expect(lab.b).toBeCloseTo(0, 10);
  });

  it("round-trips including the dark linear segment", () => {
    for (const lab of [
      { L: 53.2, a: 80.1, b: 67.2 },
      { L: 5, a: 2, b: -3 },
      { L: 0.5, a: 0.1, b: 0.1 },
      { L: 95, a: -1, b: 3 },
    ]) {
      const back = xyzToLab(labToXyz(lab));
      expect(back.L).toBeCloseTo(lab.L, 9);
      expect(back.a).toBeCloseTo(lab.a, 9);
      expect(back.b).toBeCloseTo(lab.b, 9);
    }
  });

  it("Y=18.42 (middle grey) → L* ≈ 50", () => {
    const wp = whitePoint("D65", "2");
    expect(xyzToLab({ X: wp.X * 0.1842, Y: 18.42, Z: wp.Z * 0.1842 }, wp).L).toBeCloseTo(50, 1);
  });
});

describe("LCh", () => {
  it("round-trips and normalises hue to [0, 360)", () => {
    const lch = labToLch({ L: 50, a: -10, b: -10 });
    expect(lch.h).toBeCloseTo(225, 10);
    const back = lchToLab(lch);
    expect(back.a).toBeCloseTo(-10, 10);
    expect(back.b).toBeCloseTo(-10, 10);
  });
});

describe("sRGB display conversion", () => {
  it("sRGB red has the well-known Lab values", () => {
    const lab = srgbToLab(255, 0, 0);
    expect(lab.L).toBeCloseTo(53.24, 1);
    expect(lab.a).toBeCloseTo(80.09, 1);
    expect(lab.b).toBeCloseTo(67.2, 1);
  });

  it("white and black", () => {
    expect(labToHex({ L: 100, a: 0, b: 0 })).toBe("#ffffff");
    expect(labToHex({ L: 0, a: 0, b: 0 })).toBe("#000000");
  });

  it("flags out-of-gamut colours as clipped", () => {
    expect(labToSrgb({ L: 50, a: 0, b: 0 }).clipped).toBe(false);
    expect(labToSrgb({ L: 50, a: -120, b: 100 }).clipped).toBe(true);
  });
});
