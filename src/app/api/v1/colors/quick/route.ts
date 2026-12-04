import { NextResponse } from "next/server";
import { requireApiUser } from "@/server/auth/dal";
import { parseJson, route } from "@/server/http/handler";
import { quickCreateColors, QuickColorBatchSchema } from "@/server/services/colors";

/** Bulk quick entry: colours with gram quantities per pigment. Per-row results; failed rows do not block others. */
export const POST = route(async (req) => {
  const user = await requireApiUser("data:write");
  return NextResponse.json({ data: await quickCreateColors(user, await parseJson(req, QuickColorBatchSchema)) });
});
