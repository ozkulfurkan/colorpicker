import { describe, expect, it } from "vitest";
import { conflictingCodes, fileBaseName, matchFileToCode } from "../code-match";

const codes = ["0139", "0139-A", "0201", "K-12", "İ5"];

describe("fileBaseName", () => {
  it("strips folders and the last extension", () => {
    expect(fileBaseName("kartela/0139.jpg")).toBe("0139");
    expect(fileBaseName("C:\\foto\\0139 kahve.JPEG")).toBe("0139 kahve");
    expect(fileBaseName(".hidden")).toBe(".hidden");
  });
});

describe("matchFileToCode", () => {
  it("matches exact names case-insensitively (Turkish locale)", () => {
    expect(matchFileToCode("0201.JPG", codes)).toEqual({ code: "0201", how: "exact" });
    expect(matchFileToCode("k-12.png", codes)).toEqual({ code: "K-12", how: "exact" });
    expect(matchFileToCode("i5.jpg", codes)).toEqual({ code: "İ5", how: "exact" });
  });
  it("matches a delimited prefix and prefers the longest code", () => {
    expect(matchFileToCode("0139 kahve.jpg", codes)).toEqual({ code: "0139", how: "prefix" });
    expect(matchFileToCode("0139_EVA.jpg", codes)).toEqual({ code: "0139", how: "prefix" });
    expect(matchFileToCode("0139-A (2).jpg", codes)).toEqual({ code: "0139-A", how: "prefix" });
    expect(matchFileToCode("0139-B.jpg", codes)).toEqual({ code: "0139", how: "prefix" });
  });
  it("does not guess", () => {
    expect(matchFileToCode("139.jpg", codes)).toBeNull();
    expect(matchFileToCode("01390.jpg", codes)).toBeNull();
    expect(matchFileToCode("IMG_4411.jpg", codes)).toBeNull();
    expect(matchFileToCode("x0139.jpg", codes)).toBeNull();
  });
});

describe("conflictingCodes", () => {
  it("finds codes claimed twice", () => {
    expect([...conflictingCodes(["0139", "0201", "0139", null, undefined])]).toEqual(["0139"]);
  });
});
