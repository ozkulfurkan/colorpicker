import "server-only";
import { cache } from "react";
import { cookies } from "next/headers";
import { redirect } from "next/navigation";
import { and, eq } from "drizzle-orm";
import { env } from "@/lib/env";
import { db, schema } from "@/server/db/client";
import { SESSION_COOKIE, verifySessionToken } from "./session-token";
import { can, type Permission } from "./permissions";

export interface CurrentUser {
  id: string;
  companyId: string;
  email: string;
  name: string;
  role: string;
  locale: string;
}

/**
 * Data Access Layer session check. Verifies the signed cookie AND re-validates
 * the user in the database (active + session version) on every request.
 */
export const getCurrentUser = cache(async (): Promise<CurrentUser | null> => {
  const token = (await cookies()).get(SESSION_COOKIE)?.value;
  const session = await verifySessionToken(token, env().SESSION_SECRET);
  if (!session) return null;
  const [user] = await db()
    .select({
      id: schema.users.id,
      companyId: schema.users.companyId,
      email: schema.users.email,
      name: schema.users.name,
      role: schema.users.role,
      locale: schema.users.locale,
      sessionVersion: schema.users.sessionVersion,
    })
    .from(schema.users)
    .where(and(eq(schema.users.id, session.userId), eq(schema.users.isActive, true)))
    .limit(1);
  if (!user || user.sessionVersion !== session.sv || user.companyId !== session.companyId) return null;
  return {
    id: user.id,
    companyId: user.companyId,
    email: user.email,
    name: user.name,
    role: user.role,
    locale: user.locale,
  };
});

/** For server components / pages: redirect to login when not authenticated. */
export async function requireUser(): Promise<CurrentUser> {
  const user = await getCurrentUser();
  if (!user) redirect("/login");
  return user;
}

export class HttpError extends Error {
  constructor(
    public status: number,
    public code: string,
    message: string,
  ) {
    super(message);
  }
}

/** For API route handlers: throws 401/403 HttpError. */
export async function requireApiUser(permission?: Permission): Promise<CurrentUser> {
  const user = await getCurrentUser();
  if (!user) throw new HttpError(401, "unauthorized", "Oturum gerekli.");
  if (permission && !can(user.role, permission)) {
    throw new HttpError(403, "forbidden", "Bu işlem için yetkiniz yok.");
  }
  return user;
}
