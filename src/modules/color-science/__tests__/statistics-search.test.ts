import { describe, expect, it } from "vitest";
import { averageByConditions, averageLab, conditionsKey } from "../statistics";
import { describeDeltaE00, nearestColors } from "../search";
import { compareSpectra, sampleAt, validateSpectralCurve } from "../spectral";

describe("averageLab", () => {
  it("computes mean, sd and repeatability", () => {
    const avg = averageLab([
      { L: 50, a: 10, b: 10 },
      { L: 52, a: 10, b: 12 },
    ]);
    expect(avg.mean).toEqual({ L: 51, a: 10, b: 11 });
    expect(avg.count).toBe(2);
    expect(avg.sd.L).toBeCloseTo(Math.SQRT2, 10);
    expect(avg.sd.a).toBe(0);
    expect(avg.maxDeltaE00FromMean).toBeGreaterThan(0);
  });

  it("rejects empty input", () => {
    expect(() => averageLab([])).toThrow();
  });

  it("never averages readings taken under different conditions", () => {
    const groups = averageByConditions([
      { L: 50, a: 0, b: 0, illuminant: "D65", observer: "10", geometry: "d/8", specularMode: "SCI" },
      { L: 52, a: 0, b: 0, illuminant: "D65", observer: "10", geometry: "d/8", specularMode: "SCI" },
      { L: 70, a: 0, b: 0, illuminant: "D65", observer: "10", geometry: "d/8", specularMode: "SCE" },
    ]);
    expect(groups.size).toBe(2);
    expect(groups.get("D65/10|D/8|SCI")?.mean.L).toBe(51);
    expect(groups.get("D65/10|D/8|SCE")?.mean.L).toBe(70);
  });

  it("normalises the conditions key", () => {
    expect(conditionsKey({ illuminant: " d65", observer: "10", geometry: null, specularMode: "sci" })).toBe(
      "D65/10|?|SCI",
    );
  });
});

describe("nearestColors", () => {
  const refs = [
    { id: "tpu-brown", lab: { L: 30, a: 12, b: 18 }, category: "TPU" },
    { id: "tpu-red", lab: { L: 40, a: 50, b: 30 }, category: "TPU" },
    { id: "eva-brown", lab: { L: 30.2, a: 12, b: 18 }, category: "EVA" },
    { id: "tpu-brown2", lab: { L: 32, a: 13, b: 20 }, category: "TPU" },
  ];

  it("ranks by ΔE00 within the requested category only", () => {
    const res = nearestColors({ L: 30, a: 12, b: 18 }, refs, { category: "TPU", k: 5 });
    expect(res.map((r) => r.id)).toEqual(["tpu-brown", "tpu-brown2", "tpu-red"]);
    expect(res[0].deltaE00).toBe(0);
    expect(res.every((r) => r.sameCategory)).toBe(true);
  });

  it("includes other categories only on request and flags them", () => {
    const res = nearestColors({ L: 30, a: 12, b: 18 }, refs, {
      category: "TPU",
      includeOtherCategories: true,
      k: 2,
    });
    expect(res.map((r) => r.id)).toEqual(["tpu-brown", "eva-brown"]);
    expect(res[1].sameCategory).toBe(false);
  });

  it("applies k and maxDeltaE00", () => {
    expect(nearestColors({ L: 30, a: 12, b: 18 }, refs, { category: "TPU", k: 1 })).toHaveLength(1);
    expect(nearestColors({ L: 30, a: 12, b: 18 }, refs, { category: "TPU", maxDeltaE00: 5 })).toHaveLength(2);
  });

  it("describes ΔE bands", () => {
    expect(describeDeltaE00(0.3).level).toBe("excellent");
    expect(describeDeltaE00(3).level).toBe("large");
  });
});

describe("spectral", () => {
  const flat = (v: number) => ({ startNm: 400, intervalNm: 10, values: Array(31).fill(v) });

  it("interpolates and does not extrapolate", () => {
    const c = { startNm: 400, intervalNm: 10, values: [0.1, 0.3] };
    expect(sampleAt(c, 405)).toBeCloseTo(0.2, 10);
    expect(sampleAt(c, 395)).toBeNull();
    expect(sampleAt(c, 411)).toBeNull();
  });

  it("compares curves on the overlap", () => {
    const res = compareSpectra(flat(0.5), flat(0.4));
    expect(res?.rms).toBeCloseTo(0.1, 10);
    expect(res?.points).toBe(31);
    expect(compareSpectra(flat(0.5), { startNm: 800, intervalNm: 10, values: [1, 1, 1] })).toBeNull();
  });

  it("detects percent units", () => {
    expect(validateSpectralCurve({ startNm: 400, intervalNm: 10, values: [45, 50, 55] })).not.toHaveLength(0);
    expect(validateSpectralCurve(flat(0.5))).toHaveLength(0);
  });
});
