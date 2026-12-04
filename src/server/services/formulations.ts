import "server-only";
import { and, desc, eq, inArray, sql } from "drizzle-orm";
import { z } from "zod";
import { db, schema, type Db } from "@/server/db/client";
import { HttpError, type CurrentUser } from "@/server/auth/dal";
import { can } from "@/server/auth/permissions";
import { pigmentCostPerKgBase, toCanonicalDosage } from "@/modules/formulation/batch";
import type { CostSnapshot } from "@/server/db/schema";
import { latestPrices } from "./pigments";

type Tx = Parameters<Parameters<Db["transaction"]>[0]>[0];

export const FormulationInputSchema = z.object({
  /** Batch size the quantities below were recorded for (kg of base polymer). */
  referenceBaseKg: z.number().positive().max(100000),
  lines: z
    .array(z.object({ pigmentId: z.string().uuid(), quantityG: z.number().nonnegative().max(1e7) }))
    .min(1, "En az bir pigment girilmeli")
    .max(30),
  polymerGradeId: z.string().uuid().optional().nullable(),
  baseMaterial: z.string().trim().max(200).optional().nullable(),
  productionNotes: z.string().trim().max(4000).optional().nullable(),
  changeNote: z.string().trim().max(1000).optional().nullable(),
  provenance: z.enum(["historical_paper", "historical_digital", "manual", "lab_trial"]).default("manual"),
  /** "approved" = recipe used in production; requires explicit approval permission. */
  approvalStatus: z.enum(["draft", "experimental", "approved"]).default("draft"),
});
export type FormulationInput = z.infer<typeof FormulationInputSchema>;

/**
 * Creates a NEW immutable formulation version (and the formulation family if
 * needed). Quantities are converted to the canonical g/kg-base basis; the
 * entered grams are stored alongside for exact reproducibility.
 */
export async function createFormulationVersionTx(
  tx: Tx,
  user: CurrentUser,
  target: { colorId: string; colorCode: string; polymerTypeId: string; polymerCode: string },
  input: FormulationInput,
) {
  if (input.approvalStatus === "approved" && !can(user.role, "formulation:approve")) {
    throw new HttpError(403, "forbidden", "Formülasyonu onaylı olarak kaydetme yetkiniz yok.");
  }
  const ids = input.lines.map((l) => l.pigmentId);
  if (new Set(ids).size !== ids.length) throw new HttpError(400, "duplicate_pigment", "Aynı pigment birden fazla satırda kullanılamaz.");
  const pigs = await tx
    .select({ id: schema.pigments.id, code: schema.pigments.code })
    .from(schema.pigments)
    .where(and(eq(schema.pigments.companyId, user.companyId), inArray(schema.pigments.id, ids)));
  if (pigs.length !== ids.length) throw new HttpError(400, "unknown_pigment", "Seçilen pigmentlerden biri bulunamadı.");

  let [formulation] = await tx
    .select()
    .from(schema.formulations)
    .where(
      and(
        eq(schema.formulations.companyId, user.companyId),
        eq(schema.formulations.colorId, target.colorId),
        eq(schema.formulations.polymerTypeId, target.polymerTypeId),
      ),
    )
    .limit(1);
  if (!formulation) {
    const base = `F-${target.colorCode}-${target.polymerCode}`;
    const [{ n }] = await tx
      .select({ n: sql<number>`count(*)::int` })
      .from(schema.formulations)
      .where(and(eq(schema.formulations.companyId, user.companyId), sql`${schema.formulations.code} like ${base + "%"}`));
    [formulation] = await tx
      .insert(schema.formulations)
      .values({
        companyId: user.companyId,
        code: n === 0 ? base : `${base}-${n + 1}`,
        colorId: target.colorId,
        polymerTypeId: target.polymerTypeId,
        createdById: user.id,
      })
      .returning();
  }

  const [last] = await tx
    .select({ id: schema.formulationVersions.id, versionNumber: schema.formulationVersions.versionNumber })
    .from(schema.formulationVersions)
    .where(eq(schema.formulationVersions.formulationId, formulation.id))
    .orderBy(desc(schema.formulationVersions.versionNumber))
    .limit(1);

  const dosages = input.lines.map((l) => ({
    pigmentId: l.pigmentId,
    quantityG: l.quantityG,
    dosageGPerKgBase: toCanonicalDosage(l.quantityG, input.referenceBaseKg),
  }));

  const prices = await latestPrices(user.companyId, ids);
  const cost = pigmentCostPerKgBase(
    dosages.map((d) => ({ pigmentId: d.pigmentId, dosageGPerKgBase: d.dosageGPerKgBase, pricePerKg: prices.get(d.pigmentId)?.pricePerKg ?? null })),
  );
  const currencies = new Set([...prices.values()].map((p) => p.currency));
  const costSnapshot: CostSnapshot = {
    currency: currencies.size === 1 ? [...currencies][0] : currencies.size === 0 ? "TRY" : "MIXED",
    computedAt: new Date().toISOString(),
    lines: dosages.map((d) => {
      const p = prices.get(d.pigmentId);
      return {
        pigmentId: d.pigmentId,
        priceId: p?.id ?? null,
        pricePerKg: p?.pricePerKg ?? null,
        costPerKgBase: cost.lines.find((c) => c.pigmentId === d.pigmentId)?.cost ?? null,
      };
    }),
    totalPerKgBase: currencies.size > 1 ? null : cost.total,
    complete: cost.complete && currencies.size <= 1,
  };

  const approved = input.approvalStatus === "approved";
  const [version] = await tx
    .insert(schema.formulationVersions)
    .values({
      companyId: user.companyId,
      formulationId: formulation.id,
      versionNumber: (last?.versionNumber ?? 0) + 1,
      parentVersionId: last?.id ?? null,
      polymerGradeId: input.polymerGradeId ?? null,
      baseMaterial: input.baseMaterial ?? null,
      referenceBaseKg: input.referenceBaseKg,
      approvalStatus: input.approvalStatus,
      provenance: input.provenance,
      approvedById: approved ? user.id : null,
      approvedAt: approved ? new Date() : null,
      productionNotes: input.productionNotes ?? null,
      changeNote: input.changeNote ?? null,
      costSnapshot,
      authorId: user.id,
    })
    .returning();

  await tx.insert(schema.formulationIngredients).values(
    dosages.map((d, i) => ({
      companyId: user.companyId,
      formulationVersionId: version.id,
      pigmentId: d.pigmentId,
      dosageGPerKgBase: d.dosageGPerKgBase,
      enteredQuantityG: d.quantityG,
      sortOrder: i,
    })),
  );
  return { formulation, version };
}

/** All formulations of a colour with every version and its ingredients (newest first). */
export async function getColorFormulations(companyId: string, colorId: string) {
  const forms = await db()
    .select()
    .from(schema.formulations)
    .where(and(eq(schema.formulations.companyId, companyId), eq(schema.formulations.colorId, colorId)));
  if (forms.length === 0) return [];
  const versions = await db()
    .select({ v: schema.formulationVersions, author: schema.users.name })
    .from(schema.formulationVersions)
    .leftJoin(schema.users, eq(schema.users.id, schema.formulationVersions.authorId))
    .where(inArray(schema.formulationVersions.formulationId, forms.map((f) => f.id)))
    .orderBy(desc(schema.formulationVersions.versionNumber));
  const ingredients = versions.length
    ? await db()
        .select({
          versionId: schema.formulationIngredients.formulationVersionId,
          pigmentId: schema.formulationIngredients.pigmentId,
          dosageGPerKgBase: schema.formulationIngredients.dosageGPerKgBase,
          enteredQuantityG: schema.formulationIngredients.enteredQuantityG,
          sortOrder: schema.formulationIngredients.sortOrder,
          pigmentCode: schema.pigments.code,
          pigmentName: schema.pigments.name,
        })
        .from(schema.formulationIngredients)
        .innerJoin(schema.pigments, eq(schema.pigments.id, schema.formulationIngredients.pigmentId))
        .where(inArray(schema.formulationIngredients.formulationVersionId, versions.map((v) => v.v.id)))
        .orderBy(schema.formulationIngredients.sortOrder)
    : [];
  return forms.map((f) => ({
    ...f,
    versions: versions
      .filter((v) => v.v.formulationId === f.id)
      .map((v) => ({ ...v.v, authorName: v.author, ingredients: ingredients.filter((i) => i.versionId === v.v.id) })),
  }));
}
