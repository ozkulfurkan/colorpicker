-- Formulation history must never be overwritten or deleted (critical rule #9).
-- Only approval bookkeeping columns of a version may change after insert.

CREATE OR REPLACE FUNCTION forbid_change() RETURNS trigger AS $$
BEGIN
  RAISE EXCEPTION '% on % is not allowed: records are immutable', TG_OP, TG_TABLE_NAME;
END;
$$ LANGUAGE plpgsql;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION guard_formulation_version_update() RETURNS trigger AS $$
BEGIN
  IF NEW.formulation_id IS DISTINCT FROM OLD.formulation_id
     OR NEW.version_number IS DISTINCT FROM OLD.version_number
     OR NEW.company_id IS DISTINCT FROM OLD.company_id
     OR NEW.polymer_grade_id IS DISTINCT FROM OLD.polymer_grade_id
     OR NEW.base_material IS DISTINCT FROM OLD.base_material
     OR NEW.reference_base_kg IS DISTINCT FROM OLD.reference_base_kg
     OR NEW.provenance IS DISTINCT FROM OLD.provenance
     OR NEW.change_note IS DISTINCT FROM OLD.change_note
     OR NEW.production_notes IS DISTINCT FROM OLD.production_notes
     OR NEW.processing_conditions IS DISTINCT FROM OLD.processing_conditions
     OR NEW.cost_snapshot IS DISTINCT FROM OLD.cost_snapshot
     OR NEW.parent_version_id IS DISTINCT FROM OLD.parent_version_id
     OR NEW.author_id IS DISTINCT FROM OLD.author_id
     OR NEW.created_at IS DISTINCT FROM OLD.created_at THEN
    RAISE EXCEPTION 'formulation_versions content is immutable; create a new version instead';
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;
--> statement-breakpoint
CREATE TRIGGER formulation_versions_no_delete BEFORE DELETE ON formulation_versions
  FOR EACH ROW EXECUTE FUNCTION forbid_change();
--> statement-breakpoint
CREATE TRIGGER formulation_versions_guard_update BEFORE UPDATE ON formulation_versions
  FOR EACH ROW EXECUTE FUNCTION guard_formulation_version_update();
--> statement-breakpoint
CREATE TRIGGER formulation_ingredients_immutable BEFORE UPDATE OR DELETE ON formulation_ingredients
  FOR EACH ROW EXECUTE FUNCTION forbid_change();
--> statement-breakpoint
CREATE TRIGGER pigment_prices_immutable BEFORE UPDATE OR DELETE ON pigment_prices
  FOR EACH ROW EXECUTE FUNCTION forbid_change();
--> statement-breakpoint
CREATE TRIGGER audit_logs_append_only BEFORE UPDATE OR DELETE ON audit_logs
  FOR EACH ROW EXECUTE FUNCTION forbid_change();
