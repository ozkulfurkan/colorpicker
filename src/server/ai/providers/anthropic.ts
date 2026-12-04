import "server-only";
import Anthropic from "@anthropic-ai/sdk";
import {
  AiError,
  type AiCompletionRequest,
  type AiCompletionResult,
  type AiContentBlock,
  type AiMessage,
  type AiProvider,
  type AiStopReason,
} from "../types";

const PROVIDER = "anthropic";

/**
 * Anthropic Claude provider (official TypeScript SDK).
 * - Adaptive thinking (the only mode on the default model); depth via `effort`.
 * - Server-side refusal fallback enabled ("default" routing).
 * - Thinking blocks are preserved in `providerContent` and replayed unchanged.
 */
export class AnthropicProvider implements AiProvider {
  readonly name = PROVIDER;
  private client: Anthropic;

  constructor(
    apiKey: string,
    readonly model: string,
  ) {
    this.client = new Anthropic({ apiKey, maxRetries: 2, timeout: 120_000 });
  }

  async complete(req: AiCompletionRequest): Promise<AiCompletionResult> {
    try {
      const response = await this.client.beta.messages.create({
        model: this.model,
        max_tokens: req.maxTokens ?? 16000,
        betas: ["server-side-fallback-2026-07-01"],
        fallbacks: "default",
        thinking: { type: "adaptive" },
        output_config: { effort: req.effort ?? "medium" },
        system: [{ type: "text", text: req.system, cache_control: { type: "ephemeral" } }],
        tools: req.tools?.map((t) => ({
          name: t.name,
          description: t.description,
          input_schema: t.inputSchema as Anthropic.Beta.BetaTool.InputSchema,
        })),
        messages: req.messages.map(toAnthropicMessage),
      });

      const content: AiContentBlock[] = [];
      for (const block of response.content) {
        if (block.type === "text") content.push({ type: "text", text: block.text });
        else if (block.type === "tool_use") {
          content.push({ type: "tool_call", id: block.id, name: block.name, input: block.input });
        }
      }

      return {
        provider: PROVIDER,
        model: response.model,
        message: {
          role: "assistant",
          content,
          providerContent: { provider: PROVIDER, blocks: response.content as unknown[] },
        },
        stopReason: mapStopReason(response.stop_reason),
        usage: {
          inputTokens: response.usage.input_tokens,
          outputTokens: response.usage.output_tokens,
          cacheReadTokens: response.usage.cache_read_input_tokens ?? 0,
          cacheWriteTokens: response.usage.cache_creation_input_tokens ?? 0,
        },
      };
    } catch (err) {
      throw mapError(err);
    }
  }
}

function toAnthropicMessage(m: AiMessage): Anthropic.Beta.BetaMessageParam {
  // Assistant turns produced by this provider are replayed verbatim (keeps thinking blocks valid).
  if (m.role === "assistant" && m.providerContent?.provider === PROVIDER) {
    return { role: "assistant", content: m.providerContent.blocks as Anthropic.Beta.BetaContentBlockParam[] };
  }
  const content: Anthropic.Beta.BetaContentBlockParam[] = m.content.map((b) => {
    switch (b.type) {
      case "text":
        return { type: "text", text: b.text };
      case "tool_call":
        return { type: "tool_use", id: b.id, name: b.name, input: b.input as Record<string, unknown> };
      case "tool_result":
        return {
          type: "tool_result",
          tool_use_id: b.toolCallId,
          content: JSON.stringify(b.result),
          is_error: b.isError ?? false,
        };
    }
  });
  return { role: m.role, content };
}

function mapStopReason(r: string | null): AiStopReason {
  switch (r) {
    case "end_turn":
    case "stop_sequence":
      return "end";
    case "tool_use":
      return "tool_use";
    case "max_tokens":
      return "max_tokens";
    case "refusal":
      return "refusal";
    default:
      return "other";
  }
}

function mapError(err: unknown): AiError {
  if (err instanceof Anthropic.AuthenticationError || err instanceof Anthropic.PermissionDeniedError) {
    return new AiError("auth_failed", "AI sağlayıcısı kimlik doğrulaması başarısız (API anahtarını kontrol edin).");
  }
  if (err instanceof Anthropic.RateLimitError) {
    return new AiError("rate_limited", "AI sağlayıcısı istek limitine ulaşıldı. Lütfen biraz sonra tekrar deneyin.", true);
  }
  if (err instanceof Anthropic.BadRequestError) {
    return new AiError("bad_request", `AI isteği geçersiz: ${err.message}`);
  }
  if (err instanceof Anthropic.InternalServerError) {
    return new AiError("overloaded", "AI servisi şu anda yoğun. Lütfen tekrar deneyin.", true);
  }
  if (err instanceof Anthropic.APIConnectionError) {
    return new AiError("network", "AI servisine bağlanılamadı.", true);
  }
  if (err instanceof Anthropic.APIError) {
    return new AiError("unknown", `AI servisi hatası: ${err.message}`);
  }
  return new AiError("unknown", err instanceof Error ? err.message : "Bilinmeyen AI hatası");
}
