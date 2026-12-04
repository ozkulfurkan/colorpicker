import {
  boolean,
  doublePrecision,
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
import { polymerGrades, polymerTypes } from "./catalog";
import { samples } from "./color";
import { formulationVersions } from "./formulation";
import {
  candidateMethod,
  colorRequestStatus,
  dataOrigin,
  trialOutcome,
  validationStatus,
} from "./enums";

/** A new colour-matching job, typically triggered by a customer sample. */
export const colorRequests = pgTable(
  "color_requests",
  {
    id: id(),
    companyId: companyId().references(() => companies.id),
    requestNo: text("request_no").notNull(),
    customerName: text("customer_name"),
    customerReference: text("customer_reference"),
    polymerTypeId: uuid("polymer_type_id")
      .notNull()
      .references(() => polymerTypes.id),
    polymerGradeId: uuid("polymer_grade_id").references(() => polymerGrades.id),
    targetSampleId: uuid("target_sample_id").references(() => samples.id),
    /** Snapshot of the target colour used for matching (average of accepted readings). */
    targetL: doublePrecision("target_l"),
    targetA: doublePrecision("target_a"),
    targetB: doublePrecision("target_b"),
    targetConditionsKey: text("target_conditions_key"),
    requestedBatchKg: numeric("requested_batch_kg", { precision: 14, scale: 6, mode: "number" }),
    toleranceDeltaE00: doublePrecision("tolerance_delta_e00"),
    status: colorRequestStatus("status").notNull().default("open"),
    notes: text("notes"),
    dataOrigin: dataOrigin("data_origin").notNull().default("real"),
    createdById: uuid("created_by_id").references(() => users.id),
    ...timestamps,
  },
  (t) => [uniqueIndex("color_requests_company_no_uq").on(t.companyId, t.requestNo)],
);

export type CandidateIngredient = {
  pigmentId: string;
  pigmentCode: string;
  dosageGPerKgBase: number;
};

/** Candidate formulation produced by the engines for a request (A/B/C/economic). */
export const candidateFormulations = pgTable(
  "candidate_formulations",
  {
    id: id(),
    companyId: companyId().references(() => companies.id),
    colorRequestId: uuid("color_request_id")
      .notNull()
      .references(() => colorRequests.id),
    label: text("label").notNull(), // "A" | "B" | "C" | "ECO"
    method: candidateMethod("method").notNull(),
    validationStatus: validationStatus("validation_status").notNull().default("unvalidated_estimate"),
    ingredients: jsonb("ingredients").$type<CandidateIngredient[]>().notNull(),
    /** Only populated when a validated predictive model produced them. */
    predictedL: doublePrecision("predicted_l"),
    predictedA: doublePrecision("predicted_a"),
    predictedB: doublePrecision("predicted_b"),
    predictedDeltaE00: doublePrecision("predicted_delta_e00"),
    uncertainty: jsonb("uncertainty").$type<Record<string, unknown>>(),
    estimatedCostPerKgBase: numeric("estimated_cost_per_kg_base", { precision: 14, scale: 4, mode: "number" }),
    referenceColorIds: jsonb("reference_color_ids").$type<string[]>(),
    engineName: text("engine_name").notNull(),
    engineVersion: text("engine_version").notNull(),
    /** Hash of all engine inputs so a candidate is reproducible. */
    inputsHash: text("inputs_hash").notNull(),
    explanation: text("explanation"),
    ...timestamps,
  },
  (t) => [index("candidate_formulations_request_idx").on(t.colorRequestId)],
);

/** A physical laboratory trial. */
export const labTrials = pgTable(
  "lab_trials",
  {
    id: id(),
    companyId: companyId().references(() => companies.id),
    colorRequestId: uuid("color_request_id").references(() => colorRequests.id),
    candidateId: uuid("candidate_id").references(() => candidateFormulations.id),
    trialNo: integer("trial_no").notNull(),
    /** The formulation actually used (always stored as an immutable version). */
    formulationVersionId: uuid("formulation_version_id").references(() => formulationVersions.id),
    polymerGradeId: uuid("polymer_grade_id").references(() => polymerGrades.id),
    batchBaseKg: numeric("batch_base_kg", { precision: 14, scale: 6, mode: "number" }),
    processingConditions: jsonb("processing_conditions").$type<Record<string, unknown>>(),
    resultSampleId: uuid("result_sample_id").references(() => samples.id),
    measuredL: doublePrecision("measured_l"),
    measuredA: doublePrecision("measured_a"),
    measuredB: doublePrecision("measured_b"),
    deltaE00: doublePrecision("delta_e00"),
    outcome: trialOutcome("outcome").notNull().default("pending"),
    operatorFeedback: text("operator_feedback"),
    /** Quality-controlled and eligible as ML training record (explicit human decision). */
    eligibleForTraining: boolean("eligible_for_training").notNull().default(false),
    operatorId: uuid("operator_id").references(() => users.id),
    producedAt: timestamp("produced_at", { withTimezone: true }),
    dataOrigin: dataOrigin("data_origin").notNull().default("real"),
    ...timestamps,
  },
  (t) => [
    uniqueIndex("lab_trials_request_no_uq").on(t.colorRequestId, t.trialNo),
    index("lab_trials_outcome_idx").on(t.companyId, t.outcome),
  ],
);
