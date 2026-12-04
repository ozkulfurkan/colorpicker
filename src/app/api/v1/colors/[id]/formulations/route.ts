import { NextResponse } from "next/server";
import { z } from "zod";
import { requireApiUser } from "@/server/auth/dal";
import { parseJson, route } from "@/server/http/handler";
import { addColorFormulationVersion } from "@/server/services/colors";
import { FormulationInputSchema } from "@/server/services/formulations";

/** Adds a new immutable formulation version to a colour. */
export const POST = route(async (req, ctx: RouteContext<"/api/v1/colors/[id]/formulations">) => {
  const user = await requireApiUser("data:write");
  const id = z.string().uuid().parse((await ctx.params).id);
  return NextResponse.json({ data: await addColorFormulationVersion(user, id, await parseJson(req, FormulationInputSchema)) }, { status: 201 });
});
