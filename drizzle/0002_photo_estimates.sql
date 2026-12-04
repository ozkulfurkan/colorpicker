ALTER TABLE "colors" ADD COLUMN "photo_l" double precision;--> statement-breakpoint
ALTER TABLE "colors" ADD COLUMN "photo_a" double precision;--> statement-breakpoint
ALTER TABLE "colors" ADD COLUMN "photo_b" double precision;--> statement-breakpoint
ALTER TABLE "colors" ADD COLUMN "photo_setup" text;--> statement-breakpoint
ALTER TABLE "colors" ADD COLUMN "photo_measurement_id" uuid;--> statement-breakpoint
ALTER TABLE "measurements" ADD COLUMN "media_asset_id" uuid;--> statement-breakpoint
CREATE INDEX "colors_photo_setup_idx" ON "colors" USING btree ("company_id","photo_setup");