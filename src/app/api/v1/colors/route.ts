import { NextResponse } from "next/server";
import { requireApiUser } from "@/server/auth/dal";
import { parseJson, route } from "@/server/http/handler";
import { ColorCreateSchema, createColor, listColors } from "@/server/services/colors";

export const GET = route(async (req) => {
  const user = await requireApiUser("data:read");
  const q = req.nextUrl.searchParams.get("q") ?? undefined;
  const polymerTypeId = req.nextUrl.searchParams.get("polymerTypeId") ?? undefined;
  return NextResponse.json({ data: await listColors(user, { q, polymerTypeId }) });
});

/** Creates a colour, optionally with its card photo estimate and first formulation version, atomically. */
export const POST = route(async (req) => {
  const user = await requireApiUser("data:write");
  return NextResponse.json({ data: await createColor(user, await parseJson(req, ColorCreateSchema)) }, { status: 201 });
});
