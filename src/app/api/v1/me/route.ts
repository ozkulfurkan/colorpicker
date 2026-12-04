import { NextResponse } from "next/server";
import { requireApiUser } from "@/server/auth/dal";
import { route } from "@/server/http/handler";

export const GET = route(async () => {
  const user = await requireApiUser();
  return NextResponse.json({ data: user });
});
