# ADR 0001 – Stack and rendering model

**Decision.** Next.js 16 App Router + TypeScript, Drizzle ORM over `postgres` (postgres.js) driver, Neon Postgres,
Tailwind 4 with shadcn-style local components, Vitest.

- **Drizzle over Prisma:** SQL-first, no binary engine on Vercel, schema in TS, raw SQL migrations allowed
  (needed for immutability triggers).
- **postgres.js with Neon pooled URL** (`prepare: false`) works identically locally and on Vercel.
- **Cache Components disabled.** Nearly every page renders per-company authenticated data that changes during
  lab work; dynamic rendering is simpler and avoids stale scientific data. Revisit for static/reference pages.
- **No Google-hosted fonts** – system font stack; builds work in restricted networks.
- **shadcn/ui components are vendored by hand** (same API/styling conventions) because the CLI registry was not
  reachable from the build environment; they can be regenerated with the CLI later.
