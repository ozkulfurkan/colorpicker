CREATE TYPE "public"."candidate_method" AS ENUM('historical_neighbor', 'constrained_optimization', 'ml_model', 'manual');--> statement-breakpoint
CREATE TYPE "public"."color_request_status" AS ENUM('open', 'matching', 'in_trial', 'matched', 'cancelled');--> statement-breakpoint
CREATE TYPE "public"."color_status" AS ENUM('draft', 'incomplete', 'complete', 'archived');--> statement-breakpoint
CREATE TYPE "public"."colorant_system" AS ENUM('pure_pigment', 'masterbatch', 'liquid_color', 'paste');--> statement-breakpoint
CREATE TYPE "public"."compatibility_rating" AS ENUM('recommended', 'compatible', 'limited', 'not_compatible', 'unknown');--> statement-breakpoint
CREATE TYPE "public"."data_origin" AS ENUM('real', 'demo', 'imported', 'historical_paper');--> statement-breakpoint
CREATE TYPE "public"."formulation_approval" AS ENUM('draft', 'experimental', 'pending_approval', 'approved', 'rejected', 'superseded');--> statement-breakpoint
CREATE TYPE "public"."formulation_provenance" AS ENUM('historical_paper', 'historical_digital', 'manual', 'candidate_engine', 'lab_trial');--> statement-breakpoint
CREATE TYPE "public"."import_kind" AS ENUM('colors', 'pigments', 'formulation_ingredients', 'measurements');--> statement-breakpoint
CREATE TYPE "public"."import_status" AS ENUM('uploaded', 'mapped', 'validated', 'committed', 'failed', 'cancelled');--> statement-breakpoint
CREATE TYPE "public"."measurement_source" AS ENUM('manual', 'csv_import', 'excel_import', 'device', 'image_estimate');--> statement-breakpoint
CREATE TYPE "public"."pigment_type" AS ENUM('organic', 'inorganic', 'carbon_black', 'titanium_dioxide', 'effect', 'dye', 'other');--> statement-breakpoint
CREATE TYPE "public"."sample_kind" AS ENUM('internal_color_card', 'customer_sample', 'lab_trial_sample', 'pigment_reference');--> statement-breakpoint
CREATE TYPE "public"."specular_mode" AS ENUM('SCI', 'SCE', 'unknown');--> statement-breakpoint
CREATE TYPE "public"."trial_outcome" AS ENUM('pending', 'success', 'failure', 'inconclusive');--> statement-breakpoint
CREATE TYPE "public"."user_role" AS ENUM('admin', 'lab_manager', 'operator', 'viewer');--> statement-breakpoint
CREATE TYPE "public"."validation_status" AS ENUM('unvalidated_estimate', 'historical_reference', 'model_prediction', 'experimentally_tested', 'validated_production');--> statement-breakpoint
CREATE TABLE "app_settings" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"company_id" uuid NOT NULL,
	"key" text NOT NULL,
	"value" jsonb NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "audit_logs" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"company_id" uuid,
	"user_id" uuid,
	"action" text NOT NULL,
	"entity_type" text,
	"entity_id" uuid,
	"metadata" jsonb,
	"ip_address" text,
	"user_agent" text,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "companies" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"name" text NOT NULL,
	"slug" text NOT NULL,
	"default_locale" text DEFAULT 'tr' NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
	CONSTRAINT "companies_slug_unique" UNIQUE("slug")
);
--> statement-breakpoint
CREATE TABLE "users" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"company_id" uuid NOT NULL,
	"email" text NOT NULL,
	"name" text NOT NULL,
	"password_hash" text NOT NULL,
	"role" "user_role" DEFAULT 'operator' NOT NULL,
	"locale" text DEFAULT 'tr' NOT NULL,
	"is_active" boolean DEFAULT true NOT NULL,
	"session_version" integer DEFAULT 1 NOT NULL,
	"last_login_at" timestamp with time zone,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "pigment_polymer_compatibility" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"company_id" uuid NOT NULL,
	"pigment_id" uuid NOT NULL,
	"polymer_type_id" uuid NOT NULL,
	"rating" "compatibility_rating" DEFAULT 'unknown' NOT NULL,
	"max_processing_temp_c" double precision,
	"notes" text,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "pigment_prices" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"company_id" uuid NOT NULL,
	"pigment_id" uuid NOT NULL,
	"price_per_kg" numeric(14, 4) NOT NULL,
	"currency" text DEFAULT 'TRY' NOT NULL,
	"valid_from" date NOT NULL,
	"source" text,
	"created_by_id" uuid,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "pigments" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"company_id" uuid NOT NULL,
	"code" text NOT NULL,
	"name" text NOT NULL,
	"family" text,
	"colour_index_name" text,
	"manufacturer" text,
	"supplier" text,
	"type" "pigment_type" DEFAULT 'other' NOT NULL,
	"colorant_system" "colorant_system" DEFAULT 'pure_pigment' NOT NULL,
	"active_content_pct" numeric(7, 4),
	"technical_description" text,
	"color_characteristics" text,
	"color_strength_pct" numeric(7, 2),
	"recommended_processing_temp_c" numeric(6, 1),
	"heat_stability_c" numeric(6, 1),
	"min_dosage_g_per_kg" numeric(12, 6),
	"max_dosage_g_per_kg" numeric(12, 6),
	"is_active" boolean DEFAULT true NOT NULL,
	"notes" text,
	"data_origin" "data_origin" DEFAULT 'real' NOT NULL,
	"created_by_id" uuid,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "polymer_grades" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"company_id" uuid NOT NULL,
	"polymer_type_id" uuid NOT NULL,
	"code" text NOT NULL,
	"name" text NOT NULL,
	"supplier" text,
	"hardness_shore" text,
	"notes" text,
	"is_active" boolean DEFAULT true NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "polymer_types" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"company_id" uuid NOT NULL,
	"code" text NOT NULL,
	"name" text NOT NULL,
	"description" text,
	"is_active" boolean DEFAULT true NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "colors" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"company_id" uuid NOT NULL,
	"code" text NOT NULL,
	"name" text NOT NULL,
	"polymer_type_id" uuid,
	"status" "color_status" DEFAULT 'draft' NOT NULL,
	"data_origin" "data_origin" DEFAULT 'real' NOT NULL,
	"customer_reference" text,
	"internal_reference" text,
	"surface_description" text,
	"legacy_formulation_ref" text,
	"production_notes" text,
	"swatch_hex" text,
	"ref_l" double precision,
	"ref_a" double precision,
	"ref_b" double precision,
	"ref_measurement_count" integer DEFAULT 0 NOT NULL,
	"ref_conditions_key" text,
	"original_created_on" timestamp with time zone,
	"created_by_id" uuid,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "instruments" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"company_id" uuid NOT NULL,
	"name" text NOT NULL,
	"manufacturer" text,
	"model" text,
	"serial_number" text,
	"default_geometry" text,
	"default_specular_mode" "specular_mode" DEFAULT 'unknown' NOT NULL,
	"default_illuminant" text,
	"default_observer" text,
	"aperture_mm" double precision,
	"last_calibrated_at" timestamp with time zone,
	"notes" text,
	"is_active" boolean DEFAULT true NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "measurements" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"company_id" uuid NOT NULL,
	"sample_id" uuid NOT NULL,
	"instrument_id" uuid,
	"source" "measurement_source" DEFAULT 'manual' NOT NULL,
	"geometry" text,
	"specular_mode" "specular_mode" DEFAULT 'unknown' NOT NULL,
	"illuminant" text DEFAULT 'D65' NOT NULL,
	"observer" text DEFAULT '10' NOT NULL,
	"aperture_mm" double precision,
	"uv_condition" text,
	"measured_at" timestamp with time zone,
	"position" text,
	"l" double precision,
	"a" double precision,
	"b" double precision,
	"spectral" jsonb,
	"raw_payload" jsonb,
	"excluded" boolean DEFAULT false NOT NULL,
	"exclusion_reason" text,
	"import_batch_id" uuid,
	"operator_id" uuid,
	"notes" text,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "media_assets" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"company_id" uuid NOT NULL,
	"storage_key" text NOT NULL,
	"original_file_name" text NOT NULL,
	"mime_type" text NOT NULL,
	"size_bytes" integer NOT NULL,
	"sha256" text NOT NULL,
	"width_px" integer,
	"height_px" integer,
	"capture_metadata" jsonb,
	"uploaded_by_id" uuid,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
	CONSTRAINT "media_assets_storage_key_unique" UNIQUE("storage_key")
);
--> statement-breakpoint
CREATE TABLE "media_links" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"company_id" uuid NOT NULL,
	"media_asset_id" uuid NOT NULL,
	"entity_type" text NOT NULL,
	"entity_id" uuid NOT NULL,
	"role" text DEFAULT 'photo' NOT NULL,
	"caption" text,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "samples" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"company_id" uuid NOT NULL,
	"kind" "sample_kind" NOT NULL,
	"label" text NOT NULL,
	"color_id" uuid,
	"color_request_id" uuid,
	"lab_trial_id" uuid,
	"material_description" text,
	"surface_description" text,
	"polymer_type_id" uuid,
	"notes" text,
	"data_origin" "data_origin" DEFAULT 'real' NOT NULL,
	"created_by_id" uuid,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "formulation_ingredients" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"company_id" uuid NOT NULL,
	"formulation_version_id" uuid NOT NULL,
	"pigment_id" uuid NOT NULL,
	"dosage_g_per_kg_base" numeric(16, 6) NOT NULL,
	"entered_quantity_g" numeric(16, 6),
	"sort_order" integer DEFAULT 0 NOT NULL,
	"notes" text
);
--> statement-breakpoint
CREATE TABLE "formulation_versions" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"company_id" uuid NOT NULL,
	"formulation_id" uuid NOT NULL,
	"version_number" integer NOT NULL,
	"polymer_grade_id" uuid,
	"base_material" text,
	"reference_base_kg" numeric(14, 6) NOT NULL,
	"approval_status" "formulation_approval" DEFAULT 'draft' NOT NULL,
	"provenance" "formulation_provenance" DEFAULT 'manual' NOT NULL,
	"approved_by_id" uuid,
	"approved_at" timestamp with time zone,
	"change_note" text,
	"production_notes" text,
	"processing_conditions" jsonb,
	"cost_snapshot" jsonb,
	"parent_version_id" uuid,
	"author_id" uuid,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "formulations" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"company_id" uuid NOT NULL,
	"code" text NOT NULL,
	"color_id" uuid,
	"polymer_type_id" uuid NOT NULL,
	"title" text,
	"data_origin" "data_origin" DEFAULT 'real' NOT NULL,
	"created_by_id" uuid,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "candidate_formulations" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"company_id" uuid NOT NULL,
	"color_request_id" uuid NOT NULL,
	"label" text NOT NULL,
	"method" "candidate_method" NOT NULL,
	"validation_status" "validation_status" DEFAULT 'unvalidated_estimate' NOT NULL,
	"ingredients" jsonb NOT NULL,
	"predicted_l" double precision,
	"predicted_a" double precision,
	"predicted_b" double precision,
	"predicted_delta_e00" double precision,
	"uncertainty" jsonb,
	"estimated_cost_per_kg_base" numeric(14, 4),
	"reference_color_ids" jsonb,
	"engine_name" text NOT NULL,
	"engine_version" text NOT NULL,
	"inputs_hash" text NOT NULL,
	"explanation" text,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "color_requests" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"company_id" uuid NOT NULL,
	"request_no" text NOT NULL,
	"customer_name" text,
	"customer_reference" text,
	"polymer_type_id" uuid NOT NULL,
	"polymer_grade_id" uuid,
	"target_sample_id" uuid,
	"target_l" double precision,
	"target_a" double precision,
	"target_b" double precision,
	"target_conditions_key" text,
	"requested_batch_kg" numeric(14, 6),
	"tolerance_delta_e00" double precision,
	"status" "color_request_status" DEFAULT 'open' NOT NULL,
	"notes" text,
	"data_origin" "data_origin" DEFAULT 'real' NOT NULL,
	"created_by_id" uuid,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "lab_trials" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"company_id" uuid NOT NULL,
	"color_request_id" uuid,
	"candidate_id" uuid,
	"trial_no" integer NOT NULL,
	"formulation_version_id" uuid,
	"polymer_grade_id" uuid,
	"batch_base_kg" numeric(14, 6),
	"processing_conditions" jsonb,
	"result_sample_id" uuid,
	"measured_l" double precision,
	"measured_a" double precision,
	"measured_b" double precision,
	"delta_e00" double precision,
	"outcome" "trial_outcome" DEFAULT 'pending' NOT NULL,
	"operator_feedback" text,
	"eligible_for_training" boolean DEFAULT false NOT NULL,
	"operator_id" uuid,
	"produced_at" timestamp with time zone,
	"data_origin" "data_origin" DEFAULT 'real' NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "ai_conversations" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"company_id" uuid NOT NULL,
	"user_id" uuid NOT NULL,
	"title" text,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "ai_messages" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"company_id" uuid NOT NULL,
	"conversation_id" uuid NOT NULL,
	"role" text NOT NULL,
	"content" jsonb NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "ai_usage" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"company_id" uuid NOT NULL,
	"user_id" uuid,
	"conversation_id" uuid,
	"provider" text NOT NULL,
	"model" text NOT NULL,
	"feature" text NOT NULL,
	"input_tokens" integer DEFAULT 0 NOT NULL,
	"output_tokens" integer DEFAULT 0 NOT NULL,
	"cache_read_tokens" integer DEFAULT 0 NOT NULL,
	"cache_write_tokens" integer DEFAULT 0 NOT NULL,
	"latency_ms" integer,
	"stop_reason" text,
	"status" text NOT NULL,
	"error_type" text,
	"estimated_cost_usd" numeric(12, 6),
	"created_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "import_batches" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"company_id" uuid NOT NULL,
	"kind" "import_kind" NOT NULL,
	"status" "import_status" DEFAULT 'uploaded' NOT NULL,
	"file_name" text NOT NULL,
	"media_asset_id" uuid,
	"column_mapping" jsonb,
	"report" jsonb,
	"total_rows" integer,
	"imported_rows" integer,
	"error_rows" integer,
	"created_by_id" uuid,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
ALTER TABLE "app_settings" ADD CONSTRAINT "app_settings_company_id_companies_id_fk" FOREIGN KEY ("company_id") REFERENCES "public"."companies"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "audit_logs" ADD CONSTRAINT "audit_logs_company_id_companies_id_fk" FOREIGN KEY ("company_id") REFERENCES "public"."companies"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "audit_logs" ADD CONSTRAINT "audit_logs_user_id_users_id_fk" FOREIGN KEY ("user_id") REFERENCES "public"."users"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "users" ADD CONSTRAINT "users_company_id_companies_id_fk" FOREIGN KEY ("company_id") REFERENCES "public"."companies"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "pigment_polymer_compatibility" ADD CONSTRAINT "pigment_polymer_compatibility_company_id_companies_id_fk" FOREIGN KEY ("company_id") REFERENCES "public"."companies"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "pigment_polymer_compatibility" ADD CONSTRAINT "pigment_polymer_compatibility_pigment_id_pigments_id_fk" FOREIGN KEY ("pigment_id") REFERENCES "public"."pigments"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "pigment_polymer_compatibility" ADD CONSTRAINT "pigment_polymer_compatibility_polymer_type_id_polymer_types_id_fk" FOREIGN KEY ("polymer_type_id") REFERENCES "public"."polymer_types"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "pigment_prices" ADD CONSTRAINT "pigment_prices_company_id_companies_id_fk" FOREIGN KEY ("company_id") REFERENCES "public"."companies"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "pigment_prices" ADD CONSTRAINT "pigment_prices_pigment_id_pigments_id_fk" FOREIGN KEY ("pigment_id") REFERENCES "public"."pigments"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "pigment_prices" ADD CONSTRAINT "pigment_prices_created_by_id_users_id_fk" FOREIGN KEY ("created_by_id") REFERENCES "public"."users"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "pigments" ADD CONSTRAINT "pigments_company_id_companies_id_fk" FOREIGN KEY ("company_id") REFERENCES "public"."companies"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "pigments" ADD CONSTRAINT "pigments_created_by_id_users_id_fk" FOREIGN KEY ("created_by_id") REFERENCES "public"."users"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "polymer_grades" ADD CONSTRAINT "polymer_grades_company_id_companies_id_fk" FOREIGN KEY ("company_id") REFERENCES "public"."companies"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "polymer_grades" ADD CONSTRAINT "polymer_grades_polymer_type_id_polymer_types_id_fk" FOREIGN KEY ("polymer_type_id") REFERENCES "public"."polymer_types"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "polymer_types" ADD CONSTRAINT "polymer_types_company_id_companies_id_fk" FOREIGN KEY ("company_id") REFERENCES "public"."companies"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "colors" ADD CONSTRAINT "colors_company_id_companies_id_fk" FOREIGN KEY ("company_id") REFERENCES "public"."companies"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "colors" ADD CONSTRAINT "colors_polymer_type_id_polymer_types_id_fk" FOREIGN KEY ("polymer_type_id") REFERENCES "public"."polymer_types"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "colors" ADD CONSTRAINT "colors_created_by_id_users_id_fk" FOREIGN KEY ("created_by_id") REFERENCES "public"."users"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "instruments" ADD CONSTRAINT "instruments_company_id_companies_id_fk" FOREIGN KEY ("company_id") REFERENCES "public"."companies"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "measurements" ADD CONSTRAINT "measurements_company_id_companies_id_fk" FOREIGN KEY ("company_id") REFERENCES "public"."companies"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "measurements" ADD CONSTRAINT "measurements_sample_id_samples_id_fk" FOREIGN KEY ("sample_id") REFERENCES "public"."samples"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "measurements" ADD CONSTRAINT "measurements_instrument_id_instruments_id_fk" FOREIGN KEY ("instrument_id") REFERENCES "public"."instruments"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "measurements" ADD CONSTRAINT "measurements_operator_id_users_id_fk" FOREIGN KEY ("operator_id") REFERENCES "public"."users"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "media_assets" ADD CONSTRAINT "media_assets_company_id_companies_id_fk" FOREIGN KEY ("company_id") REFERENCES "public"."companies"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "media_assets" ADD CONSTRAINT "media_assets_uploaded_by_id_users_id_fk" FOREIGN KEY ("uploaded_by_id") REFERENCES "public"."users"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "media_links" ADD CONSTRAINT "media_links_company_id_companies_id_fk" FOREIGN KEY ("company_id") REFERENCES "public"."companies"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "media_links" ADD CONSTRAINT "media_links_media_asset_id_media_assets_id_fk" FOREIGN KEY ("media_asset_id") REFERENCES "public"."media_assets"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "samples" ADD CONSTRAINT "samples_company_id_companies_id_fk" FOREIGN KEY ("company_id") REFERENCES "public"."companies"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "samples" ADD CONSTRAINT "samples_color_id_colors_id_fk" FOREIGN KEY ("color_id") REFERENCES "public"."colors"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "samples" ADD CONSTRAINT "samples_polymer_type_id_polymer_types_id_fk" FOREIGN KEY ("polymer_type_id") REFERENCES "public"."polymer_types"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "samples" ADD CONSTRAINT "samples_created_by_id_users_id_fk" FOREIGN KEY ("created_by_id") REFERENCES "public"."users"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "formulation_ingredients" ADD CONSTRAINT "formulation_ingredients_company_id_companies_id_fk" FOREIGN KEY ("company_id") REFERENCES "public"."companies"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "formulation_ingredients" ADD CONSTRAINT "formulation_ingredients_formulation_version_id_formulation_versions_id_fk" FOREIGN KEY ("formulation_version_id") REFERENCES "public"."formulation_versions"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "formulation_ingredients" ADD CONSTRAINT "formulation_ingredients_pigment_id_pigments_id_fk" FOREIGN KEY ("pigment_id") REFERENCES "public"."pigments"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "formulation_versions" ADD CONSTRAINT "formulation_versions_company_id_companies_id_fk" FOREIGN KEY ("company_id") REFERENCES "public"."companies"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "formulation_versions" ADD CONSTRAINT "formulation_versions_formulation_id_formulations_id_fk" FOREIGN KEY ("formulation_id") REFERENCES "public"."formulations"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "formulation_versions" ADD CONSTRAINT "formulation_versions_polymer_grade_id_polymer_grades_id_fk" FOREIGN KEY ("polymer_grade_id") REFERENCES "public"."polymer_grades"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "formulation_versions" ADD CONSTRAINT "formulation_versions_approved_by_id_users_id_fk" FOREIGN KEY ("approved_by_id") REFERENCES "public"."users"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "formulation_versions" ADD CONSTRAINT "formulation_versions_author_id_users_id_fk" FOREIGN KEY ("author_id") REFERENCES "public"."users"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "formulations" ADD CONSTRAINT "formulations_company_id_companies_id_fk" FOREIGN KEY ("company_id") REFERENCES "public"."companies"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "formulations" ADD CONSTRAINT "formulations_color_id_colors_id_fk" FOREIGN KEY ("color_id") REFERENCES "public"."colors"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "formulations" ADD CONSTRAINT "formulations_polymer_type_id_polymer_types_id_fk" FOREIGN KEY ("polymer_type_id") REFERENCES "public"."polymer_types"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "formulations" ADD CONSTRAINT "formulations_created_by_id_users_id_fk" FOREIGN KEY ("created_by_id") REFERENCES "public"."users"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "candidate_formulations" ADD CONSTRAINT "candidate_formulations_company_id_companies_id_fk" FOREIGN KEY ("company_id") REFERENCES "public"."companies"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "candidate_formulations" ADD CONSTRAINT "candidate_formulations_color_request_id_color_requests_id_fk" FOREIGN KEY ("color_request_id") REFERENCES "public"."color_requests"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "color_requests" ADD CONSTRAINT "color_requests_company_id_companies_id_fk" FOREIGN KEY ("company_id") REFERENCES "public"."companies"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "color_requests" ADD CONSTRAINT "color_requests_polymer_type_id_polymer_types_id_fk" FOREIGN KEY ("polymer_type_id") REFERENCES "public"."polymer_types"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "color_requests" ADD CONSTRAINT "color_requests_polymer_grade_id_polymer_grades_id_fk" FOREIGN KEY ("polymer_grade_id") REFERENCES "public"."polymer_grades"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "color_requests" ADD CONSTRAINT "color_requests_target_sample_id_samples_id_fk" FOREIGN KEY ("target_sample_id") REFERENCES "public"."samples"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "color_requests" ADD CONSTRAINT "color_requests_created_by_id_users_id_fk" FOREIGN KEY ("created_by_id") REFERENCES "public"."users"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "lab_trials" ADD CONSTRAINT "lab_trials_company_id_companies_id_fk" FOREIGN KEY ("company_id") REFERENCES "public"."companies"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "lab_trials" ADD CONSTRAINT "lab_trials_color_request_id_color_requests_id_fk" FOREIGN KEY ("color_request_id") REFERENCES "public"."color_requests"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "lab_trials" ADD CONSTRAINT "lab_trials_candidate_id_candidate_formulations_id_fk" FOREIGN KEY ("candidate_id") REFERENCES "public"."candidate_formulations"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "lab_trials" ADD CONSTRAINT "lab_trials_formulation_version_id_formulation_versions_id_fk" FOREIGN KEY ("formulation_version_id") REFERENCES "public"."formulation_versions"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "lab_trials" ADD CONSTRAINT "lab_trials_polymer_grade_id_polymer_grades_id_fk" FOREIGN KEY ("polymer_grade_id") REFERENCES "public"."polymer_grades"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "lab_trials" ADD CONSTRAINT "lab_trials_result_sample_id_samples_id_fk" FOREIGN KEY ("result_sample_id") REFERENCES "public"."samples"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "lab_trials" ADD CONSTRAINT "lab_trials_operator_id_users_id_fk" FOREIGN KEY ("operator_id") REFERENCES "public"."users"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "ai_conversations" ADD CONSTRAINT "ai_conversations_company_id_companies_id_fk" FOREIGN KEY ("company_id") REFERENCES "public"."companies"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "ai_conversations" ADD CONSTRAINT "ai_conversations_user_id_users_id_fk" FOREIGN KEY ("user_id") REFERENCES "public"."users"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "ai_messages" ADD CONSTRAINT "ai_messages_company_id_companies_id_fk" FOREIGN KEY ("company_id") REFERENCES "public"."companies"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "ai_messages" ADD CONSTRAINT "ai_messages_conversation_id_ai_conversations_id_fk" FOREIGN KEY ("conversation_id") REFERENCES "public"."ai_conversations"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "ai_usage" ADD CONSTRAINT "ai_usage_company_id_companies_id_fk" FOREIGN KEY ("company_id") REFERENCES "public"."companies"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "ai_usage" ADD CONSTRAINT "ai_usage_user_id_users_id_fk" FOREIGN KEY ("user_id") REFERENCES "public"."users"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "import_batches" ADD CONSTRAINT "import_batches_company_id_companies_id_fk" FOREIGN KEY ("company_id") REFERENCES "public"."companies"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "import_batches" ADD CONSTRAINT "import_batches_created_by_id_users_id_fk" FOREIGN KEY ("created_by_id") REFERENCES "public"."users"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
CREATE UNIQUE INDEX "app_settings_company_key_uq" ON "app_settings" USING btree ("company_id","key");--> statement-breakpoint
CREATE INDEX "audit_logs_company_created_idx" ON "audit_logs" USING btree ("company_id","created_at");--> statement-breakpoint
CREATE INDEX "audit_logs_entity_idx" ON "audit_logs" USING btree ("entity_type","entity_id");--> statement-breakpoint
CREATE UNIQUE INDEX "users_email_uq" ON "users" USING btree ("email");--> statement-breakpoint
CREATE UNIQUE INDEX "pigment_polymer_uq" ON "pigment_polymer_compatibility" USING btree ("pigment_id","polymer_type_id");--> statement-breakpoint
CREATE INDEX "pigment_prices_pigment_valid_idx" ON "pigment_prices" USING btree ("pigment_id","valid_from");--> statement-breakpoint
CREATE UNIQUE INDEX "pigments_company_code_uq" ON "pigments" USING btree ("company_id","code");--> statement-breakpoint
CREATE INDEX "pigments_company_active_idx" ON "pigments" USING btree ("company_id","is_active");--> statement-breakpoint
CREATE UNIQUE INDEX "polymer_grades_company_code_uq" ON "polymer_grades" USING btree ("company_id","polymer_type_id","code");--> statement-breakpoint
CREATE UNIQUE INDEX "polymer_types_company_code_uq" ON "polymer_types" USING btree ("company_id","code");--> statement-breakpoint
CREATE UNIQUE INDEX "colors_company_code_polymer_uq" ON "colors" USING btree ("company_id","code","polymer_type_id");--> statement-breakpoint
CREATE INDEX "colors_company_polymer_idx" ON "colors" USING btree ("company_id","polymer_type_id");--> statement-breakpoint
CREATE INDEX "colors_lab_idx" ON "colors" USING btree ("ref_l","ref_a","ref_b");--> statement-breakpoint
CREATE INDEX "measurements_sample_idx" ON "measurements" USING btree ("sample_id");--> statement-breakpoint
CREATE INDEX "media_links_entity_idx" ON "media_links" USING btree ("entity_type","entity_id");--> statement-breakpoint
CREATE INDEX "samples_color_idx" ON "samples" USING btree ("color_id");--> statement-breakpoint
CREATE INDEX "samples_request_idx" ON "samples" USING btree ("color_request_id");--> statement-breakpoint
CREATE INDEX "samples_trial_idx" ON "samples" USING btree ("lab_trial_id");--> statement-breakpoint
CREATE UNIQUE INDEX "formulation_ingredients_uq" ON "formulation_ingredients" USING btree ("formulation_version_id","pigment_id");--> statement-breakpoint
CREATE UNIQUE INDEX "formulation_versions_uq" ON "formulation_versions" USING btree ("formulation_id","version_number");--> statement-breakpoint
CREATE UNIQUE INDEX "formulations_company_code_uq" ON "formulations" USING btree ("company_id","code");--> statement-breakpoint
CREATE INDEX "formulations_color_idx" ON "formulations" USING btree ("color_id");--> statement-breakpoint
CREATE INDEX "candidate_formulations_request_idx" ON "candidate_formulations" USING btree ("color_request_id");--> statement-breakpoint
CREATE UNIQUE INDEX "color_requests_company_no_uq" ON "color_requests" USING btree ("company_id","request_no");--> statement-breakpoint
CREATE UNIQUE INDEX "lab_trials_request_no_uq" ON "lab_trials" USING btree ("color_request_id","trial_no");--> statement-breakpoint
CREATE INDEX "lab_trials_outcome_idx" ON "lab_trials" USING btree ("company_id","outcome");--> statement-breakpoint
CREATE INDEX "ai_messages_conversation_idx" ON "ai_messages" USING btree ("conversation_id","created_at");--> statement-breakpoint
CREATE INDEX "ai_usage_company_created_idx" ON "ai_usage" USING btree ("company_id","created_at");