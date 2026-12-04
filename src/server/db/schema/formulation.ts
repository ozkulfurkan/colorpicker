import {
  index,
  integer,
  jsonb,
  numeric,
  pgTable,
  text,
  timestamp,
  uniqueIndex,
  uuid,
} from "drizzle-orm/pg-core";
import { companyId, id, timestamps } from "./_shared";
import { companies, users } from "./core";
import { pigments, polymerGrades, polymerTypes } from "./catalog";
import { colors } from "./color";
import { dataOrigin, formulationApproval, formulationProvenance } from "./enums";

/**
 * A formulation "family" (e.g. the recipe of colour 0139 in TPU). Content lives
 * in immutable versions; editing always creates a new version.
 */
export const formulations = pgTable(
  "formulations",
  {
    id: id(),
    companyId: companyId().references(() => companies.id),
    code: text("code").notNull(), // human-readable formulation id, e.g. "F-0139-TPU"
    colorId: uuid("color_id").references(() => colors.id),
    polymerTypeId: uuid("polymer_type_id")
      .notNull()
      .references(() => polymerTypes.id),
    title: text("title"),
    dataOrigin: dataOrigin("data_origin").notNull().default("real"),
    createdById: uuid("created_by_id").references(() => users.id),
    ...timestamps,
  },
  (t) => [
    uniqueIndex("formulations_company_code_uq").on(t.companyId, t.code),
    index("formulations_color_idx").on(t.colorId),
  ],
);

export type CostSnapshot = {
  currency: string;
  computedAt: string;
  /** Per ingredient: price used and its pigment_prices row id, or null when no price was known. */
  lines: { pigmentId: string; priceId: string | null; pricePerKg: number | null; costPerKgBase: number | null }[];
  /** Pigment cost per kg of base polymer; null when any ingredient lacks a price. */
  totalPerKgBase: number | null;
  complete: boolean;
};

/**
 * Immutable formulation version. Rows are insert-only (enforced in the service
 * layer and by a DB trigger in the migration).
 *
 * Canonical basis: grams of pigment per 1 kg of BASE POLYMER. Total batch weight
 * = base polymer + sum(pigments). Percentages are relative to base polymer.
 */
export const formulationVersions = pgTable(
  "formulation_versions",
  {
    id: id(),
    companyId: companyId().references(() => companies.id),
    formulationId: uuid("formulation_id")
      .notNull()
      .references(() => formulations.id),
    versionNumber: integer("version_number").notNull(),
    polymerGradeId: uuid("polymer_grade_id").references(() => polymerGrades.id),
    baseMaterial: text("base_material"),
    /** Batch size the recipe was originally recorded for (kg of base polymer). */
    referenceBaseKg: numeric("reference_base_kg", { precision: 14, scale: 6, mode: "number" }).notNull(),
    approvalStatus: formulationApproval("approval_status").notNull().default("draft"),
    provenance: formulationProvenance("provenance").notNull().default("manual"),
    approvedById: uuid("approved_by_id").references(() => users.id),
    approvedAt: timestamp("approved_at", { withTimezone: true }),
    changeNote: text("change_note"),
    productionNotes: text("production_notes"),
    processingConditions: jsonb("processing_conditions").$type<Record<string, unknown>>(),
    costSnapshot: jsonb("cost_snapshot").$type<CostSnapshot>(),
    parentVersionId: uuid("parent_version_id"),
    authorId: uuid("author_id").references(() => users.id),
    createdAt: timestamp("created_at", { withTimezone: true }).notNull().defaultNow(),
  },
  (t) => [uniqueIndex("formulation_versions_uq").on(t.formulationId, t.versionNumber)],
);

export const formulationIngredients = pgTable(
  "formulation_ingredients",
  {
    id: id(),
    companyId: companyId().references(() => companies.id),
    formulationVersionId: uuid("formulation_version_id")
      .notNull()
      .references(() => formulationVersions.id),
    pigmentId: uuid("pigment_id")
      .notNull()
      .references(() => pigments.id),
    /** Canonical dosage: grams of pigment per kg of base polymer. */
    dosageGPerKgBase: numeric("dosage_g_per_kg_base", { precision: 16, scale: 6, mode: "number" }).notNull(),
    /** Quantity exactly as originally entered (grams for referenceBaseKg) — kept for reproducibility. */
    enteredQuantityG: numeric("entered_quantity_g", { precision: 16, scale: 6, mode: "number" }),
    sortOrder: integer("sort_order").notNull().default(0),
    notes: text("notes"),
  },
  (t) => [
    uniqueIndex("formulation_ingredients_uq").on(t.formulationVersionId, t.pigmentId),
  ],
);
