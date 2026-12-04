import "server-only";
import bcrypt from "bcryptjs";

const ROUNDS = 12;

export function hashPassword(plain: string): Promise<string> {
  return bcrypt.hash(plain, ROUNDS);
}

export function verifyPassword(plain: string, hash: string): Promise<boolean> {
  return bcrypt.compare(plain, hash);
}

/** Minimum policy for an internal tool; strengthen when exposed beyond the LAN/VPN. */
export function passwordPolicyErrors(plain: string): string[] {
  const errors: string[] = [];
  if (plain.length < 10) errors.push("Şifre en az 10 karakter olmalıdır.");
  if (!/[A-Za-zÇĞİÖŞÜçğıöşü]/.test(plain) || !/\d/.test(plain)) {
    errors.push("Şifre harf ve rakam içermelidir.");
  }
  return errors;
}
