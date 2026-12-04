/**
 * Pure helpers for the spreadsheet-like quick entry grid (colour code, name and
 * grams per pigment column). No I/O. Ambiguous input is reported, never guessed.
 */

export type DecimalParse = { ok: true; value: number | null } | { ok: false; error: string };

/**
 * Parses a quantity typed or pasted by a Turkish or English user.
 * - "" → null (empty cell)
 * - "1,5" / "1.5" → 1.5
 * - "1.234,5" / "1,234.5" → 1234.5 (the last separator is the decimal one)
 * - "1.234.567" → 1234567 (repeated dots are grouping)
 * - "12.500" (1–3 non-zero integer digits, a single dot, exactly three decimals) is
 *   ambiguous between 12.5 and 12500 when copied from Turkish Excel → error.
 */
export function parseDecimal(raw: string): DecimalParse {
  const s = raw.trim().replace(/\s+/g, "").replace(/^\+/, "");
  if (s === "") return { ok: true, value: null };
  if (!/^-?[\d.,]+$/.test(s)) return { ok: false, error: `“${raw.trim()}” sayı değil` };

  const lastDot = s.lastIndexOf(".");
  const lastComma = s.lastIndexOf(",");
  let normalised: string;
  if (lastDot >= 0 && lastComma >= 0) {
    const dec = lastDot > lastComma ? "." : ",";
    const group = dec === "." ? "," : ".";
    normalised = s.split(group).join("").replace(dec, ".");
    if ((normalised.match(/\./g) ?? []).length > 1) return { ok: false, error: `“${raw.trim()}” anlaşılamadı` };
  } else if (lastComma >= 0) {
    if ((s.match(/,/g) ?? []).length > 1) return { ok: false, error: `“${raw.trim()}” anlaşılamadı` };
    normalised = s.replace(",", ".");
  } else if (lastDot >= 0) {
    const dots = (s.match(/\./g) ?? []).length;
    if (dots > 1) {
      if (!/^-?\d{1,3}(\.\d{3})+$/.test(s)) return { ok: false, error: `“${raw.trim()}” anlaşılamadı` };
      normalised = s.split(".").join("");
    } else {
      if (/^-?[1-9]\d{0,2}\.\d{3}$/.test(s)) {
        return { ok: false, error: `“${raw.trim()}” belirsiz: ondalık ise virgülle (örn. ${s.replace(".", ",")}), binlik ise ayırıcısız (${s.replace(".", "")}) yazın` };
      }
      normalised = s;
    }
  } else {
    normalised = s;
  }
  const value = Number(normalised);
  if (!Number.isFinite(value)) return { ok: false, error: `“${raw.trim()}” sayı değil` };
  return { ok: true, value };
}

/** Splits clipboard text (Excel / Sheets copy = TSV) into a matrix of cells. */
export function parseClipboardGrid(text: string): string[][] {
  const rows = text.replace(/\r\n?/g, "\n").split("\n");
  while (rows.length > 0 && rows[rows.length - 1].trim() === "") rows.pop();
  return rows.map((r) => r.split("\t").map((c) => c.trim()));
}

export function isMultiCellPaste(text: string): boolean {
  return /[\t\n]/.test(text.replace(/\r?\n$/, ""));
}

export interface GridRow {
  key: string;
  /** cells[i] belongs to columns[i] */
  cells: string[];
}

/**
 * Writes a pasted matrix into the grid starting at (row, col). Cells beyond the
 * last column are ignored; rows are appended as needed with `newKey`.
 * Returns the new rows and how many pasted cells were dropped (too many columns).
 */
export function applyPaste(
  rows: GridRow[],
  columnCount: number,
  startRow: number,
  startCol: number,
  matrix: string[][],
  newKey: () => string,
): { rows: GridRow[]; droppedCells: number } {
  const out = rows.map((r) => ({ ...r, cells: [...r.cells] }));
  let dropped = 0;
  matrix.forEach((line, i) => {
    const r = startRow + i;
    while (out.length <= r) out.push({ key: newKey(), cells: Array(columnCount).fill("") });
    line.forEach((value, j) => {
      const c = startCol + j;
      if (c >= columnCount) {
        if (value !== "") dropped++;
        return;
      }
      out[r].cells[c] = value;
    });
  });
  return { rows: out, droppedCells: dropped };
}

export const isBlankRow = (row: GridRow) => row.cells.every((c) => c.trim() === "");

export interface QuickRowPayload {
  code: string;
  name: string;
  lines: { pigmentId: string; quantityG: number }[];
}

export type QuickRowResult = { ok: true; payload: QuickRowPayload } | { ok: false; errors: string[] };

/**
 * Validates one grid row. Column 0 = colour code, 1 = name, 2.. = pigment grams
 * (`pigmentIds[i]` for column i + 2). Empty / zero cells mean "pigment not used".
 * A blank name is left blank for the caller to decide; it is not invented here.
 */
export function rowToPayload(row: GridRow, pigmentIds: string[]): QuickRowResult {
  const errors: string[] = [];
  const code = (row.cells[0] ?? "").trim();
  const name = (row.cells[1] ?? "").trim();
  if (!code) errors.push("Renk kodu boş");
  if (code.length > 50) errors.push("Renk kodu en fazla 50 karakter");
  const lines: QuickRowPayload["lines"] = [];
  pigmentIds.forEach((pigmentId, i) => {
    const parsed = parseDecimal(row.cells[i + 2] ?? "");
    if (!parsed.ok) errors.push(parsed.error);
    else if (parsed.value !== null) {
      if (parsed.value < 0) errors.push("Negatif miktar girilemez");
      else if (parsed.value > 0) lines.push({ pigmentId, quantityG: parsed.value });
    }
  });
  return errors.length > 0 ? { ok: false, errors } : { ok: true, payload: { code, name, lines } };
}

/** Codes that appear more than once in the grid (case-insensitive). */
export function duplicateCodes(rows: GridRow[]): Set<string> {
  const seen = new Map<string, number>();
  for (const r of rows) {
    const c = (r.cells[0] ?? "").trim().toLocaleLowerCase("tr");
    if (c) seen.set(c, (seen.get(c) ?? 0) + 1);
  }
  return new Set([...seen].filter(([, n]) => n > 1).map(([c]) => c));
}
