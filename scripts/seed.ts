/**
 * Bootstrap seed – idempotent. Creates ONLY configuration, never business data:
 *  - the company
 *  - the initial administrator (from SEED_ADMIN_* env vars)
 *  - the polymer categories named in the specification (TPU, TR, TPR, EVA, PVC)
 * No colours, pigments, measurements or recipes are created.
 */
import "dotenv/config";
import bcrypt from "bcryptjs";
import { drizzle } from "drizzle-orm/postgres-js";
import { eq } from "drizzle-orm";
import postgres from "postgres";
import * as schema from "../src/server/db/schema";

const POLYMERS = [
  { code: "TPU", name: "TPU – Termoplastik Poliüretan" },
  { code: "TR", name: "TR – Termoplastik Kauçuk" },
  { code: "TPR", name: "TPR – Termoplastik Kauçuk (TPR)" },
  { code: "EVA", name: "EVA – Etilen Vinil Asetat" },
  { code: "PVC", name: "PVC – Polivinil Klorür" },
];

function slugify(s: string) {
  return (
    s
      .toLocaleLowerCase("tr")
      .normalize("NFKD")
      .replace(/[̀-ͯ]/g, "")
      .replace(/ı/g, "i")
      .replace(/[^a-z0-9]+/g, "-")
      .replace(/^-|-$/g, "") || "company"
  );
}

async function main() {
  const url = process.env.DATABASE_URL;
  if (!url) throw new Error("DATABASE_URL is not set");
  const client = postgres(url, { max: 1 });
  const db = drizzle(client, { schema });

  const companyName = process.env.SEED_COMPANY_NAME || "Şirket";
  let [company] = await db.select().from(schema.companies).limit(1);
  if (!company) {
    [company] = await db.insert(schema.companies).values({ name: companyName, slug: slugify(companyName) }).returning();
    console.log(`Company created: ${company.name}`);
  }

  for (const p of POLYMERS) {
    await db
      .insert(schema.polymerTypes)
      .values({ companyId: company.id, code: p.code, name: p.name })
      .onConflictDoNothing();
  }
  console.log(`Polymer types ensured: ${POLYMERS.map((p) => p.code).join(", ")}`);

  const existingUsers = await db.select({ id: schema.users.id }).from(schema.users).where(eq(schema.users.companyId, company.id)).limit(1);
  if (existingUsers.length === 0) {
    const email = process.env.SEED_ADMIN_EMAIL?.trim().toLowerCase();
    const password = process.env.SEED_ADMIN_PASSWORD;
    if (!email || !password) {
      console.warn("No users exist and SEED_ADMIN_EMAIL / SEED_ADMIN_PASSWORD are not set – skipping admin creation.");
    } else {
      if (password.length < 10) throw new Error("SEED_ADMIN_PASSWORD must be at least 10 characters");
      await db.insert(schema.users).values({
        companyId: company.id,
        email,
        name: process.env.SEED_ADMIN_NAME || "Yönetici",
        passwordHash: await bcrypt.hash(password, 12),
        role: "admin",
      });
      console.log(`Admin user created: ${email}`);
    }
  }

  await client.end();
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
