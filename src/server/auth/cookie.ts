import "server-only";
import { SESSION_COOKIE, SESSION_TTL_SECONDS } from "./session-token";

type CookieSetter = {
  set(name: string, value: string, options: Record<string, unknown>): unknown;
};

const base = {
  httpOnly: true,
  sameSite: "lax" as const,
  secure: process.env.NODE_ENV === "production",
  path: "/",
};

export function setSessionCookie(cookies: CookieSetter, token: string) {
  cookies.set(SESSION_COOKIE, token, { ...base, maxAge: SESSION_TTL_SECONDS });
}

export function clearSessionCookie(cookies: CookieSetter) {
  cookies.set(SESSION_COOKIE, "", { ...base, maxAge: 0 });
}
