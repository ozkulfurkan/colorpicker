# Roadmap

| Phase | Scope | Status |
|---|---|---|
| 1 Foundation | Next.js, DB schema & migrations, auth, design system, dashboard, AI provider layer, colour-science core | **Done** |
| 2 Data management | Colours, pigments (+prices), formulations (versioned) CRUD; measurements entry; S3 uploads; Excel templates, import wizard (map → validate → duplicates → preview → commit → report), export | **In progress** – photo + formula card workflow, pigments + prices, versioned formulas, batch scaling, storage done; Excel import/export, manual spectro entry, colour edit remaining |
| 3 Colour science | Measurement workflow (repeat positions, averaging per conditions), similar-colour search (top 5 within polymer, cross-polymer visual only), comparison views, spectral import | |
| 4 AI assistant | Tool-calling assistant over services, structured outputs, conversation storage, Turkish explanations | |
| 5 Optimisation | Candidate A/B/C + economic candidate; constraints (dosage limits, compatibility, availability); validation status | |
| 6 Lab learning | Trials, actual measurements, ΔE00, approval workflow, next-adjustment suggestions | |
| 7 ML | Data-quality gates, grouped (leak-free) validation, uncertainty, model registry | |
| 8 Production readiness | Distributed rate limiting, perf, security review, e2e tests, docs, deployment | |

## Next milestone (Phase 2) – concrete deliverables

1. ✅ Colour library: grid, search/polymer filter, detail, create with incomplete/complete status. ☐ Edit of descriptive fields.
2. ✅ Pigment database with insert-only price history. ☐ Compatibility matrix UI.
3. ✅ Formulation versions (create, history), batch scaling (1/5/10/25/100/500/custom kg, base/total), cost snapshot. ☐ Version compare view.
4. ✅ Photo workflow: standard-setup card photos, ROI + neutral reference, photo L\*a\*b\* estimate, photo-based top-5 matching (ADR 0005).
5. ☐ Manual measurement entry with conditions; reference L\*a\*b\* recomputed per colour.
6. ☐ Excel import wizard + downloadable templates for colours, pigments, ingredients, measurements (bulk upload of ~200 historical cards).
7. ✅ Quick entry screen: pigments defined inline (also by pasting from Excel), colours typed as a grid (row = colour, column = pigment grams) or pasted from Excel; ambiguous numbers rejected, per-row save results.
8. ✅ Bulk photo upload: files matched to colours by code in the file name (manual assignment for the rest), sample/reference areas marked once for a fixed camera, per-photo override, preview estimates before saving.
9. ✅ Upload service (S3 presigned or local disk; type/size validation, SHA-256 dedupe).
