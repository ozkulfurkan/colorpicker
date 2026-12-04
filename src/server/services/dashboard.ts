import "server-only";
import { and, count, desc, eq, inArray } from "drizzle-orm";
import { db, schema } from "@/server/db/client";

export interface DashboardSummary {
  colors: number;
  pigments: number;
  formulations: number;
  colorRequests: number;
  pendingTrials: number;
  approvedFormulationVersions: number;
  demoRecords: number;
  recentActivity: { id: string; action: string; entityType: string | null; createdAt: string; userName: string | null }[];
}

/** All figures come from the database – nothing is hard-coded. */
export async function getDashboardSummary(companyId: string): Promise<DashboardSummary> {
  const d = db();
  const c = (rows: { n: number }[]) => rows[0]?.n ?? 0;
  const [colors, pigments, formulations, requests, pendingTrials, approved, demoColors, demoPigments, activity] =
    await Promise.all([
      d.select({ n: count() }).from(schema.colors).where(eq(schema.colors.companyId, companyId)),
      d.select({ n: count() }).from(schema.pigments).where(eq(schema.pigments.companyId, companyId)),
      d.select({ n: count() }).from(schema.formulations).where(eq(schema.formulations.companyId, companyId)),
      d.select({ n: count() }).from(schema.colorRequests).where(eq(schema.colorRequests.companyId, companyId)),
      d
        .select({ n: count() })
        .from(schema.labTrials)
        .where(and(eq(schema.labTrials.companyId, companyId), eq(schema.labTrials.outcome, "pending"))),
      d
        .select({ n: count() })
        .from(schema.formulationVersions)
        .where(
          and(
            eq(schema.formulationVersions.companyId, companyId),
            eq(schema.formulationVersions.approvalStatus, "approved"),
          ),
        ),
      d
        .select({ n: count() })
        .from(schema.colors)
        .where(and(eq(schema.colors.companyId, companyId), eq(schema.colors.dataOrigin, "demo"))),
      d
        .select({ n: count() })
        .from(schema.pigments)
        .where(and(eq(schema.pigments.companyId, companyId), eq(schema.pigments.dataOrigin, "demo"))),
      d
        .select({
          id: schema.auditLogs.id,
          action: schema.auditLogs.action,
          entityType: schema.auditLogs.entityType,
          createdAt: schema.auditLogs.createdAt,
          userName: schema.users.name,
        })
        .from(schema.auditLogs)
        .leftJoin(schema.users, eq(schema.users.id, schema.auditLogs.userId))
        .where(
          and(
            eq(schema.auditLogs.companyId, companyId),
            // Exclude noisy failed-login entries from the activity feed.
            inArray(schema.auditLogs.action, [
              "auth.login.success",
              "color.create",
              "color.update",
              "pigment.create",
              "pigment.update",
              "formulation.version.create",
              "formulation.version.approve",
              "lab_trial.create",
              "import.commit",
              "settings.update",
            ]),
          ),
        )
        .orderBy(desc(schema.auditLogs.createdAt))
        .limit(10),
    ]);

  return {
    colors: c(colors),
    pigments: c(pigments),
    formulations: c(formulations),
    colorRequests: c(requests),
    pendingTrials: c(pendingTrials),
    approvedFormulationVersions: c(approved),
    demoRecords: c(demoColors) + c(demoPigments),
    recentActivity: activity.map((a) => ({ ...a, createdAt: a.createdAt.toISOString() })),
  };
}
