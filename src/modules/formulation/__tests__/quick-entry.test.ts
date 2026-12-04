import { describe, expect, it } from "vitest";
import { applyPaste, duplicateCodes, isMultiCellPaste, parseClipboardGrid, parseDecimal, rowToPayload } from "../quick-entry";

const val = (s: string) => {
  const r = parseDecimal(s);
  if (!r.ok) throw new Error(r.error);
  return r.value;
};

describe("parseDecimal", () => {
  it("handles empty, comma and dot decimals", () => {
    expect(val("")).toBeNull();
    expect(val("  ")).toBeNull();
    expect(val("12")).toBe(12);
    expect(val("1,5")).toBe(1.5);
    expect(val("1.5")).toBe(1.5);
    expect(val("0,125")).toBe(0.125);
    expect(val("0.125")).toBe(0.125);
  });
  it("treats the last separator as decimal when both are present", () => {
    expect(val("1.234,5")).toBe(1234.5);
    expect(val("1,234.5")).toBe(1234.5);
    expect(val("1.234.567")).toBe(1234567);
  });
  it("rejects ambiguous thousands-like dots and garbage", () => {
    expect(parseDecimal("12.500").ok).toBe(false);
    expect(parseDecimal("1.234").ok).toBe(false);
    expect(parseDecimal("abc").ok).toBe(false);
    expect(parseDecimal("1,2,3").ok).toBe(false);
    expect(parseDecimal("1.23.4").ok).toBe(false);
  });
});

describe("clipboard", () => {
  it("parses Excel TSV with CRLF and trailing newline", () => {
    expect(parseClipboardGrid("A\tB\r\n1\t2\r\n")).toEqual([
      ["A", "B"],
      ["1", "2"],
    ]);
    expect(isMultiCellPaste("12,5")).toBe(false);
    expect(isMultiCellPaste("12,5\n")).toBe(false);
    expect(isMultiCellPaste("1\t2")).toBe(true);
    expect(isMultiCellPaste("1\n2")).toBe(true);
  });

  it("applies a paste, appending rows and dropping overflow columns", () => {
    let n = 0;
    const rows = [{ key: "a", cells: ["", "", "", ""] }];
    const { rows: out, droppedCells } = applyPaste(rows, 4, 0, 1, [["Kahve", "12", "3", "9"], ["Kırmızı", "20"]], () => `k${n++}`);
    expect(out).toHaveLength(2);
    expect(out[0].cells).toEqual(["", "Kahve", "12", "3"]);
    expect(out[1]).toEqual({ key: "k0", cells: ["", "Kırmızı", "20", ""] });
    expect(droppedCells).toBe(1);
    expect(rows[0].cells).toEqual(["", "", "", ""]); // input untouched
  });
});

describe("rowToPayload", () => {
  const pig = ["p1", "p2", "p3"];
  it("builds lines from non-empty, non-zero cells", () => {
    const r = rowToPayload({ key: "x", cells: ["0139", "Kahve", "120", "", "0"] }, pig);
    expect(r).toEqual({ ok: true, payload: { code: "0139", name: "Kahve", lines: [{ pigmentId: "p1", quantityG: 120 }] } });
  });
  it("collects all errors", () => {
    const r = rowToPayload({ key: "x", cells: ["", "", "abc", "-1", "1.234"] }, pig);
    expect(r.ok).toBe(false);
    if (!r.ok) expect(r.errors).toHaveLength(4);
  });
  it("allows a colour without pigments (formula to be added later)", () => {
    expect(rowToPayload({ key: "x", cells: ["0200", "", "", "", ""] }, pig)).toEqual({ ok: true, payload: { code: "0200", name: "", lines: [] } });
  });
});

describe("duplicateCodes", () => {
  it("is case-insensitive and ignores blanks", () => {
    const d = duplicateCodes([
      { key: "1", cells: ["a1"] },
      { key: "2", cells: ["A1"] },
      { key: "3", cells: [""] },
      { key: "4", cells: [""] },
      { key: "5", cells: ["b"] },
    ]);
    expect([...d]).toEqual(["a1"]);
  });
});
