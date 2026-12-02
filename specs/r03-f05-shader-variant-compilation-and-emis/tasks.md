# Tasks: R03-F05 — Shader variant compilation and emissive pass (Round 3)

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/shading-api.md](contracts/shading-api.md), [quickstart.md](quickstart.md)

Evidence: `python3 scripts/migration_ledger.py run-check --gate R03-F05 --name <check> -- <command>`. Commit and push
after each task (no trailers). Tests come before the code they prove. Agent A drafts `surface.glsl`,
`SurfaceShading.swift` and `SurfaceShadingTests.swift`; agent B drafts `SurfaceShaderParityTests.swift` from the
contract's formulas (disjoint files). The lead owns the audit, the API baseline, documents, every run and commit.
Inputs are derived by fixed formulas (no random generation).

## Phase 1: Setup

- [X] T-R03F05-001 Baselines: `--name baseline-host -- swift test --package-path Packages/VisualCore` and `--name — Verified 2026-12-01: R03-F05.baseline-host and R03-F05.baseline-rendering-27 exit=0; research §0 signatures re-read
  baseline-rendering-27 -- python3 scripts/xcodebuild_package.py --package Packages/VisualCoreRendering --scheme
  VisualCoreRendering-Package --destination sim-27.2 --action test`; research.md §0 re-verified.

## Phase 2: Foundational (CPU twin)

- [X] T-R03F05-002 [P] Tests first in `Packages/VisualCore/Tests/VisualCoreShaderSourceTests/SurfaceShadingTests.swift` — Verified 2026-12-01: SurfaceShadingTests (rim, thin film grid and 3 dominant channels, ghost, 12 refusals); R03-F05.host-shading-r2 exit=0
  (agent A, swift-testing): rim 0 facing-on and equal to the intensity at grazing; rim of a zero vector is 0; thin film
  finite and within 0…1 on a 10 × 10 grid of (cosθ 0…1, thickness 100…1,000) at index 1.33 and 1.8; at normal incidence
  and index 1.33 the 100…1,000 nm sweep has at least 3 different dominant channels; ghost 1 at age 0, 0 at life,
  monotonic over 64 samples; refusals (each its `SurfaceShadingError`): power 0.4 and 17, intensity −1, cosθ 1.1,
  thickness 99 and 1,001, film index 1.1 and 2.1, age −1, life 0, curve 0.4 and 4.1 (≥ 6).
- [X] T-R03F05-003 Write `Packages/VisualCore/Sources/VisualCoreShaderSource/SurfaceShading.swift` (agent A) per — Verified 2026-12-01: SurfaceShading.swift (import Foundation added after host-shading exit=1 on pow/cos); R03-F05.host-shading-r2 exit=0
  contracts/shading-api.md ("power 0.5…16, intensity 0…16; cosTheta 0…1, thicknessNm 100…1,000, filmIndex 1.2…2.0;
  age ≥ 0, life > 0, curve 0.5…4"); `///` with range, tolerance, cost; `--name host-shading -- swift test
  --package-path Packages/VisualCore --filter VisualCoreShaderSourceTests`.

## Phase 3: User Stories 1–3 — rim emission, thin film, ghost fade on the GPU (P1, P1, P2)

- [X] T-R03F05-004 [US1] Write `Packages/VisualCoreRendering/Sources/VisualCoreRendering/GLSL/vc/surface.glsl` (agent — Verified 2026-12-01: vc/surface.glsl (2.2 KB, highp, guard VC_SURFACE_GLSL); compiled in R03-F05.parity-27-r2 and parity-26 exit=0
  A): `vc_rimEmission`, `vc_thinFilm`, `vc_ghostFade` exactly per the contract, `highp`, inputs clamped, include guard
  like the other `vc/` files, no `#version`, < 8 KiB.
- [X] T-R03F05-005 [P] [US1] Tests in — Verified 2026-12-01: testRimEmissionMatchesTwin max error 0/255 on iOS 27.2 and 26.5, 0 leaked
  `Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/SurfaceShaderParityTests.swift` (agent B), following
  `SpectralShaderTests`: a 64 × 64 grid; rim with normal from the cell (angle = π/2 · x/63, around the y axis) against
  the view (0, 0, 1), power 2 and 4, intensity 1 → GPU byte equals round(twin × 255) ± 2; 0 leaked GPU objects.
- [X] T-R03F05-006 [US2] In the same file: thin film with cosθ = (x + 0.5)/64 and thickness = 100 + 900 · y/63 at index — Verified 2026-12-01: testThinFilmMatchesTwin max error 0/255 on both runtimes
  1.33 → all three channels ± 2 per byte.
- [X] T-R03F05-007 [US3] In the same file: ghost with age = x/63, life 1, curve = 0.5 + 3.5 · y/63 → ± 2 per byte. — Verified 2026-12-01: testGhostFadeMatchesTwin max error 0/255 on both runtimes
- [X] T-R03F05-008 Integration acceptance: `--name parity-27` and `--name parity-26` running — Verified 2026-12-01: R03-F05.parity-27-r2 and R03-F05.parity-26 exit=0, 5 tests each (parity-27 exit=65: typed-throws closure inference, helper fixed)
  `scripts/xcodebuild_package.py --package Packages/VisualCoreRendering --scheme VisualCoreRendering-Package
  --destination sim-27.2|sim-26.5 --action test --only-testing VisualCoreRenderingTests/SurfaceShaderParityTests`
  (SC-R03F05-001…004).

## Phase 4: User Story 4 — one variant set covers the Round 3 surfaces (P1)

- [X] T-R03F05-009 [US4] In `SurfaceShaderParityTests.swift` (agent B): a test fragment source including — Verified 2026-12-01: 8 of 8 combinations compile and match the twin (0/255) on both runtimes; 5 refusals (research N1)
  `vc/surface.glsl` with `#if VC_RIM`, `#if VC_IRIDESCENCE`, `#if VC_GHOST` branches; `ShaderVariantSet` with the three
  switches ∈ {"0", "1"} gives 8 combinations; each combination's `DefineSet` expands and compiles and links through
  `FullScreenShaderScene` with no error message; no combination carries `VC_RIM=2` (the closed value list), and an
  invalid value (a line break injecting a second `#define`) is refused by `VariantSwitch` before compilation, with
  duplicate value, reserved name, empty list and duplicate switch also refused (research N1; SC-R03F05-005); covered by
  `parity-27`/`parity-26` (rerun as `-r2` if this lands later).

## Phase 5: User Story 5 — the audit (P2)

- [X] T-R03F05-010 [US5] Write `docs/architecture/shading-audit-round3.md` (lead): families → reused effects and GLSL — Verified 2026-12-01: docs/architecture/shading-audit-round3.md (4 families, 3 functions, 0/255 on 2 runtimes, 8 combinations, 12 + 5 refusals, MRT deferral)
  files and the new functions, the MRT deferral, parity results per runtime, the 8 compiled combinations, refusal
  counts (SC-R03F05-008).

## Phase 6: Regression, documentation and close

- [X] T-R03F05-011 `--name public-api` (after `check_public_api.py --update`) and `--name documented-api -- python3 — Verified 2026-12-01: baseline +6 declarations, 0 undocumented; R03-F05.public-api and documented-api exit=0
  scripts/check_documented_api.py --sources Apps/VisualCore` (SC-R03F05-007).
- [X] T-R03F05-012 `--name rendering-27` and `--name rendering-26`: the full VisualCoreRendering package tests (the — Verified 2026-12-01: rendering-27/26 exit=65 (ShaderBundleTests pinned the library list without vc/surface.glsl; added, so it also compiles alone and together); R03-F05.rendering-27-r2 and rendering-26-r2 exit=0, 608 tests each
  new GLSL file must not break any existing shader test).
- [X] T-R03F05-013 `--name host-full -- swift test --package-path Packages/VisualCore`. — Verified 2026-12-01: R03-F05.host-full exit=0
- [X] T-R03F05-014 Reference regression chunk 1 (`--name reference-1`). — Verified 2026-12-01: R03-F05.reference-1 exit=0
- [X] T-R03F05-015 Reference regression chunk 2 (`--name reference-2`). — Verified 2026-12-01: R03-F05.reference-2 exit=0
- [X] T-R03F05-016 Script tests, run alone: `--name script-tests -- python3 scripts/test_scripts.py`. — Verified 2026-12-01: R03-F05.script-tests exit=0 (run alone)
- [X] T-R03F05-017 Docs: `docs/catalog/shared-feature-map.json` F05 note rendered with `scripts/render_autocreator.py`, — Verified 2026-12-01: shared-feature-map F05 note rendered into Auto-Creator.md 13.5, docs/automatedtesting.md, README; R03-F05.docs exit=0
  `docs/automatedtesting.md`, README; `--name docs -- python3 scripts/validate_autocreator.py`.
- [ ] T-R03F05-018 {device} After ImplementationLock-100: the per-fragment GPU cost of the surface functions on D1–D3,
  recorded in the device campaign (spec override).
- [X] T-R03F05-019 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then seal and record. — Verified 2026-12-01: /speckit-converge clean (0 findings, nothing appended); sealed and recorded

## Dependencies and parallel work

001 → 002 → 003 → 004 (A) → {005 … 007, 009 (B)} → 008 → 010 → 011 … 017, 019. 018 stays open. MVP: US1 + US4.

Coverage: FR-R03F05-001 → 004, 005; 002 → 004, 006; 003 → 004, 007; 004 → 002, 003; 005 → 005 … 008; 006, 007 → 009;
008 → 004, 012; 009 → 003, 011; 010 → 010; 011 → 004, 012; 012 → 014, 015.
