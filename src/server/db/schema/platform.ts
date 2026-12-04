import { index, integer, jsonb, numeric, pgTable, text, timestamp, uuid } from "drizzle-orm/pg-core";
import { companyId, id, timestamps } from "./_shared";
import { companies, users } from "./core";
import { importKind, importStatus } from "./enums";

export const aiConversations = pgTable("ai_conversations", {
  id: id(),
  companyId: companyId().references(() => companies.id),
  userId: uuid("user_id")
    .notNull()
    .references(() => users.id),
  title: text("title"),
  ...timestamps,
});

export const aiMessages = pgTable(
  "ai_messages",
  {
    id: id(),
    companyId: companyId().references(() => companies.id),
    conversationId: uuid("conversation_id")
      .notNull()
      .references(() => aiConversations.id),
    role: text("role").notNull(), // "user" | "assistant" | "tool"
    /** Provider-neutral content blocks (text, tool calls, tool results). */
    content: jsonb("content").notNull(),
    createdAt: timestamp("created_at", { withTimezone: true }).notNull().defaultNow(),
  },
  (t) => [index("ai_messages_conversation_idx").on(t.conversationId, t.createdAt)],
);

/** Every AI call is metered here (usage tracking / cost control). */
export const aiUsage = pgTable(
  "ai_usage",
  {
    id: id(),
    companyId: companyId().references(() => companies.id),
    userId: uuid("user_id").references(() => users.id),
    conversationId: uuid("conversation_id"),
    provider: text("provider").notNull(),
    model: text("model").notNull(),
    feature: text("feature").notNull(), // "assistant", "healthcheck", "report"
    inputTokens: integer("input_tokens").notNull().default(0),
    outputTokens: integer("output_tokens").notNull().default(0),
    cacheReadTokens: integer("cache_read_tokens").notNull().default(0),
    cacheWriteTokens: integer("cache_write_tokens").notNull().default(0),
    latencyMs: integer("latency_ms"),
    stopReason: text("stop_reason"),
    status: text("status").notNull(), // "ok" | "error"
    errorType: text("error_type"),
    estimatedCostUsd: numeric("estimated_cost_usd", { precision: 12, scale: 6, mode: "number" }),
    createdAt: timestamp("created_at", { withTimezone: true }).notNull().defaultNow(),
  },
  (t) => [index("ai_usage_company_created_idx").on(t.companyId, t.createdAt)],
);

export const importBatches = pgTable("import_batches", {
  id: id(),
  companyId: companyId().references(() => companies.id),
  kind: importKind("kind").notNull(),
  status: importStatus("status").notNull().default("uploaded"),
  fileName: text("file_name").notNull(),
  mediaAssetId: uuid("media_asset_id"),
  columnMapping: jsonb("column_mapping").$type<Record<string, string>>(),
  /** Full validation report: per-row errors, warnings, duplicates. Never silently drops rows. */
  report: jsonb("report").$type<Record<string, unknown>>(),
  totalRows: integer("total_rows"),
  importedRows: integer("imported_rows"),
  errorRows: integer("error_rows"),
  createdById: uuid("created_by_id").references(() => users.id),
  ...timestamps,
});
