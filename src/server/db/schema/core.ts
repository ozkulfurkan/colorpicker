import {
  boolean,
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
import { userRole } from "./enums";

export const companies = pgTable("companies", {
  id: id(),
  name: text("name").notNull(),
  slug: text("slug").notNull().unique(),
  defaultLocale: text("default_locale").notNull().default("tr"),
  ...timestamps,
});

export const users = pgTable(
  "users",
  {
    id: id(),
    companyId: companyId().references(() => companies.id),
    email: text("email").notNull(),
    name: text("name").notNull(),
    passwordHash: text("password_hash").notNull(),
    role: userRole("role").notNull().default("operator"),
    locale: text("locale").notNull().default("tr"),
    isActive: boolean("is_active").notNull().default(true),
    /** Incremented to invalidate all issued sessions (logout everywhere / password change). */
    sessionVersion: integer("session_version").notNull().default(1),
    lastLoginAt: timestamp("last_login_at", { withTimezone: true }),
    ...timestamps,
  },
  (t) => [uniqueIndex("users_email_uq").on(t.email)],
);

export const auditLogs = pgTable(
  "audit_logs",
  {
    id: id(),
    companyId: uuid("company_id").references(() => companies.id),
    userId: uuid("user_id").references(() => users.id),
    action: text("action").notNull(), // e.g. "auth.login", "formulation.version.create"
    entityType: text("entity_type"),
    entityId: uuid("entity_id"),
    metadata: jsonb("metadata").$type<Record<string, unknown>>(),
    ipAddress: text("ip_address"),
    userAgent: text("user_agent"),
    createdAt: timestamp("created_at", { withTimezone: true }).notNull().defaultNow(),
  },
  (t) => [
    index("audit_logs_company_created_idx").on(t.companyId, t.createdAt),
    index("audit_logs_entity_idx").on(t.entityType, t.entityId),
  ],
);

/** Key/value application settings per company (measurement defaults, AI settings, …). */
export const appSettings = pgTable(
  "app_settings",
  {
    id: id(),
    companyId: companyId().references(() => companies.id),
    key: text("key").notNull(),
    value: jsonb("value").notNull(),
    ...timestamps,
  },
  (t) => [uniqueIndex("app_settings_company_key_uq").on(t.companyId, t.key)],
);
