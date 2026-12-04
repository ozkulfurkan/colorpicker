import { pgEnum } from "drizzle-orm/pg-core";

export const userRole = pgEnum("user_role", ["admin", "lab_manager", "operator", "viewer"]);

/** Origin of a record. Demo data must never be mixed with real production data. */
export const dataOrigin = pgEnum("data_origin", [
  "real",
  "demo",
  "imported",
  "historical_paper",
]);

export const colorStatus = pgEnum("color_status", ["draft", "incomplete", "complete", "archived"]);

/** What physical object a sample is. Customer material is never confused with our own cards. */
export const sampleKind = pgEnum("sample_kind", [
  "internal_color_card", // our injection-molded card (flat, smooth back side)
  "customer_sample", // shoe sole, leather, rubber, plastic … sent by a customer
  "lab_trial_sample", // produced in our lab for a trial
  "pigment_reference", // drawdown / reference plaque of a single pigment
]);

export const measurementSource = pgEnum("measurement_source", [
  "manual",
  "csv_import",
  "excel_import",
  "device",
  "image_estimate", // supplementary RGB estimate – never equivalent to a spectro measurement
]);

export const specularMode = pgEnum("specular_mode", ["SCI", "SCE", "unknown"]);

export const pigmentType = pgEnum("pigment_type", [
  "organic",
  "inorganic",
  "carbon_black",
  "titanium_dioxide",
  "effect",
  "dye",
  "other",
]);

/** Pure pigments today; masterbatch etc. later without schema rewrite. */
export const colorantSystem = pgEnum("colorant_system", [
  "pure_pigment",
  "masterbatch",
  "liquid_color",
  "paste",
]);

export const compatibilityRating = pgEnum("compatibility_rating", [
  "recommended",
  "compatible",
  "limited",
  "not_compatible",
  "unknown",
]);

export const formulationApproval = pgEnum("formulation_approval", [
  "draft",
  "experimental",
  "pending_approval",
  "approved",
  "rejected",
  "superseded",
]);

export const formulationProvenance = pgEnum("formulation_provenance", [
  "historical_paper",
  "historical_digital",
  "manual",
  "candidate_engine",
  "lab_trial",
]);

export const colorRequestStatus = pgEnum("color_request_status", [
  "open",
  "matching",
  "in_trial",
  "matched",
  "cancelled",
]);

export const candidateMethod = pgEnum("candidate_method", [
  "historical_neighbor",
  "constrained_optimization",
  "ml_model",
  "manual",
]);

/** How much a candidate's numbers can be trusted. */
export const validationStatus = pgEnum("validation_status", [
  "unvalidated_estimate",
  "historical_reference",
  "model_prediction",
  "experimentally_tested",
  "validated_production",
]);

export const trialOutcome = pgEnum("trial_outcome", [
  "pending",
  "success",
  "failure",
  "inconclusive",
]);

export const importKind = pgEnum("import_kind", [
  "colors",
  "pigments",
  "formulation_ingredients",
  "measurements",
]);

export const importStatus = pgEnum("import_status", [
  "uploaded",
  "mapped",
  "validated",
  "committed",
  "failed",
  "cancelled",
]);
