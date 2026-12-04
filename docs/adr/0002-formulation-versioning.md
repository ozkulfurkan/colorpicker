# ADR 0002 – Immutable, versioned formulations with a canonical dosage basis

**Context.** Historical recipes must never be lost, every formula must be reproducible, and batch sizes vary.

**Decision.**
- `formulations` is a family; content lives in `formulation_versions` + `formulation_ingredients`.
- A change always inserts a new version (`parent_version_id` links lineage). DB triggers forbid UPDATE/DELETE of
  content; only approval bookkeeping can change.
- Canonical basis: **grams of pigment per kg of base polymer**. The originally entered grams and reference batch
  size are stored too, so the source document can be reproduced exactly.
- Costs are snapshotted on the version (`cost_snapshot`) with the `pigment_prices` row used; prices are insert-only,
  so price updates never change historical costs. Missing prices make the cost incomplete (never zero).
- Approval to production is explicit (`approval_status = approved`, `approved_by_id`); experimental/trial versions are
  never promoted automatically.
