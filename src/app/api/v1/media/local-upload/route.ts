import { NextResponse, type NextRequest } from "next/server";
import { HttpError, requireApiUser } from "@/server/auth/dal";
import { route } from "@/server/http/handler";
import { MAX_UPLOAD_BYTES } from "@/server/services/media";
import { storage, verifyLocalUpload } from "@/server/storage/storage";

/** Development-only upload target used when S3 is not configured. */
export const PUT = route(async (req: NextRequest) => {
  const user = await requireApiUser("data:write");
  const s = storage();
  if (s.name !== "local") throw new HttpError(404, "not_found", "Not found");
  const key = req.nextUrl.searchParams.get("key") ?? "";
  const exp = Number(req.nextUrl.searchParams.get("exp"));
  const sig = req.nextUrl.searchParams.get("sig") ?? "";
  if (!key.startsWith(`${user.companyId}/`) || !verifyLocalUpload(key, exp, sig)) {
    throw new HttpError(403, "forbidden", "Geçersiz veya süresi dolmuş yükleme bağlantısı.");
  }
  const len = Number(req.headers.get("content-length") ?? 0);
  if (len > MAX_UPLOAD_BYTES) throw new HttpError(413, "file_too_large", "Dosya en fazla 30 MB olabilir.");
  const body = Buffer.from(await req.arrayBuffer());
  if (body.length === 0 || body.length > MAX_UPLOAD_BYTES) throw new HttpError(413, "file_too_large", "Geçersiz dosya boyutu.");
  await s.putObject(key, body, req.headers.get("content-type") ?? "application/octet-stream");
  return NextResponse.json({ data: { ok: true } });
});
