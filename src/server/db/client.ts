import "server-only";
import { drizzle, type PostgresJsDatabase } from "drizzle-orm/postgres-js";
import postgres from "postgres";
import { env } from "@/lib/env";
import * as schema from "./schema";

export type Db = PostgresJsDatabase<typeof schema>;

const globalForDb = globalThis as unknown as { __db?: Db };

/**
 * Single pooled connection per server instance. On Neon use the *pooled*
 * connection string (host contains "-pooler"); prepared statements are
 * disabled for PgBouncer compatibility.
 */
export function db(): Db {
  if (!globalForDb.__db) {
    const client = postgres(env().DATABASE_URL, { max: 5, prepare: false });
    globalForDb.__db = drizzle(client, { schema });
  }
  return globalForDb.__db;
}

export { schema };
