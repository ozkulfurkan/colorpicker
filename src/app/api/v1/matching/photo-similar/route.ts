import { NextResponse } from "next/server";
import { requireApiUser } from "@/server/auth/dal";
import { parseJson, route } from "@/server/http/handler";
import { findSimilarByPhoto, SimilarByPhotoSchema } from "@/server/services/colors";

export const POST = route(async (req) => {
  const user = await requireApiUser("data:read");
  return NextResponse.json({ data: await findSimilarByPhoto(user, await parseJson(req, SimilarByPhotoSchema)) });
});
