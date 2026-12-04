/**
 * Provider-neutral AI contracts. Application code depends only on these types,
 * so another provider can be added by implementing `AiProvider`.
 *
 * The AI layer NEVER performs colour science or formulation maths: tools call
 * deterministic backend services, and only their structured results are
 * explained by the model.
 */

export type AiTextBlock = { type: "text"; text: string };
export type AiToolCallBlock = { type: "tool_call"; id: string; name: string; input: unknown };
export type AiToolResultBlock = {
  type: "tool_result";
  toolCallId: string;
  /** JSON-serialisable structured result from a backend service. */
  result: unknown;
  isError?: boolean;
};
export type AiContentBlock = AiTextBlock | AiToolCallBlock | AiToolResultBlock;

export interface AiMessage {
  role: "user" | "assistant";
  content: AiContentBlock[];
  /**
   * Provider-specific raw assistant content (e.g. thinking blocks) that must be
   * replayed unchanged within the same provider. Opaque to the application.
   */
  providerContent?: { provider: string; blocks: unknown[] };
}

export interface AiToolDefinition {
  name: string;
  description: string;
  /** JSON Schema (object) for the tool input. */
  inputSchema: Record<string, unknown>;
}

export type AiEffort = "low" | "medium" | "high";

export interface AiCompletionRequest {
  system: string;
  messages: AiMessage[];
  tools?: AiToolDefinition[];
  maxTokens?: number;
  effort?: AiEffort;
}

export type AiStopReason = "end" | "tool_use" | "max_tokens" | "refusal" | "other";

export interface AiUsageInfo {
  inputTokens: number;
  outputTokens: number;
  cacheReadTokens: number;
  cacheWriteTokens: number;
}

export interface AiCompletionResult {
  provider: string;
  model: string;
  message: AiMessage;
  stopReason: AiStopReason;
  usage: AiUsageInfo;
}

export interface AiProvider {
  readonly name: string;
  readonly model: string;
  complete(req: AiCompletionRequest): Promise<AiCompletionResult>;
}

export type AiErrorCode =
  | "not_configured"
  | "rate_limited"
  | "quota_exceeded"
  | "auth_failed"
  | "bad_request"
  | "overloaded"
  | "network"
  | "unknown";

export class AiError extends Error {
  constructor(
    public code: AiErrorCode,
    message: string,
    public retryable = false,
  ) {
    super(message);
  }
}
