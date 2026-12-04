import {
  boolean,
  date,
  doublePrecision,
  index,
  numeric,
  pgTable,
  text,
  uniqueIndex,
  uuid,
} from "drizzle-orm/pg-core";
import { companyId, id, timestamps } from "./_shared";
import { companies, users } from "./core";
import { colorantSystem, compatibilityRating, dataOrigin, pigmentType } from "./enums";

/** Polymer / product categories: TPU, TR, TPR, EVA, PVC … */
export const polymerTypes = pgTable(
  "polymer_types",
  {
    id: id(),
    companyId: companyId().references(() => companies.id),
    code: text("code").notNull(),
    name: text("name").notNull(),
    description: text("description"),
    isActive: boolean("is_active").notNull().default(true),
    ...timestamps,
  },
  (t) => [uniqueIndex("polymer_types_company_code_uq").on(t.companyId, t.code)],
);

export const polymerGrades = pgTable(
  "polymer_grades",
  {
    id: id(),
    companyId: companyId().references(() => companies.id),
    polymerTypeId: uuid("polymer_type_id")
      .notNull()
      .references(() => polymerTypes.id),
    code: text("code").notNull(),
    name: text("name").notNull(),
    supplier: text("supplier"),
    hardnessShore: text("hardness_shore"),
    notes: text("notes"),
    isActive: boolean("is_active").notNull().default(true),
    ...timestamps,
  },
  (t) => [uniqueIndex("polymer_grades_company_code_uq").on(t.companyId, t.polymerTypeId, t.code)],
);

export const pigments = pgTable(
  "pigments",
  {
    id: id(),
    companyId: companyId().references(() => companies.id),
    code: text("code").notNull(),
    name: text("name").notNull(),
    family: text("family"), // e.g. iron oxide, azo, phthalocyanine
    colourIndexName: text("colour_index_name"), // e.g. "PR 101"
    manufacturer: text("manufacturer"),
    supplier: text("supplier"),
    type: pigmentType("type").notNull().default("other"),
    colorantSystem: colorantSystem("colorant_system").notNull().default("pure_pigment"),
    /** For masterbatch/liquid systems: active pigment content (%). Null for pure pigments. */
    activeContentPct: numeric("active_content_pct", { precision: 7, scale: 4, mode: "number" }),
    technicalDescription: text("technical_description"),
    colorCharacteristics: text("color_characteristics"),
    /** Relative colour strength (%) vs. supplier standard, if known. */
    colorStrengthPct: numeric("color_strength_pct", { precision: 7, scale: 2, mode: "number" }),
    recommendedProcessingTempC: numeric("recommended_processing_temp_c", {
      precision: 6,
      scale: 1,
      mode: "number",
    }),
    heatStabilityC: numeric("heat_stability_c", { precision: 6, scale: 1, mode: "number" }),
    /** Production constraints used by the optimisation engine (g pigment per kg base polymer). */
    minDosageGPerKg: numeric("min_dosage_g_per_kg", { precision: 12, scale: 6, mode: "number" }),
    maxDosageGPerKg: numeric("max_dosage_g_per_kg", { precision: 12, scale: 6, mode: "number" }),
    isActive: boolean("is_active").notNull().default(true),
    notes: text("notes"),
    dataOrigin: dataOrigin("data_origin").notNull().default("real"),
    createdById: uuid("created_by_id").references(() => users.id),
    ...timestamps,
  },
  (t) => [
    uniqueIndex("pigments_company_code_uq").on(t.companyId, t.code),
    index("pigments_company_active_idx").on(t.companyId, t.isActive),
  ],
);

/**
 * Price history. Prices are never updated in place: a new row is inserted.
 * Formulation versions snapshot the price they were costed with, so updating a
 * price never changes historical formulation costs.
 */
export const pigmentPrices = pgTable(
  "pigment_prices",
  {
    id: id(),
    companyId: companyId().references(() => companies.id),
    pigmentId: uuid("pigment_id")
      .notNull()
      .references(() => pigments.id),
    pricePerKg: numeric("price_per_kg", { precision: 14, scale: 4, mode: "number" }).notNull(),
    currency: text("currency").notNull().default("TRY"),
    validFrom: date("valid_from", { mode: "string" }).notNull(),
    source: text("source"),
    createdById: uuid("created_by_id").references(() => users.id),
    ...timestamps,
  },
  (t) => [index("pigment_prices_pigment_valid_idx").on(t.pigmentId, t.validFrom)],
);

export const pigmentPolymerCompatibility = pgTable(
  "pigment_polymer_compatibility",
  {
    id: id(),
    companyId: companyId().references(() => companies.id),
    pigmentId: uuid("pigment_id")
      .notNull()
      .references(() => pigments.id),
    polymerTypeId: uuid("polymer_type_id")
      .notNull()
      .references(() => polymerTypes.id),
    rating: compatibilityRating("rating").notNull().default("unknown"),
    maxProcessingTempC: doublePrecision("max_processing_temp_c"),
    notes: text("notes"),
    ...timestamps,
  },
  (t) => [uniqueIndex("pigment_polymer_uq").on(t.pigmentId, t.polymerTypeId)],
);
