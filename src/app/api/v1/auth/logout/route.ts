import { NextResponse } from "next/server";
import { getCurrentUser } from "@/server/auth/dal";
import { clearSessionCookie } from "@/server/auth/cookie";
import { audit } from "@/server/audit/audit";
import { clientInfo, route } from "@/server/http/handler";

export const POST = route(async (req) => {
  const user = await getCurrentUser();
  if (user) await audit({ action: "auth.logout", companyId: user.companyId, userId: user.id, ...clientInfo(req) });
  const res = NextResponse.json({ data: { ok: true } });
  clearSessionCookie(res.cookies);
  return res;
});
