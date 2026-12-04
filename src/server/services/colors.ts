import "server-only";
import { and, asc, desc, eq, ilike, isNotNull, or, sql } from "drizzle-orm";
import { z } from "zod";
import { db, schema } from "@/server/db/client";
import { HttpError, type CurrentUser } from "@/server/auth/dal";
import { audit } from "@/server/audit/audit";
import { nearestColors } from "@/modules/color-science/search";
import { createFormulationVersionTx, FormulationInputSchema, getColorFormulations } from "./formulations";
import { analyzePhoto } from "./photo-analysis";

const RoiSchema = z.object({
  x: z.number().min(0).max(1),
  y: z.number().min(0).max(1),
  w: z.number().gt(0).max(1),
  h: z.number().gt(0).max(1),
});

export const ReferenceSchema = z.discriminatedUnion("kind", [
  z.object({ kind: z.literal("none") }),
  z.object({ kind: z.literal("neutral"), roi: RoiSchema }),
  z.object({ kind: z.literal("neutral_known_l"), roi: RoiSchema, referenceL: z.number().min(1).max(100) }),
]);

export const PhotoInputSchema = z.object({
  mediaAssetId: z.string().uuid(),
  sampleRoi: RoiSchema,
  reference: ReferenceSchema.default({ kind: "none" }),
  /** Name of the standard photo setup (light box + phone + settings). Photos are only compared within one setup. */
  photoSetup: z.string().trim().min(1).max(100),
});
export type PhotoInput = z.infer<typeof PhotoInputSchema>;

export const ColorCreateSchema = z.object({
  code: z.string().trim().min(1).max(50),
  name: z.string().trim().min(1).max(200),
  polymerTypeId: z.string().uuid(),
  origin: z.enum(["historical", "new_production"]),
  customerReference: z.string().trim().max(200).optional().nullable(),
  surfaceDescription: z.string().trim().max(500).optional().nullable(),
  productionNotes: z.string().trim().max(4000).optional().nullable(),
  legacyFormulationRef: z.string().trim().max(200).optional().nullable(),
  photo: PhotoInputSchema.optional().nullable(),
  formulation: FormulationInputSchema.optional().nullable(),
});
export type ColorCreate = z.infer<typeof ColorCreateSchema>;

/** Most recently used photo setup name (keeps naming consistent across operators/devices). */
export async function lastPhotoSetup(companyId: string): Promise<string | null> {
  const [row] = await db()
    .select({ setup: schema.colors.photoSetup })
    .from(schema.colors)
    .where(and(eq(schema.colors.companyId, companyId), isNotNull(schema.colors.photoSetup)))
    .orderBy(desc(schema.colors.updatedAt))
    .limit(1);
  return row?.setup ?? null;
}

export async function listPolymerTypes(companyId: string) {
  return db()
    .select({ id: schema.polymerTypes.id, code: schema.polymerTypes.code, name: schema.polymerTypes.name })
    .from(schema.polymerTypes)
    .where(and(eq(schema.polymerTypes.companyId, companyId), eq(schema.polymerTypes.isActive, true)))
    .orderBy(asc(schema.polymerTypes.code));
}

async function getPolymer(companyId: string, id: string) {
  const [p] = await db()
    .select()
    .from(schema.polymerTypes)
    .where(and(eq(schema.polymerTypes.id, id), eq(schema.polymerTypes.companyId, companyId)))
    .limit(1);
  if (!p) throw new HttpError(400, "unknown_polymer", "Polimer tipi bulunamadı.");
  return p;
}

type Analysis = Awaited<ReturnType<typeof analyzePhoto>>;

/** Records a photo estimate as an `image_estimate` measurement on the colour's card sample. */
async function attachPhotoTx(
  tx: Parameters<Parameters<ReturnType<typeof db>["transaction"]>[0]>[0],
  user: CurrentUser,
  color: { id: string; code: string; polymerTypeId: string | null },
  photo: PhotoInput,
  analysis: Analysis,
) {
  let [sample] = await tx
    .select()
    .from(schema.samples)
    .where(and(eq(schema.samples.colorId, color.id), eq(schema.samples.kind, "internal_color_card"), eq(schema.samples.companyId, user.companyId)))
    .limit(1);
  if (!sample) {
    [sample] = await tx
      .insert(schema.samples)
      .values({
        companyId: user.companyId,
        kind: "internal_color_card",
        label: `Kartela ${color.code}`,
        colorId: color.id,
        polymerTypeId: color.polymerTypeId,
        materialDescription: "Enjeksiyon kartela",
        createdById: user.id,
      })
      .returning();
  }
  await tx.insert(schema.mediaLinks).values({
    companyId: user.companyId,
    mediaAssetId: photo.mediaAssetId,
    entityType: "color",
    entityId: color.id,
    role: "photo",
  });
  const [m] = await tx
    .insert(schema.measurements)
    .values({
      companyId: user.companyId,
      sampleId: sample.id,
      source: "image_estimate",
      geometry: `photo:${photo.photoSetup}`,
      specularMode: "unknown",
      illuminant: "D65",
      observer: "2",
      measuredAt: new Date(),
      l: analysis.lab.L,
      a: analysis.lab.a,
      b: analysis.lab.b,
      mediaAssetId: photo.mediaAssetId,
      operatorId: user.id,
      rawPayload: {
        photoSetup: photo.photoSetup,
        sampleRoi: photo.sampleRoi,
        reference: photo.reference,
        uniformityDeltaE00: analysis.uniformityDeltaE00,
        sample: analysis.sample,
        referenceStats: analysis.reference,
        warnings: analysis.warnings,
        algorithmVersion: analysis.algorithmVersion,
        assumption: analysis.assumption,
      },
    })
    .returning({ id: schema.measurements.id });
  await tx
    .update(schema.colors)
    .set({
      photoL: analysis.lab.L,
      photoA: analysis.lab.a,
      photoB: analysis.lab.b,
      photoSetup: photo.photoSetup,
      photoMeasurementId: m.id,
      swatchHex: analysis.hex,
    })
    .where(eq(schema.colors.id, color.id));
}

export async function createColor(user: CurrentUser, input: ColorCreate) {
  const polymer = await getPolymer(user.companyId, input.polymerTypeId);
  const analysis = input.photo ? await analyzePhoto(user, input.photo) : null;

  const result = await db().transaction(async (tx) => {
    const [dup] = await tx
      .select({ id: schema.colors.id })
      .from(schema.colors)
      .where(
        and(
          eq(schema.colors.companyId, user.companyId),
          eq(schema.colors.polymerTypeId, polymer.id),
          sql`lower(${schema.colors.code}) = lower(${input.code})`,
        ),
      )
      .limit(1);
    if (dup) throw new HttpError(409, "duplicate_code", `${polymer.code} için “${input.code}” kodlu renk zaten kayıtlı.`);

    const [color] = await tx
      .insert(schema.colors)
      .values({
        companyId: user.companyId,
        code: input.code,
        name: input.name,
        polymerTypeId: polymer.id,
        status: input.photo && input.formulation ? "complete" : "incomplete",
        dataOrigin: "real",
        customerReference: input.customerReference ?? null,
        surfaceDescription: input.surfaceDescription ?? null,
        productionNotes: input.productionNotes ?? null,
        legacyFormulationRef: input.legacyFormulationRef ?? null,
        internalReference: input.origin === "new_production" ? "Yeni üretim" : "Tarihsel kartela",
        createdById: user.id,
      })
      .returning();

    if (input.photo && analysis) await attachPhotoTx(tx, user, color, input.photo, analysis);
    if (input.formulation) {
      const provenance = input.origin === "historical" && input.formulation.provenance === "manual" ? "historical_paper" : input.formulation.provenance;
      await createFormulationVersionTx(
        tx,
        user,
        { colorId: color.id, colorCode: color.code, polymerTypeId: polymer.id, polymerCode: polymer.code },
        { ...input.formulation, provenance },
      );
    }
    return color;
  });

  await audit({ action: "color.create", companyId: user.companyId, userId: user.id, entityType: "color", entityId: result.id });
  if (input.formulation) {
    await audit({ action: "formulation.version.create", companyId: user.companyId, userId: user.id, entityType: "color", entityId: result.id });
  }
  return { id: result.id, analysis };
}

async function getColorRow(user: CurrentUser, id: string) {
  const [row] = await db()
    .select({ color: schema.colors, polymerCode: schema.polymerTypes.code })
    .from(schema.colors)
    .leftJoin(schema.polymerTypes, eq(schema.polymerTypes.id, schema.colors.polymerTypeId))
    .where(and(eq(schema.colors.id, id), eq(schema.colors.companyId, user.companyId)))
    .limit(1);
  if (!row) throw new HttpError(404, "not_found", "Renk bulunamadı.");
  return row;
}

export async function setColorPhoto(user: CurrentUser, colorId: string, photo: PhotoInput) {
  const { color } = await getColorRow(user, colorId);
  const analysis = await analyzePhoto(user, photo);
  await db().transaction(async (tx) => {
    await attachPhotoTx(tx, user, color, photo, analysis);
    if (color.status !== "complete") {
      const [f] = await tx
        .select({ id: schema.formulations.id })
        .from(schema.formulations)
        .where(and(eq(schema.formulations.companyId, user.companyId), eq(schema.formulations.colorId, color.id)))
        .limit(1);
      if (f) await tx.update(schema.colors).set({ status: "complete" }).where(eq(schema.colors.id, color.id));
    }
  });
  await audit({ action: "color.update", companyId: user.companyId, userId: user.id, entityType: "color", entityId: colorId, metadata: { change: "photo" } });
  return analysis;
}

export async function addColorFormulationVersion(user: CurrentUser, colorId: string, input: z.infer<typeof FormulationInputSchema>) {
  const { color, polymerCode } = await getColorRow(user, colorId);
  if (!color.polymerTypeId || !polymerCode) throw new HttpError(400, "no_polymer", "Rengin polimer tipi tanımlı değil.");
  const res = await db().transaction((tx) =>
    createFormulationVersionTx(tx, user, { colorId, colorCode: color.code, polymerTypeId: color.polymerTypeId!, polymerCode }, input),
  );
  if (color.photoL !== null && color.status !== "complete") {
    await db().update(schema.colors).set({ status: "complete" }).where(eq(schema.colors.id, colorId));
  }
  await audit({ action: "formulation.version.create", companyId: user.companyId, userId: user.id, entityType: "formulation_version", entityId: res.version.id });
  return res.version;
}

export async function listColors(user: CurrentUser, opts: { q?: string; polymerTypeId?: string } = {}) {
  const conds = [eq(schema.colors.companyId, user.companyId)];
  if (opts.polymerTypeId) conds.push(eq(schema.colors.polymerTypeId, opts.polymerTypeId));
  if (opts.q) {
    const like = `%${opts.q.replace(/[%_]/g, "")}%`;
    conds.push(or(ilike(schema.colors.code, like), ilike(schema.colors.name, like), ilike(schema.colors.customerReference, like))!);
  }
  const formulationCount = sql<number>`(select count(*)::int from ${schema.formulations} f where f.color_id = ${schema.colors.id})`;
  return db()
    .select({
      id: schema.colors.id,
      code: schema.colors.code,
      name: schema.colors.name,
      status: schema.colors.status,
      dataOrigin: schema.colors.dataOrigin,
      swatchHex: schema.colors.swatchHex,
      photoL: schema.colors.photoL,
      photoA: schema.colors.photoA,
      photoB: schema.colors.photoB,
      refL: schema.colors.refL,
      photoSetup: schema.colors.photoSetup,
      polymerTypeId: schema.colors.polymerTypeId,
      polymerCode: schema.polymerTypes.code,
      internalReference: schema.colors.internalReference,
      formulationCount,
      createdAt: schema.colors.createdAt,
    })
    .from(schema.colors)
    .leftJoin(schema.polymerTypes, eq(schema.polymerTypes.id, schema.colors.polymerTypeId))
    .where(and(...conds))
    .orderBy(asc(schema.colors.code))
    .limit(1000);
}

export async function getColorDetail(user: CurrentUser, id: string) {
  const { color, polymerCode } = await getColorRow(user, id);
  const [photoMeasurement] = color.photoMeasurementId
    ? await db().select().from(schema.measurements).where(eq(schema.measurements.id, color.photoMeasurementId)).limit(1)
    : [];
  const photos = await db()
    .select({ id: schema.mediaLinks.mediaAssetId, createdAt: schema.mediaLinks.createdAt })
    .from(schema.mediaLinks)
    .where(and(eq(schema.mediaLinks.companyId, user.companyId), eq(schema.mediaLinks.entityType, "color"), eq(schema.mediaLinks.entityId, id)))
    .orderBy(desc(schema.mediaLinks.createdAt));
  return {
    color,
    polymerCode,
    photoMeasurement: photoMeasurement ?? null,
    photos,
    formulations: await getColorFormulations(user.companyId, id),
  };
}

export const SimilarByPhotoSchema = PhotoInputSchema.extend({
  polymerTypeId: z.string().uuid(),
  includeOtherPolymers: z.boolean().default(false),
  k: z.number().int().min(1).max(20).default(5),
});

/**
 * Photo-based nearest-colour search. Compares a photo estimate with the photo
 * estimates of library cards ONLY (never with instrument values), ranked by
 * CIEDE2000, within the selected polymer unless explicitly widened.
 */
export async function findSimilarByPhoto(user: CurrentUser, input: z.infer<typeof SimilarByPhotoSchema>) {
  const analysis = await analyzePhoto(user, input);
  const rows = await db()
    .select({
      id: schema.colors.id,
      code: schema.colors.code,
      name: schema.colors.name,
      polymerTypeId: schema.colors.polymerTypeId,
      polymerCode: schema.polymerTypes.code,
      swatchHex: schema.colors.swatchHex,
      L: schema.colors.photoL,
      a: schema.colors.photoA,
      b: schema.colors.photoB,
      photoSetup: schema.colors.photoSetup,
    })
    .from(schema.colors)
    .leftJoin(schema.polymerTypes, eq(schema.polymerTypes.id, schema.colors.polymerTypeId))
    .where(and(eq(schema.colors.companyId, user.companyId), isNotNull(schema.colors.photoL)));

  const ranked = nearestColors(
    analysis.lab,
    rows.map((r) => ({
      id: r.id,
      lab: { L: r.L!, a: r.a!, b: r.b! },
      category: r.polymerTypeId,
      conditionsKey: r.photoSetup,
      data: r,
    })),
    { k: input.k, category: input.polymerTypeId, includeOtherCategories: input.includeOtherPolymers, targetConditionsKey: input.photoSetup },
  );

  const results = await Promise.all(
    ranked.map(async (r) => {
      const forms = r.sameCategory ? await getColorFormulations(user.companyId, r.id) : [];
      const latest = forms.flatMap((f) => f.versions)[0] ?? null;
      return {
        colorId: r.id,
        code: r.data!.code,
        name: r.data!.name,
        polymerCode: r.data!.polymerCode,
        swatchHex: r.data!.swatchHex,
        photoLab: r.lab,
        deltaE00: r.deltaE00,
        components: { dL: r.dL, dC: r.dC, dH: r.dH },
        sameCategory: r.sameCategory,
        samePhotoSetup: r.sameConditions,
        // Formulations are only shown for the same polymer – never transferred across polymers.
        latestFormulation: latest
          ? {
              versionId: latest.id,
              versionNumber: latest.versionNumber,
              approvalStatus: latest.approvalStatus,
              provenance: latest.provenance,
              ingredients: latest.ingredients.map((i) => ({
                pigmentCode: i.pigmentCode,
                pigmentName: i.pigmentName,
                dosageGPerKgBase: i.dosageGPerKgBase,
              })),
            }
          : null,
      };
    }),
  );

  return {
    target: { lab: analysis.lab, hex: analysis.hex, uniformityDeltaE00: analysis.uniformityDeltaE00, warnings: analysis.warningMessages },
    results,
    searchedCount: rows.length,
    dataKind: "image_estimate_comparison",
    disclaimer:
      "Sonuçlar fotoğraf tahminlerinin karşılaştırmasıdır (spektrofotometre ölçümü değildir). Listelenen formüller tarihsel referanstır; yeni numune için doğrudan geçerli reçete değildir ve laboratuvar denemesiyle doğrulanmalıdır.",
  };
}

export const QuickColorBatchSchema = z.object({
  polymerTypeId: z.string().uuid(),
  origin: z.enum(["historical", "new_production"]),
  /** kg of base polymer the gram quantities of every row refer to. */
  referenceBaseKg: z.number().positive().max(100000),
  approvalStatus: z.enum(["draft", "experimental", "approved"]).default("draft"),
  rows: z
    .array(
      z.object({
        code: z.string().trim().min(1).max(50),
        name: z.string().trim().max(200).default(""),
        lines: z.array(z.object({ pigmentId: z.string().uuid(), quantityG: z.number().positive().max(1e7) })).max(30),
      }),
    )
    .min(1)
    .max(500),
});
export type QuickColorBatch = z.infer<typeof QuickColorBatchSchema>;

export type QuickRowOutcome = { index: number; ok: true; id: string; code: string } | { index: number; ok: false; code: string; error: string };

/**
 * Quick-entry save: every row is created independently (own transaction), so one
 * bad row never blocks the others. Rows without pigments become "incomplete"
 * colours without a formulation; nothing is filled in on the user's behalf except
 * using the code as display name when the name was left blank.
 */
export async function quickCreateColors(user: CurrentUser, input: QuickColorBatch): Promise<QuickRowOutcome[]> {
  await getPolymer(user.companyId, input.polymerTypeId);
  const results: QuickRowOutcome[] = [];
  for (const [index, row] of input.rows.entries()) {
    try {
      const { id } = await createColor(user, {
        code: row.code,
        name: row.name || row.code,
        polymerTypeId: input.polymerTypeId,
        origin: input.origin,
        photo: null,
        formulation:
          row.lines.length > 0
            ? {
                referenceBaseKg: input.referenceBaseKg,
                lines: row.lines,
                provenance: "manual",
                approvalStatus: input.approvalStatus,
                changeNote: "Hızlı giriş",
              }
            : null,
      });
      results.push({ index, ok: true, id, code: row.code });
    } catch (e) {
      if (e instanceof HttpError) {
        if (e.status === 403) throw e;
        results.push({ index, ok: false, code: row.code, error: e.message });
      } else throw e;
    }
  }
  return results;
}
