# ColorLab — Endüstriyel AI Renk Formülasyon Platformu

Internal colour-laboratory and pigment-formulation platform for TPU, TR, TPR, EVA and PVC
compounds. Built as an independent, API-first product (single company today, multi-tenant ready).

> **Status:** Phase 1 (Foundation) complete. See [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md)
> and [`docs/ROADMAP.md`](docs/ROADMAP.md).

## Stack

Next.js 16 (App Router) · React 19 · TypeScript · Tailwind CSS 4 · shadcn/ui-style components ·
PostgreSQL (Neon) · Drizzle ORM · Anthropic Claude (official TS SDK) · Vitest · Vercel.

## Quick start (local)

```bash
cp .env.example .env            # fill DATABASE_URL, SESSION_SECRET, SEED_ADMIN_*
npm install
npm run db:migrate              # applies ./drizzle migrations
npm run db:seed                 # company, admin user, polymer types (no business data)
npm run dev                     # http://localhost:3000
```

| Script | Purpose |
|---|---|
| `npm test` | Unit tests (colour science, batch maths) |
| `npm run typecheck` / `npm run lint` | Static checks |
| `npm run db:generate` | Create a migration after editing `src/server/db/schema` |
| `npm run db:migrate` | Apply migrations (run in CI/CD before deploy) |

## Required configuration

| Variable | Required | Notes |
|---|---|---|
| `DATABASE_URL` | yes | Neon **pooled** connection string in production |
| `SESSION_SECRET` | yes | ≥ 32 random chars (`openssl rand -base64 48`) |
| `SEED_ADMIN_EMAIL` / `SEED_ADMIN_PASSWORD` | first run | Creates the first admin if no user exists |
| `ANTHROPIC_API_KEY` | for AI | Server-only. App runs without it; AI features report "not configured" |
| `AI_MODEL` | no | Default `claude-opus-5-5` |
| `AI_MONTHLY_TOKEN_LIMIT` | no | Company-wide monthly token ceiling |
| `S3_BUCKET`, `S3_REGION`, `S3_ACCESS_KEY_ID`, `S3_SECRET_ACCESS_KEY`, `S3_ENDPOINT`, `S3_FORCE_PATH_STYLE` | for photos in production | S3-compatible storage (AWS S3, Cloudflare R2, MinIO). Browser uploads directly via presigned PUT – configure bucket CORS for `PUT` from your domain |
| `STORAGE_DRIVER` | no | `s3` or `local`. Defaults to S3 when configured, else local disk in development. Set `local` explicitly for an on-premise server |
| `STORAGE_LOCAL_DIR` | no | Local driver directory (default `./storage`) – back it up |

Photos: JPEG/PNG/WebP up to 30 MB. HEIC is not decoded – on iPhone set *Ayarlar › Kamera › Formatlar › En Uyumlu*.

## Data integrity principles

- No fabricated measurements or recipes; incomplete records stay incomplete.
- Demo data is flagged (`data_origin = 'demo'`) and surfaced in the UI.
- Formulation versions, ingredients, pigment prices and audit logs are **immutable at the database level** (triggers).
- AI never computes colour science or quantities — it calls deterministic services.
