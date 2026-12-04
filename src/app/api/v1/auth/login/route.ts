import { NextResponse } from "next/server";
import { z } from "zod";
import { login } from "@/server/auth/auth-service";
import { setSessionCookie } from "@/server/auth/cookie";
import { clientInfo, jsonError, parseJson, route } from "@/server/http/handler";

const Body = z.object({ email: z.string().email().max(254), password: z.string().min(1).max(200) });

export const POST = route(async (req) => {
  const { email, password } = await parseJson(req, Body);
  const result = await login(email, password, clientInfo(req));
  if (!result.ok) {
    if (result.reason === "rate_limited") {
      const res = jsonError(429, "rate_limited", "Çok fazla deneme. Lütfen daha sonra tekrar deneyin.");
      res.headers.set("Retry-After", String(result.retryAfterSec ?? 900));
      return res;
    }
    return jsonError(401, "invalid_credentials", "E-posta veya şifre hatalı.");
  }
  const res = NextResponse.json({ data: { ok: true } });
  setSessionCookie(res.cookies, result.token);
  return res;
});
