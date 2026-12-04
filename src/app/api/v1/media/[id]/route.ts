import { z } from "zod";
import { requireApiUser } from "@/server/auth/dal";
import { route } from "@/server/http/handler";
import { readMedia } from "@/server/services/media";

/** Streams a company-owned file. Never public. */
export const GET = route(async (_req, ctx: RouteContext<"/api/v1/media/[id]">) => {
  const user = await requireApiUser("data:read");
  const id = z.string().uuid().parse((await ctx.params).id);
  const { asset, body } = await readMedia(user, id);
  return new Response(new Uint8Array(body), {
    headers: {
      "Content-Type": asset.mimeType,
      "Content-Length": String(body.length),
      "Cache-Control": "private, max-age=86400, immutable",
      "Content-Disposition": `inline; filename="${encodeURIComponent(asset.originalFileName)}"`,
    },
  });
});
