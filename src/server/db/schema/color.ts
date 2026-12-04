import {
  boolean,
  doublePrecision,
  index,
  integer,
  jsonb,
  pgTable,
  text,
  timestamp,
  uniqueIndex,
  uuid,
} from "drizzle-orm/pg-core";
import { companyId, id, timestamps } from "./_shared";
import { companies, users } from "./core";
import { polymerTypes } from "./catalog";
import { colorStatus, dataOrigin, measurementSource, sampleKind, specularMode } from "./enums";

/**
 * A colour in our library (≈200 historical colours initially). Records may be
 * incomplete/draft: every scientific field is nullable and is never filled with
 * guessed values.
 */
export const colors = pgTable(
  "colors",
  {
    id: id(),
    companyId: companyId().references(() => companies.id),
    code: text("code").notNull(), // e.g. "0139"
    name: text("name").notNull(),
    polymerTypeId: uuid("polymer_type_id").references(() => polymerTypes.id),
    status: colorStatus("status").notNull().default("draft"),
    dataOrigin: dataOrigin("data_origin").notNull().default("real"),
    customerReference: text("customer_reference"),
    internalReference: text("internal_reference"),
    surfaceDescription: text("surface_description"),
    /** Free-text pointer to a paper/legacy recipe before it is digitised. */
    legacyFormulationRef: text("legacy_formulation_ref"),
    productionNotes: text("production_notes"),
    /**
     * Display-only sRGB swatch derived from the reference L*a*b* (or entered by
     * hand). Never used for colour-difference calculations.
     */
    swatchHex: text("swatch_hex"),
    /**
     * Denormalised reference colour (average of the accepted measurements of the
     * colour's reference card), maintained by the measurement service for fast
     * nearest-neighbour search. Null until measured.
     */
    refL: doublePrecision("ref_l"),
    refA: doublePrecision("ref_a"),
    refB: doublePrecision("ref_b"),
    refMeasurementCount: integer("ref_measurement_count").notNull().default(0),
    refConditionsKey: text("ref_conditions_key"), // e.g. "D65/10|d/8|SCI"
    /**
     * Supplementary PHOTO estimate (never mixed with instrument values above).
     * Comparable only between photos taken with the same `photoSetup`.
     */
    photoL: doublePrecision("photo_l"),
    photoA: doublePrecision("photo_a"),
    photoB: doublePrecision("photo_b"),
    photoSetup: text("photo_setup"),
    photoMeasurementId: uuid("photo_measurement_id"),
    originalCreatedOn: timestamp("original_created_on", { withTimezone: true }),
    createdById: uuid("created_by_id").references(() => users.id),
    ...timestamps,
  },
  (t) => [
    uniqueIndex("colors_company_code_polymer_uq").on(t.companyId, t.code, t.polymerTypeId),
    index("colors_company_polymer_idx").on(t.companyId, t.polymerTypeId),
    index("colors_lab_idx").on(t.refL, t.refA, t.refB),
    index("colors_photo_setup_idx").on(t.companyId, t.photoSetup),
  ],
);

/** Measuring instruments (e.g. SERLAB SL10+). */
export const instruments = pgTable("instruments", {
  id: id(),
  companyId: companyId().references(() => companies.id),
  name: text("name").notNull(),
  manufacturer: text("manufacturer"),
  model: text("model"),
  serialNumber: text("serial_number"),
  defaultGeometry: text("default_geometry"), // e.g. "d/8"
  defaultSpecularMode: specularMode("default_specular_mode").notNull().default("unknown"),
  defaultIlluminant: text("default_illuminant"), // e.g. "D65"
  defaultObserver: text("default_observer"), // "2" | "10"
  apertureMm: doublePrecision("aperture_mm"),
  lastCalibratedAt: timestamp("last_calibrated_at", { withTimezone: true }),
  notes: text("notes"),
  isActive: boolean("is_active").notNull().default(true),
  ...timestamps,
});

/**
 * A physical object that gets measured or photographed. Separates our own
 * colour cards from customer material and lab trial samples.
 */
export const samples = pgTable(
  "samples",
  {
    id: id(),
    companyId: companyId().references(() => companies.id),
    kind: sampleKind("kind").notNull(),
    label: text("label").notNull(),
    colorId: uuid("color_id").references(() => colors.id),
    /** Set for customer samples / lab trial samples (FK added in lab schema relations). */
    colorRequestId: uuid("color_request_id"),
    labTrialId: uuid("lab_trial_id"),
    materialDescription: text("material_description"), // "shoe sole, rubber", "TPU card"
    surfaceDescription: text("surface_description"), // "flat smooth back side", "textured"
    polymerTypeId: uuid("polymer_type_id").references(() => polymerTypes.id),
    notes: text("notes"),
    dataOrigin: dataOrigin("data_origin").notNull().default("real"),
    createdById: uuid("created_by_id").references(() => users.id),
    ...timestamps,
  },
  (t) => [
    index("samples_color_idx").on(t.colorId),
    index("samples_request_idx").on(t.colorRequestId),
    index("samples_trial_idx").on(t.labTrialId),
  ],
);

export type SpectralData = {
  startNm: number;
  intervalNm: number;
  /** Reflectance factors as fractions 0..1 (not percent). */
  values: number[];
};

/**
 * One spectrophotometer reading. Multiple readings per sample (different
 * positions); averages are computed by the colour-science service only across
 * readings with identical measurement conditions.
 */
export const measurements = pgTable(
  "measurements",
  {
    id: id(),
    companyId: companyId().references(() => companies.id),
    sampleId: uuid("sample_id")
      .notNull()
      .references(() => samples.id),
    instrumentId: uuid("instrument_id").references(() => instruments.id),
    source: measurementSource("source").notNull().default("manual"),
    // Measurement conditions
    geometry: text("geometry"), // "d/8", "45/0"
    specularMode: specularMode("specular_mode").notNull().default("unknown"),
    illuminant: text("illuminant").notNull().default("D65"),
    observer: text("observer").notNull().default("10"), // degrees: "2" | "10"
    apertureMm: doublePrecision("aperture_mm"),
    uvCondition: text("uv_condition"),
    measuredAt: timestamp("measured_at", { withTimezone: true }),
    position: text("position"), // e.g. "back-center", "pos-1"
    // Values
    l: doublePrecision("l"),
    a: doublePrecision("a"),
    b: doublePrecision("b"),
    spectral: jsonb("spectral").$type<SpectralData>(),
    rawPayload: jsonb("raw_payload").$type<Record<string, unknown>>(),
    /** Photo the value was estimated from (source = image_estimate). */
    mediaAssetId: uuid("media_asset_id"),
    /** Excluded readings stay stored for traceability but are not averaged. */
    excluded: boolean("excluded").notNull().default(false),
    exclusionReason: text("exclusion_reason"),
    importBatchId: uuid("import_batch_id"),
    operatorId: uuid("operator_id").references(() => users.id),
    notes: text("notes"),
    ...timestamps,
  },
  (t) => [index("measurements_sample_idx").on(t.sampleId)],
);

/** Uploaded files (photos, technical documents) in S3-compatible storage. */
export const mediaAssets = pgTable(
  "media_assets",
  {
    id: id(),
    companyId: companyId().references(() => companies.id),
    storageKey: text("storage_key").notNull().unique(),
    originalFileName: text("original_file_name").notNull(),
    mimeType: text("mime_type").notNull(),
    sizeBytes: integer("size_bytes").notNull(),
    sha256: text("sha256").notNull(),
    widthPx: integer("width_px"),
    heightPx: integer("height_px"),
    /** Lighting / white-balance / camera metadata when known. */
    captureMetadata: jsonb("capture_metadata").$type<Record<string, unknown>>(),
    uploadedById: uuid("uploaded_by_id").references(() => users.id),
    ...timestamps,
  },
);

/** Polymorphic link: a media asset attached to a colour, sample, pigment, trial … */
export const mediaLinks = pgTable(
  "media_links",
  {
    id: id(),
    companyId: companyId().references(() => companies.id),
    mediaAssetId: uuid("media_asset_id")
      .notNull()
      .references(() => mediaAssets.id),
    entityType: text("entity_type").notNull(), // "color" | "sample" | "pigment" | "lab_trial" | "color_request"
    entityId: uuid("entity_id").notNull(),
    role: text("role").notNull().default("photo"), // "photo" | "technical_document" | "swatch"
    caption: text("caption"),
    ...timestamps,
  },
  (t) => [index("media_links_entity_idx").on(t.entityType, t.entityId)],
);
