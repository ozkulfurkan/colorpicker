import "server-only";
import { NextResponse, type NextRequest } from "next/server";
import { ZodError, type ZodType } from "zod";
import { HttpError } from "@/server/auth/dal";
import { AiError } from "@/server/ai/types";
import { StorageNotConfiguredError } from "@/server/storage/storage";

/** Uniform JSON error envelope for all /api/v1 endpoints. */
export function jsonError(status: number, code: string, message: string, details?: unknown) {
  return NextResponse.json({ error: { code, message, details } }, { status });
}

type Handler<Ctx> = (req: NextRequest, ctx: Ctx) => Promise<Response>;

export function route<Ctx = unknown>(fn: Handler<Ctx>): Handler<Ctx> {
  return async (req, ctx) => {
    try {
      return await fn(req, ctx);
    } catch (err) {
      if (err instanceof HttpError) return jsonError(err.status, err.code, err.message);
      if (err instanceof ZodError) return jsonError(400, "validation_error", "Geçersiz istek.", err.issues);
      if (err instanceof AiError) {
        const status = err.code === "not_configured" ? 503 : err.code === "rate_limited" ? 429 : err.code === "quota_exceeded" ? 429 : 502;
        return jsonError(status, `ai_${err.code}`, err.message);
      }
      if (err instanceof StorageNotConfiguredError) return jsonError(503, "storage_not_configured", err.message);
      // Errors may be digest-wrapped redirects etc. from Next; re-throw those.
      if (err && typeof err === "object" && "digest" in err) throw err;
      console.error("[api] unhandled error", req.method, req.nextUrl.pathname, err);
      return jsonError(500, "internal_error", "Beklenmeyen bir hata oluştu.");
    }
  };
}

export async function parseJson<T>(req: NextRequest, schema: ZodType<T>): Promise<T> {
  let body: unknown;
  try {
    body = await req.json();
  } catch {
    throw new HttpError(400, "invalid_json", "İstek gövdesi geçerli JSON değil.");
  }
  return schema.parse(body);
}

export function clientInfo(req: NextRequest) {
  const fwd = req.headers.get("x-forwarded-for");
  return {
    ip: fwd ? fwd.split(",")[0].trim() : (req.headers.get("x-real-ip") ?? null),
    userAgent: req.headers.get("user-agent"),
  };
}
