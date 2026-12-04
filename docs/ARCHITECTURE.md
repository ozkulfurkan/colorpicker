# ColorLab Architecture

## 1. Guiding constraints

1. **Science is deterministic and separate from AI.** CIELAB/CIEDE2000, batch scaling and (later)
   optimisation live in pure TypeScript modules with unit tests. The LLM only orchestrates and explains.
2. **Never fabricate.** Every scientific field is nullable; provenance and validation status are explicit
   columns, not prose.
3. **History is immutable.** Formulations are versioned; DB triggers block UPDATE/DELETE of recipe content.
4. **API-first.** Every capability is exposed under `/api/v1/*` and usable without the frontend
   (ERP, SOLELINK, CRM, mobile).
5. **Single company now, tenant-ready.** Every business table carries `company_id`; all queries filter by it.

## 2. Folder structure

```
src/
  app/                         Next.js App Router
    (auth)/login/              Login page
    (app)/                     Authenticated shell (sidebar layout)
      page.tsx                 Dashboard
      colors/ pigments/ formulations/ matching/ assistant/ trials/ reports/ settings/
    api/v1/                    Versioned JSON API (route handlers)
  modules/                     PURE domain engines – no DB, no Next, no AI
    color-science/             Lab/XYZ/LCh/sRGB, CIEDE2000, spectral compare, averaging, k-NN
    catalog/                   File name → colour code matching for bulk photo upload
    formulation/               Batch scaling, canonical dosage, cost, quick-entry grid parsing (later: optimiser)
    image-color/               Photo region → L*a*b* estimate (glare/tail rejection, linear averaging,
                               neutral-reference white balance, uniformity) – see ADR 0005
  server/                      Server-only application layer
    db/schema/                 Drizzle schema (one file per bounded context)
    db/client.ts               Pooled Postgres client
    auth/                      Session token, DAL, permissions, rate limit, password hashing
    audit/                     Append-only audit logging
    ai/                        Provider-neutral AI contracts + Anthropic provider + metering
    services/                  Use-case services (colors, pigments, formulations, media, photo-analysis, …)
    storage/                   Object storage driver: S3 (presigned PUT) or local disk (HMAC-signed URL)
    http/                      Route wrapper: error envelope, zod validation
  components/                  UI (shadcn-style primitives in ui/, shell in layout/)
  i18n/                        Dictionaries (tr today; en-ready)
  lib/                         env validation, utils
drizzle/                       SQL migrations (generated + hand-written triggers)
scripts/                       migrate.ts, seed.ts
docs/                          Architecture, ADRs, roadmap
```

Dependency direction: `app → server/services → modules`. `modules/*` import nothing from the app.
The AI layer (`server/ai`) will call `server/services` through a fixed set of tools; it never touches SQL.

## 3. Service architecture

```
           ┌──────────── UI (Next.js, Turkish) ────────────┐   ERP / SOLELINK / mobile
           │                                                │            │
           ▼                                                ▼            ▼
        /api/v1/*  (zod-validated, auth + permission checked, JSON envelope)
           │
   ┌───────┼───────────────┬──────────────────┬───────────────────┬────────────────┐
   ▼       ▼               ▼                  ▼                   ▼                ▼
 Colour  Pigment     Formulation          Lab Trials          Import/Export     AI Assistant
 service service     service (versions)   service             service           (tool-calling)
   │       │               │                  │                   │                │
   └───────┴──────┬────────┴──────────────────┘                   │   calls only ──┘
                  ▼                                               │   whitelisted tools
     modules/color-science   modules/formulation   (optimiser, ML – later)
                  │
             PostgreSQL (Neon)  ·  S3 storage (photos, documents)
```

### AI integration (Anthropic Claude)

- `server/ai/types.ts` — provider-neutral messages, tool definitions, results, errors.
- `server/ai/providers/anthropic.ts` — official `@anthropic-ai/sdk`, adaptive thinking, effort control,
  server-side refusal fallback (`fallbacks: "default"`), thinking blocks replayed unchanged.
- `server/ai/ai-service.ts` — the only entry point: per-user rate limit, monthly token budget,
  usage metering to `ai_usage` (tokens, latency, cost estimate, errors).
- Phase 4 adds tools (`search_similar_colors`, `get_formulation`, `compute_delta_e`,
  `generate_candidates`, …) that return structured JSON labelled with `dataKind`
  (`historical_data | mathematical_calculation | model_prediction | experimental_result | validated_recipe`).
  The model may not invent quantities; quantities in answers must originate from tool results.
- No AI-generated SQL is ever executed.

## 4. Database schema (migrations `0000_init`, `0001_immutability_guards`, `0002_photo_estimates`)

| Context | Table | Purpose |
|---|---|---|
| Core | `companies`, `users`, `audit_logs`, `app_settings` | Tenancy root, auth, append-only audit, settings |
| Catalog | `polymer_types`, `polymer_grades` | TPU/TR/TPR/EVA/PVC and grades |
| | `pigments` | Pigment master data incl. colorant system (pure / masterbatch / liquid / paste), dosage limits |
| | `pigment_prices` | Insert-only price history |
| | `pigment_polymer_compatibility` | Compatibility matrix |
| Colour | `colors` | Library entry; nullable reference L\*a\*b\* (denormalised average), status draft/incomplete/complete |
| | `samples` | Physical object: `internal_color_card`, `customer_sample`, `lab_trial_sample`, `pigment_reference` |
| | `instruments` | Spectrophotometers (e.g. SERLAB SL10+) |
| | `measurements` | Readings with full conditions (geometry, SCI/SCE, illuminant, observer, aperture, position), optional spectral curve, `excluded` flag |
| | `media_assets`, `media_links` | Uploaded files + polymorphic links |
| Formulation | `formulations` | Recipe family (colour × polymer) |
| | `formulation_versions` | Immutable versions; approval status, provenance, cost snapshot |
| | `formulation_ingredients` | Canonical **g pigment / kg base polymer** + quantity as originally entered |
| Lab | `color_requests` | Matching job with target colour snapshot and tolerance |
| | `candidate_formulations` | A/B/C/ECO candidates with method, validation status, engine version, inputs hash |
| | `lab_trials` | Actual formulation used, conditions, measured result, ΔE00, outcome, training eligibility |
| Platform | `ai_conversations`, `ai_messages`, `ai_usage`, `import_batches` | Assistant history, metering, import reports |

**Photo estimates (`0002`).** `colors.photo_l/a/b`, `photo_setup`, `photo_measurement_id` hold the latest
*photo* estimate, kept apart from the instrument reference `ref_l/a/b`. Each estimate is also stored as a
`measurements` row with `source = image_estimate`, `geometry = photo:<setup>`, `media_asset_id`, and the ROI,
statistics, warnings and engine version in `raw_payload`. Photo matching only ever compares photo estimates
taken under the same named setup (ADR 0005).

**Quantity basis.** Ingredients are stored as grams of pigment per kg of *base polymer*.
Batch grams = dosage × base kg; % on base = dosage / 10; total batch = base + Σ pigments.
`modules/formulation/batch.ts` implements both "base weight" and "total weight" scaling.

**Immutability (DB triggers).** `formulation_ingredients`, `pigment_prices`, `audit_logs`: no UPDATE/DELETE.
`formulation_versions`: no DELETE; UPDATE only of approval bookkeeping (`approval_status`, `approved_by_id`, `approved_at`).

**Validation status vocabulary** (`validation_status` enum): `unvalidated_estimate`, `historical_reference`,
`model_prediction`, `experimentally_tested`, `validated_production`.

## 5. API (v1)

| Method | Path | Auth | Description |
|---|---|---|---|
| GET | `/api/v1/health` | public | Liveness + DB check (no business data) |
| POST | `/api/v1/auth/login` | public, rate-limited | Sets httpOnly session cookie |
| POST | `/api/v1/auth/logout` | session | Clears cookie, audits |
| GET | `/api/v1/me` | session | Current user |
| GET | `/api/v1/dashboard/summary` | `data:read` | Counts and recent activity |
| POST | `/api/v1/color-science/delta-e` | `data:read` | CIEDE2000 (+ components, CIE76) – deterministic |
| GET | `/api/v1/ai/status` | `ai:use` | Provider configured, model, monthly usage |
| POST | `/api/v1/ai/test` | `settings:write` | Metered connectivity check |
| POST | `/api/v1/media/uploads` | `data:write` | Upload target (presigned S3 PUT or signed local URL) |
| PUT | `/api/v1/media/local-upload` | session + signature | Local-disk driver upload endpoint |
| POST | `/api/v1/media` | `data:write` | Finalise upload: format check, SHA-256 dedupe, metadata |
| GET | `/api/v1/media/{id}` | `data:read` | Stream a company's media asset |
| POST | `/api/v1/photo-analysis` | `data:read` | Preview photo → L\*a\*b\* estimate (nothing stored) |
| GET/POST | `/api/v1/pigments` | `data:read` / `data:write` | List / create pigment (optional first price) |
| POST | `/api/v1/pigments/{id}/prices` | `pigment:price:write` | Insert a new price row |
| GET/POST | `/api/v1/colors` | `data:read` / `data:write` | List / create colour with optional photo + formula |
| POST | `/api/v1/colors/quick` | `data:write` | Quick entry: up to 500 colours with grams per pigment; per-row results, one bad row never blocks others |
| GET | `/api/v1/colors/{id}` | `data:read` | Detail: photo estimate, formulation versions |
| POST | `/api/v1/colors/{id}/photo` | `data:write` | Add a new photo estimate |
| POST | `/api/v1/colors/{id}/formulations` | `data:write` | Insert a new formulation version |
| POST | `/api/v1/matching/photo-similar` | `data:read` | Top-k library cards by photo ΔE00 (same setup, same polymer) |

Errors: `{ "error": { "code", "message", "details?" } }`. Success: `{ "data": … }`.
Machine clients (ERP) will receive API keys in a later phase (`api_clients` table, scoped permissions).

## 6. Security baseline

See `docs/adr/0004-security-baseline.md`.
