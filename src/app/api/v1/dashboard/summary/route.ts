import { NextResponse } from "next/server";
import { requireApiUser } from "@/server/auth/dal";
import { route } from "@/server/http/handler";
import { getDashboardSummary } from "@/server/services/dashboard";

export const GET = route(async () => {
  const user = await requireApiUser("data:read");
  return NextResponse.json({ data: await getDashboardSummary(user.companyId) });
});
