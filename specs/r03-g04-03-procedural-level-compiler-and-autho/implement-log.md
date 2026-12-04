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
- **T-R03G0403-007 … 011 install:** agents B and C delivered the compiler, the curriculum and their tests. The
  installed drafts compiled at once. One fixture was wrong: the compiler test's `tuneBack` recipe gave both stones
  of bridge 0 the order 0 (`stone.order` refusal), so the crest stone there is now order 1. Agent B's choices,
  accepted:
  - a repair adds volumes only below min(16, the shape's volume maximum), so band 1 never gets a storm before
    `storm` is taught (SC-R03G0403-005);
  - a repair stone's order is its rank along the bridge.
  Agent C's choices, accepted: a stored contrast's `phase` is a Bool; a shape with modeCount · stepCount < 2 is
  refused with reason `stepCount`.
- **T-R03G0403-012 tuning:** no manifest change; the brute force and certify were made cheaper, as research
  §Tuning records (121 s → 25–30 s).
- **T-R03G0403-013 resource:** two `VC_WRITE_CURRICULUM` runs wrote byte-identical files (192,339 bytes). The digest
  552e690df96243839420938270695ffc18610afce1f349d764dd2628af5c80b2 is pinned. `host-core-r2` passes 128 tests.
- **T-R03G0403-014 runs:** `adopt-27` passed but ran only Prism Symphony: `xcodebuild_package.py --only-testing`
  takes several ids after one flag, and a repeated flag keeps only the last. `adopt-27-r2` passes the ids after one
  flag and runs all three cores. `documented-api` failed with usage exit 2, because `--sources` takes one directory;
  `documented-api-2` passes it the game's folder.
