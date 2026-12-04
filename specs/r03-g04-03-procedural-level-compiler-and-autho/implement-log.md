# Implement log: R03-G04-03 — Harmonic Archipelago

Amendments and decisions made during `/speckit-implement` and `/speckit-converge`, dated, with the evidence that
proves each one. Agents A–C drafted their files outside the working tree; the lead installed, ran and committed them.

## 2026-12-04

- **T-R03G0403-001 baseline:** `git diff --exit-code --stat 75e5729d8` over `Packages/VisualCore/Sources`, `docs/api`
  and `HarmonicArchipelago/Core` is empty (`R03-G04-03.baseline`, exit 0).
- **T-R03G0403-002 probe (research D6):** `HarmonicArchipelagoProbeTests` (lead) solves a hand-built band-5 level of
  20,736 settings: 0.57 s at 16 segments and 0.33 s at 8 (`R03-G04-03.probe-r3`). Band 5 therefore uses 8 segments;
  the spec's band table note and research D6 say so. The first run (`probe`, exit 1) expected `settingsCount` to
  return 20,736, but it returns nil above the judgement digest's 4,096; the test now multiplies the counts itself.
- **I1, seed check (agent A's finding):** the three earlier decoders also require `hex(seed) == document.seed` after
  parsing, which refuses uppercase digits and a leading "+". `CurriculumText.seed(hex:)` keeps exactly the shared
  parse; each decoder keeps its comparison (`CurriculumText.seedHex(seed) == document.seed`).
