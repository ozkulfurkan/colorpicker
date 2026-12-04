# Roadmap

| Phase | Scope | Status |
|---|---|---|
| 1 Foundation | Next.js, DB schema & migrations, auth, design system, dashboard, AI provider layer, colour-science core | **Done** |
| 2 Data management | Colours, pigments (+prices), formulations (versioned) CRUD; measurements entry; S3 uploads; Excel templates, import wizard (map → validate → duplicates → preview → commit → report), export | Next |
| 3 Colour science | Measurement workflow (repeat positions, averaging per conditions), similar-colour search (top 5 within polymer, cross-polymer visual only), comparison views, spectral import | |
| 4 AI assistant | Tool-calling assistant over services, structured outputs, conversation storage, Turkish explanations | |
| 5 Optimisation | Candidate A/B/C + economic candidate; constraints (dosage limits, compatibility, availability); validation status | |
| 6 Lab learning | Trials, actual measurements, ΔE00, approval workflow, next-adjustment suggestions | |
| 7 ML | Data-quality gates, grouped (leak-free) validation, uncertainty, model registry | |
| 8 Production readiness | Distributed rate limiting, perf, security review, e2e tests, docs, deployment | |

## Next milestone (Phase 2) – concrete deliverables

1. Colour library: list (grid + table), filters, detail, create/edit with draft/incomplete status.
2. Pigment database incl. insert-only price history and compatibility matrix.
3. Formulation editor: create version, scale batch (1/5/10/25/100/500/custom kg), compare, cost snapshot.
4. Manual measurement entry with conditions; reference L\*a\*b\* recomputed per colour.
5. Excel import wizard + downloadable templates for colours, pigments, ingredients, measurements.
6. S3 upload service (type/size validation, SHA-256 dedupe).
