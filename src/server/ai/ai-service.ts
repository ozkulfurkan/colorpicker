import "server-only";
import { and, eq, gte, sql } from "drizzle-orm";
import { env } from "@/lib/env";
import { db, schema } from "@/server/db/client";
import { rateLimit } from "@/server/auth/rate-limit";
import { AnthropicProvider } from "./providers/anthropic";
import { estimateCostUsd } from "./pricing";
import { AiError, type AiCompletionRequest, type AiCompletionResult, type AiProvider } from "./types";

export interface AiCallContext {
  companyId: string;
  userId: string;
  feature: string;
  conversationId?: string;
}

let provider: AiProvider | null | undefined;

/** Provider factory – the only place that knows which vendor is used. */
export function getAiProvider(): AiProvider | null {
  if (provider === undefined) {
    const e = env();
    provider = e.ANTHROPIC_API_KEY ? new AnthropicProvider(e.ANTHROPIC_API_KEY, e.AI_MODEL) : null;
  }
  return provider;
}

export async function monthlyTokenUsage(companyId: string): Promise<number> {
  const start = new Date();
  start.setUTCDate(1);
  start.setUTCHours(0, 0, 0, 0);
  const [row] = await db()
    .select({ total: sql<number>`coalesce(sum(${schema.aiUsage.inputTokens} + ${schema.aiUsage.outputTokens}), 0)::int` })
    .from(schema.aiUsage)
    .where(and(eq(schema.aiUsage.companyId, companyId), gte(schema.aiUsage.createdAt, start)));
  return row?.total ?? 0;
}

/**
 * The single entry point for AI completions: enforces per-user rate limits and
 * the monthly token budget, and meters every call (success or failure).
 */
export async function aiComplete(ctx: AiCallContext, req: AiCompletionRequest): Promise<AiCompletionResult> {
  const p = getAiProvider();
  if (!p) throw new AiError("not_configured", "AI yapılandırılmamış: ANTHROPIC_API_KEY tanımlı değil.");

  const rl = rateLimit(`ai:${ctx.userId}`, 30, 60_000);
  if (!rl.ok) throw new AiError("rate_limited", "Çok fazla AI isteği. Lütfen bir dakika sonra tekrar deneyin.", true);

  const limit = env().AI_MONTHLY_TOKEN_LIMIT;
  if (limit && (await monthlyTokenUsage(ctx.companyId)) >= limit) {
    throw new AiError("quota_exceeded", "Aylık AI token limiti doldu. Ayarlardan limiti güncelleyin.");
  }

  const started = Date.now();
  try {
    const result = await p.complete(req);
    await recordUsage(ctx, p, {
      ...result.usage,
      model: result.model,
      latencyMs: Date.now() - started,
      stopReason: result.stopReason,
      status: "ok",
    });
    return result;
  } catch (err) {
    const aiErr = err instanceof AiError ? err : new AiError("unknown", String(err));
    await recordUsage(ctx, p, {
      inputTokens: 0,
      outputTokens: 0,
      cacheReadTokens: 0,
      cacheWriteTokens: 0,
      model: p.model,
      latencyMs: Date.now() - started,
      status: "error",
      errorType: aiErr.code,
    });
    throw aiErr;
  }
}

async function recordUsage(
  ctx: AiCallContext,
  p: AiProvider,
  u: {
    inputTokens: number;
    outputTokens: number;
    cacheReadTokens: number;
    cacheWriteTokens: number;
    model: string;
    latencyMs: number;
    status: "ok" | "error";
    stopReason?: string;
    errorType?: string;
  },
) {
  try {
    await db()
      .insert(schema.aiUsage)
      .values({
        companyId: ctx.companyId,
        userId: ctx.userId,
        conversationId: ctx.conversationId ?? null,
        provider: p.name,
        model: u.model,
        feature: ctx.feature,
        inputTokens: u.inputTokens,
        outputTokens: u.outputTokens,
        cacheReadTokens: u.cacheReadTokens,
        cacheWriteTokens: u.cacheWriteTokens,
        latencyMs: u.latencyMs,
        stopReason: u.stopReason ?? null,
        status: u.status,
        errorType: u.errorType ?? null,
        estimatedCostUsd: estimateCostUsd(u.model, u),
      });
  } catch (e) {
    console.error("[ai] failed to record usage", e);
  }
}
