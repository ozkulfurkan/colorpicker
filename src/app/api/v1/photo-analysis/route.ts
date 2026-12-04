import { NextResponse } from "next/server";
import { requireApiUser } from "@/server/auth/dal";
import { parseJson, route } from "@/server/http/handler";
import { PhotoInputSchema } from "@/server/services/colors";
import { analyzePhoto } from "@/server/services/photo-analysis";

/** Preview a photo colour estimate (nothing is saved). */
export const POST = route(async (req) => {
  const user = await requireApiUser("data:read");
  const input = await parseJson(req, PhotoInputSchema.partial({ photoSetup: true }));
  return NextResponse.json({ data: await analyzePhoto(user, input) });
});
