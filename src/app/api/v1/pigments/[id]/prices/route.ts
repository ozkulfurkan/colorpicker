import { NextResponse } from "next/server";
import { z } from "zod";
import { requireApiUser } from "@/server/auth/dal";
import { parseJson, route } from "@/server/http/handler";
import { addPigmentPrice, PigmentPriceSchema } from "@/server/services/pigments";

/** Adds a new price row (history is insert-only; old formulation costs never change). */
export const POST = route(async (req, ctx: RouteContext<"/api/v1/pigments/[id]/prices">) => {
  const user = await requireApiUser("pigment:price:write");
  const id = z.string().uuid().parse((await ctx.params).id);
  return NextResponse.json({ data: await addPigmentPrice(user, id, await parseJson(req, PigmentPriceSchema)) }, { status: 201 });
});
