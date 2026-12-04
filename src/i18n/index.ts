import { tr, type Messages } from "./tr";

/**
 * Localisation entry point. Turkish is the only locale today; an English
 * dictionary can be added as `en.ts` satisfying `Messages` and registered here.
 */
const dictionaries: Record<string, Messages> = { tr };

export type Locale = "tr";
export const DEFAULT_LOCALE: Locale = "tr";

export function getMessages(locale: string = DEFAULT_LOCALE): Messages {
  return dictionaries[locale] ?? dictionaries[DEFAULT_LOCALE];
}

/** Simple `{name}` interpolation. */
export function fmt(template: string, vars: Record<string, string | number>): string {
  return template.replace(/\{(\w+)\}/g, (_, k) => String(vars[k] ?? `{${k}}`));
}
