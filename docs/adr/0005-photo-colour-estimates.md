# ADR 0005 – Photo-based colour estimates

**Context.** Most of the ~200 historical cards have a formula but no spectrophotometer reading. The lab
photographs every card with the same phone, in the same light booth and position, and wants approximate
matching from photos before (and alongside) instrument measurements.

**Decision.**

- `modules/image-color` (pure, unit-tested) converts a user-marked sample rectangle into a CIELAB D65/2°
  *estimate*: decoded image → sRGB (embedded ICC such as Display P3 is converted by sharp) → reject clipped /
  glare pixels → trim 5 % luminance tails → mean in **linear** RGB → optional von Kries correction from a
  user-marked neutral white/grey card (optionally with its known L\*) → Lab. Region uniformity (mean pixel ΔE00)
  and warnings are returned with the result.
- Estimates are stored as `measurements.source = image_estimate` with ROI, statistics, warnings and engine
  version, and mirrored to `colors.photo_l/a/b`. They **never** populate the instrument reference `ref_l/a/b`.
- Each photo carries a free-text *photo setup* name (light + phone + settings). Photo matching compares only
  photo estimates, only within the same polymer for formula suggestions, and flags results from a different
  setup. Every response carries a disclaimer that it is a visual estimate, not a measurement, and that listed
  formulas are historical references to be confirmed by a lab trial.
- Only JPEG/PNG/WebP are accepted (HEIC cannot be decoded by the image library); files are deduplicated by
  SHA-256 per company.

**Consequences.** Useful ranking for the same setup (E2E check with a synthetic P3 photo and a warm colour cast:
estimated ΔE00 2.11 vs true 1.65; 3.37 without the neutral correction). Absolute accuracy depends on light,
phone processing (HDR, auto white balance), gloss and texture, and is not a substitute for SERLAB SL10+
readings. When instrument data exists it takes precedence; a later phase can learn a per-setup photo→instrument
correction from cards that have both.
