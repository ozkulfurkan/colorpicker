import { NextResponse } from "next/server";
import { requireApiUser } from "@/server/auth/dal";
import { aiComplete } from "@/server/ai/ai-service";
import { route } from "@/server/http/handler";

/** Connectivity check for the configured AI provider (admin only, metered). */
export const POST = route(async () => {
  const user = await requireApiUser("settings:write");
  const result = await aiComplete(
    { companyId: user.companyId, userId: user.id, feature: "healthcheck" },
    {
      system: "Sen bir bağlantı testi yanıtlayıcısısın. Tek kısa Türkçe cümleyle yanıt ver.",
      messages: [{ role: "user", content: [{ type: "text", text: "Bağlantı testi: hazır mısın?" }] }],
      maxTokens: 2000,
      effort: "low",
    },
  );
  const text = result.message.content.flatMap((b) => (b.type === "text" ? [b.text] : [])).join("\n");
  return NextResponse.json({
    data: { ok: true, provider: result.provider, model: result.model, reply: text, usage: result.usage },
  });
});
