import "server-only";
import { db, schema } from "@/server/db/client";

export interface AuditEntry {
  action: string;
  companyId?: string | null;
  userId?: string | null;
  entityType?: string | null;
  entityId?: string | null;
  metadata?: Record<string, unknown>;
  ip?: string | null;
  userAgent?: string | null;
}

/**
 * Append-only audit log (UPDATE/DELETE are blocked by a DB trigger).
 * Audit failures are logged but never break the user's action.
 */
export async function audit(entry: AuditEntry): Promise<void> {
  try {
    await db()
      .insert(schema.auditLogs)
      .values({
        action: entry.action,
        companyId: entry.companyId ?? null,
        userId: entry.userId ?? null,
        entityType: entry.entityType ?? null,
        entityId: entry.entityId ?? null,
        metadata: entry.metadata ?? null,
        ipAddress: entry.ip ?? null,
        userAgent: entry.userAgent?.slice(0, 500) ?? null,
      });
  } catch (err) {
    console.error("[audit] failed to write audit log", entry.action, err);
  }
}
