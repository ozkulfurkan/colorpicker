import { NextResponse } from "next/server";
import { z } from "zod";
import { requireApiUser } from "@/server/auth/dal";
import { route } from "@/server/http/handler";
import { getColorDetail } from "@/server/services/colors";

export const GET = route(async (_req, ctx: RouteContext<"/api/v1/colors/[id]">) => {
  const user = await requireApiUser("data:read");
  const id = z.string().uuid().parse((await ctx.params).id);
  return NextResponse.json({ data: await getColorDetail(user, id) });
});
