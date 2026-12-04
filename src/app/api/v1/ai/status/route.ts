import { NextResponse } from "next/server";
import { env, isAiConfigured } from "@/lib/env";
import { requireApiUser } from "@/server/auth/dal";
import { monthlyTokenUsage } from "@/server/ai/ai-service";
import { route } from "@/server/http/handler";

export const GET = route(async () => {
  const user = await requireApiUser("ai:use");
  return NextResponse.json({
    data: {
      configured: isAiConfigured(),
      provider: isAiConfigured() ? "anthropic" : null,
      model: env().AI_MODEL,
      monthlyTokensUsed: await monthlyTokenUsage(user.companyId),
      monthlyTokenLimit: env().AI_MONTHLY_TOKEN_LIMIT ?? null,
    },
  });
});
