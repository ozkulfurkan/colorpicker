import { describe, expect, it } from "vitest";
import { pigmentCostPerKgBase, scaleBatch, toCanonicalDosage } from "../batch";

// Illustrative numbers only (from the specification example), not a real recipe.
const recipe = [
  { pigmentId: "red", dosageGPerKgBase: 12 },
  { pigmentId: "yellow", dosageGPerKgBase: 1.5 },
  { pigmentId: "black", dosageGPerKgBase: 0.3 },
];

describe("scaleBatch", () => {
  it("scales by base polymer weight", () => {
    const b = scaleBatch(recipe, { mode: "base", baseKg: 10 });
    expect(b.baseKg).toBe(10);
    expect(b.lines.map((l) => l.grams)).toEqual([120, 15, 3]);
    expect(b.pigmentsKg).toBeCloseTo(0.138, 12);
    expect(b.totalKg).toBeCloseTo(10.138, 12);
    expect(b.lines[0].pctOfBase).toBeCloseTo(1.2, 12);
  });

  it("solves base weight for a target total weight", () => {
    const b = scaleBatch(recipe, { mode: "total", totalKg: 100 });
    expect(b.totalKg).toBeCloseTo(100, 10);
    expect(b.baseKg).toBeCloseTo(100 / 1.0138, 10);
    const sumPct = b.lines.reduce((s, l) => s + l.pctOfTotal, 0);
    expect(sumPct).toBeCloseTo((b.pigmentsKg / 100) * 100, 10);
  });

  it("is linear across batch sizes", () => {
    for (const kg of [1, 5, 25, 500, 7.3]) {
      const b = scaleBatch(recipe, { mode: "base", baseKg: kg });
      expect(b.lines[0].grams).toBeCloseTo(12 * kg, 10);
    }
  });

  it("rejects invalid input", () => {
    expect(() => scaleBatch(recipe, { mode: "base", baseKg: 0 })).toThrow();
    expect(() => scaleBatch([{ pigmentId: "x", dosageGPerKgBase: -1 }], { mode: "base", baseKg: 1 })).toThrow();
    expect(() =>
      scaleBatch(
        [
          { pigmentId: "x", dosageGPerKgBase: 1 },
          { pigmentId: "x", dosageGPerKgBase: 2 },
        ],
        { mode: "base", baseKg: 1 },
      ),
    ).toThrow();
  });
});

describe("toCanonicalDosage", () => {
  it("converts grams per reference batch to g/kg base", () => {
    expect(toCanonicalDosage(120, 10)).toBe(12);
    expect(() => toCanonicalDosage(1, 0)).toThrow();
  });
});

describe("pigmentCostPerKgBase", () => {
  it("computes cost when all prices known", () => {
    const c = pigmentCostPerKgBase([
      { pigmentId: "red", dosageGPerKgBase: 12, pricePerKg: 100 },
      { pigmentId: "black", dosageGPerKgBase: 0.3, pricePerKg: 50 },
    ]);
    expect(c.complete).toBe(true);
    expect(c.total).toBeCloseTo(1.2 + 0.015, 12);
  });

  it("never treats missing prices as zero", () => {
    const c = pigmentCostPerKgBase([
      { pigmentId: "red", dosageGPerKgBase: 12, pricePerKg: 100 },
      { pigmentId: "black", dosageGPerKgBase: 0.3, pricePerKg: null },
    ]);
    expect(c.complete).toBe(false);
    expect(c.total).toBeNull();
    expect(c.missingPrices).toEqual(["black"]);
  });
});
