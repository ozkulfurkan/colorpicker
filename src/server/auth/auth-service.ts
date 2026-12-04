import "server-only";
import { eq, sql } from "drizzle-orm";
import { env } from "@/lib/env";
import { db, schema } from "@/server/db/client";
import { audit } from "@/server/audit/audit";
import { verifyPassword } from "./password";
import { rateLimit } from "./rate-limit";
import { signSession } from "./session-token";

// Constant-time-ish dummy hash so unknown e-mails take as long as wrong passwords.
const DUMMY_HASH = "$2b$12$BmlrlfbAwtUSUHlDM55UQ.2yWAl9g2h716WXTdnPU9qFdEZDBN7v.";

export type LoginResult =
  | { ok: true; token: string }
  | { ok: false; reason: "invalid" | "rate_limited"; retryAfterSec?: number };

export async function login(email: string, password: string, ctx: { ip: string | null; userAgent: string | null }): Promise<LoginResult> {
  const normalized = email.trim().toLowerCase();
  const byIp = rateLimit(`login:ip:${ctx.ip ?? "unknown"}`, 20, 15 * 60_000);
  const byEmail = rateLimit(`login:email:${normalized}`, 8, 15 * 60_000);
  if (!byIp.ok || !byEmail.ok) {
    await audit({ action: "auth.login.rate_limited", metadata: { email: normalized }, ...ctx });
    const resetAt = Math.max(byIp.resetAt, byEmail.resetAt);
    return { ok: false, reason: "rate_limited", retryAfterSec: Math.ceil((resetAt - Date.now()) / 1000) };
  }

  const [user] = await db().select().from(schema.users).where(eq(schema.users.email, normalized)).limit(1);
  const valid = await verifyPassword(password, user?.passwordHash ?? DUMMY_HASH);
  if (!user || !valid || !user.isActive) {
    await audit({
      action: "auth.login.failed",
      companyId: user?.companyId ?? null,
      userId: user?.id ?? null,
      metadata: { email: normalized },
      ...ctx,
    });
    return { ok: false, reason: "invalid" };
  }

  await db().update(schema.users).set({ lastLoginAt: sql`now()` }).where(eq(schema.users.id, user.id));
  await audit({ action: "auth.login.success", companyId: user.companyId, userId: user.id, ...ctx });
  const token = await signSession(
    { userId: user.id, companyId: user.companyId, role: user.role, sv: user.sessionVersion },
    env().SESSION_SECRET,
  );
  return { ok: true, token };
}
