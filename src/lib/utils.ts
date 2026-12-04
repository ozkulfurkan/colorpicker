import { clsx, type ClassValue } from "clsx";
import { twMerge } from "tailwind-merge";

export function cn(...inputs: ClassValue[]) {
  return twMerge(clsx(inputs));
}

const nf = new Intl.NumberFormat("tr-TR");
export function formatNumber(n: number, fractionDigits?: number) {
  return fractionDigits === undefined
    ? nf.format(n)
    : new Intl.NumberFormat("tr-TR", { minimumFractionDigits: fractionDigits, maximumFractionDigits: fractionDigits }).format(n);
}

export function formatDateTime(iso: string | Date) {
  return new Intl.DateTimeFormat("tr-TR", { dateStyle: "short", timeStyle: "short" }).format(new Date(iso));
}
