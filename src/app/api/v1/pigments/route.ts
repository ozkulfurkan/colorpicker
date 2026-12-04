import { NextResponse } from "next/server";
import { requireApiUser } from "@/server/auth/dal";
import { parseJson, route } from "@/server/http/handler";
import { createPigment, listPigments, PigmentCreateSchema } from "@/server/services/pigments";

export const GET = route(async () => {
  const user = await requireApiUser("data:read");
  return NextResponse.json({ data: await listPigments(user) });
});

export const POST = route(async (req) => {
  const user = await requireApiUser("data:write");
  return NextResponse.json({ data: await createPigment(user, await parseJson(req, PigmentCreateSchema)) }, { status: 201 });
});
