import { NextResponse } from "next/server";
import { z } from "zod";
import { requireApiUser } from "@/server/auth/dal";
import { parseJson, route } from "@/server/http/handler";
import { finalizeUpload } from "@/server/services/media";

const Body = z.object({
  storageKey: z.string().min(1).max(500),
  originalFileName: z.string().trim().min(1).max(255),
  captureMetadata: z.record(z.string(), z.unknown()).optional(),
});

/** Step 2 of an upload: verifies the stored file is a real image and registers it. */
export const POST = route(async (req) => {
  const user = await requireApiUser("data:write");
  return NextResponse.json({ data: await finalizeUpload(user, await parseJson(req, Body)) }, { status: 201 });
});
