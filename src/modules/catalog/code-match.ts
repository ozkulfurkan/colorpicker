/**
 * Pure helpers that link uploaded file names to colour codes
 * (e.g. "0139.jpg", "0139 kahve.jpg", "0139_EVA.JPG" → "0139").
 * Only exact or clearly delimited prefix matches count; "139.jpg" is NOT
 * matched to "0139" – the user assigns such files by hand.
 */

export type CodeMatch = { code: string; how: "exact" | "prefix" } | null;

const norm = (s: string) => s.normalize("NFC").trim().toLocaleLowerCase("tr");

export function fileBaseName(fileName: string): string {
  const name = fileName.split(/[\\/]/).pop() ?? fileName;
  const dot = name.lastIndexOf(".");
  return (dot > 0 ? name.slice(0, dot) : name).trim();
}

/** Characters that may follow a code in a file name. */
const SEPARATOR = /[\s_.,;()[\]-]/;

export function matchFileToCode(fileName: string, codes: readonly string[]): CodeMatch {
  const base = norm(fileBaseName(fileName));
  if (!base) return null;
  let best: string | null = null;
  for (const code of codes) {
    const c = norm(code);
    if (!c) continue;
    if (c === base) return { code, how: "exact" };
    if (base.startsWith(c) && SEPARATOR.test(base.charAt(c.length)) && (best === null || c.length > norm(best).length)) best = code;
  }
  return best ? { code: best, how: "prefix" } : null;
}

/** Returns the colour codes claimed by more than one file (case-insensitive). */
export function conflictingCodes(assigned: readonly (string | null | undefined)[]): Set<string> {
  const count = new Map<string, number>();
  for (const a of assigned) if (a) count.set(norm(a), (count.get(norm(a)) ?? 0) + 1);
  return new Set([...count].filter(([, n]) => n > 1).map(([c]) => c));
}

export const normalizeCode = norm;
