import { NextResponse } from "next/server";
import { z } from "zod";
import { requireApiUser } from "@/server/auth/dal";
import { parseJson, route } from "@/server/http/handler";
import { PhotoInputSchema, setColorPhoto } from "@/server/services/colors";

export const POST = route(async (req, ctx: RouteContext<"/api/v1/colors/[id]/photo">) => {
  const user = await requireApiUser("data:write");
  const id = z.string().uuid().parse((await ctx.params).id);
  return NextResponse.json({ data: await setColorPhoto(user, id, await parseJson(req, PhotoInputSchema)) }, { status: 201 });
});
