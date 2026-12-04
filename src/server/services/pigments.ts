import "server-only";
import { and, asc, desc, eq, inArray, lte, sql } from "drizzle-orm";
import { z } from "zod";
import { db, schema } from "@/server/db/client";
import { HttpError, type CurrentUser } from "@/server/auth/dal";
import { audit } from "@/server/audit/audit";
import { can } from "@/server/auth/permissions";

export const PigmentCreateSchema = z.object({
  code: z.string().trim().min(1).max(50),
  name: z.string().trim().min(1).max(200),
  type: z.enum(["organic", "inorganic", "carbon_black", "titanium_dioxide", "effect", "dye", "other"]).default("other"),
  family: z.string().trim().max(100).optional().nullable(),
  colourIndexName: z.string().trim().max(50).optional().nullable(),
  manufacturer: z.string().trim().max(200).optional().nullable(),
  supplier: z.string().trim().max(200).optional().nullable(),
  notes: z.string().trim().max(2000).optional().nullable(),
  /** Optional – cost is never required. */
  pricePerKg: z.number().positive().max(1e7).optional().nullable(),
  currency: z.string().trim().length(3).default("TRY"),
});
export type PigmentCreate = z.infer<typeof PigmentCreateSchema>;

export const PigmentPriceSchema = z.object({
  pricePerKg: z.number().positive().max(1e7),
  currency: z.string().trim().length(3).default("TRY"),
  validFrom: z.string().regex(/^\d{4}-\d{2}-\d{2}$/).optional(),
  source: z.string().trim().max(200).optional().nullable(),
});

const today = () => new Date().toISOString().slice(0, 10);

export async function listPigments(user: CurrentUser) {
  const pigments = await db()
    .select()
    .from(schema.pigments)
    .where(eq(schema.pigments.companyId, user.companyId))
    .orderBy(asc(schema.pigments.code));
  const prices = await latestPrices(user.companyId, pigments.map((p) => p.id));
  return pigments.map((p) => ({ ...p, latestPrice: prices.get(p.id) ?? null }));
}

/** Latest valid price per pigment (insert-only history). */
export async function latestPrices(companyId: string, pigmentIds: string[], asOf = today()) {
  const out = new Map<string, { id: string; pricePerKg: number; currency: string; validFrom: string }>();
  if (pigmentIds.length === 0) return out;
  const rows = await db()
    .selectDistinctOn([schema.pigmentPrices.pigmentId], {
      id: schema.pigmentPrices.id,
      pigmentId: schema.pigmentPrices.pigmentId,
      pricePerKg: schema.pigmentPrices.pricePerKg,
      currency: schema.pigmentPrices.currency,
      validFrom: schema.pigmentPrices.validFrom,
    })
    .from(schema.pigmentPrices)
    .where(
      and(
        eq(schema.pigmentPrices.companyId, companyId),
        inArray(schema.pigmentPrices.pigmentId, pigmentIds),
        lte(schema.pigmentPrices.validFrom, asOf),
      ),
    )
    .orderBy(schema.pigmentPrices.pigmentId, desc(schema.pigmentPrices.validFrom), desc(schema.pigmentPrices.createdAt));
  for (const r of rows) out.set(r.pigmentId, r);
  return out;
}

export async function createPigment(user: CurrentUser, input: PigmentCreate) {
  const { pricePerKg, currency, ...data } = input;
  if (pricePerKg && !can(user.role, "pigment:price:write")) {
    throw new HttpError(403, "forbidden", "Pigment fiyatı girme yetkiniz yok.");
  }
  return db().transaction(async (tx) => {
    const [dup] = await tx
      .select({ id: schema.pigments.id })
      .from(schema.pigments)
      .where(and(eq(schema.pigments.companyId, user.companyId), sql`lower(${schema.pigments.code}) = lower(${data.code})`))
      .limit(1);
    if (dup) throw new HttpError(409, "duplicate_code", `“${data.code}” kodlu pigment zaten var.`);
    const [p] = await tx
      .insert(schema.pigments)
      .values({ ...data, companyId: user.companyId, createdById: user.id })
      .returning();
    if (pricePerKg) {
      await tx.insert(schema.pigmentPrices).values({
        companyId: user.companyId,
        pigmentId: p.id,
        pricePerKg,
        currency,
        validFrom: today(),
        source: "manual",
        createdById: user.id,
      });
    }
    await audit({ action: "pigment.create", companyId: user.companyId, userId: user.id, entityType: "pigment", entityId: p.id });
    return p;
  });
}

export async function addPigmentPrice(user: CurrentUser, pigmentId: string, input: z.infer<typeof PigmentPriceSchema>) {
  const [p] = await db()
    .select({ id: schema.pigments.id })
    .from(schema.pigments)
    .where(and(eq(schema.pigments.id, pigmentId), eq(schema.pigments.companyId, user.companyId)))
    .limit(1);
  if (!p) throw new HttpError(404, "not_found", "Pigment bulunamadı.");
  const [row] = await db()
    .insert(schema.pigmentPrices)
    .values({
      companyId: user.companyId,
      pigmentId,
      pricePerKg: input.pricePerKg,
      currency: input.currency,
      validFrom: input.validFrom ?? today(),
      source: input.source ?? "manual",
      createdById: user.id,
    })
    .returning();
  await audit({ action: "pigment.price.add", companyId: user.companyId, userId: user.id, entityType: "pigment", entityId: pigmentId, metadata: { pricePerKg: input.pricePerKg, currency: input.currency } });
  return row;
}
