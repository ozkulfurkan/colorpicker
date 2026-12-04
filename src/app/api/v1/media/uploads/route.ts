import { NextResponse } from "next/server";
import { z } from "zod";
import { requireApiUser } from "@/server/auth/dal";
import { parseJson, route } from "@/server/http/handler";
import { createUpload } from "@/server/services/media";

const Body = z.object({
  fileName: z.string().trim().min(1).max(255),
  mimeType: z.string().trim().max(100),
  sizeBytes: z.number().int().positive(),
});

/** Step 1 of an upload: returns a short-lived upload URL (presigned S3 PUT, or local dev URL). */
export const POST = route(async (req) => {
  const user = await requireApiUser("data:write");
  return NextResponse.json({ data: await createUpload(user, await parseJson(req, Body)) });
});
