import { jwtVerify, SignJWT } from "jose";

/**
 * Edge-safe session token helpers (used by proxy.ts and server code).
 * Token = HS256 JWT in an httpOnly cookie. Authorization is re-checked
 * against the database in the DAL (`sessionVersion`, `isActive`).
 */
export const SESSION_COOKIE = "cl_session";
export const SESSION_TTL_SECONDS = 60 * 60 * 12; // 12 h – one working shift

export interface SessionPayload {
  userId: string;
  companyId: string;
  role: string;
  sv: number; // session version
}

function key(secret: string) {
  return new TextEncoder().encode(secret);
}

export async function signSession(payload: SessionPayload, secret: string): Promise<string> {
  return new SignJWT({ ...payload })
    .setProtectedHeader({ alg: "HS256" })
    .setIssuedAt()
    .setExpirationTime(`${SESSION_TTL_SECONDS}s`)
    .setIssuer("colorlab")
    .sign(key(secret));
}

export async function verifySessionToken(token: string | undefined, secret: string): Promise<SessionPayload | null> {
  if (!token) return null;
  try {
    const { payload } = await jwtVerify(token, key(secret), { issuer: "colorlab", algorithms: ["HS256"] });
    if (
      typeof payload.userId !== "string" ||
      typeof payload.companyId !== "string" ||
      typeof payload.role !== "string" ||
      typeof payload.sv !== "number"
    ) {
      return null;
    }
    return { userId: payload.userId, companyId: payload.companyId, role: payload.role, sv: payload.sv };
  } catch {
    return null;
  }
}
