import { describe, expect, it } from "vitest";
import { estimateRegionColor, validateRoi, type RgbImage } from "../index";
import { srgbToLab } from "../../color-science/conversions";
import { deltaE2000 } from "../../color-science/delta-e";

function solid(width: number, height: number, rgb: [number, number, number]): RgbImage {
  const data = new Uint8Array(width * height * 3);
  for (let i = 0; i < width * height; i++) data.set(rgb, i * 3);
  return { data, width, height, channels: 3 };
}

function paint(img: RgbImage, x0: number, y0: number, x1: number, y1: number, rgb: [number, number, number]) {
  for (let y = y0; y < y1; y++) for (let x = x0; x < x1; x++) img.data.set(rgb, (y * img.width + x) * img.channels);
}

const FULL = { x: 0, y: 0, w: 1, h: 1 };

describe("estimateRegionColor", () => {
  it("returns the exact Lab of a uniform sRGB patch", () => {
    const est = estimateRegionColor(solid(100, 100, [120, 70, 40]), FULL);
    const expected = srgbToLab(120, 70, 40);
    expect(deltaE2000(est.lab, expected)).toBeLessThan(1e-9);
    expect(est.uniformityDeltaE00).toBeLessThan(1e-9);
    expect(est.hex).toBe("#784628");
    expect(est.warnings).toEqual([]);
  });

  it("ignores specular glare pixels", () => {
    const img = solid(100, 100, [120, 70, 40]);
    paint(img, 0, 0, 20, 100, [255, 255, 255]); // 20 % glare
    const est = estimateRegionColor(img, FULL);
    expect(deltaE2000(est.lab, srgbToLab(120, 70, 40))).toBeLessThan(1e-9);
    expect(est.sample.excludedFraction).toBeCloseTo(0.2, 2);
  });

  it("only reads the selected region", () => {
    const img = solid(200, 100, [10, 200, 10]);
    paint(img, 100, 0, 200, 100, [200, 30, 30]);
    const est = estimateRegionColor(img, { x: 0.55, y: 0.1, w: 0.4, h: 0.8 });
    expect(deltaE2000(est.lab, srgbToLab(200, 30, 30))).toBeLessThan(1e-9);
  });

  it("averages in linear light, not in gamma-encoded values", () => {
    // Half black-ish, half white-ish: the linear mean is brighter than the 8-bit mean.
    const img = solid(100, 100, [20, 20, 20]);
    paint(img, 50, 0, 100, 100, [240, 240, 240]);
    const est = estimateRegionColor(img, FULL, { trimFraction: 0 });
    const naive = srgbToLab(130, 130, 130);
    expect(est.lab.L).toBeGreaterThan(naive.L + 5);
    expect(est.warnings).toContain("non_uniform");
  });

  it("neutral reference removes a colour cast", () => {
    // Scene under a warm cast: grey card appears (180,160,130) in linear proportion.
    const img = solid(200, 100, [180, 160, 130]);
    paint(img, 100, 0, 200, 100, [150, 100, 60]);
    const card = { x: 0, y: 0, w: 0.45, h: 1 };
    const sampleRoi = { x: 0.55, y: 0, w: 0.45, h: 1 };
    const uncorrected = estimateRegionColor(img, card);
    expect(Math.hypot(uncorrected.lab.a, uncorrected.lab.b)).toBeGreaterThan(5);
    const corrected = estimateRegionColor(img, card, { reference: { kind: "neutral", roi: card } });
    expect(Math.abs(corrected.lab.a)).toBeLessThan(1e-3);
    expect(Math.abs(corrected.lab.b)).toBeLessThan(1e-3);
    expect(corrected.lab.L).toBeCloseTo(uncorrected.lab.L, 4); // exposure kept
    const s = estimateRegionColor(img, sampleRoi, { reference: { kind: "neutral", roi: card } });
    expect(s.reference?.gains[2]).toBeGreaterThan(s.reference!.gains[0]); // blue boosted under warm light
  });

  it("neutral_known_l also normalises exposure", () => {
    const img = solid(100, 100, [100, 100, 100]);
    const est = estimateRegionColor(img, FULL, { reference: { kind: "neutral_known_l", roi: FULL, referenceL: 70 } });
    expect(est.lab.L).toBeCloseTo(70, 4);
  });

  it("is deterministic", () => {
    const img = solid(300, 200, [90, 60, 30]);
    paint(img, 10, 10, 50, 50, [95, 66, 35]);
    expect(estimateRegionColor(img, FULL)).toEqual(estimateRegionColor(img, FULL));
  });

  it("rejects unusable regions", () => {
    expect(() => estimateRegionColor(solid(50, 50, [255, 255, 255]), FULL)).toThrow();
    expect(validateRoi({ x: 0.5, y: 0, w: 0.6, h: 1 })).not.toBeNull();
    expect(validateRoi({ x: 0, y: 0, w: 0, h: 1 })).not.toBeNull();
    expect(validateRoi(FULL)).toBeNull();
  });

  it("flags small regions", () => {
    const est = estimateRegionColor(solid(100, 100, [120, 70, 40]), { x: 0, y: 0, w: 0.1, h: 0.1 });
    expect(est.warnings).toContain("roi_too_small");
  });
});
